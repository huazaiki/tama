#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir tasks
file=$("$tama" new -p 1 "已完成")
dir=${file%/*}
closed=${dir##*/}
"$tama" close "$closed" >/dev/null
file=$("$tama" new "$(printf 'a\tb\033[31m')")
dir=${file%/*}
"$tama" ls --completion >actual
printf '%s\t已完成\n%s\ta b [31m\n' "$closed" "${dir##*/}" | diff -u - actual
"$tama" ls --help | grep -F -- "--completion" >/dev/null
