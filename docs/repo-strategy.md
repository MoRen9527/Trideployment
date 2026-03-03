# Repository Strategy

## Positioning

`Trideployment` 是与 `Tripilot`、`Tristaciss`、`Avatar-react`、`Opentride` 等并列的独立仓库，负责统一部署基线与可复用部署工具。

## Branch strategy

- 默认开发分支：`dev`
- 主发布分支：`main`
- 功能分支：`feature/*`
- 修复分支：`fix/*`

## Relationship with TriMetaverse

- `TriMetaverse` 负责跨项目规划、issue 管理与运行证据链。
- `Trideployment` 负责部署工具与模板实现。
- 通过 issue/文档回链保持一致，不做代码耦合。

## Contribution guardrails

1. 默认采用提案模式（DryRun）输出补丁建议。
2. 仅在显式 `-ApplyFixes` 时写入目标项目。
3. 每次模板变更必须更新 `README` 与 `tools/USAGE.md`。
