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
printf '\000data\377\r\n' >attachment
cp attachment "$dir/attachment"
test "$("$tama" close "$id")" = 'Close Successfully.'
document CLOSED | cmp - "$file"
touch -t 200001010000 "$file"
touch -r "$file" stamp
test "$("$tama" close "$id")" = 'Task is already closed.'
test ! "$file" -nt stamp
test ! stamp -nt "$file"
document CLOSED | cmp - "$file"
cmp attachment "$dir/attachment"
test "$("$tama" open -- "$id")" = 'Open Successfully.'
test "$("$tama" open "$id")" = 'Task is already open.'
document OPEN | cmp - "$file"
cmp attachment "$dir/attachment"
# The same HUID in an outer store must remain untouched.
mkdir -p "sub/tasks/$id" sub/src
(
    cd sub/src
    inner=../tasks/$id/TASK.md
    extended() {
        printf '# Future\n\n- X: a\n- PRIORITY: 0002\n- STATUS: %s\n- TAGS:\n- X: b: c\n\n正文\n- STATUS: OPEN\n' "$1"
    }
    extended OPEN >"$inner"
    "$tama" ls --ids >ids
    printf '%s\n' "$id" | cmp - ids
    "$tama" show "$id" >shown
    extended OPEN | cmp - shown
    "$tama" close "$inner"
    extended CLOSED | cmp - "$inner"
    "$tama" open "$id"
    extended OPEN | cmp - "$inner"
)
document OPEN | cmp - "$file"
echo bad >"$file"
status=0
"$tama" close "$id" >out 2>err || status=$?
test "$status" = 1 && test -s err && test ! -s out || exit 1
echo bad | cmp - "$file"
echo "PASS: status changes, preservation and idempotence"
