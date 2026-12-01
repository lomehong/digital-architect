# requires -Version 5.1
<#
.SYNOPSIS
  把架构师 Agent 预设（preset-architect）合并固化到 DSH profile patch 层。
.DESCRIPTION
  DSH 0.2.2-rc.1 升级器会重建 profile 的 package.json（清空 dsh.profile.bundles 里的
  自定义 bundle），但保留 cordis.patch.yml（只做 .default-bak 备份）。因此本脚本把
  仓内 architect-preset\cordis.patch.yml 的 insert 段合并进 profile patch 层，
  使预设定义走升级保留的通道。仓内 patch 是模板：customSkillDirs 两处占位符
  （__DSH_AGENT_PRESET_SKILLS__ / __ARCHITECT_REPO__）在合并时按 $env:DSH_HOME 与仓根替换
  为绝对路径（2026-12-01 ARCH-F05，去机器路径硬编码）。
  幂等：若 patch 中已有 preset-architect 段，先整段移除再追加（-Force 生效），
  避免重复 insert。合并前自动备份目标文件。
.EXAMPLE
  pwsh -File scripts\install-architect-preset.ps1              # 已存在则跳过
  pwsh -File scripts\install-architect-preset.ps1 -Force      # 已存在则替换为新版
#>
param(
    [string]$ProfileName = 'web',
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

if (-not $env:DSH_HOME) { Write-Error '未设置 $env:DSH_HOME'; exit 1 }
$patchPath = Join-Path $env:DSH_HOME "profiles\$ProfileName\cordis.patch.yml"
$srcPath   = Join-Path $repo 'architect-preset\cordis.patch.yml'

foreach ($f in @($patchPath, $srcPath)) {
    if (-not (Test-Path $f)) { Write-Error "文件不存在: $f"; exit 1 }
}

$existing = Get-Content $patchPath -Raw
if ($existing -match '(?m)^\s*-?\s*id:\s*preset-architect') {
    if (-not $Force) {
        Write-Host "patch 已含 preset-architect，跳过（-Force 可替换为新版）。" -ForegroundColor Yellow
        exit 0
    }
    # 整段移除旧段：从段首注释行（- insert: 前的 # 注释）或 "- insert:" 起，到文件尾
    # 本仓源是该文件最后一个顶层条目，直接截掉旧段再追加，保守且可复核
    # 整段移除旧段：按顶层条目边界截取（不能截到文件尾——App 运行时会在
    # patch 尾部动态追加自己的条目，如 agent-default-model，误删会丢用户配置）。
    # 循环移除：历史上重复跑本脚本可能留下多个 architect 段，须全部清掉。
    $lines = $existing -split "`r?`n"
    $removedTotal = 0
    while ($true) {
        $insLine = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^- insert:\s*$') {
                $last = [Math]::Min($i + 3, $lines.Count - 1)
                if ((($lines[($i + 1)..$last] -join "`n")) -match 'preset-architect') { $insLine = $i; break }
            }
        }
        if ($insLine -lt 0) { break }
        # 回溯吸收紧邻的连续注释块（段首说明注释），作为段起点
        $start = $insLine
        while ($start -gt 0 -and $lines[$start - 1] -match '^#') { $start-- }
        # 边界 = 之后第一个无缩进顶层条目（"- "）；段体内全部有缩进，不会误判。
        # 顶层注释行不作为边界：本段自己的注释块已在起点被吸收，App 条目无注释。
        $end = $lines.Count
        for ($i = $insLine + 1; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -cmatch '^- ') { $end = $i; break }
        }
        $beforeSeg = ($lines[0..($start - 1)] -join "`n").TrimEnd()
        $afterSeg  = if ($end -lt $lines.Count) { ($lines[$end..($lines.Count - 1)] -join "`n").TrimEnd() } else { '' }
        $existing  = if ($afterSeg) { "$beforeSeg`n`n$afterSeg" } else { $beforeSeg }
        $lines = $existing -split "`r?`n"
        $removedTotal++
    }
    if ($removedTotal -gt 0) {
        Write-Host "已移除旧 preset-architect 段 ×$removedTotal。"
    } else {
        Write-Warning '未定位到旧段注释标记，跳过移除，仅追加（可能产生重复 insert）。'
    }
}

# 备份 + 合并
# 2026-12-01 ARCH-F05：仓内 patch 是模板，两处占位符在此按本机环境替换为绝对路径
#   （profile patch 层必须绝对路径——相对 ../skills 在该层不可解析，e1b3489 实证）
$bak = "$patchPath.pre-install.bak"
Copy-Item $patchPath $bak -Force
$appRoot = Split-Path -Parent $env:DSH_HOME
$agentPresetSkills = (Join-Path $appRoot 'node\node_modules\@deepseek-ai\dsh\node_modules\@deepseek-ai\dsh-agent-preset\skills').Replace('\', '/')
$repoRootFwd = $repo.Replace('\', '/')                 # 模板中 __ARCHITECT_REPO__ 后自带 /skills 后缀
$repoSkills = (Join-Path $repo 'skills').Replace('\', '/')
if (-not (Test-Path $repoSkills)) { Write-Error "仓 skills 目录不存在: $repoSkills（-Repo 位置不对？）"; exit 1 }
if (-not (Test-Path $agentPresetSkills)) { Write-Warning "DSH 内置技能路径不存在（布局可能随版本变化）: $agentPresetSkills —— preset 的内置技能面将失效，请核对 DSH 安装布局" }
$tpl = Get-Content $srcPath -Raw
$resolved = $tpl.Replace('__DSH_AGENT_PRESET_SKILLS__', $agentPresetSkills).Replace('__ARCHITECT_REPO__', $repoRootFwd)
if ($resolved -match '__DSH_AGENT_PRESET_SKILLS__|__ARCHITECT_REPO__') { Write-Error '模板占位符替换失败（残留）——未写入，备份未动'; exit 1 }
if (-not ($resolved.Contains("'$repoSkills'"))) { Write-Error "替换结果未包含完整仓 skills 路径 '$repoSkills'（模板后缀与替换值不一致？）——未写入"; exit 1 }
$merged = $existing.TrimEnd() + "`n`n" + $resolved
Set-Content -Path $patchPath -Value $merged -Encoding utf8NoBOM -NoNewline

# 校验合并结果
$check = Get-Content $patchPath -Raw
if ($check -match '__DSH_AGENT_PRESET_SKILLS__|__ARCHITECT_REPO__') { Write-Error '合并后仍含占位符（异常）——请用备份手动恢复'; exit 1 }
if (-not ($check.Contains("'$repoSkills'"))) { Write-Error "合并后缺少完整仓 skills 路径 '$repoSkills'——请用备份手动恢复"; exit 1 }
if ($check -match 'preset-architect') {
    Write-Host "合并完成: $patchPath" -ForegroundColor Green
    Write-Host "备份: $bak"
    Write-Host "customSkillDirs: $agentPresetSkills ; $repoSkills"
    Write-Host "下一步: 重启 DSH App，然后跑 scripts\verify-dsh-preset.ps1 校验。"
    exit 0
} else {
    Write-Error '合并后校验失败（未找到 preset-architect），请检查备份文件手动恢复。'
    exit 1
}
