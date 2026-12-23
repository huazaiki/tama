# tama

[English](README.md) | [简体中文](README.zh-CN.md)

tama is a small command-line task manager for macOS and Linux. Each task is
a Markdown file in your project. Edit it with your usual editor, keep
attachments next to it, and commit the changes with your code. No server or
database is required.

[Install tama](#installation) if needed. For builds, debugging and releases,
see the [developer guide](DEVELOPMENT.md).

## Track your first task

Run these commands in the same shell in your project directory. You can
repeat `init` safely. It creates `tasks/` and a short README. Save the
relative path printed by `new` in `task` to reuse it throughout the example.

```sh
tama init
task=$(tama new -p 10 -t bug -t auth Fix login)
echo "$task"
tama show "$task"
tama ls
tama close "$task"
tama ls --closed
tama open "$task"
tama ls
```

`show` prints the original Markdown. Closing the task moves it from the
default list to the closed list. After reopening it, you'll see it again
in the final list.

If the path is `tasks/20261218-154230/TASK.md`, the directory name
`20261218-154230` is the task's full ID (HUID), derived from its UTC creation
time. Substitute your own ID and date in the examples below.

## List and filter tasks

Use `-p 10` to set priority and `-t` to add tags when creating a task.
Use `--` before a title that starts with a dash.

Running `tama` or `tama ls` lists open tasks. On a terminal, the tree starts
at the relative store path and groups tasks by UTC date, newest day first.
Within each day, lower priority numbers come first (default 100), with newer
tasks first on ties. `NO_COLOR=1` keeps the tree without ANSI colors.

```text
tasks/
└── 2026-12-18
    └── 15:42:30 OPEN [P:10] [bug,auth] Fix login
```

Use `tama ls [DATE]` with one fragment of 1–8 ASCII digits anywhere in the
HUID's UTC `YYYYMMDD` portion. For example, `tama ls 1219` matches dates
containing `1219`, and `tama ls -a 20261218 -t bug` includes closed bugs on
December 18, 2026. The fragment can precede or follow options. All filters
must match. No matches produce no tree.

Pipes and redirection keep the original uncolored rows with relative paths
and line numbers. Flat rows, `--ids` and `--json` sort by priority across all
dates and then by descending HUID. Both flags accept DATE even on terminals.
`--completion` must be used alone.

```sh
tama ls --all -t bug --tag auth
```

Each `-t` or `--tag` filter requires an exact, case-sensitive match. The last
example lists open and closed tasks that have both tags.

Use `tama ls --search "Fix login" -t bug` to find open tasks tagged `bug`
whose titles contain `Fix login`. The search is case-sensitive and treats
spaces and punctuation literally. Missing or empty text returns exit code 2.

## Help and shell completion

Run `tama --help` to list commands. Use `tama new --help` or `tama new -h`
to see options for a specific command.

From the source root, enable completion for the current session in your shell.

- [Bash](completions/bash.md) — run `source completions/tama.bash`.
- [Zsh](completions/zsh.md) — run `fpath=("$PWD/completions" $fpath)`,
  then `autoload -Uz compinit` and `compinit -D`.
- [Fish](completions/fish.md) — run `source completions/tama.fish`.

Back in your project, type `tama show ` with a trailing space and press Tab.
You can also complete a task ID after `edit`, `open` or `close`. Candidates
include closed tasks.

## Edit a task

Task commands search upward for the nearest `tasks/`, stopping at the Git
root if present. tama never stages or commits files. Include `tasks/` in
version control if you want to share the tasks.

The `show`, `edit`, `close` and `open` commands accept a full HUID, a task directory
or its `TASK.md` file in the current store. Paths can be relative or absolute,
but every component and the target must be real files or directories. Symbolic
links, including system aliases such as `/tmp` on macOS, are refused. For an
absolute reference to a project under such an alias, use the physical path
reported by `pwd -P`.

```sh
tama show 20261218-154230
tama edit tasks/20261218-154230/TASK.md
```

```markdown
# Fix login

- STATUS: OPEN
- PRIORITY: 10
- TAGS: bug,auth

Steps to reproduce and [a screenshot](login.png).
```

Keep the title on one line. Separate the title, property list and body with
blank lines. Include each core property exactly once. STATUS accepts OPEN or
CLOSED, PRIORITY is a non-negative integer, and TAGS can be empty. Additional
properties are allowed. Store attachments in the task directory.

`edit` uses `TAMA_EDITOR`, then `EDITOR`, then `vi`. Arguments are supported,
for example `TAMA_EDITOR="code --wait"`. Use `edit` to repair invalid documents.
`open` and `close` preserve the body and formatting. If another editor changes
the file during an update, review it before retrying. Symlinks are refused
for the task store, task directory and document.

If a core property is missing, tama lists the missing names. Invalid values
and duplicate core properties include a line number. For duplicates, tama
also reports the first occurrence.

`open` and `close` report whether the status changed. Repeating a request for
the current status succeeds even on a read-only document. To change its
status, restore write permission first.

## Scripts

By default, `new` prints the document path. Use `new --id` to capture the
full HUID. Use `ls --ids` for one HUID per line in the usual list order.

```sh
id=$(tama new --id -t bug Fix logout) && tama show "$id"
tama ls --ids -t bug
tama ls --json -t bug
```

Use `tama ls --json` with the usual filters and sort order. Each object in
the array contains strings `id`, `title`, `status`, `priority` (all decimal
digits preserved), `path` (relative to the current directory), and a `tags`
array of strings. Invalid UTF-8 bytes become U+FFFD. No matches yield `[]`.
If a task is damaged, tama still prints the valid matches, reports errors
on stderr and exits with status 1. Choose only one of `--json`, `--ids`
and `--completion`.

`show` prints the original Markdown. Shell scripts can run `ls --completion`
alone to read all tasks as one HUID and title per line, separated by a tab.
Colors are enabled only on terminal streams. Set `NO_COLOR=1` to disable them.
Exit codes are 0 for success, 1 for execution errors and 2 for invalid usage.
If a task is damaged, `ls` prints valid matches, reports errors on stderr and
exits with 1.

If writing to stdout fails after `new`, `open` or `close` completes, tama
returns 1 and reports the task path on stderr. Check that path before
retrying to avoid creating a second task.

## Installation

From the source root, run the commands below. For prerequisites and custom
install locations, see the [developer guide](DEVELOPMENT.md).

```sh
make install
export PATH="$HOME/.local/bin:$PATH"
tama --version
```

## Upgrade or uninstall

Run `make install` again with the same prefix to upgrade. Keep
`share/tama/install.manifest` under that prefix. It identifies the installed
executable. The installer refuses to overwrite an unverified file.

Run the installed `tama uninstall`, review the absolute paths and type `y`.
Use `tama uninstall --yes` for unattended removal. Both forms verify the
installation. A build or copied binary cannot uninstall another copy.
Task stores, attachments, shell configuration and unrelated files are kept.
Back in your project, use `cat "$task"` and `ls "$(dirname "$task")"` to
inspect the saved document and its attachments after removal.

## Compatibility in v1.x

[Changelog](CHANGELOG.md) | [v1.0.0 release notes](docs/releases/v1.0.0.md)

All v1.x clients can share a task store in both directions. The path
`tasks/<HUID>/TASK.md`, UTC `YYYYMMDD-HHMMSS` IDs and core properties stay
stable. Status changes preserve unknown properties, line endings and
attachments. You can upgrade or downgrade a verified v1.x installation
within v1.x using the same prefix.

Public commands, options, filters, sort order, exit codes and script outputs
remain compatible, including redirected lists and completion. Ignore new JSON
fields. Terminal layout and diagnostic wording may change.

## License

[MIT](LICENSE)


## 这是huazaiki的一个小修改