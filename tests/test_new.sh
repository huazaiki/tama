#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
"$tama" init >/dev/null
mkdir -p repo/src/core
touch repo/.git
cd repo
status=0
"$tama" new outside >out 2>err || status=$?
test "$status" = 1
grep -q 'tama init' err
"$tama" init >/dev/null
cd src/core
export TZ=JST-9
start=$(date -u +%Y%m%d-%H%M%S)
"$tama" new 修复 login >a &
pid=$!
"$tama" new 修复 login >b
wait "$pid"
end=$(date -u +%Y%m%d-%H%M%S)
test "$(cat a)" != "$(cat b)"
for result in a b; do
    grep -Eq '^\.\./\.\./tasks/[0-9]{8}-[0-9]{6}/TASK\.md$' "$result"
    awk -F/ -v start="$start" -v end="$end" '{ exit !(start <= $4 && $4 <= end) }' "$result"
    printf '# 修复 login\n\n- STATUS: OPEN\n- PRIORITY: 100\n- TAGS:\n' | diff -u - "$(cat "$result")"
done
ln -s ../../tasks tasks
if "$tama" new linked >out 2>err; then exit 1; fi
test -s err
echo "PASS: boundaries, relative paths, concurrent creation and default document"
