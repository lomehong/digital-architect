---
title: DSH 升级防丢预设 playbook（架构师 + 数字分身）
domain: dsh-ecosystem
source:
  origin: digital-architect 执行实证（2026-11-06，DSH 0.2.2-rc.1 升级；提交 e1b3489 / 7cc59ab）
  ref: scripts/verify-dsh-preset.ps1；architect-preset/cordis.patch.yml
confirmed: 2026-11-06
status: 已确认
owner: 主人
---

# DSH 升级防丢预设 playbook（架构师 + 数字分身）

> 2026-11-06 落定，DSH 0.2.2-rc.1 实证。主人已确认升级重启后两预设恢复。
> 关联事故：2026-10-16 链接失效、2026-10-17 重链接修复、2026-11-06 整行丢失（本次，最彻底）。

## 结论（30 秒版）

升级 DSH 后只需做一件事：

```powershell
pwsh -File scripts\verify-dsh-preset.ps1
```

全绿（6/6）收工；有 FAIL 按脚本输出的修复命令处理。**不要凭记忆判断，跑脚本。**

## 三层保障（为什么这次不一样）

| 层 | 载体 | 抗升级性 |
|---|---|---|
| 架构师预设定义 | profile patch 层（`$env:DSH_HOME\profiles\web\cordis.patch.yml`） | 升级器只备份 `.default-bak`、不覆盖本文件（0.2.2 实证：主人 llm-pi-ai 等配置原样保留） |
| 数字分身预设 | `@dsh-extra/dsh-twin` bundle 的 `inject: [agentPresets]` 通道，定义在包内 | 天然抗升级：升级器重建 profile `package.json` 时 dsh-extra 依赖自动回写（0.2.2 实证：预设自愈） |
| 定义源头 | 仓内 `architect-preset\cordis.patch.yml`（git 追溯） | 永久：任何环境可重建 |

历史事故根因对比：10-16/10-17 两次是 **workspace 链接失效**（remove+reinstall 可修）；11-06 是升级器**重建 profile `package.json`**，`dsh.profile.bundles` 里的 `@local/dsh-architect-preset` 整行被清空——bundle 路线已死，故改走 patch 层固化。

## 升级 SOP

1. 升级 DSH 桌面 App（含运行时）。
2. 重启 App。
3. 跑 `pwsh -File scripts\verify-dsh-preset.ps1`。
4. FAIL 分流：
   - `profile patch 含 preset-architect` 失败 → `pwsh -File scripts\install-architect-preset.ps1 -Force` → 重启 App → 重跑 verify；
   - `用户级技能根 junction` 失败 → `pwsh -File scripts\link-skills.ps1 -UserGlobal`；
   - `twin bundle` 失败（数字分身预设消失）→ 重装 dsh-extra suite 或单独 `dsh plugin --profile web add "@dsh-extra/dsh-twin"`；
   - `agent-preset 内置技能路径` 失败 → DSH 升级改了 node_modules 布局，重新定位 `@deepseek-ai/dsh-agent-preset/skills` 后更新 patch 中该绝对路径（`install-architect-preset.ps1 -Force` 前先改仓内源）。

## 关键教训（踩过的坑，不再踩）

1. **App 运行时会向 profile patch 尾部动态追加自己的条目**（实证：`agent-default-model` = 主人默认模型偏好，升级当晚被追加）。编辑该文件必须**按顶层条目边界**操作，**禁止截到文件尾**——`install-architect-preset.ps1 -Force` 已内置循环移除 + 边界截取，经双段坏状态自愈实测。
2. **preset schema 会在版本间变化**（先例：0.2.2 把 `tool-subagent` 的 `modelSelectionSettings` 改为 `modelSelection`/`modelDiscovery`；plan-mode section 文本更新）。固化段若因 schema 漂移失效，对照新 shipped `presets\cordis.patch.yml` 重建仓内源后 `install -Force`。
3. **死行会炸整份预设**（10-29 经验）：`dsh-tool-subagent-control@0.2.2-alpha.2` 起移除 `./list-agents` 子路径导出，预设里的 `tool-subagent-list-agents` 行报 never started、auditRows 标 broken。固化段已不含该行；今后从旧版合并任何 patch 前先核对该行。
4. **verify 的 dump-config 检查不启动服务**，是升级后最安全的端到端校验手段（`dsh --profile web --dump-config`）。

## 残余风险（如实）

- 若未来升级器改变「patch 层只备份不覆盖」的行为，固化段仍会丢——verify 脚本第一项检查会立即捕获，恢复成本 = 跑一次 install 脚本（≤1 分钟）。
- 若 preset config schema 大改导致固化段整体失效——需对照新版 shipped 预设重建仓内源（上次耗时约 30 分钟）。
