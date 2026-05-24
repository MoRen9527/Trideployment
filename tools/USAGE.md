# Trideployment Tool Usage

## 1. 审计项目

```powershell
pwsh ./audit-project.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot" -OutputPath "./tripilot-audit.json"
```

## 2. 仅补齐缺失项（自动）

```powershell
pwsh ./project-check-and-fix.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot" -ApplyFixes
```

## 2.1 默认 PR 建议模式（不改项目）

```powershell
pwsh ./project-check-and-fix.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot"
```

执行后会生成：

- `_reports/<project>-audit.json`
- `_reports/<project>-pr-plan.md`

## 2.2 仅预览补丁落点（不写文件）

```powershell
pwsh ./bootstrap-project.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot" -WithCi -WithDocker -WithK8s -DryRun
```

## 3. 按 profile 初始化（手动）

```powershell
pwsh ./bootstrap-project.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tristaciss/api-server" -Profile tristaciss -WithCi -WithDocker -WithK8s
```

## 4. 生成 K8s 应用清单

```powershell
pwsh ./scaffold-k8s-app.ps1 -AppName tristaciss -Namespace ai-dev -Image ghcr.io/org/tristaciss:dev -Port 8008 -OutputDir "./_generated"
```

## 5. 生成多仓库联调工作区

```powershell
pwsh ./scaffold-integration-workspace.ps1 -WorkspaceName "tri-system" -RepoPaths "d:/OneDrive/Code/ai/Tripilot","d:/OneDrive/Code/ai/Tristaciss","d:/OneDrive/Code/ai/Triavatar","d:/OneDrive/Code/ai/Opentride" -OutputPath "./_generated/tri-system/tri-system.code-workspace" -EmitManifest
```

输出：

- `_generated/<workspace>/<workspace>.code-workspace`
- `_generated/<workspace>/<workspace>.repos.json`

## 6. 生成联调 compose 基线

```powershell
pwsh ./scaffold-integration-compose.ps1 -ManifestPath "./_generated/tri-system/tri-system.repos.json" -OutputPath "./_generated/tri-system/docker-compose.integration.yml"
```

行为：

- 读取仓库清单
- 结合 `profiles/<repo>/profile.json` 中的 `integration` 配置生成服务
- 自动跳过不适合放入 compose 的仓库

## 7. 生成版本兼容矩阵

```powershell
pwsh ./scaffold-compatibility-matrix.ps1 -ManifestPath "./_generated/tri-system/tri-system.repos.json" -OutputPath "./_generated/tri-system/compatibility-matrix.md"
```

行为：

- 读取仓库清单
- 结合 `profiles/<repo>/profile.json` 中的 `compatibility` 配置输出运行时依赖矩阵
- 将独立治理的 repo 单独列出，避免误判为运行时强依赖

## 8. 生成按链路分类的 smoke plan

```powershell
pwsh ./scaffold-lane-smoke-plan.ps1 -ManifestPath "./_generated/tri-system/tri-system.repos.json" -Lane "desktop-product" -OutputPath "./_generated/tri-system/desktop-product-smoke-plan.md"
```

行为：

- 读取仓库清单
- 基于 `compatibility.consumes` 中的 `lane` 和 `status` 筛选当前生效链路，并补充 `provider-declared` 的 planned 链路
- 输出可直接执行和回填证据的 smoke 检查单
- `remote-model-api` 模式会为 `opencode` 这类具体工具输出专项检查项，并预留未来 vibing-code 工具的扩展模板
