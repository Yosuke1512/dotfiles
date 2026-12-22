import type { SessionMessage } from 'claude-code'
import { expect, test } from 'claude-code/testing'

import { currentFormulas, latestFormulas, rightPaneOf, splitMath } from '../hooks/split'

test('splits display math out of prose, leaving code alone', () => {
  const text = [
    'Euler:',
    '$$e^{i\\pi} + 1 = 0$$',
    'and `$$not math$$` inline, then \\[ a^2 + b^2 = c^2 \\]',
    '```python',
    'x = "$$also not math$$"',
    '```',
    '```math',
    '\\int_0^1 x\\,dx',
    '```',
    'tail $$unclosed',
  ].join('\n')

  const segments = splitMath(text)

  expect(segments.map(s => (s.kind === 'math' ? `M:${s.tex}` : `T:${s.text}`))).toEqual([
    'T:Euler:',
    'M:e^{i\\pi} + 1 = 0',
    'T:and `$$not math$$` inline, then',
    'M:a^2 + b^2 = c^2',
    'T:```python\nx = "$$also not math$$"\n```',
    'M:\\int_0^1 x\\,dx',
    'T:tail $$unclosed',
  ])
})

test('a reply without display math is drawn as the engine draws it', () => {
  expect(splitMath('plain $x$ text')).toEqual([{ kind: 'text', text: 'plain $x$ text' }])
})

test('the pane shows the formulas of the latest turn that has any', () => {
  const messages = [
    { role: 'user' as const, text: 'old question' },
    { role: 'assistant' as const, text: '$$a$$' },
    { role: 'user' as const, text: 'Maxwell?' },
    { role: 'assistant' as const, text: 'first $$b$$' },
    { role: 'user' as const, text: '', toolResults: [{ tool_use_id: 't', text: 'ok', isError: false, result: undefined }] },
    { role: 'assistant' as const, text: '$$c$$ and $$d$$' },
    { role: 'user' as const, text: 'thanks' },
    { role: 'assistant' as const, text: 'no math here' },
  ]

  expect(latestFormulas(messages)).toEqual(['b', 'c', 'd'])
  expect(latestFormulas(messages.slice(0, 2))).toEqual(['a'])
})

test('only formulas of the current turn count for opening the pane', () => {
  const old = [
    { role: 'user' as const, text: 'q' },
    { role: 'assistant' as const, text: '$$a$$' },
    { role: 'user' as const, text: 'thanks' },
  ]

  expect(currentFormulas([...old, { role: 'assistant' as const, text: 'no math' }])).toEqual([])
  expect(currentFormulas([...old, { role: 'assistant' as const, text: '$$b$$' }])).toEqual(['b'])
})

test('finds the pane to the right of Claude, whichever pane has the focus', () => {
  const layout = '%0 0 99 0 59\n%1 101 199 0 29\n%2 101 199 31 59\n'

  expect(rightPaneOf(layout, '%0')).toBe('%1')
  expect(rightPaneOf(layout, '%2')).toBeUndefined()
})

// 2セル: [█, #cdd6f4, 既定色], [空白, 既定色, 既定色]
const cells = 'iCUAAPTWzQAAAAABIAAAAAAAAAEAAAAB'

test('inline: draws each formula as a Raster between the engine-drawn prose', { options: { display: 'inline' } }, async ($, on) => {
  const asked: string[][] = []
  const pythons: string[] = []

  on('env.get', () => ({ value: '/home/someone' }))

  on('process.run', ($, e) => {
    const { formulas } = JSON.parse(e.init?.stdin ?? '{}') as { formulas: string[] }
    asked.push(formulas)
    pythons.push(e.argv[0] ?? '')
    const results = formulas.map(tex =>
      tex.includes('BAD') ? { ok: false, error: '! Undefined control sequence.' } : { ok: true, columns: 2, rows: 1, cells },
    )

    return {
      value: { exitCode: 0, stdout: JSON.stringify({ results }), stderr: '', isStdoutTruncated: false, isStderrTruncated: false },
    }
  })

  on('ui.render', { component: 'AssistantMessage' }, ($, e) => {
    const { Text } = $.ui.resolve(e)

    return <Text>{`${e.props.isFirstOfReply ? '● ' : ''}${e.props.text}`}</Text>
  })

  const ui = await $.ui.mount({
    plugin: 'tex-raster',
    surface: 'terminal',
    component: 'AssistantMessage',
    props: { text: 'Before\n$$x^2$$\nmiddle\n$$\\BAD$$\nafter $$x^2$$', isFirstOfReply: true },
  })

  const rasters = await ui.findAll({ type: 'Raster' })
  expect(rasters.length).toBe(2)
  expect(rasters[0]?.props.columns).toBe(2)
  // 同じ式は一度だけ組版する
  expect(asked).toEqual([['x^2', '\\BAD']])
  // 既定の python は ~ から書いてあり、HOME で展開される
  expect(pythons).toEqual(['/home/someone/.local/bin/myenv/bin/python3'])

  expect(await ui.find({ type: 'Text', text: '● Before' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: '$$\\BAD$$' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /Undefined control sequence/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: 'after' })).toBeDefined()
})

for (const isInteractive of [true, false]) {
  test(`pane: ${isInteractive ? 'opens once, beside Claude, at the first formula' : 'never opens under claude -p'}`, async ($, on) => {
    let reply = 'no math'
    const splits: string[][] = []
    const manifests: string[] = []

    on('env.get', (_, e) => ({ value: e.name === 'TMUX_PANE' ? '%0' : '/home/someone' }))
    on('session.start', (_, e) => ({ cwd: e.cwd }))
    on('command.register', () => ({ value: { command: 'texview' } }))
    on('turn.complete', (_, e) => ({ text: e.answer }))
    on('ui.toast', () => ({ value: undefined }))
    on('session.messages', () => ({
      value: [
        { role: 'user' as const, text: 'q' },
        { role: 'assistant' as const, text: reply },
      ] as SessionMessage[],
    }))
    on('process.run', (_, e) => {
      if (e.argv[1] === 'split-window') {
        splits.push([...e.argv])
      }
      if (e.argv[1]?.endsWith('texcells.py')) {
        manifests.push((JSON.parse(e.init?.stdin ?? '{}') as { manifest: string }).manifest)
      }
      // 別のウィンドウ（-a や -t なし）には、いつも表示用ペインがある
      const stdout =
        e.argv[1] === 'display-message' ? '123-@4\n'
        : e.argv[1] !== 'list-panes' ? ''
        : !e.argv.includes('-t') || e.argv.includes('-a') ? 'python texview.py\n'
        : e.argv.at(-1) === '#{pane_start_command}' ? '\n'
        : '%0 0 99 0 59\n%1 101 199 0 59\n'

      return { value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
    })

    const finish = () =>
      $.turn.complete({ answer: reply, durationMs: 1, isAborted: false, turnId: 't', reason: 'answer' })

    await $.session.start({ cwd: '/', surface: isInteractive ? 'terminal' : null, isInteractive })
    await finish()
    expect(splits.length).toBe(0)

    reply = '$$x$$'
    await finish()
    // list-panes には texview.py が出ないので、2回目は「q で閉じた後」にあたる
    await finish()
    expect(splits.length).toBe(isInteractive ? 1 : 0)

    if (isInteractive) {
      expect(splits[0]?.includes('%1')).toBe(true)
      // 書き出す側と表示する側が、同じウィンドウ用のファイルを使う
      expect(new Set(manifests)).toEqual(new Set(['latest-123-@4.json']))
      expect(splits[0]?.at(-1)?.includes("--manifest 'latest-123-@4.json'")).toBe(true)
    }
  })
}
