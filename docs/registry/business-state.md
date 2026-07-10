# TriDeployment Business State

## Registry Role

- 本文件是 `TriDeployment` 的 business registry 工作层。
- `TriDeployment` 的 `product-state.md` 与 `code-state.md` 默认应以本文件作为业务上游约束。

## Module Business Role

- `TriDeployment` 负责 TriMetaverse 所有模块的自动化部署：本地直接部署、健康检查、实例管理、多目标部署（local → docker → k3s/k8s），以及部署完备性审计。
- 它是 TriMC 部署与测试闭环的关键基础设施，直接支撑 TriMC 的持续交付能力。

## Current Default Business Position

- 当前默认定位是上线与交付基础设施模块。Phase 1 已实现本地目标（LocalTarget）的完整部署流水线。
- 后续 Phase 2/3 将扩展 Docker / K3s / K8s 目标，形成多层级部署能力。

## Current Business Scope

- **Phase 1（已完成）**：本地 TypeScript/Node.js 模块部署，支持 npm install → build → start → health check 全流程，跨进程状态查询（port-based fallback），zombie 进程清理。
- **Phase 2（规划）**：Docker 目标，容器化部署与健康检查。
- **Phase 3（规划）**：K3s / K8s 目标，GitOps 友好模板与多环境覆盖。

## Boundary Notes

- 尚未生成的部署资产不能写成现役交付件。
- 涉及是否进入发布阶段或部署优先级时，应先回到中央 `BusinessStrategy`。
- `LocalTarget` 的跨进程状态依赖 port-based fallback，不是持久化状态存储。

## Cross-Module Dependencies

- 直接支撑 TriMC 的部署与验证闭环。
- 与 TriTest 在交付完备性与回归门禁侧互补。
- 模块 registry 管理 TriModel、TriMC、TriGateway、TriDeployment、TriTest 五个模块的部署配置。

## Sources

- `../../AGENTS.md`
- `../../README.md`
- `../../package.json`
- `../../src/deployer.ts`
- `../../src/registry.ts`