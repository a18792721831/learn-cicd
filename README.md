# learn-cicd

一个很小的 Go HTTP 服务，用来一步步练习基于 GitHub Actions 的 CI/CD。

```
GET /health        -> {"status":"ok","version":"dev"}
GET /add?a=1&b=2   -> {"sum":3}
```

本地运行：

```sh
go test ./...
go run .   # 监听 :8080，可用 PORT 环境变量修改
```

## 学习路线

| 步骤 | 内容 | 状态 |
|---|---|---|
| 1 | push / PR 时跑测试和 lint | 已完成，见 `.github/workflows/ci.yml` |
| 2 | 分支保护：main 必须通过 `ci-ok` 才能合并 | 已完成 |
| 3 | `needs` 依赖、matrix、cache | 部分完成（test 用了 Go 版本 matrix） |
| 4 | paths 过滤 + classify 汇总 | 待做 |
| 5 | 构建镜像推到 GHCR，按 digest 打 tag | 待做 |
| 6 | trivy 扫描、cosign 签名 | 待做 |
| 7 | 用 kind 在 runner 里起临时 K8s，部署 + smoke + 回滚 | 待做 |
| 8 | Dependabot、auto-merge、定时任务 | 待做 |

## 第 1、2 步说明

`ci.yml` 里有三个 job：

- `test`：用 matrix 在 Go `stable` 和 `oldstable` 两个版本上各跑一遍 `go vet` 和 `go test -race`，覆盖率写到运行页面的 Summary。
- `lint`：golangci-lint。
- `ci-ok`：`needs: [test, lint]` 加 `if: always()`，只要有一个依赖不是 `success` 就失败。

分支保护只要求 `ci-ok` 一个检查。以后增加或删除 job，只需要改 `ci-ok` 的 `needs`，不用改仓库设置。

试一下检查是否生效：开一个分支，把 `Add` 改成 `return a - b`，提 PR，观察 `test` 变红、`ci-ok` 变红、合并按钮被禁用。
