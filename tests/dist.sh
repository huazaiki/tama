#!/bin/sh
set -eu
make dist
make dist
version=$(build/tama --version)
name=tama-${version#tama }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd build
if command -v sha256sum >/dev/null; then
    sha256sum -c "$name.tar.gz.sha256"
else
    shasum -a 256 -c "$name.tar.gz.sha256"
fi
tar -xzf "$name.tar.gz" -C "$tmp"
cd "$tmp/$name"
test ! -e build
test ! -e tasks
test -f LICENSE
test -f README.md
test -f README.zh-CN.md
make test
