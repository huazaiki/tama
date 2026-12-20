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

Run `make dist` to create `build/tama-1.0.0.tar.gz` and its adjacent
`.sha256` file. Run `make dist-check` to verify the existing archive
without rebuilding it. The check verifies the checksum,
release materials and links, rejects bundled `tasks/` or `build/` directories,
checks versions and runs both suites in a temporary directory.

To check a trusted copy elsewhere, keep the checksum file beside it and run
`make dist-check DIST_ARCHIVE=/path/to/tama-1.0.0.tar.gz`. The check runs
code from the archive.

## Verifying v1.0.0 for release

Run as an ordinary user. For a local rehearsal, `make check TEST_STRICT=1`
treats required skips as failures. Each suite reports PASS, FAIL and SKIP
counts. Install Bash and Zsh on both platforms and Fish on Linux. Fish is
optional on macOS. See the [release notes](docs/releases/v1.0.0.md) for
the compiler and architecture matrix.

Package a clean, reviewed commit once. Record its full commit ID and the
archive SHA-256. Keep the archive and checksum together outside the build
directory and use those same files on both platforms. On macOS arm64, use
Apple Clang (`clang`) and the system Bash. On Linux arm64, put GCC 14
(`gcc`) on PATH. Both hosts need GNU Make, Python 3, `script`, `tar` and
either `sha256sum` or `shasum`. Run this on each host from the matching
source tree.

```sh
make release-check DIST_ARCHIVE=/path/to/tama-1.0.0.tar.gz
```

Use only trusted archives. This check verifies the environment, versions,
checksum, contents and document links before accepting the build, analysis
and both test suites from a temporary extraction. Compiler warnings and
static analysis findings fail the check. It also tests rejection of bad
copies and compares the original archive and checksum with the verified
inputs. Save the log and SHA-256 in a separate `verification.md`.

Use `sh tests/release-check.sh /path/to/tama-1.0.0.tar.gz` to exercise
the entry point and failure reporting when changing release tooling.

Check upgrades from each supported v0.x version on both systems and walk
through both user guides and an independent agent workflow. Any failure or required skip blocks release. If the candidate
changes, repeat acceptance with a new archive. After acceptance, fast-forward
`main` to the verified commit, create the annotated tag `v1.0.0` locally and
retain the original archive, checksum and report together.
