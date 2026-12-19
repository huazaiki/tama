# tama

[English](README.md) | [简体中文](README.zh-CN.md)

tama is a small command-line task manager for macOS and Linux. Each task is
a Markdown file in your project. Edit it with your usual editor, keep
attachments next to it, and commit the changes with your code. No server or
database is required.

## Build and install

Use a C17 compiler, GNU Make, and standard POSIX tools. On macOS, the Xcode
Command Line Tools provide the build tools. On Linux, use GCC or Clang.

```sh
make
./build/tama --version
make install
```

The executable runs directly from `build/tama`. Installation is optional.
The default destination is `$HOME/.local/bin/tama`. If needed, add that
directory to your shell's search path:

```sh
export PATH="$HOME/.local/bin:$PATH"
```

For another location, use `make install PREFIX="$HOME/tools"` and add
`$HOME/tools/bin` to PATH. The installer never edits shell configuration.

## Start a project

```sh
tama init
tama new -p 10 -t bug -t auth Fix login
tama ls
```

`init` creates `tasks/` and a short README. It is safe to repeat.
`new` prints a path relative to the current directory. For example:

```text
tasks/20261218-154230/TASK.md
```

The directory name is the task's full ID (HUID), derived from the UTC creation
time. Substitute your own ID in these examples:

```sh
tama show 20261218-154230
tama edit 20261218-154230
tama close 20261218-154230
tama ls --closed
tama open 20261218-154230
tama ls --all
```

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

Use `tama help` or `tama new --help`
for command details. Use `--` before a title that starts with a dash.

Task commands search upward for the nearest `tasks/`, stopping at the Git
root if present. tama never stages or commits files. Include `tasks/` in
version control if you want to share the tasks.

The `show`, `edit`, `close` and `open` commands also accept a task directory
or its `TASK.md` file in the current store. Paths can be relative or absolute.

```sh
tama show tasks/20261218-154230/
tama edit tasks/20261218-154230/TASK.md
tama ls --all -t bug --tag auth
```

Each `-t` or `--tag` filter requires an exact, case-sensitive match. The last
example lists open and closed tasks that have both tags.

Use `tama ls --search "Fix login" -t bug` to find open tasks tagged `bug`
whose titles contain `Fix login`. The search is case-sensitive and treats
spaces and punctuation literally. Missing or empty text returns exit code 2.

## Shell completion

For setup instructions, see [Bash](completions/bash.md),
[Zsh](completions/zsh.md) or [Fish](completions/fish.md). Complete a task
ID after `show`, `edit`, `open` or `close`. Candidates include closed tasks.

## Edit a task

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

## Upgrade or uninstall

Run `make install` again with the same prefix to upgrade. Keep
`share/tama/install.manifest` under that prefix. It identifies the installed
executable. The installer refuses to overwrite an unverified file.

Run the installed `tama uninstall`, review the absolute paths and type `y`.
Use `tama uninstall --yes` for unattended removal. Both forms verify the
installation. A build or copied binary cannot uninstall another copy.
Task stores, attachments, shell configuration and unrelated files are kept.

## Development

Run `make check` to compile both builds and the installer, run static analysis,
then run Release and Debug tests. Use GNU Make and Xcode Command Line Tools
on macOS or GCC 14 with sanitizer runtimes on Linux. Analysis uses
`clang --analyze` on macOS and `gcc -fanalyzer` on Linux.
Run `sh tools/test-check.sh` to exercise clean builds and failure reporting.

Run `make test` for the release build and `make test-debug` for AddressSanitizer
and UndefinedBehaviorSanitizer. JSON tests require Python 3. Running tama does not require Python.
Tests use temporary directories and the
`script` utility (util-linux on Linux) for terminal checks. Use `make clean`
before changing compilers.

## Source releases

Run `make dist` to create `build/tama-0.3.0.tar.gz` and its adjacent
`.sha256` file. Run `make dist-check` to verify the existing archive
without rebuilding it. The check verifies the checksum, rejects a bundled
`build/` directory and runs both test suites in a temporary directory.

To check a trusted copy elsewhere, keep the checksum file beside it and run
`make dist-check DIST_ARCHIVE=/path/to/tama-0.3.0.tar.gz`. The check runs
code from the archive.

## License

[MIT](LICENSE)
