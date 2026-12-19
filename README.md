# tama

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

Running `tama` lists open tasks. Lower priority numbers come first (default
100), with newer tasks first on ties. Use `tama help` or `tama new --help`
for command details. Use `--` before a title that starts with a dash.

Task commands search upward for the nearest `tasks/`, stopping at the Git
root if present. tama never stages or commits files. Include `tasks/` in
version control if you want to share the tasks.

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

## Scripts

`new` and `show` always emit plain paths and original Markdown respectively.
Colors are enabled only on terminal streams. Set `NO_COLOR=1` to disable them.
Exit codes are 0 for success, 1 for execution errors and 2 for invalid usage.
If a task is damaged, `ls` prints valid matches, reports errors on stderr and
exits with 1.

## Upgrade or uninstall

Run `make install` again with the same prefix to upgrade. Keep
`share/tama/install.manifest` under that prefix. It identifies the installed
executable. The installer refuses to overwrite an unverified file.

Run the installed `tama uninstall`, review the absolute paths and type `y`.
Use `tama uninstall --yes` for unattended removal. Both forms verify the
installation. A build or copied binary cannot uninstall another copy.
Task stores, attachments, shell configuration and unrelated files are kept.

## Development

Run `make test` for the release build and `make test-debug` for AddressSanitizer
and UndefinedBehaviorSanitizer. Tests use temporary directories and the
`script` utility (util-linux on Linux) for terminal checks. Use `make clean`
before changing compilers.

## License

[MIT](LICENSE)
