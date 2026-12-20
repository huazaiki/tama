# tama

[English](README.md) | [简体中文](README.zh-CN.md)

tama 是一款面向 macOS 和 Linux 的轻量级命令行任务管理工具。每个任务都是
项目中的一个 Markdown 文件。你可以用惯常的编辑器编辑任务，将附件与任务放在
一起，并随代码一同提交。它不需要服务器或数据库。

尚未安装？请先看[安装](#安装)。构建、调试和发布步骤见[开发指南](DEVELOPMENT.zh-CN.md)。

## 记录并完成第一个任务

在项目目录中用同一个 Shell 运行以下命令。`init` 会创建 `tasks/` 和一个简短的
README，可安全地重复执行。`new` 返回任务文档的相对路径，这里把它保存在
`task` 中，供后续命令使用。

```sh
tama init
task=$(tama new -p 10 -t bug -t auth 修复登录)
echo "$task"
tama show "$task"
tama ls
tama close "$task"
tama ls --closed
tama open "$task"
tama ls
```

`show` 会显示原始 Markdown。关闭后，任务会从默认列表移到已关闭列表。
重新打开后，最后一次 `ls` 会再次列出它。

如果路径为 `tasks/20261218-154230/TASK.md`，目录名 `20261218-154230`
就是按 UTC 创建时间生成的完整任务 ID（HUID）。下文的 ID 和日期请替换为实际值。

## 查看和筛选任务

创建时用 `-p 10` 设置优先级，用 `-t` 添加标签。标题以连字符开头时，在标题前加上 `--`。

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

```sh
tama ls --all -t bug --tag auth
```

每个 `-t` 或 `--tag` 筛选条件都要求标签完全匹配，并且区分大小写。上面的
示例会列出同时带有这两个标签的开放和已关闭任务。

使用 `tama ls --search "修复登录" -t bug` 可以查找标题中包含 `修复登录`
且带有 `bug` 标签的开放任务。搜索区分大小写，空格和标点按字面匹配。缺少
搜索文本或文本为空时，退出码为 2。

## 命令帮助与 Shell 补全

运行 `tama --help` 查看命令列表。用 `tama new --help` 或 `tama new -h` 查看子命令参数。

在源码根目录根据当前 Shell 执行以下命令，为本次会话启用补全。

- [Bash](completions/bash.md) — 运行 `source completions/tama.bash`。
- [Zsh](completions/zsh.md) — 运行 `fpath=("$PWD/completions" $fpath)`，
  再依次运行 `autoload -Uz compinit` 和 `compinit -D`。
- [Fish](completions/fish.md) — 运行 `source completions/tama.fish`。

回到项目目录，输入 `tama show `（保留末尾的空格），按 Tab 补全任务 ID。
`edit`、`open` 和 `close` 也支持补全，候选项中包括已关闭的任务。

## 编辑任务

任务命令会向上查找最近的 `tasks/`；如果存在 Git 仓库，则在 Git 根目录停止
查找。tama 从不暂存或提交文件。如需共享任务，请将 `tasks/` 纳入版本控制。

`show`、`edit`、`close` 和 `open` 接受完整 HUID、当前任务库中的任务目录或其中的
`TASK.md` 文件。路径可以是相对路径或绝对路径，但路径中的每一级和目标都必须是
真实目录或文件。符号链接（包括 macOS 上的 `/tmp` 等系统别名）会被拒绝。若项目
位于这类别名下，需要绝对路径时请使用 `pwd -P` 得到的物理路径。

```sh
tama show 20261218-154230
tama edit tasks/20261218-154230/TASK.md
```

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
tama ls --json -t bug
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

## 安装

在源码根目录运行以下命令。构建依赖和自定义安装位置见[开发指南](DEVELOPMENT.zh-CN.md)。

```sh
make install
export PATH="$HOME/.local/bin:$PATH"
tama --version
```

## 升级或卸载

使用相同的安装前缀再次运行 `make install` 即可升级。请保留该前缀下的
`share/tama/install.manifest`，它用于识别已安装的可执行文件。安装程序会拒绝
覆盖无法验证的文件。

运行已安装的 `tama uninstall`，检查程序显示的绝对路径后输入 `y`。无人值守
卸载可使用 `tama uninstall --yes`。这两种方式都会验证安装。从构建目录运行或
手动复制的可执行文件无法卸载其他安装副本。任务库、附件、Shell 配置及无关
文件都会保留。卸载后回到项目目录，用 `cat "$task"` 和 `ls "$(dirname "$task")"`
检查保留的文档和附件。

## v1.x 兼容承诺

[变更日志](CHANGELOG.zh-CN.md) | [v1.0.0 发布说明](docs/releases/v1.0.0.zh-CN.md)

v1.x 的新旧客户端可以双向共用任务库。任务路径 `tasks/<HUID>/TASK.md`、
UTC 格式的 `YYYYMMDD-HHMMSS` 标识与核心属性语义保持稳定。更新状态会保留
未知属性、换行符和附件。可验证的 v1.x 安装支持在相同前缀下升级或降级到其他 v1.x 版本。

公开命令、选项、筛选、排序、退出码及脚本输出保持兼容，包括重定向列表和
补全协议。请忽略新增的 JSON 字段。终端布局和诊断措辞可能调整。

## 许可证

[MIT](LICENSE)
