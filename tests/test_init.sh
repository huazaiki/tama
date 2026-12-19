#!/bin/sh
set -eu
tama=$1
template=$PWD/resources/README.md
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

test "$("$tama" init)" = "Initialize Successfully."
cmp "$template" tasks/README.md
printf 'Custom' >tasks/README.md
test "$("$tama" init)" = "Task store already initialized."
test "$(cat tasks/README.md)" = Custom
rm tasks/README.md
"$tama" init >/dev/null
cmp "$template" tasks/README.md
rm tasks/README.md
mkdir tasks/README.md
if "$tama" init >out 2>err; then exit 1; fi
test -d tasks/README.md
rmdir tasks/README.md
mv tasks actual
ln -s actual tasks
if "$tama" init >out 2>err; then exit 1; fi
test -s err
echo "PASS: init, preservation and link protection"
