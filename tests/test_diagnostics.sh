#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
id=20261219-112739
file=tasks/$id/TASK.md
mkdir -p "tasks/$id" tasks/20261219-112740
printf '# Good\n\n- STATUS: OPEN\n- PRIORITY: 1\n- TAGS:\n- X: a\n- X: b\n\n- STATUS: BAD\n' > tasks/20261219-112740/TASK.md

reject() {
    cp "$file" before
    for command in show open close ls; do
        set -- "$command" "$id"
        if test "$command" = ls; then set -- ls; fi
        status=0
        "$tama" "$@" >out 2>err || status=$?
        test "$status" = 1
        grep -Fq "$file$expected" err
        cmp before "$file"
        if test "$command" = ls; then grep -q Good out; else test ! -s out; fi
    done
}
printf '# Broken\n\n- PRIORITY: 2\n\n- STATUS: OPEN\n' > "$file"
expected=': missing STATUS, TAGS'
reject
printf '# Broken\r\n\r\n- X: a\r\n- STATUS: UNKNOWN\r\n' > "$file"
expected=':4: invalid STATUS (expected OPEN or CLOSED)'
reject
for field in STATUS PRIORITY TAGS; do
    printf '# Broken\n\n- %s: %s\n- X: a\n- %s: invalid\n' "$field" "$(if test "$field" = STATUS; then echo OPEN; else echo 1; fi)" "$field" > "$file"
    expected=":5: duplicate $field (first on line 3)"
    reject
done
printf '# Broken\n\n- PRIORITY: -1\n' > "$file"
expected=':3: invalid PRIORITY'
reject
# A manual edit can recover the invalid task without changing its HUID.
printf '# Repaired\n\n- PRIORITY: 2\n- STATUS: OPEN\n- TAGS:' >fixed
TAMA_EDITOR='cp fixed' "$tama" edit "$id"
"$tama" show "$id" >shown
cmp fixed shown
"$tama" ls --ids >ids
printf '%s\n' 20261219-112740 "$id" | cmp - ids
echo "PASS: document diagnostics and manual repair"
