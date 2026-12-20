# 04 验证任务库兼容与数据保护

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: ready-for-agent,v1.0.0,release

## 父任务

[20261219-202437 准备、验收并在本地发布 tama v1.0.0](../20261219-202437/TASK.md)

## 交付目标

开发者与 Agent 可共同访问现有任务库，更新状态时只改变目标字段。

[正式发布规格](../../docs/specification.md#v100-正式发布规格) · [本项验收依据](../../docs/specification.md#产品与兼容范围)

## 验收条件

- [x] 用 CLI 验证嵌套任务库与 Git 边界、秒级 UTC HUID、冲突重试及按完整 HUID 和路径寻址。合法旧格式与新增可选属性都可列出、读取和更新。
- [x] 对 LF、CRLF、自定义属性、正文与附件进行字节比对。状态更新只改变目标值，重复更新保留内容与修改时间。
- [x] 验证只读、符号链接、外部修改检测和写入失败保护，不能错误覆盖或留下半写入文档。损坏文档可诊断及手动修复，其他有效任务仍可见。
- [x] 复用已有黑盒用例，补足缺口，修复偏差并记录回归结果，不将已知的并发检查窗口表述为绝对保证。

## 阻塞依赖

无，可立即开始。

## 验收记录

- macOS 上 `make analyze` 通过。Release 与 Debug（ASan、UBSan）分别运行 `tests/test_{diagnostics,edit,init,ls,new,new_id,paths,protection,readonly,show,status,write_failure}.sh`，各 12 项通过，失败与跳过均为 0。
- 在非 UTC 时区按 UTC 起止时间核对并发创建的 HUID。另用 Release 在临时库预占连续 16 秒的 HUID，`new` 三次重试后返回 1，标准输出为空，递归比对原库无差异。
- 覆盖 Git 边界、内外库同 HUID、完整 HUID 与路径、旧格式、重复可选属性、LF 和 CRLF、正文、二进制附件及幂等更新时间。损坏任务由 `edit` 修复后可再次读取与列出。
- 用 `ulimit -f 1` 复现创建与状态更新遭 SIGXFSZ 终止的问题。修复后写入失败返回 1，创建回滚，状态更新保留原文档与修改时间并清理临时文件。
- 只读及链接保护、外部追加与任务目录被替换的回归通过。最后一次核对与原子替换之间仍有并发修改窗口，详见 [ADR 0001](../../docs/adr/0001-personal-git-native-task-store.md)。
