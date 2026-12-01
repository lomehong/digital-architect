#!/usr/bin/env pwsh
<#
link-skills.ps1 — 技能发现根链接铺装与健康检查（bootstrap）
方案: docs/designs/2026-10-10-技能发现根链接化收敛-技术方案.md §2.1
用法:
  .\link-skills.ps1                # link 模式（默认）：铺装/修复全部发现根链接（幂等）
  .\link-skills.ps1 -Check        # 只验证不修复（fail-closed，CI 用）
  .\link-skills.ps1 -Mode copy    # 物理复制兜底（给不跟随链接的宿主）
  .\link-skills.ps1 -UserGlobal            # 用户级技能根（$DSH_HOME\skills）→ 仓 skills/：默认 DRY-RUN 只列计划
  .\link-skills.ps1 -UserGlobal -Apply     # 真正执行：物理副本先备份为 <name>.bak-<时间戳> 再建 junction
  .\link-skills.ps1 -UserGlobal -Check     # 校验用户级技能根链接（期望集合同锚定 HEAD 树）
边界语义（评审缺口 7①，上游先例）:
  - 目标位置已是实体目录 → 先移除再建链（幂等重建含此步）；**仅 -UserGlobal 模式**对物理副本先备份 <name>.bak-<时间戳>，
    仓内默认模式保持原语义直接移除旧镜像（备份副本留在发现根内会被宿主当技能发现——评审跟进 A）；
  - 发现根本身是指向仓内 skills/ 的链接 → bail 拒绝执行（防自污染）。
退出码: 0=pass 1=fail 2=内部错误（对齐 gate-guard 三值语义）。
#>
param(
  [switch]$Check,
  [ValidateSet('link', 'copy')][string]$Mode = 'link',
  [string]$Roots = '.claude/skills,.omp/skills,.dsh/skills',
  [string]$Repo = '',
  # 2026-12-01 空集假绿修复（ARCH-F02）：-Check 的期望技能集合锚定 HEAD 树；夹具/非 git 场景用 -Expect a,b,c 显式给出
  [string]$Expect = '',
  # 2026-12-01 ARCH-F05：用户级技能根纳入同一链接机制——默认 dry-run，-Apply 才动（物理副本先 .bak 备份）
  [switch]$UserGlobal,
  [switch]$Apply
)
$ErrorActionPreference = 'Stop'
if (-not $Repo) { $Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path }
$src = Join-Path $Repo 'skills'
$rootList = @($Roots.Split(',') | ForEach-Object { $_.Trim().Replace('\', '/') } | Where-Object { $_ })
if ($UserGlobal) {
  if ($Mode -eq 'copy') { Write-Host 'BAILOUT: -UserGlobal 仅支持 link 模式'; exit 2 }
  if (-not $env:DSH_HOME) { Write-Host 'BAILOUT: -UserGlobal 需要 $env:DSH_HOME'; exit 2 }
  $rootList = @((Join-Path $env:DSH_HOME 'skills'))   # 绝对路径根（ARCH-F05）
}
$dryRun = ($UserGlobal -and -not $Apply -and -not $Check)
$planned = @{}

# 发现根目录解析：相对根挂仓根，绝对根（如 $DSH_HOME\skills）原样使用
function Resolve-RootDir([string]$r) {
  if ([IO.Path]::IsPathRooted($r)) { return $r }
  Join-Path $Repo ($r.Replace('/', '\'))
}

# 防自污染: 发现根不得位于权威源内部
$srcFull = (Resolve-Path $src).Path
foreach ($r in $rootList) {
  $full = Resolve-RootDir $r
  if ($full -like "$srcFull*") { Write-Host "BAILOUT: 发现根 '$r' 位于权威源 skills/ 内部（自污染）"; exit 2 }
}

function Get-SkillNames {
  Get-ChildItem $src -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') } | Select-Object -ExpandProperty Name
}

# 期望技能集合：HEAD 树中 skills/<name>/SKILL.md（与 check-skills-sync.mjs 同口径）；-Expect 优先（夹具用）；git 不可用 → $null（调用方 fail-closed）
function Get-ExpectedNames {
  if ($Expect) { return @($Expect.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
  $lines = & git ls-tree -r --name-only HEAD skills 2>$null
  if ($LASTEXITCODE -ne 0) { return $null }
  $names = @()
  foreach ($l in $lines) { if ($l -match '^skills/([^/]+)/SKILL\.md$') { $names += $Matches[1] } }
  return @($names | Sort-Object -Unique)
}

$problems = @()
$skills = @(Get-SkillNames)
$fixed = 0

if ($Check) {
  # 空集假绿守卫：源被清空时「0 技能 PASS」不再可能——HEAD 有而磁盘无即 FAIL
  $expected = Get-ExpectedNames
  if ($null -eq $expected) { Write-Host 'BAILOUT: 无法从 HEAD 树推导期望技能集合（非 git 仓库或 git 不可用）——fail-closed；夹具请用 -Expect a,b,c'; exit 2 }
  if ($expected.Count -eq 0) { Write-Host 'FAIL: HEAD 树 skills/ 下无任何 SKILL.md，拒绝以空集通过'; exit 1 }
  foreach ($e in $expected) { if ($skills -cnotcontains $e) { $problems += "缺失(HEAD 有/磁盘无): skills/$e" } }   # -cnotcontains：与 mjs/sh 同为大小写敏感（评审跟进 D）
  foreach ($s in $skills) { if ($expected -cnotcontains $s) { Write-Host "WARN 未入 HEAD（新技能未提交？）: skills/$s" } }
}

foreach ($root in $rootList) {
  $rootDir = Resolve-RootDir $root
  if (-not (Test-Path $rootDir) -and -not $Check) {
    if ($dryRun) { Write-Host "[dry-run] 根目录不存在（-Apply 时将新建）: $rootDir" }   # dry-run 零写入，不建目录（评审跟进 B）
    else { New-Item -ItemType Directory -Path $rootDir -Force | Out-Null }
  }
  foreach ($name in $skills) {
    $link = Join-Path $rootDir $name
    $target = Join-Path $src $name

    if ($Check) {
      $ok = $false
      if (Test-Path (Join-Path $link 'SKILL.md')) {
        try {
          $real = (Get-Item $link -Force).Target
          if (-not $real) { $real = $link }
          $resolvedLink = (Resolve-Path -LiteralPath $real).Path
          $resolvedTarget = (Resolve-Path -LiteralPath $target).Path
          $ok = $resolvedLink -ieq $resolvedTarget
        } catch { $ok = $false }
      }
      if (-not $ok) { $problems += "缺失/断链: $root/$name" }
      continue
    }

    if ($Mode -eq 'copy') {
      if (Test-Path $link) { Remove-Item $link -Recurse -Force }
      Copy-Item $target $link -Recurse -Force
      $fixed++
      continue
    }

    # link 模式：先判定现状（key/label 分离），dry-run 只报告；-Apply/默认才动（ARCH-F05；评审跟进 A/D）
    $item = if (Test-Path $link) { Get-Item $link -Force } else { $null }
    $key = if (-not $item) { 'create' }
           elseif ($item.LinkType) {
             $cur = $item.Target; $same = $false
             if ($cur) { try { $same = ((Resolve-Path -LiteralPath $cur).Path -ieq (Resolve-Path -LiteralPath $target).Path) } catch { $same = $false } }
             if ($same) { 'linked' } else { 'relink' }
           } else { 'replace' }
    $label = switch ($key) {
      'create' { '新建' }
      'linked' { '已链接' }
      'relink' { '重指(链接指错→重建)' }
      'replace' { if ($UserGlobal) { '替换(物理副本→junction，先备份 .bak)' } else { '替换(旧镜像→移除重建)' } }
    }
    if ($dryRun) { Write-Host ("[dry-run] {0}/{1} -> {2}" -f $root, $name, $label); $planned[$label] = 1 + [int]$planned[$label]; continue }
    if ($key -eq 'linked') { continue }   # 已指向正确 → 跳过
    if ($item) {
      if ($item.LinkType) { Remove-Item $link -Force }                                                 # 链接：只删链接本身（pwsh 7.6 探针实证不穿透目标）
      elseif ($UserGlobal) { Move-Item $link ($link + '.bak-' + (Get-Date -Format 'yyyyMMddHHmmss')) }  # 用户级物理副本：备份而非删除（仅 -UserGlobal）
      else { Remove-Item $link -Recurse -Force }                                                        # 仓内旧镜像：按原语义移除
    }
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
    $fixed++
  }
}

if ($Check) {
  if ($problems.Count) { $problems | ForEach-Object { Write-Host "MISSING/BROKEN: $_" }; exit 1 }
  Write-Host "LINK HEALTH PASS: $($rootList.Count) 根 × $($skills.Count) 技能（= HEAD 树 $($expected.Count)）"
  exit 0
}
if ($dryRun) {
  $summary = ($planned.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '，'
  Write-Host "DRY-RUN（-UserGlobal 未带 -Apply，零写入）：根 $($rootList -join ',') ；计划：$summary ；确认后加 -Apply 执行（用户级物理副本先备份 .bak）"
  exit 0
}
Write-Host "bootstrap 完成（mode=$Mode, 变更点 $fixed）"
exit 0
