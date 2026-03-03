# Trideployment

面向多项目（Tripilot / Tristaciss / Avatar-react / Opentride / VSCodium / 新增子项目）的通用部署与测试完备性工具集。

## 设计原则

1. **不使用单一超大镜像**：避免构建慢、漏洞面大、缓存失效范围大。
2. **使用分层镜像族**：
   - `tri-base-runtime`（共享运行时基础）
   - `tri-build-{lang}`（按语言构建基础：node/python/go/rust/cpp）
   - 项目镜像仅叠加业务代码。
3. **Kubernetes 统一发布面**：Deployment/Service/HPA/PDB/Ingress/NetworkPolicy 标准化。
4. **GitOps 友好**：模板对接 Helm 或 Kustomize，支持多环境覆盖。
5. **可审计可扩展**：通过工具检测项目测试与部署完备性，持续补齐短板。

## 目录

- `docs/`：架构与策略说明
- `templates/docker/`：多语言 Dockerfile 模板
- `templates/k8s/app/`：K8s 应用通用模板
- `tools/`：项目审计与脚手架工具

## 快速开始

### 1) 审计项目完备性

```powershell
pwsh ./tools/audit-project.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot" -OutputPath "./report-tripilot.json"
```

### 1.1) 生成 PR 补丁建议（默认不改文件）

```powershell
pwsh ./tools/project-check-and-fix.ps1 -ProjectPath "d:/OneDrive/Code/ai/Tripilot"
```

### 2) 生成 K8s 应用模板

```powershell
pwsh ./tools/scaffold-k8s-app.ps1 -AppName tripilot -Namespace ai-dev -Image ghcr.io/org/tripilot:dev -Port 3000 -OutputDir "./_generated/tripilot"
```

## 推荐总体方案（回答你的问题）

- **要不要上 K8s + 镜像族？要。**
- **要不要做“全环境一体化超级镜像”？不建议。**
  - 建议改为“共享基础层 + 语言构建层 + 项目业务层”。
  - 空间更省、缓存命中更好、升级和安全修复范围更可控。

详见：
- `docs/image-strategy.md`
- `docs/k8s-topology.md`
