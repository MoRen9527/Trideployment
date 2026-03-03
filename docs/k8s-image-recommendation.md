# K8s + 镜像推荐落地

## 推荐架构

- 基础层：`tri-base-runtime`
- 构建层：`tri-build-node` / `tri-build-python` / `tri-build-go` / `tri-build-rust` / `tri-build-cpp` / `tri-build-blockchain`
- 业务层：各项目 runtime 镜像

## 关键规则

1. 业务镜像不包含完整构建工具链
2. 链工具单独维护，不进入通用 runtime
3. 所有项目统一健康探针和资源限制策略
4. HPA + PDB 默认启用
5. 推行 GitOps（Argo CD/Flux）

## 空间与效率

- 通过共享基础层降低重复体积
- 通过语言构建层提高构建缓存命中
- 避免“超级镜像”导致安全与维护复杂度暴涨
