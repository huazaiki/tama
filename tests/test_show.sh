#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
id=20261218-154230
mkdir -p "tasks/$id" sub
printf '# 中文\r\n\r\n- TAGS:\r\n- X: a\r\n- X: b\r\n- PRIORITY: 0\r\n- STATUS: OPEN\r\n\r\n- STATUS: CLOSED' >"tasks/$id/TASK.md"
cd sub
"$tama" show "$id" >out
cmp out "../tasks/$id/TASK.md"
reject() {
    status=0
    "$tama" show "$2" >out 2>err || status=$?
    test "$status" = "$1"
    test ! -s out
    test -s err
}
reject 2 20261218
reject 1 20261218-154231
file="../tasks/$id/TASK.md"
"$tama" show "$file" >out
cmp out "$file"
for fields in 'STATUS: open' 'STATUS: OPEN\n- STATUS: CLOSED' 'Other: x' 'PRIORITY: -1'; do
    printf '# Bad\n\n- TAGS:\n- PRIORITY: 5\n- %b\n' "$fields" >"$file"
    reject 1 "$id"
done
mv "$file" original
ln -s "$PWD/original" "$file"
reject 1 "$id"
echo "PASS: show validation and byte preservation"
