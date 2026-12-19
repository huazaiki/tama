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
check_link() {
    test -f "$2" && grep -Fq "]($2)" "$1" || {
        echo "Missing guide link or target: $1 -> $2" >&2
        exit 1
    }
}

check_link README.md README.zh-CN.md
check_link README.zh-CN.md README.md
check_link DEVELOPMENT.md DEVELOPMENT.zh-CN.md
check_link DEVELOPMENT.zh-CN.md DEVELOPMENT.md
for lang in '' .zh-CN; do
    check_link "README$lang.md" "DEVELOPMENT$lang.md"
    check_link "DEVELOPMENT$lang.md" "README$lang.md"
    grep -Fq 'tama --help' "README$lang.md"
    if grep -F 'tama help' "README$lang.md"; then
        echo "Obsolete help command in README$lang.md" >&2
        exit 1
    fi
done
make test
