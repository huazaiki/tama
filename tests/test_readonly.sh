#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
id=20261218-154230
mkdir -p "tasks/$id"
file=tasks/$id/TASK.md
printf '# Protected\n\n- STATUS: OPEN\n- PRIORITY: 1\n- TAGS: test\n' >"$file"

check_readonly() {
    touch -t 200001010000 "$file"
    cp -p "$file" original
    chmod 0444 "$file"
    status=0
    "$tama" "$1" "$id" >out 2>err || status=$?
    test "$status" = 1
    test -s err
    test ! -s out
    "$tama" "$2" "$id"
    "$tama" ls -a >list
    grep -q "$id" list
    "$tama" show "$id" >shown
    cmp original shown
    TAMA_EDITOR=echo "$tama" edit "$id" >edited
    grep -Fq "$file" edited
    cmp original "$file"
    test ! "$file" -nt original
    test ! original -nt "$file"
    test "$(find "$file" -perm 0444)" = "$file"
    chmod 0644 "$file"
    "$tama" "$1" "$id"
}
check_readonly close open
check_readonly open close
grep -qx -- '- STATUS: OPEN' "$file"
echo "PASS: read-only status protection"
