import { expect, test } from 'claude-code/testing'

import { latestFormulas, splitMath } from '../hooks/split'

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
