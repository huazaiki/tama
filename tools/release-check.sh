#!/bin/sh
# Use the native compiler and shells from the release matrix.
set -eu
trap 'if [ "$?" -ne 0 ]; then echo "SUMMARY [release] FAIL" >&2; fi' EXIT
unset MAKEFLAGS MAKEOVERRIDES MFLAGS MAKEFILES GNUMAKEFLAGS CDPATH PREFIX
unset CPPFLAGS LDFLAGS LDLIBS
if [ "$(id -u)" = 0 ]; then
    echo "Run release-check as a non-root user" >&2
    exit 1
fi

platform=$(uname -s)
arch=$(uname -m)
echo "Platform: $platform $(uname -r) $arch"
case "$platform:$arch" in
    Darwin:arm64)
        CC=clang
        bash_path=/bin/bash
        clang --version | grep '^Apple clang version ' || {
            echo "Apple Clang is required" >&2
            exit 1
        }
        ;;
    Linux:aarch64|Linux:arm64)
        CC=gcc
        bash_path=bash
        gcc --version
        version=$(gcc -dumpfullversion)
        if [ "${version%%.*}" != 14 ]; then
            echo "GCC 14 is required" >&2
            exit 1
        fi
        ;;
    *)
        echo "Unsupported release platform: $platform $arch" >&2
        exit 1
        ;;
esac
export CC CFLAGS=-Werror UBSAN_OPTIONS=halt_on_error=1 ASAN_OPTIONS=halt_on_error=1
for tool in tar python3 script make "$bash_path" zsh; do
    command -v "$tool" >/dev/null || { echo "Missing dependency: $tool" >&2; exit 1; }
done
python3 --version
make --version | grep '^GNU Make '
"$bash_path" --version
zsh --version
if [ "$platform" = Linux ] || command -v fish >/dev/null; then
    fish --version
fi
echo "PASS [release] environment"

sh tools/dist-check.sh release
echo "SUMMARY [release] PASS"
