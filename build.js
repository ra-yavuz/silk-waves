// Rebuild the Qt shader packs using the control points and colors of the studio.
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { tmpdir } from 'node:os'
import { palette, ribbons } from './pattern.js'

process.chdir(import.meta.dirname)
const work = mkdtempSync(tmpdir() + '/silk-shaders-')
const colors = palette.map(
  (hex) =>
    'vec3(' +
    hex
      .slice(1)
      .match(/../g)
      .map((x) => parseInt(x, 16) + '.0')
      .join(',') +
    ')/255.0'
)
// Pad each closed spline with one point before and two after it. This
// gives the join the same position and tangent from either direction.
const controls = ribbons.flatMap(([upper, lower]) => {
  const path = upper.map((a, i) => 'vec2(' + a.toFixed(4) + ',' + lower[i].toFixed(4) + ')')
  return [path.at(-1), ...path, path[0], path[1]]
})
try {
  for (const name of ['silk.vert', 'silk.frag', 'sky.frag']) {
    const src = readFileSync('shaders/' + name, 'utf8')
      .replace('/*COLORS*/', colors.join(',\n'))
      .replace('/*CONTROLS*/', controls.join(',\n'))
    const file = work + '/' + name
    writeFileSync(file, src)
    const args = [
      '--glsl',
      '100 es,300 es,120,150,330',
      '--qsbversion',
      '65',
      '-o',
      'package/contents/ui/' + name + '.qsb',
      file,
    ]
    if (name.endsWith('.vert')) args.unshift('-b')
    execFileSync(process.env.QSB || 'qsb', args, { stdio: 'inherit' })
  }
} finally {
  rmSync(work, { recursive: true, force: true })
}
