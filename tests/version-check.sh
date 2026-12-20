#!/bin/sh
# Run after make dist. Change only isolated copies of the release artifacts.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
checker=$PWD/tools/version-check.sh
tar -xzf "$1" -C "$tmp"
cd "$tmp/tama-1.0.0"
prefix=$tmp/prefix
make install PREFIX="$prefix"
check() {
    sh "$checker" 1.0.0 "$prefix"
}
reject() {
    if check >"$tmp/log" 2>&1 || ! grep -F "$1" "$tmp/log"; then
        cat "$tmp/log" >&2
        exit 1
    fi
}

for guide in DEVELOPMENT.md DEVELOPMENT.zh-CN.md; do
    cp "$guide" "$tmp/original"
    sed 's|build/tama-1.0.0|build/tama-0.3.0|' "$tmp/original" >"$guide"
    reject "$guide"
    sed 's|/path/to/tama-1.0.0|/path/to/tama-0.3.0|' "$tmp/original" >"$guide"
    reject "$guide"
    sed '/^## /s/v1\.0\.0/v0.3.0/' "$tmp/original" >"$guide"
    reject "$guide"
    sed 's/`v1\.0\.0`/`v0.3.0`/' "$tmp/original" >"$guide"
    reject "$guide"
    sed 's|sh tests/release-check.sh /path/to/tama-1.0.0|sh tests/release-check.sh /path/to/tama-0.3.0|' "$tmp/original" >"$guide"
    reject "$guide"
    cp "$tmp/original" "$guide"
    echo 'Upgrade from `v0.3.0`.' >>"$guide"
    printf '
`make dist-check DIST_ARCHIVE=/path/to/tama-1.0.0.tar.gz CC=cc`
' >>"$guide"
    check
done
check

manifest=$prefix/share/tama/install.manifest
cp "$manifest" "$tmp/original"
sed 's/^version=.*/version=0.3.0/' "$tmp/original" >"$manifest"
reject install.manifest
cp "$tmp/original" "$manifest"

# Build a real executable reporting a different version in the temporary tree.
mv build/tama "$tmp/current"
sed 's/"1\.0\.0"/"0.3.0"/' src/install.h >"$tmp/older"
cp "$tmp/older" src/install.h
make
reject build/tama
cp build/tama "$prefix/bin/tama"
cp "$tmp/current" build/tama
reject "$prefix/bin/tama"
