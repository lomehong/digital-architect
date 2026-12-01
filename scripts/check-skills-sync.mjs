#!/usr/bin/env node
/**
 * check-skills-sync.mjs — 技能发现根链接健康检查（2026-10-10 改造；2026-12-01 堵空集假绿）。
 *
 * 历史：原名「SKILL 三副本一致性校验」（母包 G3，2026-09-11）——.claude/.omp 双物理镜像随
 * 「技能发现根链接化收敛」方案退役（docs/designs/2026-10-10-技能发现根链接化收敛-技术方案.md §2.2），
 * 本脚本改造为**链接健康检查**：逐根逐技能断言「发现根/<name> 存在、可解析至 skills/<name>、SKILL.md 可读」。
 * 发现根链接由 scripts/link-skills.ps1|.sh bootstrap 维护（本脚本只验证不修复，fail-closed）。
 *
 * 2026-12-01 空集假绿修复（ARCH-F02；事故：2026-11-10 skills/ 被清空后本脚本输出「PASS: 3 根 × 0 技能」）：
 *   期望技能集合**锚定 HEAD 树**（git ls-tree 中 skills/<name>/SKILL.md），不再取自被检对象自身；
 *   HEAD 有而磁盘无 → FAIL；磁盘有而 HEAD 无 → 仅警告（新技能未提交属开发中间态）；
 *   git 不可用/非仓库 → exit 2 fail-closed（夹具用 --expect <a,b,c> 显式给期望集合）。
 *
 * 用法: node scripts/check-skills-sync.mjs [--selftest] [--expect <name,name,...>]
 * 退出码: 0=pass 1=fail 2=内部错误（对齐 gate-guard 三值语义）。
 * 治理: 本脚本自身纳入 gate-guard PROTECTED（2026-10-10 主人拍板）——改造本脚本的提交需 Gate-Approved。
 */
import { existsSync, mkdirSync, readdirSync, rmSync, writeFileSync, symlinkSync, realpathSync } from 'node:fs'
import { execFileSync, execSync } from 'node:child_process'
import { tmpdir } from 'node:os'
import path from 'node:path'

export const ROOTS = ['.claude/skills', '.omp/skills', '.dsh/skills']

/** 磁盘上的技能名（skills/<name>/SKILL.md 存在）。 */
export function diskSkillNames(src) {
  try {
    return readdirSync(src).filter(n => existsSync(path.join(src, n, 'SKILL.md'))).sort()
  } catch { return [] }
}

/** HEAD 树中的技能名集合；git 不可用/非仓库 → null（调用方 fail-closed）。 */
export function headSkillNames(cwd = process.cwd()) {
  try {
    const out = execSync('git ls-tree -r --name-only HEAD skills', { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
    const names = new Set()
    for (const line of out.split('\n')) { const m = line.match(/^skills\/([^/]+)\/SKILL\.md$/); if (m) names.add(m[1]) }
    return [...names].sort()
  } catch { return null }
}

/** 纯函数：实际集合 vs 期望集合 + 链接健康 → { problems, warnings }（空集必红：期望非空而实际为空 → problems）。 */
export function evaluate(repo, actual, expected) {
  const problems = [], warnings = []
  const src = path.join(repo, 'skills')
  const exp = new Set(expected), act = new Set(actual)
  for (const n of exp) if (!act.has(n)) problems.push(`缺失(HEAD 有/磁盘无): skills/${n}`)
  for (const n of act) if (!exp.has(n)) warnings.push(`未入 HEAD（新技能未提交？）: skills/${n}`)
  for (const root of ROOTS) {
    for (const name of actual) {
      const link = path.join(repo, root.replace(/\//g, path.sep), name)
      if (!existsSync(path.join(link, 'SKILL.md'))) { problems.push(`缺失/断链: ${root}/${name}`); continue }
      try {
        const rl = realpathSync(link), rt = realpathSync(path.join(src, name))
        if (path.relative(rl, rt) !== '') problems.push(`指错: ${root}/${name} → ${rl}`)
      } catch { problems.push(`不可解析: ${root}/${name}`) }
    }
  }
  return { problems, warnings }
}

function selftest() {
  const t = path.join(tmpdir(), `skill-links-selftest-${Date.now()}`)
  const here = path.resolve(process.argv[1])
  try {
    const canon = path.join(t, 'skills', 'demo')
    for (const r of ROOTS) mkdirSync(path.join(t, r), { recursive: true })
    mkdirSync(canon, { recursive: true })
    writeFileSync(path.join(canon, 'SKILL.md'), 'demo')
    symlinkSync(canon, path.join(t, ROOTS[0].replace(/\//g, path.sep), 'demo'), 'junction')
    const link = path.join(t, ROOTS[0].replace(/\//g, path.sep), 'demo')
    const green = existsSync(path.join(link, 'SKILL.md')) &&
      path.relative(realpathSync(link), realpathSync(canon)) === ''
    const exitCode = (args) => { try { execFileSync(process.execPath, [here, ...args], { cwd: t, stdio: 'ignore' }); return 0 } catch (e) { return e.status } }
    // ② 在无 git 的夹具里不给 --expect → exit 2 fail-closed（锚点不可用不得静默通过）
    const closedWithoutExpect = exitCode([]) === 2
    // ① 源被清空（模拟 2026-11-10 事故）：期望来自 HEAD（此处 --expect 注入 'demo'），实际为空 → 必须红（空集假绿守卫）
    rmSync(canon, { recursive: true, force: true })
    const emptied = evaluate(t, diskSkillNames(path.join(t, 'skills')), ['demo'])
    const redOnEmpty = emptied.problems.some(p => p.startsWith('缺失(HEAD 有/磁盘无)')) && emptied.problems.length > 0
    const red = !existsSync(path.join(link, 'SKILL.md'))   // 拆目标——链接应转断（红态）
    const redExit = exitCode(['--expect', 'demo']) === 1
    // ③ 把 demo 放回并补齐三根链接 → 子进程 --expect demo 应 exit 0（集合一致 + 链接健康）
    mkdirSync(canon, { recursive: true })
    writeFileSync(path.join(canon, 'SKILL.md'), 'demo')
    rmSync(link, { force: true })   // 清掉悬空 junction（否则 EEXIST）
    symlinkSync(canon, link, 'junction')
    for (const r of ROOTS.slice(1)) symlinkSync(canon, path.join(t, r.replace(/\//g, path.sep), 'demo'), 'junction')
    const passWhenRestored = exitCode(['--expect', 'demo']) === 0
    rmSync(t, { recursive: true, force: true })
    const verdicts = { green, red, redOnEmpty, redExit, closedWithoutExpect, passWhenRestored }
    if (Object.values(verdicts).every(Boolean)) { console.log('SELFTEST GREEN（链接红绿两态 + 空集必红 + 无锚点 fail-closed + 恢复后绿）'); return }
    console.error('SELFTEST 异常:', JSON.stringify(verdicts)); process.exit(2)
  } catch (e) {
    console.error('SELFTEST 异常:', e.message); process.exit(2)
  }
}

// 导入守卫（评审跟进 D）：被 import 时只暴露纯函数，不跑 main；导出仅供 --selftest 与夹具复用
const isMain = import.meta.url === `file://${process.argv[1]}` || process.argv[1]?.endsWith('check-skills-sync.mjs')
if (isMain) {
  if (process.argv.includes('--selftest')) { selftest(); process.exit(0) }

const repo = process.cwd()
const actual = diskSkillNames(path.join(repo, 'skills'))
const expectIdx = process.argv.indexOf('--expect')
const expected = expectIdx >= 0
  ? String(process.argv[expectIdx + 1] ?? '').split(',').map(s => s.trim()).filter(Boolean)
  : headSkillNames(repo)
if (expected === null) {
  console.error('⛔ 无法从 HEAD 树推导期望技能集合（非 git 仓库或 git 不可用）——fail-closed；夹具请用 --expect <a,b,c>')
  process.exit(2)
}
if (expected.length === 0) {
  console.error('⛔ HEAD 树中 skills/ 下没有任何 SKILL.md——期望集合为空，拒绝以空集通过（空集假绿守卫）')
  process.exit(1)
}
const { problems, warnings } = evaluate(repo, actual, expected)
warnings.forEach(w => console.warn('⚠️ ' + w))
if (problems.length === 0) {
  console.log(`链接健康检查 PASS: ${ROOTS.length} 根 × ${actual.length} 技能（= HEAD 树 ${expected.length}；链接全存在、全解析、全可达）`)
  process.exit(0)
}
problems.forEach(p => console.error('FAIL: ' + p))
console.error(`链接健康检查 FAIL（${problems.length} 处）——运行 scripts/link-skills bootstrap 修复；若为「缺失(HEAD 有/磁盘无)」请先 git restore --worktree -- skills/`)
process.exit(1)
}
