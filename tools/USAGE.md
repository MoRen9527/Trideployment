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
