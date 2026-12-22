import type { EngineInterface, Register, RenderElement } from 'claude-code'

import { latestFormulas, splitMath } from './split'

type Typeset =
  | { ok: true; columns: number; rows: number; cells: string }
  | { ok: false; error: string }

const HINT = [
  'Math display: this terminal typesets display math as images.',
  'Write any formula worth showing as display math, `$$ ... $$` on lines of its own (LaTeX with amsmath and amssymb; aligned/align*, gathered, cases, pmatrix work).',
  'Inline `$...$` is NOT rendered and shows as raw LaTeX, so for short inline math use Unicode (x², αᵢ, ≤, ∑) or plain words, and move anything larger into display math.',
  'Do not put math meant for display inside code blocks.',
].join(' ')

type Config = {
  python: string
  style: { scale: number; mode: string; ink: string; bg: string }
  // 式と幅ごとの組版結果。描き直し（スクロール、リサイズ）のたびに python を起動しない
  cache: Map<string, Promise<Typeset>>
}

// 設定の python は ~ から書ける（ホームの違うマシンでも dotfiles の設定を共有できるように）
async function pythonOf($: EngineInterface, config: Config) {
  return config.python.startsWith('~/') ? `${(await $.env.get('HOME')) ?? ''}${config.python.slice(1)}` : config.python
}

// まだ組版していない式を、1回の python 起動でまとめて組版する
function typeset($: EngineInterface, config: Config, formulas: string[], maxColumns: number) {
  const keyOf = (tex: string) => `${maxColumns}\u0000${tex}`
  const missing = [...new Set(formulas)].filter(tex => !config.cache.has(keyOf(tex)))

  if (missing.length > 0) {
    const batch = pythonOf($, config)
      .then(python =>
        $.process.run([python, `${$.plugin.root}/bin/texcells.py`], {
          stdin: JSON.stringify({ ...config.style, formulas: missing, maxColumns }),
          timeoutMs: 60_000,
        }),
      )
      .then(({ exitCode, stdout, stderr }) => {
        if (exitCode !== 0) {
          throw new Error(stderr.trim().split('\n').pop() || `texcells.py exited ${exitCode}`)
        }

        return (JSON.parse(stdout) as { results: Typeset[] }).results
      })

    missing.forEach((tex, i) => {
      config.cache.set(
        keyOf(tex),
        batch.then(
          (results): Typeset => results[i] ?? { ok: false, error: 'texcells.py returned no result' },
          (error: Error): Typeset => ({ ok: false, error: error.message }),
        ),
      )
    })
  }

  return Promise.all(formulas.map(tex => config.cache.get(keyOf(tex))!))
}

// 右ペイン（texview.py）が表示する PNG と latest.json を書き出す
async function publish($: EngineInterface, config: Config) {
  const formulas = latestFormulas(await $.session.messages())

  if (formulas.length === 0) {
    return
  }

  const { exitCode, stderr } = await $.process.run([await pythonOf($, config), `${$.plugin.root}/bin/texcells.py`], {
    stdin: JSON.stringify({ ...config.style, output: 'png', formulas }),
    timeoutMs: 60_000,
  })

  if (exitCode !== 0) {
    $.ui.toast(`tex-raster: ${stderr.trim().split('\n').pop() ?? `exit ${exitCode}`}`)
  }
}

// texview.py を、tmux で Claude の右隣にあるペインの上側（無ければ Claude の下）に開く
async function openViewer($: EngineInterface, config: Config): Promise<string> {
  const command = `'${await pythonOf($, config)}' '${$.plugin.root}/bin/texview.py'`
  const panes = await $.process.run(['tmux', 'list-panes', '-a', '-F', '#{pane_start_command}'])

  if (panes.exitCode !== 0) {
    return `tmux の中ではないので、別の端末で起動してください: ${command}`
  }

  if (panes.stdout.includes('texview.py')) {
    return '数式の表示用ペインはもう開いています（そのペインで q を押すと閉じます）'
  }

  let opened = await $.process.run(['tmux', 'split-window', '-d', '-v', '-b', '-l', '60%', '-t', '{right-of}', command])

  if (opened.exitCode !== 0) {
    opened = await $.process.run(['tmux', 'split-window', '-d', '-v', '-l', '35%', command])
  }

  return opened.exitCode === 0
    ? '数式の表示用ペインを開きました（r で描き直し、q で閉じる）'
    : `ペインを開けませんでした: ${opened.stderr.trim()}`
}

export const register: Register = (on, options) => {
  const config: Config = {
    python: String(options.python),
    style: {
      scale: Number(options.scale),
      mode: String(options.mode),
      ink: String(options.ink),
      bg: String(options.background),
    },
    cache: new Map(),
  }
  const display = String(options.display)

  if (options.promptHint) {
    on('prompt.compose', async ($, e, next) => {
      const { sections } = await next(e)

      return { sections: [...sections, { id: 'tex-raster:hint', text: HINT, scope: 'session' as const }] }
    })
  }

  if (display !== 'inline') {
    on('session.start', async ($, e, next) => {
      await $.command.register({ name: 'texview', description: '数式を画像で表示する tmux ペインを開く' })
      await publish($, config)

      return next(e)
    })

    on('turn.complete', async ($, e, next) => {
      if (e.agentId === undefined) {
        await publish($, config)
      }

      return next(e)
    })

    on('command.run', { command: 'texview' }, async $ => ({ text: await openViewer($, config) }))
  }

  on('ui.render', { component: 'AssistantMessage' }, async ($, e, next) => {
    if (display === 'pane' || e.surface !== 'terminal' || e.props.isSummary) {
      return next(e)
    }

    const segments = splitMath(e.props.text)
    const formulas = segments.flatMap(s => (s.kind === 'math' ? [s.tex] : []))

    if (formulas.length === 0) {
      return next(e)
    }

    // 本文は箇条の記号ぶん（2列）右から始まる
    const maxColumns = Math.min(512, Math.max(16, (e.viewport?.columns ?? 80) - 4))
    const results = await typeset($, config, formulas, maxColumns)
    const { Box, Raster, Text } = $.ui.resolve(e)

    const parts: RenderElement[] = []
    let isFirst = e.props.isFirstOfReply
    let index = 0

    // 地の文はエンジン自身に描かせ、数式の所だけ Raster を差し込む
    const drawText = async (text: string) => {
      parts.push(await next({ ...e, props: { ...e.props, text, isFirstOfReply: isFirst } }))
      isFirst = false
    }

    for (const segment of segments) {
      if (segment.kind === 'text') {
        await drawText(segment.text)
        continue
      }

      const result: Typeset = results[index] ?? { ok: false, error: 'no result' }
      index += 1

      if (!result.ok) {
        await drawText(segment.source)
        parts.push(
          <Box paddingLeft={2}>
            <Text dimColor>TeX: {result.error}</Text>
          </Box>,
        )
        continue
      }

      parts.push(
        <Box flexDirection="row" marginTop={1}>
          <Box width={2}>
            <Text>{isFirst ? '●' : ' '}</Text>
          </Box>
          <Raster key={`tex-${index}`} columns={result.columns} rows={result.rows} cells={result.cells} />
        </Box>,
      )
      isFirst = false
    }

    return <Box flexDirection="column">{parts}</Box>
  })
}
