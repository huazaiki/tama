# Bash 任务补全

确认当前 Bash 能从 PATH 找到支持 `tama ls --completion` 的 tama。在源码包根目录执行以下命令，仅对当前会话生效。

```bash
source completions/tama.bash
complete -p tama
```

如需长期启用，可自行在加载的 Bash 启动文件中用绝对路径 source 该脚本。

在任务库的子目录输入 `tama show `（末尾有空格），按 Tab 查看最近任务库中的 HUID 和标题，包括已关闭任务。输入更多数字缩小范围，再按 Tab。多个匹配项会补齐公共前缀，唯一匹配时只插入完整 HUID。Bash 展示标题后会重印光标前的命令，若需重绘提示符可按 Ctrl-L。

对 `edit`、`open`、`close` 同样操作，按 Ctrl-C 取消即可。验证补全时无需按回车。空库或找不到任务库时没有候选。
