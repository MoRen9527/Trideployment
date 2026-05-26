# TriDeployment Product State

## Module Overview

- `TriDeployment` 负责开发后的自动部署、镜像族、Kubernetes 发布面、GitOps 友好模板和完备性审计工具；当前物理仓库路径仍为 `Trideployment/`，在显式 repo rename 前继续作为兼容路径。
- 当商业模式涉及上线、部署、环境发布和交付完备性时，应纳入判断。

## Current Product Scope

- 面向多仓库项目的开发后自动部署与交付完备性工具集。
- 提供项目审计、K8s 应用脚手架、联调工作区、联调 compose、兼容矩阵和 lane smoke plan 生成能力。

- 涉及具体项目代码仓库时，产品侧文档基线应按 `PROJECT.md`、`REQUIREMENTS.md`、产品版 `ROADMAP.md` 和产品版 `STATE.md` 维护；若缺失，应视为待补齐的产品真源缺口。

## Current Progress

- 已具备根级 `AGENTS.md`、`README.md`、`docs/`、`tools/`、`templates/`、`profiles/` 和生成输出目录。
- 当前不是空仓占位，而是已有可执行脚本和模板体系的实施模块。

## Bug And Gap State

- 生成物和报告需要按实际生成时间判断，不能默认视为当前有效交付件。
- 多仓部署模板需要持续跟随各模块实际技术栈演进，否则会出现模板漂移。

## Cross-Module Dependencies

- 与 `TriPilot`、`TriStaciss`、`TriAvatar`、`Tride`、`vscodium` 等仓库存在部署和联调关系。
- 与 `TriTest` 在交付完备性与回归门禁侧互补。
- 与 `TriMetaverse` 的总体战略和阶段判断保持一致。

## Architecture State

- 当前以 `docs/`、`templates/`、`tools/`、`profiles/` 和 `_generated/` 为核心结构。

## Sources

- `../../AGENTS.md`
- `../../README.md`
- `../../docs/`
