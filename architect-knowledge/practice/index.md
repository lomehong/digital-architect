# practice · 索引

| 条目 | 一句话定位 | 状态 |
|---|---|---|
| [node-modules-symlink-cross-host.md](node-modules-symlink-cross-host.md) | 跨宿主 node_modules 软链在容器内悬空（Windows 绝对路径 junction）：两类修复路径 + 判定口诀 | 已确认 |
| [self-contained-installer-pattern.md](self-contained-installer-pattern.md) | 自包含安装器模式：bun compile 单文件（原生件嵌入契约）+ HOME 重定向状态隔离 + 老 curl 兼容 + 打包清单断言 | 已确认 |
| [evidence-strength-vs-conclusion.md](evidence-strength-vs-conclusion.md) | 证据强度与结论强度失配教训：单张截图误判 D-1 断言（D-1 实测反转）；截图级证据只能登记疑点不能定性 | 已确认 |
| [dsh-twin-pending-confirms-not-rendered.md](dsh-twin-pending-confirms-not-rendered.md) | dsh-twin 活动视图漏渲染 pendingConfirms 通道（宿主侧 bug 观察） | 已确认 |
| [dsh-task-board-run-stuck.md](dsh-task-board-run-stuck.md) | run.status 状态机缺推进路径（套件侧 bug 观察 + scripts/task-board-cleanup.mjs 运维清理工具） | 已确认 |
| [module-migration-reference-check.md](module-migration-reference-check.md) | 外壳化迁移断链与 detached HEAD 推送教训（kbcollect 案例） | 已确认 |
| [commit-omission-mirror-drift.md](commit-omission-mirror-drift.md) | 漏 add 权威源致镜像/权威倒挂，G3 副本校验 CI 首次实战拦截 | 已确认 |
| [knowledge-drift-cases.md](knowledge-drift-cases.md) | 知识漂移**六**案例与四步回写机制（先修方案再回写知识）；含「适配层文档声称的机制实际不存在」 | 已确认 |
| [git-filter-rewrite-and-disciplines.md](git-filter-rewrite-and-disciplines.md) | 重大卷稿事故（11d1494 卷 78 万行）+ filter-branch 实战 + 推送纪律升级 | 已确认 |
| [multi-session-git-discipline.md](multi-session-git-discipline.md) | 多会话共享工作树提交纪律：git add -A 卷稿事故与三条教训 | 已确认 |
| [service-knowledge-distill-lessons.md](service-knowledge-distill-lessons.md) | 蒸馏试点三教训：委托-把关模式、字节指标不成立、蒸馏即漂移探测 | 已确认 |
| [suite-build-lessons.md](suite-build-lessons.md) | 套件建设事故教训三则、工程兼容原因表、流程经验 | 已确认 |
| [ro-mount-case-alias-bypass.md](ro-mount-case-alias-bypass.md) | ro 子挂载被大小写别名绕过，v2 反转为父只读+精确白名单 | 已确认 |
| [newline-and-env-handling-lessons.md](newline-and-env-handling-lessons.md) | Windows 检出 CRLF 致 shebang 失效（.gitattributes 根治）+ .env 操作事故纪律 | 已确认 |
| [omp-extension-contract-pitfalls.md](omp-extension-contract-pitfalls.md) | oh-my-pi 扩展六坑：yolo×override 静默放行、input 改写传播（审批可被劫持，default-deny 首评兜住）、拒绝原因在 result.content、tool_result 漏审计被拒调用、systemPrompt 是数组、loadMode 默认 discoverable | 已确认 |
| [review-baseline-discipline.md](review-baseline-discipline.md) | 评审基准纪律：先锁定被评审对象声明的基准并取证，再评分（拿唯一可得实现当标准的五条误判） | 已确认 |
| [observatory-platform-bootstrap.md](observatory-platform-bootstrap.md) | 观测平台自举经验：零依赖服务/只读摄取 agent.db/事件按实例分文件/文件承载审批/治理不旁路；七坑（ESM 无 require、const TDZ、对象重复键、规则静默失败、YAML 边界、计划任务启动即退、按名批量杀） | 已确认 |
| [yuyi-reply-addressing-contract.md](yuyi-reply-addressing-contract.md) | 御驿回信寻址契约（回信目标必须 agent 级，别名不算且会歧义）+ 闭环排障纪律（ack.detail、观察窗、上游构建件补丁回退、bundle 纯 ASCII） | 已确认 |
| [non-producing-session-review-pilot.md](non-producing-session-review-pilot.md) | G4 评分复核首试：非产出会话独立复核内容分的四步操作面与三条边界（U1 常态化路径实测闭合） | 待审核 |
| [browser-e2e-acceptance-spike-lessons.md](browser-e2e-acceptance-spike-lessons.md) | 浏览器 E2E 验收能力 Spike：能力基线（导航类 15/15、搜索与视口外 0/6 已知限制）+ 集成要点（协议兼容/补丁面/选项分块/DONE 独立校验）+ Windows 内网坑（HF 镜像禁 xet、端口双绑、CPU torch 顺序、venv 分工） | 待审核 |
| [evidence-collection-convergence-discipline.md](evidence-collection-convergence-discipline.md) | 证据采集收敛纪律：异步证据等状态收敛（非固定 sleep）、环境缺口给可执行指引、失败路径显式记失败断言 | 已确认 |
| [dsh-upgrade-preset-playbook.md](dsh-upgrade-preset-playbook.md) | DSH 升级防丢预设 playbook：架构师预设固化 profile patch 层 + 分身走 twin inject 天然抗升级 + verify/install 双脚本升级 SOP；教训：App 会动态追加 patch 条目（禁截文件尾）、preset schema 跨版本漂移 | 已确认 |
