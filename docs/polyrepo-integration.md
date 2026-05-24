# Polyrepo 集成实施模型

## 适用场景

适用于以下结构：

- 每个子系统独立 GitHub repo
- 每个子系统独立构建、测试、发布、回滚
- 多个 repo 通过接口契约与环境编排组合成一个完整系统
- 日常需要本地联调、集成测试和环境一致性治理

`Trideployment` 在此模式下不承载业务源码，而承载：

- 部署模板
- 集成工作区脚手架
- 跨仓库治理规则
- 联调与发布的共享资产

## 推荐分层

1. 业务仓库层
   - 例如 `Tripilot`、`Tristaciss`、`Triavatar`、`Opentride`
   - 各自独立维护代码、测试、版本与发布流水线

2. 协议与契约层
   - 优先共享 OpenAPI、JSON Schema、事件 Schema、轻量 SDK
   - 避免共享大量业务实现，防止形成隐式 Monorepo

3. 集成与部署层
   - 由 `Trideployment` 持有环境模板、编排清单、版本兼容信息、联调入口

4. 规划与证据层
   - 由 `TriMetaverse` 持有跨项目规划、issue 追踪、实施证据链

## 必备治理对象

### 1. 联调工作区

- 使用多根工作区聚合独立 repo
- 仅解决“共同打开、共同检索、共同调试”问题
- 不承担统一版本管理职责

### 2. 仓库清单

- 记录参与系统集成的 repo
- 标注技术栈、部署特征、测试入口、端口与环境依赖
- 用于后续生成联调脚本、环境矩阵和验收流水线
- 若某 repo 内仍保留历史子应用，也只纳入当前系统边界内的“主角色服务”，避免重复编排

### 3. 版本兼容矩阵

- 明确前端、API、网关、SDK 的兼容范围
- 不能只依赖默认主干联调
- 一旦接口升级，必须同步更新矩阵与契约版本
- 建议通过 profile 元数据生成，避免手工维护漂移
- 建议至少区分 `runtime-compose`、`desktop-product`、`remote-model-api` 三类链路
- 对显示/审批层与实际工具执行层要分开建模，避免把 UI 壳层误记为远端模型 API 的直接调用方

### 4. 集成测试层

- 单仓库只保证局部正确
- 跨仓库链路由独立集成测试兜底
- 建议至少包含 smoke、contract、happy-path e2e 三类测试

## 当前落地方式

新增工具：`tools/scaffold-integration-workspace.ps1`

新增工具：`tools/scaffold-integration-compose.ps1`

新增工具：`tools/scaffold-compatibility-matrix.ps1`

用途：

- 生成多根工作区文件
- 可选生成仓库清单 JSON
- 为后续联调脚本、compose 编排、兼容矩阵生成打底

compose 工具用途：

- 读取仓库清单与 profile 中的集成定义
- 生成 `docker-compose.integration.yml`
- 仅纳入适合容器编排的 repo/service
- 对已拆分为独立 repo 的前后端，默认按拆分后的系统边界生成服务，不重复纳入原仓遗留前端
- 历史命名可保留 alias profile，但应显式标记为 legacy 并禁用 compose 生成

兼容矩阵工具用途：

- 读取仓库清单与 profile 中的兼容关系定义
- 生成可审阅的 Markdown 兼容矩阵
- 区分运行时强依赖与独立治理仓库
- 区分当前生效链路与 planned/optional 链路

按链路 smoke plan 工具用途：

- 按兼容矩阵中的 lane 输出联调检查清单
- 为桌面产品链、运行时 compose 链和远端模型 API 链分别准备验收模板

示例：

```powershell
pwsh ./tools/scaffold-integration-workspace.ps1 `
  -WorkspaceName "tri-system" `
  -RepoPaths "d:/OneDrive/Code/ai/Tripilot","d:/OneDrive/Code/ai/Tristaciss","d:/OneDrive/Code/ai/Triavatar","d:/OneDrive/Code/ai/Opentride" `
  -OutputPath "./_generated/tri-system/tri-system.code-workspace" `
  -EmitManifest
```

## 后续建议

1. 基于仓库清单生成 `docker-compose.integration.yml`
2. 为每个 repo 补齐 profile，沉淀默认端口、镜像名、健康检查与部署方式
3. 增加版本兼容矩阵模板
4. 增加跨仓库 smoke 测试模板
