# 统一本地检查入口

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: ready-for-agent,v0.1.1,build

## 父任务

[落实 tama 首版后改进提案（20261219-111730）](../20261219-111730/TASK.md) · [v0.1.1 规格](../../docs/specification.md#首版后改进提案)

## 交付目标

| 修改前 | 修改后 |
| --- | --- |
| Release 与 Debug 测试分别运行，静态分析没有统一入口。 | 贡献者在本地通过 make check 复现完整检查。 |

## 验收条件

- [x] 从干净目录运行 make check，包含编译检查、静态分析、Release 和 Debug 测试。
- [x] 任一阶段失败时整体返回非零并能识别失败阶段，全部通过时返回 0。
- [x] 在 macOS 和 Linux 验证，说明所需工具，保留原有独立测试入口。

## 阻塞依赖

无，可立即开始。
