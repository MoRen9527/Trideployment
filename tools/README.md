# tools

- `audit-project.ps1`：扫描项目测试与部署完备性并生成 JSON 报告
- `scaffold-k8s-app.ps1`：按模板生成 Deployment/Service/HPA/PDB/Kustomization

## 示例

```powershell
pwsh ./audit-project.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot" -OutputPath "./tripilot-audit.json"
pwsh ./scaffold-k8s-app.ps1 -AppName tripilot -Namespace ai-dev -Image ghcr.io/org/tripilot:dev -Port 3000
```
