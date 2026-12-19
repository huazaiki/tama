#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir .git
"$tama" help >help 2>err
test ! -s err
"$tama" --help >out
cmp help out
for cmd in init new ls show edit open close uninstall; do
    grep -w "$cmd" help >/dev/null
    "$tama" "$cmd" -h >short 2>err
    test ! -s err
    "$tama" "$cmd" --help >long
    cmp long short
    grep -F "Usage: tama $cmd" long >/dev/null
done
"$tama" new --help | grep -q -- '--priority'
"$tama" ls -h | grep -q -- "--ids"
"$tama" ls -h | grep -q -- "--search TEXT"
"$tama" ls -h | grep -q -- "--tag TAG"
"$tama" ls -h | grep -q -- '--closed'
"$tama" ls --help >list
grep -Fq '[DATE]' list
grep -Fq 'UTC' list
grep -Fq 'tama ls 1219' list
test ! -e tasks
reject() {
    expected=$1
    shift
    status=0
    "$tama" "$@" >out 2>err || status=$?
    test "$status" = "$expected"
    test ! -s out
    test -s err
}
reject 1 ls
grep -F 'tama init' err >/dev/null
reject 2 unknown
grep -F unknown err >/dev/null
reject 2 init extra
reject 2 show 123
grep -F HUID err >/dev/null
reject 2 ls -a -c
reject 2 new -p bad title
test ! -e tasks
"$tama" init >/dev/null
path=$("$tama" new -- --help)
grep -qx '# --help' "$path"
status=0
"$tama" --help >&- 2>err || status=$?
test "$status" = 1
grep -F stdout err >/dev/null
for cmd in open close; do
    "$tama" "$cmd" --help | grep -Fq "TASK.md"
done
echo "PASS: help, diagnostics and exit codes"
