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
| 3 | `needs` 依赖、matrix、artifact 在 job 间传数据 | 已完成（Go 版本 matrix + 覆盖率门禁） |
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

## 覆盖率门禁

main 的必过检查是 `ci-ok` 和 `codecov/patch`。

| 要求 | 由谁检查 | 口径 |
|---|---|---|
| 增量代码覆盖率 ≥ 90% | Codecov 的 `codecov/patch`，配置在 `codecov.yml` | PR 改动的行，按行计算 |
| 整体覆盖率不退化 | `coverage` job，脚本在 `scripts/` | 全部语句，和 PR base 提交比较 |

`coverage` job 的流程：

1. 两个 `test` job 各自跑 head 的覆盖率；在 PR 上再检出 base 提交，用同一个 Go 版本跑一次 base 的覆盖率。
2. 两边的 `coverage.out` 作为 artifact 上传。
3. `coverage` job 等两个 `test` 都结束后下载，`coverage-total.sh` 把同一提交的多份 profile 合并（任一份覆盖到就算覆盖），算出万分比整数。
4. `coverage-gate.sh` 比较 head 和 base，head 更低就失败，结果写进运行页面的 Summary，并汇总进 `ci-ok`。push 到 main 时没有 base，只报告不判定。

Codecov 免费计划没有 project 状态，所以整体覆盖率不退化由这个 job 检查。两个数字口径不同：Codecov 按行，Go 工具按语句，同一份代码可能显示 62.5% 和 68.2%。
