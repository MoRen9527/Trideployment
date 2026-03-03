# 镜像策略：多语言、可扩展、节省空间

## 结论

不要构建一个包含 Node/Python/Go/Rust/C++/区块链工具链的“超级全家桶镜像”。

推荐构建 **分层镜像族**：

1. `tri-base-runtime`（共享运行时层）
   - Debian/Ubuntu slim + ca-certificates + tzdata + tini
2. `tri-build-node` / `tri-build-python` / `tri-build-go` / `tri-build-rust` / `tri-build-cpp`
   - 只放对应语言构建工具链
3. `project-build`（项目构建层）
4. `project-runtime`（最小运行层，distroless 或 slim）

## 为什么更优

- 镜像体积：显著低于超级镜像
- 构建速度：缓存粒度更细，命中率更高
- 安全性：漏洞面更小，修复可定向
- 可维护性：按语言独立升级，不互相污染

## 区块链相关建议

- 将链节点工具（geth/foundry/solc 等）放在 `tri-build-blockchain` 独立层
- 与通用应用 runtime 分离，避免把链工具带入所有服务镜像

## 版本治理建议

- 基础镜像按月补丁（CVE）
- 语言构建镜像按双周更新
- 项目镜像随代码变更构建
