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
校验和、发布材料和链接，拒绝包含 `tasks/` 或 `build/` 目录的归档，并在临时目录
中核对版本和运行两套测试。

如需校验其他位置中受信任的副本，请将校验和文件与该副本放在同一目录，然后
运行 `make dist-check DIST_ARCHIVE=/path/to/tama-1.0.0.tar.gz`。该检查会执行
归档中的代码。

## v1.0.0 发布验收

请使用普通用户运行。可先用 `make check TEST_STRICT=1` 在本机演练，跳过必测项
会导致检查失败。每套测试分别汇总 PASS、FAIL 和 SKIP 数量。两个平台都需要
Bash 和 Zsh，Linux 还需要 Fish，macOS 可跳过 Fish。编译器及架构要求见
[发布说明](docs/releases/v1.0.0.zh-CN.md)。

从已审查的干净提交打包一次，记录完整提交号和归档 SHA-256。在构建目录外
一起保存归档和校验文件。macOS arm64 使用 Apple Clang（`clang`）和系统 Bash，
Linux arm64 请将 GCC 14（`gcc`）加入 PATH。两个平台都需要 GNU Make、Python 3、
`script`、`tar` 以及 `sha256sum` 或 `shasum`。两个平台使用同一份文件，在对应的
源码目录下分别运行以下命令。

```sh
make release-check DIST_ARCHIVE=/path/to/tama-1.0.0.tar.gz
```

只使用可信归档。该检查会核对环境、版本、校验和、包内文件及文档链接，并在
临时解压目录中验收构建、静态分析和两套测试。编译警告和静态分析告警都会使
检查失败。检查还会验证异常副本被拒绝，并将原归档和校验文件与已验证的输入
逐字节比对。将日志与 SHA-256 另存于 `verification.md`。

修改发布工具时，可运行 `sh tests/release-check.sh /path/to/tama-1.0.0.tar.gz`
验证该入口及失败报告。

此外还需在两个平台分别验证所有受支持的 v0.x 版本升级路径，按两份使用指南
操作并安排独立 Agent 验收。任何失败或必测项跳过都阻止发布。候选内容变更后
须重新打包并重新验收。全部通过后，将 `main` 快进到已验证的提交，在本地创建
附注标签 `v1.0.0`，一起保留原归档、校验文件和验收记录。
