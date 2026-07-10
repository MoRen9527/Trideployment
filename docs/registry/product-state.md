# TriDeployment Product State

## Module Overview

- `TriDeployment` 是 TriMetaverse 的统一部署自动化模块。当前已从旧的脚本/模板型仓库演进为 TypeScript ESM 应用，提供完整的 CLI 部署工具链。
- CLI 命令：`trideploy deploy|deploy-all|stop|status|list|cleanup`，支持 `--target local|docker|k3s` 与 `--help`。
- 跨进程状态查询已通过 port-based fallback 实现，不依赖进程内实例追踪。

## Current Product Scope

- 面向 TriMetaverse 多模块仓库的自动化部署与交付完备性工具集。
- **Phase 1（已落地）**：LocalTarget — 本地进程部署，npm install → tsc build → spawn start → health check polling → 结果报告。
- Module registry 管理 5 个模块的部署配置（name、repoPath、build steps、start command、env、port、healthUrl）。
- Cleanup 命令支持 zombie 进程清理（仅杀 LISTENING 状态，跳过 TIME_WAIT PID 0）。

## Current Progress

- ✅ TypeScript ESM 架构，`src/` 目录下 6 个源文件：`index.ts`, `cli.ts`, `deployer.ts`, `config.ts`, `registry.ts`, `types.ts`
- ✅ `src/targets/local.ts` — LocalTarget 完整实现（build、deploy、stop、status、listRunning、cleanup）
- ✅ `test/deployer.test.ts` — 10 项测试全部通过
- ✅ `bin: { trideploy: "./dist/src/cli.js" }` — 可作为全局命令使用
- ✅ 端到端验证通过：`trideploy deploy TriMC` → 部署成功 → health check 200 OK
- ✅ 5 模块 registry：TriModel、TriMC、TriGateway、TriDeployment、TriTest

## Bug And Gap State

- `status` 命令的跨进程 fallback 依赖 `knownConfigs` 传入，若 CLI 未传则退化为 `running: false`。
- `deploy-all` 当前串行执行，未来应支持并行部署。
- Docker / K3s / K8s 目标尚未实现（Phase 2/3）。

## Cross-Module Dependencies

- 直接支撑 TriMC 的部署与持续交付。
- 与 TriTest 在交付完备性侧互补：部署后自动触发测试验证。
- 模块配置依赖各模块自身的 `package.json` 与构建约定。

## Architecture State

- 核心架构：`CLI (cli.ts)` → `Deployer (deployer.ts)` → `DeployTarget (types.ts)` → `LocalTarget (targets/local.ts)`
- 工厂模式：`createTarget()` 根据 `--target` 标志创建对应 DeployTarget 实例。
- 配置层：`config.ts` 读取环境变量，`registry.ts` 管理模块清单。

## Sources

- `../../AGENTS.md`
- `../../README.md`
- `../../package.json`
- `../../src/cli.ts`
- `../../src/deployer.ts`
- `../../src/targets/local.ts`
- `../../src/registry.ts`
- `../../src/types.ts`
- `../../test/deployer.test.ts`
