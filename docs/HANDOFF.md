# 架构师 Agent · 项目交接文档

> 交接日期：2026-09-09 · 交接自：数字分身套件建设会话（「安装dsh数字分身插件套件」）
> 交接至：digital-architect 新会话（本文档为唯一上下文来源，自包含）
> 状态（2026-09-09 交接时点）：设计已定稿、阶段 1 未开工——**后续进展见 §6 状态更新（阶段 1–4 已于 2026-09-12 完成）与 README「路线」节；本文档其余内容为交接时点快照，不回改（2026-12-01 补记）**

---

## 0. 一句话

基于**数字分身套件已有的 Harness 机制**（任务看板/账本治理/共享记忆/守卫纪律/验收语义）+ **两篇方法论文章**（阿里技术《AI Friendly 后端架构》与《架构师 Agent 系统化落地》），搭建**架构师 Agent**——从架构师核心职能「技术方案设计」切入，让 AI 完成跨复杂系统的技术方案设计。

---

## 1. 背景与动机

### 1.1 来源

用户（主人）在数字分身套件建设完成后，研读了阿里技术刘瑞洲的两篇系列文章：

1. **《后端架构 AI Friendly 的标准与路径：面向无人值守开发时代的系统重构》**（阿里技术，2026-06-15）——六类机器可读事实、Architecture Map、System Card、领域显式化、SKILL 化、Harness 七层轨道、测试=交通信号灯、AI-Observable、L0-L5 权限分级。
2. **《【AI 创新实践】"架构师 Agent" 系统化落地》**（千问AI平台，2026-09-09）——Context Gap 模型、四类断裂知识、业界三路线（Spec-Driven/长程 Harness/Agent-friendly Repo）、business-knowledge 五类结构、RAG 反直觉、渐进式披露四层、prd-digest 需求准入六项覆盖、架构推理 Runtime 全流水线、可执行技术方案六维度+五问。

两篇文章**已提炼入库**（数字分身套件的 dsh-memory，条目 ID 见 §3.4），图示已多模态解读并并入条目。

### 1.2 目标

让大型存量分布式系统成为 AI 可理解、可推理、可验证的工程系统，使 AI Agent 能完成**技术方案设计**（架构师核心职能），进而迈向 7×24 无人值守。**第一个落地区域：我们自己的数字分身套件与 dsh 宿主**（自举——知识源全在手边）。

---

## 2. 已有成果：数字分身套件（Harness 底座，可直接复用）

### 2.1 套件位置与形态

| 项 | 值 |
|---|---|
| 套件根 | `E:\Development\Code\nodejs\digital-twin`（git 管理，remote=github.com/lomehong/*，全部已同步） |
| 子仓库（10 个） | dsh-twin（数字分身宿主插件）、dsh-task-board（任务看板）、dsh-memory（共享记忆）、dsh-ledger（委托账本）、dsh-im-bot（IM 渠道，含 ui-settings-im）、dsh-actors（关系档案）、dsh-redact（脱敏）、dsh-regression（影子测试/回归）、dsh-computer（电脑操作）、dsh-yuyi（御驿消息） |
| 套件宪章 | `E:\Development\Code\nodejs\digital-twin\docs\suite-charter.md`（**套件的 Architecture Map**——四原则/依赖矩阵/五批整改记录/插件清单） |
| 桌面宿主 | dsh-desktop（Tauri 应用），核心版本 **0.1.5-alpha.2**，web 端口**已固定为 3088**（dsh-desktop 项目另一 Agent 实现的固定端口功能） |
| 家目录（DSH_HOME） | `C:\Users\lome\AppData\Local\dsh-desktop-app-data\home` |
| web profile | `home\profiles\web\package.json`（dsh.profile.bundles 列全部 14 个 bundle；插件经 junction/link 指向套件源码仓） |
| 插件安装方式 | bundle 方式（cordis.patch.yml），源码仓即安装源（link/junction） |
| 宿主 HTTP 基址 | `http://127.0.0.1:3088`（web 会话 cookie 认证；`?token=` 首次引导，token 在 `dsh-desktop.log` 尾部 `dsh web:` 行） |

### 2.2 可复用的 Harness 机制（架构师 Agent 直接踩在上面）

| 机制 | 实现 | 架构师 Agent 用途 |
|---|---|---|
| 任务生命周期 | dsh-task-board：立项(task_delegate)→认领(task_claim)→执行→自报(task_report)→**主人确认**(今日待办 confirm)→记忆沉淀 | 方案拆解后的任务执行与验收轨道 |
| 治理账本 | dsh-ledger：L0-L3 动作裁决（dependencies 显式声明的 schemastery 等依赖；L2+ 人工审批=3 分钟令牌+今日待办批准+30 天授权） | **人工决策门**（高风险变更/合规） |
| 验收语义 | **自报 ≠ 完成**：task_report 自报→「待确认」→主人确认才落定；替代语义更新保留历史 | 方案/知识的验收闭环 |
| 共享记忆 | dsh-memory：条目 {content/type/scope/statementType/source{origin,ref}/verify}；master/self/public 可见性；**memoryAssemblePerTurn=true**（每轮自动装配相关记忆进上下文） | 知识条目的存储与检索 |
| 记忆 HTTP | `GET/POST /dsh-memory/entries`（POST 需 `x-memory-token`，先 GET `/dsh-memory/token`）、`POST /dsh-memory/entries/update`（替代语义：更新产生新条目、历史保留）、`GET /dsh-memory/token` | 知识库读写通道 |
| 守卫纪律 | dsh-twin `src/index.ts` 的 GUARD_TEXT（每轮注入所有分身会话）：输出门禁三问/看板任务纪律（认领→干活→自报）/权限边界 | 行为约束层 |
| 验收闭环 | 阶段化按钮（已完成无执行/进行中只读）+ 启动对账（僵尸 run 清算）+ 滞留兜底（6h） | 状态机健康 |
| 浏览器桥 | Lum1104/dsh-browser 已装（桥插件 bundle + Chrome 扩展 `home\browser-extension`，扩展地址设置一次即持久）：真实浏览器操控、文本快照、免 token 回环 | 外部知识采集（公众号等） |
| 多模态 | 宿主支持图片附件（会话直接发图）；`read_image` 工具读本地图片文件 | 图示/截图解读 |
| 双写面板 | alpha.2 面板 API（main/sidebar.panellist）特性检测双写已就位：数字分身/任务看板/记忆三个侧边栏面板随宿主升级自动点亮 | UI 呈现 |

### 2.3 已验证的运行事实（2026-09-09）

- 核心升级 alpha.1→alpha.2：桌面版自愈自动完成；**persona schema 收紧**（config.text 废弃→要求 prefix）已修复（dsh-twin PRESET_VERSION 10，重新物化完成）。
- 桌面版自愈重装 profile 插件依赖时 **peer 物化不稳定**：dsh-computer/dsh-redact/dsh-yuyi 已把 `@deepseek-ai/schemastery ^3.18.2` 落为 dependencies（根治，已提交推送）。
- 套件 CI/发布链路已由并行会话建成（GitHub Actions 构建→审计→Release；dsh-twin v0.4.0 等标签）。
- 客户端面板 API：alpha.2 起 `conversation` slot 迁移为 `main` 的 conversation key；三插件已做**特性检测双写**（旧 slot + 新 main/panellist 并存，宿主到 alpha.2 自动点亮）。

---

## 3. 方法论基座（两篇文章的蒸馏，已入库可检索）

### 3.1 知识条目位置

dsh-memory（master 范围，statementType=事实）：

| 条目 | ID | 内容 |
|---|---|---|
| AI Friendly 后端架构 | `mem_1788977700115_gfp0ro` | 2293→4819 字（含六项覆盖+图示解读） |
| 架构师 Agent 系统化落地 | `mem_1788978083156_yycfzp` | 同一替代链的最新版（含六项覆盖补全+图示知识） |

> 注意：替代语义下两篇文章的条目链有交叉演化（第二条的更新替代了部分内容），以 entries 列表中**最新可见版本**为准。读取方式：`GET http://127.0.0.1:3088/dsh-memory/entries`（带 `x-memory-token` 头，token 经 `GET /dsh-memory/token` + web 会话获取）。

### 3.2 核心方法论速览（写 SKILL/知识库时的依据）

**痛点模型**：AI 在复杂存量系统的典型错误是「局部正确、整体错误」——根源是关键知识（历史包袱/兼容原因/隐性约束）不在代码里，散落于方案/复盘/经验/未成文约定。四类断裂知识：业务知识（业务语言≠代码命名）、架构知识（链路/数据主责/一致性边界）、服务内部知识（契约/状态机/主路径 vs 历史兼容）、工程组织知识（超时/灰度/发布/回滚）。

**业界三路线**：Spec-Driven（Spec→Plan→Tasks→Implement）、长程 Agent Harness（结构化交接解决上下文连续性）、Agent-friendly Repo（AGENTS.md 路由 + 结构化文档承载事实 + CI 发现知识漂移）——均偏单服务内部；**跨复杂多系统的工业实践是空白，即本项目的定位**。

**知识库第一层不是 RAG 而是领域**：RAG 三问题（颗粒度不一致/语义相似≠工程相关/TopK 无结构性保证）。知识有结构应结构化索引；信息类内容（新闻）才适合平铺检索。**固定结构 = 知识覆盖约束**（告诉 AI 必须理解什么），RAG 只是扩展检索。

**business-knowledge 五类结构**（以领域为边界，蒸馏架构师大脑）：
- `meta/`：业务元语、核心对象、别名、非同义词、边界
- `principle/`：幂等、一致性、超时、兼容、降级等跨场景原则
- `scenario/`：业务场景 → API/服务/数据/消息/异常/补偿 的映射
- `practice/`：历史决策、事故教训、兼容原因、可复用模式
- `reference/`：与其他领域的关系和契约（不复制对方知识）
- 维护：日常增量（关键变化触发蒸馏，未确认标待审核）+ 周期校准（大促/复盘资料）；每条知识带来源/确认时间/适用范围/负责人

**渐进式披露四层**：业务层（为什么改——business-knowledge，低频）→ 架构层（影响谁——服务图谱/链路分析）→ 系统层（怎么安全改——service-knowledge/AGENTS.md）→ 基建层（工程底线——中间件/发布/安全，静态）。**不同事实回不同来源确认**（当前行为以代码为准、业务意图以确认的知识为准、历史原因以实践记录为准），主动发现「知识漂移」。

**架构推理 Runtime 流水线（图 7）**：PRD → 需求准入(Scope/Acceptance/Unknowns) → 业务语义理解(Meta/Scenario) → 架构链路分析(Service Graph/Call Chain/Impact Analysis) → 服务知识加载(AGENTS.md/.knowledge) → 代码与配置核查 → Gap Analysis(Reuse/Extend/Build) → 技术方案(Change Scope/Impact/Compatibility/Exception/Test/Release) → 证据与覆盖检查 → 可执行技术方案。**人工决策门**：Unknown/Conflict/Business Trade-off/Cross-team Commitment/Compliance/High-risk Change。三支柱=Skill(稳定流程)+Harness(上下文/工具/停止条件/证据校验)+Foundation Model(推理/动态编排)。

**可执行技术方案六维度 + 五问**：需求覆盖(Do/Don't/To Confirm)、系统覆盖(Services/Repos/Dependencies)、证据覆盖(Business/Architecture/Code/Config)、风险覆盖(Compatibility/Exception/Cache/MQ/State)、验证覆盖(Unit/Contract/Regression/Monitoring/Rollback)、不确定性治理(Unknown/Conflict/Human Decision)。五问：改哪里？为什么改？影响谁？如何验证？还有什么没有确认？

---

## 4. 设计：架构师 Agent 架构（已定稿）

### 4.1 核心结论

**架构师 Agent ≠ 从零写新 Agent** = 数字分身已有 Harness（§2.2，不动）+ **三个新件**（缺口补齐）：

```
① architect-knowledge/（知识工程，文件树，git 管理）
   meta/ principle/ scenario/ practice/ reference/
   ——第一个领域 = dsh 生态自身（自举：宪章=Architecture Map，
      各仓 README=System Card 素材，两篇文章=方法论基座）

② 三个流程 SKILL（宿主原生 SKILL 机制，零代码）
   architect-prd-digest：需求准入 + 六项覆盖检查 → 结构化需求包
   architect-design：设计主流程（渐进披露四层装载 → Gap Analysis
     → 六维度方案产出），人工决策门走 ask_user/账本审批
   architect-review：五问检查 + 六维度覆盖评分

③ 产出规范：可执行技术方案模板（六维度+五问）
   方案落定 → 拆看板任务 → 认领执行 → 自报 → 确认 → 沉淀回灌
   （Knowledge Evolution：方案→任务→经验→知识库，文章闭环）
```

### 4.2 与已有机制的对接（零改造复用）

- **渐进式披露** = SKILL 里的分步阅读路径指令（按层 read 知识库文件）；
- **人工决策门** = ask_user（会话内）+ 账本审批（今日待办）——天然对应图 7 的人工决策六类门；
- **审计** = 任务看板 runs + memory 来源标注（已内建）；
- **Knowledge Evolution** = task_report 沉淀（已内建）。

### 4.3 关键设计决策（已与主人对齐）

| 决策 | 结论 |
|---|---|
| 载体 | 阶段 1 用 **SKILL 文件 + 知识库目录**（零代码、纯知识工程、符合文章 SKILL 化主张）；验证有效后阶段 3 再插件化 |
| 首个验证场景 | **自举**：「基于数字分身套件现状，设计知识库体系的技术方案」——跑流程的同时完成套件自身的知识蒸馏（一举两得） |
| 知识库位置 | 新项目工作区 `E:\Development\Code\nodejs\digital-architect\architect-knowledge\`（git 管理、可协作、随身携带） |
| 与数字分身关系 | 架构师 SKILL 挂在数字分身上（分身 = 执行 Harness；SKILL = 流程）——不是第二只分身，是分身的新能力 |

---

## 5. 新项目建议结构（digital-architect）

```
E:\Development\Code\nodejs\digital-architect\
├── docs\
│   └── HANDOFF.md                    ← 本文档
├── architect-knowledge\              ← 知识工程（五类结构，git 管理）
│   ├── meta\                         ← 业务元语/核心对象/别名/边界
│   ├── principle\                    ← 跨场景原则（幂等/一致性/兼容/降级…）
│   ├── scenario\                     ← 场景→技术映射
│   ├── practice\                     ← 历史决策/事故教训/模式
│   └── reference\                    ← 外部领域引用（不复制对方知识）
├── skills\
│   ├── architect-prd-digest\SKILL.md
│   ├── architect-design\SKILL.md
│   └── architect-review\SKILL.md
└── templates\
    └── executable-design.md          ← 六维度+五问方案模板
```

> 首个领域 = dsh 生态自身。知识蒸馏来源（全在手边）：
> ① `digital-twin\docs\suite-charter.md`（Architecture Map 级）
> ② 两篇文章条目（dsh-memory，见 §3.1，含图示解读）
> ③ 各仓 README + 本交接文档
> ④ 源码本身（10 仓，`service-knowledge` 阶段再系统生成）

---

## 6. 下一步执行清单（新会话从这里开始）

> **状态（2026-09-12 更新）**：阶段 1–4 **均已完成**——
> 知识库 38 条全「已确认」+ 评审队列空；流程技能 4 个（`architect-prd-digest` / `architect-design` / `architect-review` / `archify` 集成）+
> `knowledge-distill`；`templates/` 就位；dsh-architect 检查器插件已发 **v0.3.1**（`dsh-architect-latest.tgz` + `architect-core-latest.tgz` 双资产）；
> **Architect Observatory 可观测性平面三期全部完成**（契约/看板八视图/治理操作面/审计归档/协作面/身份自验/跨实例治理/写操作防线），
> 逐项实施状态见 `docs/design/observatory-architecture-design.md` §7.5，运行入口见 `observatory/README.md`。
> 下节清单保留为**历史执行轨迹**（不回改）。

### 阶段 1 · 知识工程地基（纯文件，零代码）

1. `git init` digital-architect（如尚未初始化）+ 基础 README；
2. 建 `architect-knowledge/` 五类目录（§5 结构）；
3. **蒸馏首批知识**（把以下来源写进五类结构）：
   - 宪章（suite-charter.md）→ 架构事实/约束类条目
   - 两篇文章条目（dsh-memory 读取，见 §3.1）→ 方法论 principle/ practice 条目
   - 数字分身套件一个月建设历程（本文档 §2）→ practice 条目
   - 本交接文档 → meta 条目（项目边界/角色/决策）
4. 写 3 个 SKILL.md（architect-prd-digest / architect-design / architect-review，内容按 §4.1② 的流程与 §3.2 的方法论）；
5. 写 `templates/executable-design.md`（六维度+五问模板）；
6. git 提交推送（中文备注）。

### 阶段 2 · 自举首跑（验证流程）

1. 对分身发起：「用 architect-prd-digest 对需求『基于数字分身套件现状，设计知识库体系的技术方案』做需求准入」→ 检查结构化需求包；
2. 「用 architect-design 产出技术方案」→ 检查渐进披露装载（四层知识按序加载）与六维度覆盖；
3. 主人按五问验收 → 方案落定 → 拆看板任务执行（机制闭环）。

### 阶段 3 · 工具化（验证有效后拍板）

- dsh-architect 插件：结构化工具（architect_design/review/digest）+ 看板联动 + 覆盖检查自动化。

### 阶段 4 · 扩展

- service-knowledge 生成（对 dsh-desktop/dsh-go 等代码仓库建 System Card）；
- 公众号管道对接（外部知识持续蒸馏入 reference/practice）。

---

## 7. 风险与已知问题

| 风险 | 状态/对策 |
|---|---|
| 宿主 alpha 线迭代快（面板 API 已迁移） | 三插件双写已就位；升级前读 release notes，重点看 slots/panel/persona 变更 |
| 桌面版自愈重装 profile 依赖物化不稳定 | 已根治： schemastery 等宿主包导入一律落 dependencies（computer/redact/yuyi 已修；**新插件写 package.json 时直接声明 dependencies，勿依赖 peer 物化**） |
| 会话压缩后 session id 变化 | 看板接管语义已处理（task_claim 接管+审计；task_report 接管上报） |
| 微信反爬 | 服务端直抓会撞验证墙——公众号采集必须走浏览器桥（真实会话指纹） |
| SKILL 机制版本 | 宿主 skill-filesystem/tool-skill 在 alpha.2 正常；SKILL.md 格式参考宿主 `@deepseek-ai/dsh-skill-filesystem` 的既有技能样例 |
| **Observatory 无认证**（2026-09-12 登记） | 平台绑定 127.0.0.1 且无认证。已加两防线（操作者必填不代填 + 真实台账 `confirmReal`），防的是**自动化/负测误写**，不防本机恶意进程；彻底方案为本地令牌或复用御符身份，未实施 |
| **跨主机实例治理** | 治理地址簿仅支持平台可访问的本地路径；跨主机实例需远端执行面，未支持（登记项） |

---

## 8. 关键文件与接口速查

| 项 | 路径/值 |
|---|---|
| 套件根 | `E:\Development\Code\nodejs\digital-twin` |
| 套件宪章 | `docs\suite-charter.md` |
| 守卫纪律源码 | `dsh-twin\src\index.ts`（GUARD_TEXT，约 L241） |
| 任务看板客户端 | `dsh-task-board\src\client\index.tsx`（双写面板注册样例，L458+） |
| 记忆 HTTP | `http://127.0.0.1:3088/dsh-memory/*`（token 流程见 §3.1） |
| 看板 HTTP | `http://127.0.0.1:3088/dsh-task-board/state` + `/action`（run/claim/confirm/archive/update/delete） |
| 桥配置探测 | `http://127.0.0.1:3088/ext/bridge-config` → `{"wsUrl":"ws://127.0.0.1:3088/ext/bridge"}` |
| 两篇文章知识条目 | dsh-memory（§3.1） |
| 宿主 persona schema 教训 | config.text 已废弃→必须 prefix（对齐 standard 预设；PRESET_VERSION 10） |
| 官方源码 checkout | `E:\Development\Code\nodejs\deepseek-harness`（tag dsh-v0.1.5-alpha.2——研究宿主 API 用，git grep 快） |
| **Observatory 设计文档** | `docs\design\observatory-architecture-design.md`（v4.3 已落定，§7.5 实施状态表为权威） |
| **Observatory 运行入口** | `observatory\README.md`；`observatory\server.mjs --data <数据根> --port 8787`；看板 `http://127.0.0.1:8787` |
| **Observatory 治理地址簿** | `observatory\data-roots.yml`（实例 → 台账根，平台宿主视角路径） |
| **Observatory 回归资产** | `observatory\contracts\validate.mjs`（契约）、`render-smoke.mjs`（8 视图渲染烟测）、`test-fixtures\fake-ledger`（隔离夹具） |
| **ops-pi（兄弟仓，未 git 化）** | `E:\Development\Code\nodejs\ops-pi`；设计 v4.3、任务台账 `docs\tasks\OPSP-P0..P5.yaml`、决策简报 `docs\reports\` |

---

## 9. 最后叮嘱

1. **角色纪律**（主人反复强调）：执行会话自报、主人确认——**任何会话不代劳别人的角色动作**；建设/保障会话（如本会话）不触发业务机制。
2. **一切知识进结构**：工作必须有看板痕迹与知识库痕迹；无痕迹的工作等于没做。
3. **验收语义**：自报 ≠ 完成；只有主人确认才落定并沉淀「已验证结果」。
4. 机制优先于人工：发现流程缺口先修机制（像本套件一路的做法），不要用手工搬状态顶替机制。

---

> **路径变更提示（2026-09-11 补记）**：本文档 §2.1/§8 中的套件根 E:\Development\Code\nodejs\digital-twin、家目录 C:\Users\lome\...、官方 checkout E:\Development\Code\nodejs\deepseek-harness 三处路径**已失效**（实测不存在）。现址见 rchitect-knowledge/reference/dsh-suite-architecture-map.md（2026-09-11 漂移回写，待主人确认）。本文档其余内容作为交接时点快照保留，不回改。

---

> **2026-09-12 补记（Observatory 三期完成 + 事故留痕）**
>
> 1. **B1 结案**：原「御驿消息结构化依赖 Yuyi 身份接口（跨团队阻断）」经源码核实**已解除**——受支持接口本就存在：Hub 权威回填 `from.agentId/ownerUsername/role`（客户端不可自报）、实例本地 `bridge.agentId` + `yufu_whoami`/`yufu_agent_get`、`@qianji/agent-daemon` 闸门（终止/屏蔽双侧拒绝）。跨团队请求撤销；观测面**不接管身份**。依据见设计文档 §7.2.1。
> 2. **新增能力**：御驿消息结构化（协作视图）· 身份自验证据（三态 + 漂移检出）· 跨实例统一治理（地址簿 + 选择器 + 批量）· 看板渲染烟测（无浏览器回归）。
> 3. **事故与加固（重要）**：本会话在负测中**两次**误对生产台账 `ops-pi/docs/tasks/OPSP-P0.yaml` 执行 confirm，均已回滚并追加 `rollback` 事件留痕；随后加固两条防线（操作者必填不代填 + 真实台账 `confirmReal` 拦截）与负测隔离夹具。教训已入 `architect-knowledge/practice/observatory-platform-bootstrap.md` 与 `suite-build-lessons.md`。
> 4. **待主人处置**：① OPSP-P0 现为「待确认」（P0 报告称验收全部通过），等待主人裁决——**归属 ops-pi（主人 + omp 侧实施方），不在本仓任务范围**；② ops-pi R-1 审批通道决策（A/B/C）待主人选择，归属同上；③ ~~observatory 写操作防线待追认~~ → **主人 2026-09-12 已追认**，四防线固化于设计文档 §7.4/§8；事故复盘见 `docs/designs/2026-09-12-治理写操作误用-事故复盘.md`。

---

> **2026-09-12 补记二（Model B / C1-C2 实施推进）**
>
> 1. 平台独立部署演进（Model B）进入实施：**C1 打包与配置解耦**完成（`baf41a8`：pack.mjs 独立 tarball + 配置寻址数据根优先，验收=无仓目录独立启动全功能）；**C2 大脑仓 git 镜像**已实施——`observatory/brain-mirror.mjs` + server 集成（`--brain`：fetch/ff-only 只读同步、知识升级=镜像内 commit+push、冲突 reset 回滚**拒写**并 critical 呈报、`OBS_BRAIN_TOKEN` 凭据只进进程环境）。验收回归 `observatory/contracts/brain-mirror-e2e.mjs` 16 断言全过（临时夹具远端，隔离无生产副作用）。
> 2. 新增文档：评审结论 `docs/designs/2026-09-12-平台独立部署演进-评审结论.md`（六维度 54/60，通过待主人确认）、走查记录 `docs/designs/2026-09-12-平台独立部署演进-走查记录.md`。
> 3. 顺带修复：知识升级 `promoteKnowledge` 原硬编码 `practice/` 目录——非 practice 条目经看板升级会写错路径；已改五类解析（e2e 有回归）。
> 4. **主人已处置（2026-09-12 同场拍板）**：① C1/C2 结果**确认落定**；② 部署目标形态=**云主机**（C4 迁移手册输入，受保护模式+令牌为前置）；③ C3 governor 宿主清单=**先本机 dsh + omp 容器**（C3 启动门已放行，实施中）。

---

> **2026-09-12 补记三（Model B / C3-C4 收官）**
>
> 1. **C3 governor 远端执行面已实施**：平台发「治理指令单」（管理员令牌门 + 单号幂等 + HMAC 签名，无 `GOV_SIGN_KEY` 拒绝发单）→ 实例宿主 `observatory/governor.mjs` 领单（御符 token 认证）→ 双侧白名单（task-ledger / 文档 status）+ 幂等去重 → 回执全量留痕（伪造签名拒绝=critical 呈报）。看板治理页新增跨宿主发单与指令单状态表。验收 `observatory/contracts/governor-e2e.mjs` 15 断言全过（含伪造指令单被拒负测）。
> 2. **C4 云主机迁移手册已产出**：`docs/designs/2026-09-12-平台独立部署演进-C4-云主机迁移手册.md`（凭据清单 / 8 步部署 / 验证负测清单 / 镜像分叉收敛手册〔评审遗留闭环〕/ systemd 模板 / 回滚）。
> 3. 顺带加固：`http` 回调改 async——修复「无体 GET 端点等 req 'end' 会悬挂」的潜在缺口（governor 领单端点触发发现）。
> 4. **主人已处置（2026-09-12）**：① C3/C4 结果**确认落定**——Model B 四期全部结案；② 现役平台已于 23:15 **重启换新代码**（实测：health ok、brain mode=repo、快照含 governorOrders、知识 38 条照常）；③ 云主机资源与切换窗口后续提供（按 C4 手册执行）。**注意**：现役平台启动环境未配 `GOV_SIGN_KEY`——跨宿主发单门将按设计拒绝（无签名不发单），需用指令单时在启动环境补配该密钥并与 governor 宿主共享。

---

> **2026-09-12 补记四（demo 清退与真实实现审计）**
>
> 1. 主人指出 `observatory/` 下三个 demo 目录不符「真实实现」要求。审计结论（诚实分级）：**身份自验**=真实（`heartbeat.mjs --yufu-url`，生产有真实御符自验事件）；**审批挂单**=平台端真实、实例侧此前仅 demo——已转正为 `observatory/require-approval.mjs`（契约 v1 真实工具，exit code 门闩：0=批准/1=拒绝/2=超时，实测三路径 + 事件过契约校验）；**协作消息实例侧转写**=未实施（平台本机真实摄取 = `yuyi-ingest.mjs`；omp 扩展内无转写代码）——如实列入多宿主/云迁移 backlog，不再以 demo 冒名。
> 2. `approval-demo/`、`collab-demo/`、`identity-demo/` 三目录已删除，README 与 observatory 设计文档引用同步更正；历史事件按留痕纪律保留在 obs/。
> 3. 另：gitignore 修正（`docker/.gitignore` 的 `plugins/extensions/` 路径笔误修正为 `omp/agent/extensions/`，补 `blobs/` 与 `observatory/dist/`、`observatory/governor-state/`）。
> 4. **协作转写遗留项系统性实施（主人指示，2026-09-13 拓扑实测更正设计）**：`observatory/yuyi-transcribe.mjs`——读 Hub 镜像（hub/inbox.db 四表 + yuyi-agent/events.jsonl）→ `collab.*` 事件；按自身份判方向、只搬与自身相关行；检查点幂等；身份三元组只取 Hub 权威回填、词表外 gate 动作跳过不编造、**正文 text 永不进事件**。**拓扑更正**：Hub 在云（hub.qianji.io），`hub/inbox.db` 是 Hub 同机侧守护进程的本地镜像，omp 容器为纯客户端本地无镜像——转写在**镜像同机侧**执行：平台内建循环（data-roots.yml `agentId` 映射逐实例归属，映射非空自动启用，`--no-yuyi-transcribe` 关闭）；容器 entrypoint 仅在本地真有镜像时才启动循环（单条诚实说明，不再空转）。**映射（有据）**：omp-ops-pi-01 → `5747e738…`（宿主 agent.json "omp" 条目）；dsh-architect-01 → `88efe2d1…`（真实御符自验事件）。验收 `contracts/yuyi-transcribe-e2e.mjs` 16 断言全过（真实 schema 夹具，含 --self 路径与归属过滤）+ 真实镜像实测。**主人已重启平台，实测生效**（2026-09-13）：health sources.yuyiTranscribe=ok、mapped=2、totalEmitted=2——两条真实闸门事件（test-agent terminated）已按实例归属转写上屏。