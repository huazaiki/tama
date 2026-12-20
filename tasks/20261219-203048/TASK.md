# 02 让测试明确报告通过、失败和跳过

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: ready-for-agent,v1.0.0,release

## 父任务

[20261219-202437 准备、验收并在本地发布 tama v1.0.0](../20261219-202437/TASK.md)

## 交付目标

让开发者知道哪些测试真正运行，发布检查可据此判定必测项是否完成。

[正式发布规格](../../docs/specification.md#v100-正式发布规格) · [本项验收依据](../../docs/release-v1.0.0.md#平台与测试结果)

## 验收条件

- [x] 日常测试及完整开发检查按构建分别显示 PASS、FAIL、SKIP 和汇总数量，跳过包含原因，失败返回非零。
- [x] 缺少 Shell 和权限条件不足（含 root 下无法验证的回滚场景）不再静默成功。可选依赖缺失时日常检查允许跳过。
- [x] 用受控场景验证成功、失败、可选跳过及必测跳过可区分。发布模式对失败或必测跳过返回非零，遵循双平台 Shell 矩阵。

## 阻塞依赖

无，可立即开始。

## 验收记录

- 按 `tests/test_*.sh` 脚本计数。脚本返回 77 并向标准输出说明原因时标记为 SKIP。卸载回滚独立计数。发布检查调用 `make check TEST_STRICT=1`，仅允许 macOS 的 Fish 跳过。严格模式的 macOS Bash 用例使用 `/bin/bash`。
- macOS arm64 普通用户运行 `sh tools/test-check.sh` 和 `make check TEST_STRICT=1`，两次 Release、Debug 均各通过 24 项，失败 0 项，跳过 1 项（未安装 Fish）。临时副本注入失败用例后，两组均报告 1 项失败和 1 项通过，整体返回非零。
- `tests/test_report.sh` 在受控 PATH 中验证缺少三种 Shell、模拟 root、两平台必测跳过及失败退出。另在 PATH 中优先放置退出 17 的 Bash 替身，macOS 严格模式仍通过系统 Bash 测试。合入 03 后重跑报告、补全、版本、卸载和回滚专项，6 项通过，1 项跳过（Fish）。
- 以上为开发阶段验证。Linux 的跳过规则通过受控场景验证，候选包的双平台实测由后续任务记录。
