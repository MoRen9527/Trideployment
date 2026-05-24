# Trideployment 路线图

## V0（当前）

- 统一架构策略文档
- 多语言 Docker 模板
- K8s 通用模板
- 项目审计与脚手架工具
- 多仓库联调工作区脚手架

## V1（下一步）

- 增加 GitHub Actions 自动审计 workflow 模板
- 增加 Helm Chart 模板
- 增加安全扫描模板（Trivy/Syft/Grype）
- 增加性能基准模板（k6）

## V2

- 基于规则引擎自动生成“缺失项补丁”
- 生成跨项目质量看板（覆盖率、回归通过率、漏洞趋势）
- 对接 Argo CD / Flux 一键部署模板
