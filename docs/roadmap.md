# tama 开发路线图

## v0.3.0（尚未发布）

`ls --json` 输出任务摘要数组，`ls --search` 按区分大小写的标题字面子串筛选。两者可与状态和标签筛选组合使用。根据[创建性能测量](new-performance.md)和[旧任务兼容性验证](huid-compatibility.md)，本版保留秒级 UTC HUID 和现有冲突重试机制。

macOS 和 Linux（Docker 镜像 `gcc:14`，用户 `nobody`）均通过 `make check`、`make dist` 和 `make dist-check`。macOS 另已核对源码包 SHA-256 校验和。

## v0.2.0（尚未发布）

`show`、`edit`、`open` 和 `close` 支持当前任务库内的任务目录或文档路径。`ls -t` 按标签精确筛选，重复指定时要求全部匹配。`new --id` 和 `ls --ids` 只输出完整 HUID。源码包附带 Bash、Zsh 和 Fish 的任务补全脚本及[启用说明](../README.md#shell-completion)。

macOS 和 Linux 均通过 `make check` 和 `make dist-check`。Linux 已实测三种 Shell 的补全，macOS 已实测 Bash 和 Zsh。

## v0.1.1（尚未发布）

本版区分写入失败与操作完成后的反馈失败，保护只读任务文档，并为任务属性错误提供更精确的诊断。新增 `make check`、版本化源码包、SHA-256 校验文件和 `make dist-check`。

macOS 和 Linux 均已通过本地检查和源码包独立构建验证，包括 Release、Debug 测试及安装、升级、卸载。按维护者决定，[06 双平台持续集成](../tasks/20261219-112742/TASK.md) 推迟，仍保持开放。

## v0.1.0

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

### 从 M2 开始用 tama 管理自身开发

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
