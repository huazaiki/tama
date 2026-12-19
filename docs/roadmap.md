# tama 开发路线图

## v1.0.0（首次稳定发布，规划中）

以当前 v0.3.0 集成分支的功能为基线，包括日期筛选、终端日期树、双语指南和统一的全局帮助入口。冻结新增用户功能，允许修复缺陷、保护用户数据、消除行为歧义和完成兼容性所需的调整。沿用 [ADR 0001](adr/0001-personal-git-native-task-store.md) 的秒级 UTC HUID 和冲突重试策略。

首次稳定版在本地发布，交付源码包和配套的 SHA-256 校验文件，暂不公开托管。发布准备、双语材料、验收流程、Git 标签和归档要求见[发布验收清单](release-v1.0.0.md)。

任务库双向兼容、旧版升级、安装回退及数据保护要求见 [ADR 0003](adr/0003-v1-task-store-compatibility.md)。CLI 与脚本兼容范围见 [ADR 0004](adr/0004-v1-cli-compatibility.md) 和[产品规格](specification.md#v1x-cli-与脚本兼容契约)。

发布前完成五项工程改进。

- 让测试明确报告通过、失败和跳过。
- 提供统一的 `make release-check` 发布验收入口。
- 检查程序、安装清单、源码包和双语开发指南中的版本是否一致。
- 补充开发约定导航，明确中英文文档的维护规则。
- 整理当前有效的产品规格，保留历史版本的验收记录。

## 稳定版维护策略

从 v1.0.0 开始，按上述兼容承诺判断版本号。补丁版本用于兼容性修复，次版本用于兼容的新增能力。只有确需打破既有承诺且没有可行的兼容方案时，才考虑升级主版本。继续使用 tama 管理缺陷和需求，按需发布，优先维护最新稳定的 v1.x 版本，不承诺固定周期或同时长期维护多个历史分支。

## v1.0.1（计划验证 Agent 批量创建任务）

首次使用两个正式的 v1.x 版本验证 v1.0.0 与 v1.0.1 之间的升级与降级，见[真实版本升级](release-v1.0.0.md#真实版本升级)。

[合成负载测量](new-performance.md)中，六路并发创建的三轮测试共成功 12 次、失败 6 次。维护者在实际使用 Agent 时尚未遇到该问题。计划与维护者一起验证真实工作流，暂不承诺更改 HUID 或重试策略。

1. 选取一次真实的 Agent 拆分任务流程，在临时任务库复现其调用节奏，区分连续创建与并发创建。
2. 记录每次调用的耗时、退出码和诊断，对照预期任务逐项核对 HUID 及任务文档，检查遗漏、重复和误覆盖。
3. 记录复现条件或未复现的范围。如果出现明显等待或重试耗尽，结合[旧任务兼容性验证](huid-compatibility.md)评估改进方案。兼容性修复可进入补丁版，新增批量创建命令等公开能力留给 v1.1.0 或后续次版本评估。

## 后续候选（未排期）

任务属性修改命令、任务库检查、归档、短 ID、子任务与依赖、复杂查询和配置文件留待后续评估。预编译二进制、包管理器分发、Git Hooks 和双平台 CI 均不作为 v1.0.0 发布条件。

## v0.3.0（尚未发布）

`ls --json` 输出任务摘要数组，`ls --search` 按区分大小写的标题字面子串筛选。两者可与状态和标签筛选组合使用。根据[创建性能测量](new-performance.md)和[旧任务兼容性验证](huid-compatibility.md)，本版保留秒级 UTC HUID 和现有冲突重试机制。

macOS 和 Linux（Docker 镜像 `gcc:14`，用户 `nobody`）均通过 `make check`、`make dist` 和 `make dist-check`。macOS 另已核对源码包 SHA-256 校验和。

## v0.2.0（尚未发布）

`show`、`edit`、`open` 和 `close` 支持当前任务库内的任务目录或文档路径。`ls -t` 按标签精确筛选，重复指定时要求全部匹配。`new --id` 和 `ls --ids` 只输出完整 HUID。源码包附带 Bash、Zsh 和 Fish 的任务补全脚本及[启用说明](../README.md#help-and-shell-completion)。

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
