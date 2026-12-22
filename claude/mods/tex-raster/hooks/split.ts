// 返答の markdown を、地の文と display math に切り分ける。
// コードブロックとインラインコードの中は数式として扱わない。

import type { SessionMessage } from 'claude-code'

export type Segment =
  | { kind: 'text'; text: string }
  | { kind: 'math'; tex: string; source: string }

type Fence = { start: number; end: number; info: string; body: string; isClosed: boolean }

// インラインコードを先に食べてから、$$…$$ と \[…\] を探す
const PROSE_MATH = /(`+)[\s\S]*?\1|\$\$([\s\S]+?)\$\$|\\\[([\s\S]+?)\\\]/g

function fences(text: string): Fence[] {
  const found: Fence[] = []
  let open: { start: number; char: string; length: number; info: string; bodyStart: number } | null = null
  let offset = 0

  for (const line of text.split('\n')) {
    const lineEnd = Math.min(offset + line.length + 1, text.length)

    if (open === null) {
      const [, marker = '', rest = ''] = /^ {0,3}(`{3,}|~{3,})(.*)$/.exec(line) ?? []
      if (marker !== '' && !(marker.startsWith('`') && rest.includes('`'))) {
        const info = (rest.trim().split(/\s+/)[0] ?? '').toLowerCase()
        open = { start: offset, char: marker.charAt(0), length: marker.length, info, bodyStart: lineEnd }
      }
    } else {
      const [, marker = ''] = /^ {0,3}(`{3,}|~{3,})\s*$/.exec(line) ?? []
      if (marker.charAt(0) === open.char && marker.length >= open.length) {
        found.push({ start: open.start, end: lineEnd, info: open.info, body: text.slice(open.bodyStart, offset), isClosed: true })
        open = null
      }
    }
    offset = lineEnd
  }

  if (open !== null) {
    found.push({ start: open.start, end: text.length, info: open.info, body: '', isClosed: false })
  }

  return found
}

// 数式の前後で切れた地の文の、端の空行を落とす
function tidy(text: string): string | null {
  const trimmed = text.replace(/^(?:[ \t]*\n)+/, '').trimEnd()

  return trimmed.trim() === '' ? null : trimmed
}

export function splitMath(text: string): Segment[] {
  const maths: { start: number; end: number; tex: string }[] = []
  const blocks = fences(text)

  for (const block of blocks) {
    if (block.isClosed && block.info === 'math' && block.body.trim() !== '') {
      maths.push({ start: block.start, end: block.end, tex: block.body.trim() })
    }
  }

  // フェンスの外側だけを走査する
  let proseStart = 0
  for (const range of [...blocks, { start: text.length, end: text.length }]) {
    const prose = text.slice(proseStart, range.start)
    for (const m of prose.matchAll(PROSE_MATH)) {
      const tex = m[2] ?? m[3]
      if (tex !== undefined && tex.trim() !== '') {
        const start = proseStart + (m.index ?? 0)
        maths.push({ start, end: start + m[0].length, tex: tex.trim() })
      }
    }
    proseStart = range.end
  }

  maths.sort((a, b) => a.start - b.start)

  const segments: Segment[] = []
  const pushText = (part: string) => {
    const tidied = tidy(part)
    if (tidied !== null) segments.push({ kind: 'text', text: tidied })
  }

  let position = 0
  for (const math of maths) {
    pushText(text.slice(position, math.start))
    segments.push({ kind: 'math', tex: math.tex, source: text.slice(math.start, math.end) })
    position = math.end
  }
  pushText(text.slice(position))

  return segments
}

// 数式を含む直近のターン（ユーザーの発言で区切る）の式を、出てきた順に集める
export function latestFormulas(messages: readonly Pick<SessionMessage, 'role' | 'text' | 'toolResults'>[]): string[] {
  let turn: string[] = []

  for (const message of [...messages].reverse()) {
    if (message.role === 'assistant') {
      turn = [...splitMath(message.text).flatMap(s => (s.kind === 'math' ? [s.tex] : [])), ...turn]
    } else if (!message.toolResults?.length && turn.length > 0) {
      break
    }
  }

  return turn
}

// 今のターン（最後のユーザーの発言より後）の式だけを集める
export function currentFormulas(messages: Parameters<typeof latestFormulas>[0]): string[] {
  const start = messages.findLastIndex(m => m.role === 'user' && !m.toolResults?.length)

  return latestFormulas(messages.slice(start + 1))
}

// tmux list-panes の「id left right top bottom」の各行から、own の右隣（own の上端の行に接するもの）を探す
export function rightPaneOf(layout: string, own: string): string | undefined {
  const panes = layout.trim().split('\n').map(line => {
    const [id = '', ...numbers] = line.split(' ')
    const [left = 0, right = 0, top = 0, bottom = 0] = numbers.map(Number)

    return { id, left, right, top, bottom }
  })
  const me = panes.find(p => p.id === own)

  return me && panes.find(p => p.left === me.right + 2 && p.top <= me.top && me.top <= p.bottom)?.id
}
