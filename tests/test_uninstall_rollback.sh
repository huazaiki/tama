#!/bin/sh
set -eu
if [ "$(id -u)" = 0 ]; then
    echo 'root can bypass directory permissions'
    exit 77
fi
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
prefix=$(cd "$tmp" && pwd -P)/local
exe="$prefix/bin/tama"
share="$prefix/share/tama"
manifest="$share/install.manifest"
mkdir -p "$prefix/bin" "$share"
build/installer "$prefix" "$tama" >/dev/null
cp "$manifest" "$tmp/backup"
chmod 555 "$share"
if [ -w "$share" ]; then
    chmod 755 "$share"
    echo 'installation directory remains writable after chmod 555'
    exit 77
fi
result=0
"$exe" uninstall --yes >"$tmp/out" 2>"$tmp/err" || result=$?
chmod 755 "$share"
test "$result" = 1
cmp "$tama" "$exe"
cmp "$tmp/backup" "$manifest"
