/**
 * 架构师检查器工具（omp 项目级工具发现入口，v3 遗留兼容）。
 *
 * v3 起大脑/现场解耦：容器内本仓挂 /opt/architect（ro），工具经 agent 级
 * /home/pi/.omp/agent/tools（仓内 .omp/tools/architect/ 发现加载）以绝对路径转发，本文件仅当
 * 本仓自身被当作 omp workspace 时的兼容入口。
 * 2026-12-01（ARCH-F07）：转发目标由 dsh-architect/src/omp.ts 改为 omp-architect 唯一入口
 *（omp 外壳已于 e31df61 移交 omp-architect 子仓；本机对应 omp-architect/src/index.ts）。
 */
export { default } from '/opt/architect/omp-architect/src/index.ts'
