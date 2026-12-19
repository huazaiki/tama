# Developing tama

[English](DEVELOPMENT.md) | [简体中文](DEVELOPMENT.zh-CN.md) | [Back to the user guide](README.md)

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

## Debugging

Run `make debug` to build with debug symbols, optimizations disabled,
AddressSanitizer and UndefinedBehaviorSanitizer. Run
`./build/debug/tama --help` directly or start LLDB with
`lldb -- ./build/debug/tama --help`. Enter `breakpoint set --name main`,
then `run` to stop at the entry point.

## Tests and static analysis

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
