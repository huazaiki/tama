# tama 开发指南

[English](DEVELOPMENT.md) | [简体中文](DEVELOPMENT.zh-CN.md) | [返回使用指南](README.zh-CN.md)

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

## 调试

运行 `make debug` 生成带调试符号、关闭优化并启用 AddressSanitizer 和
UndefinedBehaviorSanitizer 的可执行文件。可以直接运行
`./build/debug/tama --help`，或用 `lldb -- ./build/debug/tama --help`
启动调试器，输入 `breakpoint set --name main`，再输入 `run`。

## 测试与静态分析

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

运行 `make dist` 会生成 `build/tama-1.0.0.tar.gz` 及其旁边的 `.sha256` 文件。
运行 `make dist-check` 可在不重新构建的情况下校验现有归档。该检查会验证
校验和，拒绝包含 `build/` 目录的归档，并在临时目录中运行两套测试。

如需校验其他位置中受信任的副本，请将校验和文件与该副本放在同一目录，然后
运行 `make dist-check DIST_ARCHIVE=/path/to/tama-1.0.0.tar.gz`。该检查会执行
归档中的代码。
