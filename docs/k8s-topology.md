# Kubernetes 通用拓扑方案

## 集群分层

- 平台层：Ingress Controller / Cert Manager / ExternalDNS / Metrics Server / Prometheus / Loki
- 应用层：各项目命名空间（`tripilot`、`tristaciss`、`avatar-react`...）
- 数据层：数据库、消息队列、对象存储（建议托管或独立 StatefulSet）

## 环境策略

- `dev`：快速迭代、低配、自动回收
- `staging`：接近生产，回归与验收
- `prod`：高可用与弹性扩缩

## 发布模型

- 推荐 GitOps（Argo CD / Flux）
- 模板层：`base + overlays(dev/staging/prod)`
- 每次发布至少包含：
  - Deployment
  - Service
  - HPA
  - PDB
  - Resource requests/limits
  - liveness/readiness probes

## 弹性与成本

- HPA 依据 CPU + 自定义指标（QPS/队列积压）
- Karpenter / Cluster Autoscaler 弹性节点
- 低优先级批处理和测试任务用 Spot 实例

## 跨服务器一致性

- 统一镜像仓库（GHCR/Harbor）
- 统一 Helm/Kustomize 参数
- 环境差异仅通过 values/overlay 管理
