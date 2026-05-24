# Trideployment Agent Rules

## Module Role

- Trideployment 负责自动部署、镜像族、Kubernetes 发布面、GitOps 友好模板和完备性审计工具。
- 当商业模式涉及上线、部署、环境发布和交付完备性时，必须考虑本模块。

## Strategy Delegation

- 总商业模式、当前商业实验是否进入发布阶段、部署在当前路径中的优先级，先咨询 `TriMetaverse/BusinessStrategy`。

## Local Fact Sources

- 产品事实：`README.md`、`docs/`
- 代码事实：`tools/`、`templates/`、`profiles/`、`_generated/`

## Current Registries

- `TrideploymentBusinessStrategyRegistry`
- `TrideploymentProductRegistry`
- `TrideploymentCodeRegistry`

当前 registry agent canonical discovery 位于 `Trideployment/.github/agents/`。同名中央 discovery 文件不应在 `TriMetaverse/.github/agents/` 并行保留；中央只通过 manifest 和 registry closeout 工作流路由本模块 registry。

## Update Discipline

- 不要把尚未生成的部署资产写成现役交付件。
