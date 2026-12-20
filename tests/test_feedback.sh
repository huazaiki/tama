#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir tasks sub
cd sub

closed_output() {
    status=0
    "$tama" "$@" >&- 2>err || status=$?
    test "$status" = 1
    grep -Eiq 'completed|succeeded' err
}

closed_output new example
set -- ../tasks/*/TASK.md
test "$#" = 1
file=$1
grep -Fq "$file" err
grep -qx -- '- STATUS: OPEN' "$file"

id=$(basename "$(dirname "$file")")
closed_output close "$id"
grep -Fq "$file" err
grep -qx -- '- STATUS: CLOSED' "$file"
closed_output open "$id"
grep -Fq "$file" err
grep -qx -- '- STATUS: OPEN' "$file"

# Close the only reader before starting tama.
mkfifo pipe
: <pipe &
reader=$!
exec 3>pipe
wait "$reader"
status=0
"$tama" close "$id" >&3 2>err || status=$?
exec 3>&-
test "$status" = 1
grep -Eiq 'completed|succeeded' err
grep -Fq "$file" err
grep -qx -- '- STATUS: CLOSED' "$file"
echo "PASS: task feedback failures"
