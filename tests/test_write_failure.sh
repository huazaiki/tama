#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir tasks

# A restrictive umask must not leave an unreadable HUID directory.
status=0
(umask 0477 && exec "$tama" new private) >out 2>err || status=$?
test "$status" = 1
test ! -s out
test -s err
test -z "$(ls -A tasks)"
"$tama" ls -a >out
test ! -s out

# Force a short write even with elevated privileges. Leave SIGXFSZ at its
# default disposition so the CLI must handle the limit and roll back.
expect_write_failure() {
    status=0
    (ulimit -f 1 && exec "$tama" "$@") >out 2>err || status=$?
    test "$status" = 1
    test ! -s out
    test -s err
}

title=$(printf '%4096s' x | tr ' ' x)
expect_write_failure new "$title"
test -z "$(ls -A tasks)"
echo "PASS: interrupted task creation"

file=$("$tama" new "$title")
cp -p "$file" original
expect_write_failure close "$file"
cmp original "$file"
test ! "$file" -nt original
test ! original -nt "$file"
test "$(ls -A "${file%/*}")" = TASK.md
echo "PASS: interrupted status update"
