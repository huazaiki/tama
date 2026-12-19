# tama

[English](README.md) | [简体中文](README.zh-CN.md)

tama 是一款面向 macOS 和 Linux 的轻量级命令行任务管理工具。每个任务都是
项目中的一个 Markdown 文件。你可以用惯常的编辑器编辑任务，将附件与任务放在
一起，并随代码一同提交。它不需要服务器或数据库。

## 构建与安装

需要使用 C17 编译器、GNU Make 和标准 POSIX 工具。在 macOS 上，Xcode Command
Line Tools 提供了所需的构建工具；在 Linux 上可以使用 GCC 或 Clang。

```sh
make
./build/tama --version
make install
```

也可以直接运行 `build/tama`，安装并非必需。默认安装位置为
`$HOME/.local/bin/tama`。如有需要，可将该目录加入 Shell 的搜索路径：

```sh
export PATH="$HOME/.local/bin:$PATH"
```

如需安装到其他位置，请运行 `make install PREFIX="$HOME/tools"`，并将
`$HOME/tools/bin` 加入 `PATH`。安装程序不会修改 Shell 配置。

## 开始使用

```sh
tama init
tama new -p 10 -t bug -t auth 修复登录
tama ls
```

`init` 会创建 `tasks/` 和一个简短的 README，可安全地重复执行。
`new` 会输出相对于当前目录的任务路径，例如：

```text
tasks/20261218-154230/TASK.md
```

目录名即任务的完整 ID（HUID），根据 UTC 创建时间生成。请将示例中的 ID
替换为实际值：

```sh
tama show 20261218-154230
tama edit 20261218-154230
tama close 20261218-154230
tama ls --closed
tama open 20261218-154230
tama ls --all
```

直接运行 `tama` 或 `tama ls` 会列出开放任务。终端以任务库的相对路径为树根，
按 UTC 日期从新到旧分组。同一天内优先级数值越小越靠前（默认为 100），
优先级相同时较新的任务排在前面。`NO_COLOR=1` 只关闭 ANSI 颜色，保留树形布局。

```text
tasks/
└── 2026-12-18
    └── 15:42:30 OPEN [P:10] [bug,auth] 修复登录
```

`tama ls [DATE]` 可在选项前后接受一个由 1 至 8 位 ASCII 数字组成的日期片段，
只匹配 HUID 的 UTC 日期 `YYYYMMDD` 中的连续数字。例如，`tama ls 1219` 查找
日期含有 `1219` 的开放任务，`tama ls -a 20261218 -t bug` 也包含当天已关闭的
bug。所有筛选条件必须同时满足，无匹配时不显示树。

管道和重定向保留带相对路径和行号的无色单行格式。单行列表、`--ids` 和
`--json` 跨日期按优先级数值升序、HUID 降序排列。后两种格式在终端中同样
支持日期筛选并保留原格式。`--completion` 只能单独使用。

运行 `tama help` 或 `tama new --help` 可查看命令
详情。标题以连字符开头时，请在其前面加上 `--`。

任务命令会向上查找最近的 `tasks/`；如果存在 Git 仓库，则在 Git 根目录停止
查找。tama 从不暂存或提交文件。如需共享任务，请将 `tasks/` 纳入版本控制。

`show`、`edit`、`close` 和 `open` 也接受当前任务库中的任务目录或其中的
`TASK.md` 文件，路径可以是相对路径或绝对路径。

```sh
tama show tasks/20261218-154230/
tama edit tasks/20261218-154230/TASK.md
tama ls --all -t bug --tag auth
```

每个 `-t` 或 `--tag` 筛选条件都要求标签完全匹配，并且区分大小写。最后一个
示例会列出同时带有这两个标签的开放和已关闭任务。

使用 `tama ls --search "Fix login" -t bug` 可以查找标题中包含 `Fix login`
且带有 `bug` 标签的开放任务。搜索区分大小写，空格和标点按字面匹配。缺少
搜索文本或文本为空时，退出码为 2。

## Shell 补全

配置方法见 [Bash](completions/bash.md)、[Zsh](completions/zsh.md) 和
[Fish](completions/fish.md) 补全说明。补全功能可在 `show`、`edit`、`open`
或 `close` 后补全任务 ID，候选项中也包括已关闭的任务。

## 编辑任务

```markdown
# 修复登录

- STATUS: OPEN
- PRIORITY: 10
- TAGS: bug,auth

复现步骤和[截图](login.png)。
```

标题须保持在一行内。标题、属性列表和正文之间用空行分隔。三个核心属性必须
各出现一次。`STATUS` 只接受 `OPEN` 或 `CLOSED`，`PRIORITY` 必须是非负整数，
`TAGS` 可以为空。允许使用额外的属性。附件应存放在任务目录中。

`edit` 依次使用 `TAMA_EDITOR`、`EDITOR`，两者均未设置时使用 `vi`。编辑器
命令可以带参数，例如 `TAMA_EDITOR="code --wait"`。文档格式无效时，可以使用
`edit` 进行修复。`open` 和 `close` 会保留正文及原有排版。如果更新期间有其他
编辑器修改了文件，请先检查内容再重试。任务库、任务目录和任务文档都不能是
符号链接。

如果缺少核心属性，tama 会列出缺失的属性名。属性值无效或核心属性重复时，
错误信息会包含行号；属性重复时还会报告首次出现的位置。

`open` 和 `close` 会说明状态是否发生了变化。重复请求当前状态即使是只读文档
也会成功。如需改变只读文档的状态，请先恢复其写权限。

## 脚本

默认情况下，`new` 输出文档路径。使用 `new --id` 可以获取完整 HUID。使用
`ls --ids` 可按常规列表顺序每行输出一个 HUID。

```sh
id=$(tama new --id -t bug Fix logout) && tama show "$id"
tama ls --ids -t bug
```

`tama ls --json` 会遵循相同的筛选和排序规则，输出 JSON 数组。数组中的每个
对象包含字符串字段 `id`、`title`、`status`、`priority`（保留所有十进制位）、
`path`（相对于当前目录）以及字符串数组 `tags`。无效的 UTF-8 字节会替换为
U+FFFD。没有匹配项时输出 `[]`。如果某个任务已损坏，tama 仍会输出其余有效
匹配项，将错误信息写入标准错误，并返回状态码 1。`--json`、`--ids` 和
`--completion` 只能选择一个。

`show` 会输出原始 Markdown。Shell 脚本也可以单独运行 `tama ls --completion`，
读取全部任务；每行包含由制表符分隔的 HUID 和标题。只有输出到终端时才启用
颜色。设置 `NO_COLOR=1` 可关闭颜色。退出码 0 表示成功，1 表示执行错误，
2 表示用法无效。如果有任务损坏，`ls` 会输出有效匹配项，将错误信息写入标准
错误，并返回 1。

如果 `new`、`open` 或 `close` 完成写入后向标准输出写入失败，tama 会返回 1，
并将任务路径写入标准错误。重试前请先检查该路径，以免重复创建任务。

## 升级或卸载

使用相同的安装前缀再次运行 `make install` 即可升级。请保留该前缀下的
`share/tama/install.manifest`，它用于识别已安装的可执行文件。安装程序会拒绝
覆盖无法验证的文件。

运行已安装的 `tama uninstall`，检查程序显示的绝对路径后输入 `y`。无人值守
卸载可使用 `tama uninstall --yes`。这两种方式都会验证安装。从构建目录运行或
手动复制的可执行文件无法卸载其他安装副本。任务库、附件、Shell 配置及无关
文件都会保留。

## 开发

运行 `make check` 会编译 Release 和 Debug 两个版本及安装程序，执行静态分析，
然后运行两个版本的测试。在 macOS 上需要 GNU Make 和 Xcode Command Line
Tools；在 Linux 上需要 GCC 14 及 sanitizer 运行时。macOS 使用
`clang --analyze`，Linux 使用 `gcc -fanalyzer` 进行静态分析。
运行 `sh tools/test-check.sh` 可验证干净构建和失败报告。

运行 `make test` 会测试 Release 版本，运行 `make test-debug` 会测试启用了
AddressSanitizer 和 UndefinedBehaviorSanitizer 的 Debug 版本。JSON 测试需要
Python 3，但运行 tama 本身不需要 Python。测试使用临时目录和 `script` 工具
（Linux 上由 util-linux 提供）进行终端检查。更换编译器前请先运行
`make clean`。

## 源码发布包

运行 `make dist` 会生成 `build/tama-0.3.0.tar.gz` 及其旁边的 `.sha256` 文件。
运行 `make dist-check` 可在不重新构建的情况下校验现有归档。该检查会验证
校验和，拒绝包含 `build/` 目录的归档，并在临时目录中运行两套测试。

如需校验其他位置中受信任的副本，请将校验和文件与该副本放在同一目录，然后
运行 `make dist-check DIST_ARCHIVE=/path/to/tama-0.3.0.tar.gz`。该检查会执行
归档中的代码。

## 许可证

[MIT](LICENSE)
