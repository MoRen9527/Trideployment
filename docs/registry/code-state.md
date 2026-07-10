# TriDeployment Code State

## Repository Map

- **Language**: TypeScript 5.x (ESM, `"type": "module"`)
- **Runtime**: Node.js >= 20
- **Package Manager**: npm
- **Build**: `tsc` (no bundler)
- **Test Framework**: Jest + ts-jest
- **Lint/Format**: ESLint + Prettier

### Source Layout

```
src/
├── index.ts              # 公共导出入口
├── cli.ts                # CLI 主入口（commander）, bin: trideploy
├── deployer.ts           # 核心 Deployer 类（deployAll, stop, status, list, cleanup）
├── config.ts             # 环境变量与全局配置
├── registry.ts           # 模块注册表（5 个模块的 deploy configs）
├── types.ts              # 接口定义（DeployTarget, ModuleDeployConfig, DeployResult）
└── targets/
    └── local.ts          # LocalTarget 实现（build, deploy, stop, status, cleanup）

test/
├── deployer.test.ts      # 10 项测试（构建、启动、状态、停止、清理）
├── test-module/          # 用于 E2E 的测试 fixture 模块
├── tricm.test.ts         # E2E 端口 (未在当前 Jest config 中)
└── trimodel.test.ts      # E2E 端口 (未在当前 Jest config 中)
```

### Legacy Assets

```
tools/                    # 旧 PowerShell 脚本 (audit-project, scaffold-k8s-app 等)
templates/                # Docker / K8s 模板
profiles/                 # 仓库画像
_generated/               # 脚手架输出
_reports/                 # 审计报告
```

注意：`tools/`、`templates/`、`profiles/` 是 pre-TypeScript 时代的遗留资产，当前主代码路径为 `src/`。

### Entry Points

| Entry | Path | Description |
|-------|------|-------------|
| `bin` | `dist/src/cli.js` | CLI: `trideploy deploy|deploy-all|stop|status|list|cleanup --target <target>` |
| `main` | `dist/src/index.js` | 库入口: `export { Deployer, createTarget, ... }` |
| `types` | `dist/src/index.d.ts` | 类型导出 |

### Dependencies

| Package | Purpose |
|---------|---------|
| `commander` | CLI 命令解析 |
| `chalk` | 终端彩色输出 |
| `typescript` | 编译 |
| `jest, ts-jest` | 测试 |
| `eslint, prettier` | 代码质量 |

## Code Health

### Build

- `npm run build` → `tsc` → `dist/` ✅ Clean passing
- `npm start` → `node dist/src/cli.js` ✅

### Test

| Suite | Tests | Status |
|-------|-------|--------|
| `test/deployer.test.ts` | 10 | ✅ All passing |
| CLI smoke | manual | ✅ Verified |

### Coverage Summary

| Layer | Status |
|-------|--------|
| CLI (cli.ts) | ✅ 6 commands, --target flag, --help |
| Core (deployer.ts) | ✅ deployAll, status, list, stop, cleanup |
| Targets (local.ts) | ✅ build, deploy, health check polling, zombie cleanup |
| Types (types.ts) | ✅ DeployTarget, DeployResult, ModuleDeployConfig 接口 |
| Config (config.ts) | ✅ 环境变量读取 |
| Registry (registry.ts) | ✅ 5 模块配置 |

## Git Health

- **Last commit**: 2026-07-05 (Checkpoint 066: CLI Polish and E2E Deploy)
- **Uncommitted changes**: business-state.md, product-state.md, code-state.md (本次 registry 更新)
- **Branches**: main
- **Recent velocity**: Phase 1 TypeScript 重构 1 个月内完成

## Quality Risks

1. **Port-based fallback 脆弱性**: `LocalTarget.status()` 的跨进程状态查询通过 `netstat` port scan 实现；模块启动失败但端口恰好被其他进程占用时会误报 running。
2. **No persistent state**: 无持久化部署状态存储，重启后丢失历史。
3. **Sequential deploy-all**: 5 个模块串行部署，单模块失败会影响后续。
4. **README / AGENTS.md 尚未更新**: 仍引用旧 `tools/`/`templates/` 架构，与当前 `src/` TypeScript 代码库脱节。
5. **Legacy assets 未清理**: `tools/`、`templates/`、`profiles/` 仍存在于仓库中，与当前 TypeScript 主路径并存。

## Sources

- `../../package.json`
- `../../tsconfig.json`
- `../../jest.config.js`
- `../../src/cli.ts`
- `../../src/deployer.ts`
- `../../src/targets/local.ts`
- `../../src/registry.ts`
- `../../src/types.ts`
- `../../src/config.ts`
- `../../src/index.ts`
- `../../test/deployer.test.ts`
