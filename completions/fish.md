# Fish 任务补全

确保当前版本的 `tama` 在 PATH 中。在源码包根目录的 Fish 会话运行
`source completions/tama.fish` 即可临时启用。需要长期使用时，可自行将
`tama.fish` 放到 `$__fish_config_dir/completions/` 目录并重新启动 Fish。
安装程序不会修改 Fish 配置。

在任务库或其子目录中运行 `complete -C 'tama show '`，每行应显示完整
HUID 和标题，包括已关闭任务。输入 `tama edit ` 和一段唯一的 HUID 前缀，
按 Tab，确认只补入完整 HUID，再按 Ctrl+C 取消。也可用 `show`、`open`
和 `close` 验证。补全只读取最近的任务库，空库或找不到任务库时没有候选。
