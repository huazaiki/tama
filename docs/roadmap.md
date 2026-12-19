# tama v0.1.0 开发路线图

**M1 至 M6 已完成** · v0.1.0 源码包已在 macOS arm64（Apple Clang 21）和 Linux arm64（Docker，GCC 14）上分别解压构建。两个平台的 Release 和 Debug 均通过全部 13 组测试，包括临时前缀安装、升级、确认卸载、只读目录回滚和拒绝误删。尚未对外发布。

首版功能范围已冻结，见[产品规格](specification.md)。每个阶段随功能提交对应测试，并让之前阶段的测试继续通过。

| 阶段 | 交付内容 | 验收条件 |
| --- | --- | --- |
| M1 | C17 工程、Makefile、CLI 入口 | `make` 生成 `build/tama`，运行 `./build/tama --version` 输出 `tama 0.1.0`。Debug 和测试入口可用。 |
| M2 | 任务库、内嵌模板、HUID、文档生成 | `init` 可重复执行且保留 README。从子目录执行 `new` 能创建任务并输出可用的相对路径。 |
| M3 | 文档解析、列表、排序、查看 | `ls` 按状态筛选并正确排序，损坏任务不遮蔽有效结果。`show` 原样输出有效文档。 |
| M4 | 状态更新、文件保护、编辑器 | `open` 和 `close` 只改状态且可重复执行。`edit` 能打开格式损坏的文档。验证链接保护和外部修改检测。 |
| M5 | 终端配色、帮助和错误处理 | 验证终端、管道、重定向和 `NO_COLOR` 下的输出，以及帮助文本、错误信息和退出码。 |
| M6 | 安装、升级、卸载、英文 README 和 MIT 许可证 | 在临时前缀验证安装全流程和拒绝误删行为。在 macOS 和 Linux 上验证构建与测试，准备发布 v0.1.0。 |

## 从 M2 开始用 tama 管理自身开发

tama 项目自身的 `tasks/` 纳入 Git，由开发者随源码提交。项目的 `.gitignore` 忽略 `build/`、`.DS_Store`、`*.o` 和 `*.dSYM/`，保留任务目录。

M2 验收后，已在项目根目录用本地构建产物建立[任务库](../tasks/README.md)。以下四项均已登记，重复执行会创建同名任务。

```sh
./build/tama init
./build/tama new Implement Markdown parser
./build/tama new Implement task listing
./build/tama new Support ANSI colors
./build/tama new Implement self-uninstallation
```

M3 起用列表检查剩余工作，M4 起用 `close` 关闭通过验收的任务。日常使用中发现的额外需求先记入任务库，留待首版后评估。
