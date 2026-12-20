#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/tasks/20261218-154230" "$tmp/sub"
cd "$tmp/sub"
printf '# 修复 "A"\\B\t\001😀\n\n- STATUS: OPEN\n- PRIORITY: 00123456789012345678901234567890\n- TAGS: 中文,a"b x\\y\n' >../tasks/20261218-154230/TASK.md
check_ids() {
    python3 -E - "$@" <<'PYTHON'
import json, sys
with open("out", encoding="utf-8") as stream:
    rows = json.load(stream)
assert isinstance(rows, list)
assert [row["id"] for row in rows] == sys.argv[1:]
PYTHON
}
"$tama" ls --json >out 2>err
test ! -s err
python3 -E - <<'PYTHON'
import json
with open("out", encoding="utf-8") as stream:
    [row] = json.load(stream)
expected = dict(
    id="20261218-154230", title='修复 "A"\\B\t\x01😀', status="OPEN",
    priority="00123456789012345678901234567890", tags=["中文", 'a"b', "x\\y"],
    path="../tasks/20261218-154230/TASK.md")
assert {key: row[key] for key in expected} == expected
PYTHON
"$tama" ls 1218 --json >out
check_ids 20261218-154230
"$tama" ls --json 1542 >out
check_ids
assert_format_conflict() {
    status=0
    "$tama" ls "$@" >out 2>err || status=$?
    test "$status" = 2
    test ! -s out
    test -s err
}
for flag in --ids --completion; do
    assert_format_conflict --json "$flag"
    assert_format_conflict "$flag" --json
done
mkdir ../tasks/20261218-154231
printf '# Bad \377\n\n- STATUS: CLOSED\n- PRIORITY: 2\n- TAGS:\n' >../tasks/20261218-154231/TASK.md
"$tama" ls -a --json >out
python3 -E -c '
import json
rows = json.load(open("out", encoding="utf-8"))
assert [r["status"] for r in rows] == ["CLOSED", "OPEN"]
assert rows[0]["title"] == "Bad \ufffd" and rows[0]["tags"] == []'
"$tama" ls -c -t 中文 --json >out
check_ids
for row in '3 CLOSED 修复 bug' '4 OPEN 修复 bug' '5 CLOSED 其他 bug' '6 CLOSED 修复 docs'; do
    set -- $row
    dir=../tasks/20261218-15423$1
    mkdir "$dir"
    printf '# %s任务\n\n- STATUS: %s\n- PRIORITY: 1\n- TAGS: %s\n' "$3" "$2" "$4" >"$dir/TASK.md"
done
"$tama" ls -c --search 修复 -t bug --json >out
check_ids 20261218-154233
mkdir ../tasks/20261217-154232
echo broken >../tasks/20261217-154232/TASK.md
status=0
"$tama" ls 1218 -a -t 中文 --json >out 2>err || status=$?
test "$status" = 1
grep -q '20261217-154232' err
check_ids 20261218-154230
