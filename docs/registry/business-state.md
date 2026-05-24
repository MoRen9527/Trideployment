# Trideployment Business State

## Registry Role

- 本文件是 `Trideployment` 的 business registry 工作层。
- `Trideployment` 的 `product-state.md` 与 `code-state.md` 默认应以本文件作为业务上游约束。

## Module Business Role

- `Trideployment` 负责自动部署、镜像族、Kubernetes 发布面、GitOps 友好模板和完备性审计工具。

## Current Default Business Position

- 当前默认定位是上线与交付基础设施模块。

## Boundary Notes

- 尚未生成的部署资产不能写成现役交付件。
- 涉及是否进入发布阶段或部署优先级时，应先回到中央 `BusinessStrategy`。

## Sources

- `../../AGENTS.md`
- `../../README.md`