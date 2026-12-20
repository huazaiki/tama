#!/bin/sh
set -eu
. ./tools/checksum.sh
version=$(build/tama --version)
version=${version#tama }
name=tama-$version
tmp=$(mktemp -d build/dist.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
root=$tmp/$name
mkdir -p "$root/src" "$root/tools" "$root/tests" "$root/resources" "$root/docs/releases"
cp Makefile LICENSE README.md README.zh-CN.md DEVELOPMENT.md DEVELOPMENT.zh-CN.md \
    CHANGELOG.md CHANGELOG.zh-CN.md "$root/"
cp "docs/releases/v$version.md" "docs/releases/v$version.zh-CN.md" "$root/docs/releases/"
cp src/*.c src/*.h "$root/src/"
cp tools/*.c tools/*.sh tools/check-docs.py "$root/tools/"
cp tests/*.sh "$root/tests/"
cp resources/README.md "$root/resources/"
if [ -d completions ]; then
    cp -R completions "$root/"
fi
(
    cd "$tmp"
    COPYFILE_DISABLE=1 tar -czf "$name.tar.gz" "$name"
    archive_checksum "$name.tar.gz" > "$name.tar.gz.sha256"
)
mv "$tmp/$name.tar.gz" "$tmp/$name.tar.gz.sha256" build/
