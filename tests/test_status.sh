#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
id=20261218-154230
dir=tasks/$id
file=$dir/TASK.md
mkdir -p "$dir"
document() {
    printf '# 中文\r\n\r\n- TAGS: a a\r\n- X: a\r\n- STATUS :\t%s  \r\n- PRIORITY: 01\r\n\r\n- STATUS: OPEN' "$1"
}
document OPEN >"$file"
echo data >"$dir/attachment"
test "$("$tama" close "$id")" = 'Close Successfully.'
document CLOSED | cmp - "$file"
touch -t 200001010000 "$file"
touch -r "$file" stamp
test "$("$tama" close "$id")" = 'Task is already closed.'
test ! "$file" -nt stamp
test "$("$tama" open -- "$id")" = 'Open Successfully.'
test "$("$tama" open "$id")" = 'Task is already open.'
document OPEN | cmp - "$file"
test "$(cat "$dir/attachment")" = data
echo bad >"$file"
status=0
"$tama" close "$id" >out 2>err || status=$?
test "$status" = 1 && test -s err && test ! -s out || exit 1
echo bad | cmp - "$file"
echo "PASS: status changes, preservation and idempotence"
