# Trideployment Code State

## Repository Map

- `tools/`：审计、脚手架和联调生成脚本
- `templates/`：Docker 和 Kubernetes 模板
- `profiles/`：仓库画像和兼容元数据
- `_generated/`：脚手架输出和联调生成物
- `_reports/`：审计或输出报告
- `docs/`：部署与架构说明

## Current Code Health

- 当前是脚本和模板型仓库，不是常驻服务型代码库。
- 已具备清晰目录分层，但尚未建立 registry 级代码健康评分和 git 热区摘要。

## Change Tracking Baseline

- 关键关注 `tools/`、`templates/` 和 `profiles/` 的结构变化。
- `_generated/` 和 `_reports/` 应视为输出层，不应反向定义源设计。

- 涉及具体项目代码仓库时，技术侧文档基线应按 `docs/engineering/DESIGN.md`、技术版 `ROADMAP.md`、技术版 `STATE.md` 以及 `docs/execution/<workstream>/<phase>/PLAN.md`、`SUMMARY.md`、`VERIFICATION.md` 维护；若缺失，应视为待补齐的技术或执行层缺口。

## Local CodeGraph Index

- 2026-05-24 已由 CTO 小狄技术线完成本地 CodeGraph 试点初始化，并由本模块 CodeRegistry 接管索引摘要。
- 索引范围为仓根干净索引；`.gitignore` 已排除 `.codegraph/`、`_generated/`、`_reports/`、日志和临时文件。
- 当前摘要：9 files，2 nodes，0 edges，languages `cpp, go, yaml`。
- 说明：当前仓库以模板、profile 和 PowerShell 工具为主，CodeGraph 只对少量模板文件形成弱语义图；CodeRegistry 不能把该索引当作完整部署能力证明，仍需以 `tools/`、`templates/`、`profiles/` 人工阅读结论为准。
- 当前 pending changes 为 `0/0/0`；`.codegraph/` 只作为本地缓存，不作为仓库真源提交。

## Git Health

- 尚未在 registry 中维护分支、模板漂移或脚本热区摘要。

## Quality Risks

- 生成输出可能过时，误读时会把历史结果当成当前状态。
- 若模板不随多仓实际技术栈更新，部署方案会出现系统性偏差。

## Sources

- `../../tools/`
- `../../templates/`
- `../../profiles/`
- `../../_generated/`
- `../../_reports/`
