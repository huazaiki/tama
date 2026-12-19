# Zsh 任务补全

在解压后的源码目录中，把以下命令输入当前 Zsh。请先确认 `tama` 已在 PATH 中。

```zsh
fpath=("$PWD/completions" $fpath)
autoload -Uz compinit
compinit -D
```

如需长期启用，请把第一行的目录换成固定绝对路径，放在个人配置中已有的 `compinit` 初始化之前。脚本不会修改配置。

在任务库的子目录输入 `tama show `（保留末尾空格），按 Ctrl-D 列出 HUID 和标题。输入唯一的 HUID 前缀后按 Tab，确认只补全完整 HUID，再按 Ctrl-U 清空命令行。也可用 `edit`、`open`、`close` 验证，无需按回车。候选包含最近任务库中所有状态的任务。
