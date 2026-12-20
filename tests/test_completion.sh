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
file=$("$tama" new "$(printf 'a\tb\177c\037d\033[31m')")
dir=${file%/*}
"$tama" ls --completion >actual
printf '%s\t已完成\n%s\ta b c d [31m\n' "$closed" "${dir##*/}" | diff -u - actual
"$tama" ls --help | grep -F -- "--completion" >/dev/null
reject_filter() {
    status=0
    "$tama" ls "$@" --completion >out 2>err || status=$?
    test "$status" = 2
    test ! -s out
    test -s err
}
reject_filter --all
reject_filter -c
reject_filter --tag bug
reject_filter --search text
