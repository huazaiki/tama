#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir tasks
"$tama" new -p 5 --id -t bug Example >out
set -- tasks/*/TASK.md
test "$#" = 1
id=$(basename "$(dirname "$1")")
printf '%s\n' "$id" | diff -u - out
"$tama" show "$id" >shown
printf '# Example\n\n- STATUS: OPEN\n- PRIORITY: 5\n- TAGS: bug\n' | diff -u - shown
"$tama" new --id Pipe | cat >out
check_id() {
    grep -Ex '[0-9]{8}-[0-9]{6}' out >expected
    test "$(wc -l <expected)" -eq 1
    diff -u expected out
    "$tama" show "$(cat out)" | grep -qx "# $1"
}
check_id Pipe
export tama
command='"$tama" new --id Terminal; echo $? >status'
case $(uname) in
    Darwin) script -q /dev/null sh -c "$command" </dev/null >tty ;;
    Linux) script -q -c "$command" /dev/null </dev/null >tty ;;
esac
test "$(cat status)" = 0
# macOS script can echo EOF as ^D followed by two backspaces.
sed "s@^\^D$(printf '\b\b')@@" tty | tr -d '\r' >out
check_id Terminal
path=$("$tama" new -- --id)
grep -qx '# --id' "$path"
status=0
"$tama" new --id >out 2>err || status=$?
test "$status" = 2
test ! -s out
test -s err
status=0
"$tama" new --id Feedback >&- 2>err || status=$?
test "$status" = 1
grep -Eiq 'completed|succeeded' err
set -- tasks/*/TASK.md
test "$#" = 5
feedback=$(grep -lx '# Feedback' "$@")
grep -Fq "$feedback" err
"$tama" new --help | grep -q -- '--id'
echo "PASS: new --id output and diagnostics"
