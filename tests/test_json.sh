#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/tasks/20261218-154230" "$tmp/sub"
cd "$tmp/sub"
printf '# 修复 "A"\\B\t\001😀\n\n- STATUS: OPEN\n- PRIORITY: 00123456789012345678901234567890\n- TAGS: 中文,a"b x\\y\n' >../tasks/20261218-154230/TASK.md
"$tama" ls --json >out
python3 - <<'PY'
import json
with open("out", encoding="utf-8") as stream:
    assert json.load(stream) == [dict(
        id="20261218-154230", title='修复 "A"\\B\t\x01😀', status="OPEN",
        priority="00123456789012345678901234567890", tags=["中文", 'a"b', "x\\y"],
        path="../tasks/20261218-154230/TASK.md")]
PY
for flag in --ids --completion; do
    status=0
    "$tama" ls --json "$flag" >out 2>err || status=$?
    test "$status" = 2 && test ! -s out && test -s err || exit 1
    status=0
    "$tama" ls "$flag" --json >out 2>err || status=$?
    test "$status" = 2 && test ! -s out && test -s err || exit 1
done
mkdir ../tasks/20261218-154231
printf '# Bad \377\n\n- STATUS: CLOSED\n- PRIORITY: 2\n- TAGS:\n' >../tasks/20261218-154231/TASK.md
"$tama" ls -a --json | python3 -c '
import json, sys
rows = json.loads(sys.stdin.buffer.read().decode("utf-8"))
assert [r["status"] for r in rows] == ["CLOSED", "OPEN"]
assert rows[0]["title"] == "Bad \ufffd" and rows[0]["tags"] == []'
"$tama" ls -c -t 中文 --json >out
test "$(cat out)" = '[]'
mkdir ../tasks/20261218-154232
echo broken >../tasks/20261218-154232/TASK.md
status=0
"$tama" ls -a -t 中文 --json >out 2>err || status=$?
test "$status" = 1
grep -q '20261218-154232' err
python3 -c 'import json; assert [r["id"] for r in json.load(open("out", encoding="utf-8"))] == ["20261218-154230"]'
