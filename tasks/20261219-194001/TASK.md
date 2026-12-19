# 统一使用 tama --help 查看全局帮助

- STATUS: CLOSED
- PRIORITY: 100
- TAGS: ready-for-agent

见[全局帮助规格](../../docs/specification.md#全局帮助)及[共同验收方式](../../docs/specification.md#使用指南与全局帮助)。

独立任务，无父任务或前置依赖。关联使用指南任务 20261219-194002。

## 验收条件

- 无任务库时，`tama --help` 成功输出英文帮助，不列出 help 子命令。
- 旧 help 命令（含附加参数）和顶层 `-h` 返回 2，标准输出为空，标准错误引导使用 `tama --help`。未知命令和双语使用说明同步更新。
- CLI 黑盒测试覆盖上述行为及无写入副作用，子命令长短帮助、默认列表和输出失败行为保持不变。
