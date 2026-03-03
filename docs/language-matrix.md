# 语言与框架矩阵（通用）

| 语言/栈 | 单元测试 | 集成测试 | E2E | 覆盖率 | 安全扫描 |
|---|---|---|---|---|---|
| Node/TS | Vitest/Jest | Vitest + supertest | Playwright / @vscode/test-electron | v8/istanbul | npm audit + Trivy |
| Python | pytest | pytest + httpx | Playwright(前端联动) / API smoke | pytest-cov | pip-audit + bandit |
| Go | go test | go test + testcontainers | k6/api-e2e | go tool cover | govulncheck + Trivy |
| Rust | cargo test | testcontainers-rs | e2e harness | grcov/tarpaulin | cargo-audit |
| C/C++ | gtest/catch2 | integration harness | e2e scripts | gcov/lcov | Trivy + SAST |
| 区块链 | foundry/forge test | 本地链集成 | 跨服务回归 | gas/coverage | slither/mythril |
