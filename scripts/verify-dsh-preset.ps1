# requires -Version 5.1
<#
.SYNOPSIS
  DSH 升级后自检：验证架构师 Agent 预设与数字架构师技能根是否在升级后存活。
.DESCRIPTION
  四项检查：
    1. profile patch 层含 preset-architect（升级会保留该文件，但校验防意外）
    2. dsh --dump-config 合成树含 preset-architect 且 customSkillDirs 路径存在（不启动服务）
    3. 用户级技能根 <DSH_HOME>\skills 的条目全部存活（junction 或物理副本；数字架构师 18 件技能）
    4. @dsh-extra/dsh-twin 在 profile dependencies（数字分身预设的载体）
  任一项失败给出对应修复命令。升级 DSH 后跑一次即可，约 30 秒。
.EXAMPLE
  pwsh -File scripts\verify-dsh-preset.ps1
#>
param(
    [string]$ProfileName = 'web'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$results = @()

function Add-Check([string]$Name, [bool]$Ok, [string]$Detail, [string]$Fix) {
    $script:results += [pscustomobject]@{ Check = $Name; Ok = $Ok; Detail = $Detail; Fix = $Fix }
}

# --- 路径推导 ---
if (-not $env:DSH_HOME) {
    Add-Check 'DSH_HOME 环境变量' $false '未设置 $env:DSH_HOME' '在本会话或系统级设置 DSH_HOME=<app-data>\home 后重试'
    $results | Format-Table Check, Ok, Detail -AutoSize | Out-String | Write-Host
    exit 1
}
$profileDir  = Join-Path $env:DSH_HOME "profiles\$ProfileName"
$patchPath   = Join-Path $profileDir 'cordis.patch.yml'
$profileJson = Join-Path $profileDir 'package.json'
$appRoot     = Split-Path -Parent $env:DSH_HOME
$dshBin      = Join-Path $appRoot 'node\node_modules\@deepseek-ai\dsh\lib\bin.js'
$archSrc     = Join-Path $repo 'architect-preset\cordis.patch.yml'
# 2026-12-01 ARCH-F05：路径按环境推导，不再写死机器路径（原写死 C:/Users/lome 与 E:/Development）
$agentPresetSkills = Join-Path $appRoot 'node\node_modules\@deepseek-ai\dsh\node_modules\@deepseek-ai\dsh-agent-preset\skills'
$repoSkills  = (Join-Path $repo 'skills').Replace('\', '/')

# --- 检查 1: profile patch 层含 preset-architect ---
if (Test-Path $patchPath) {
    $hasRow = (Select-String -Path $patchPath -Pattern 'preset-architect' -Quiet)
    Add-Check 'profile patch 含 preset-architect' $hasRow `
        $(if ($hasRow) { "OK: $patchPath" } else { "缺失: $patchPath" }) `
        'pwsh -File scripts\install-architect-preset.ps1'
} else {
    Add-Check 'profile patch 文件' $false "不存在: $patchPath" 'pwsh -File scripts\install-architect-preset.ps1'
}

# --- 检查 2: dump-config 合成树（不启动服务）---
if (Test-Path $dshBin) {
    $out = & node $dshBin --profile $ProfileName --dump-config 2>$null | Out-String
    $exitOk = ($LASTEXITCODE -eq 0)
    $hasPreset = $out -match 'preset-architect'
    # 严格匹配完整路径：后面不得再接路径字符（防 …/skills/skills 这类前缀误匹配——2026-12-01 ARCH-F05 实测踩坑）
    $hasSkillDir = $out -match ([regex]::Escape($repoSkills) + '(?![A-Za-z0-9_./-])')
    Add-Check 'dump-config 合成 preset-architect' ($exitOk -and $hasPreset) `
        $(if ($exitOk) { $(if ($hasPreset) { 'OK: 合成树含 preset-architect' } else { '合成树缺 preset-architect（patch 可能被重置）' }) } else { "dump-config 失败 exit=$LASTEXITCODE" }) `
        'pwsh -File scripts\install-architect-preset.ps1'
    Add-Check 'customSkillDirs 指向仓 skills' $hasSkillDir `
        $(if ($hasSkillDir) { "OK: $repoSkills" } else { '合成树缺仓 skills 目录' }) `
        '检查 architect-preset\cordis.patch.yml 的 customSkillDirs 路径'
    # agent-preset 内置技能路径存在性（DSH 升级可能改 node_modules 布局）
    $apExists = Test-Path $agentPresetSkills
    Add-Check 'agent-preset 内置技能路径' $apExists `
        $(if ($apExists) { 'OK' } else { "失效: $agentPresetSkills（升级后布局变化，需更新 patch 中该条路径）" }) `
        '在 node_modules 下重新定位 @deepseek-ai/dsh-agent-preset/skills 并更新 patch'
} else {
    Add-Check 'dsh bin.js' $false "不存在: $dshBin" '确认 DSH 安装位置'
}

# --- 检查 3: 用户级技能根条目存活（junction 或物理副本均可；转链接走 link-skills.ps1 -UserGlobal） ---
$skillRoot = Join-Path $env:DSH_HOME 'skills'
if (Test-Path $skillRoot) {
    $items = Get-ChildItem $skillRoot -Force
    $alive = @($items | Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') })
    $linked = @($items | Where-Object { $_.LinkType }).Count
    $ok = ($items.Count -ge 18) -and ($alive.Count -eq $items.Count)
    Add-Check '用户级技能根条目存活' $ok `
        "条目=$($items.Count) 存活=$($alive.Count) 其中链接=$linked（物理副本=$($items.Count - $linked)）" `
        'pwsh -File scripts/link-skills.ps1 -UserGlobal -Apply（先不带 -Apply 看 dry-run 计划）'
} else {
    Add-Check '用户级技能根目录' $false "不存在: $skillRoot" 'pwsh -File scripts/link-skills.ps1 -UserGlobal -Apply（先不带 -Apply 看 dry-run 计划）'
}

# --- 检查 4: 数字分身 twin bundle ---
if (Test-Path $profileJson) {
    $depJson = Get-Content $profileJson -Raw | ConvertFrom-Json
    $hasTwin = $null -ne $depJson.dependencies.'@dsh-extra/dsh-twin'
    Add-Check 'twin bundle（数字分身预设载体）' $hasTwin `
        $(if ($hasTwin) { 'OK: dependencies 含 @dsh-extra/dsh-twin' } else { '缺失（分身预设会丢，需 dsh plugin add 装回）' }) `
        'dsh plugin --profile web add "@dsh-extra/dsh-twin"（或重跑 suite 安装器）'
} else {
    Add-Check 'profile package.json' $false "不存在: $profileJson" '确认 profile 存在'
}

# --- 汇总 ---
$failed = @($results | Where-Object { -not $_.Ok })
$results | ForEach-Object {
    $mark = if ($_.Ok) { '[PASS]' } else { '[FAIL]' }
    "$mark $($_.Check) — $($_.Detail)"
    if (-not $_.Ok) { "       修复: $($_.Fix)" }
}
""
if ($failed.Count -eq 0) {
    Write-Host "全部通过（$($results.Count)/$($results.Count)）。DSH 升级后预设与技能面完整。" -ForegroundColor Green
    exit 0
} else {
    Write-Host "$($failed.Count)/$($results.Count) 项失败，按上方修复命令处理。" -ForegroundColor Red
    exit 1
}
