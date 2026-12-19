#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
"$tama" init >/dev/null
reject() {
    status=0
    "$tama" new "$@" >out 2>err || status=$?
    test "$status" = 2
    test ! -s out
    test -s err
}
reject
reject "  "
reject "two
lines"
reject -p 1 --priority 2 title
reject -p -1 title
reject -p bad title
reject -t
reject --unknown title
test "$(ls tasks)" = README.md
path=$("$tama" new --priority 0 -t bug --tag 'Bug,bug auth' -- -Wall warning)
printf '# -Wall warning\n\n- STATUS: OPEN\n- PRIORITY: 0\n- TAGS: bug,Bug,auth\n' | diff -u - "$path"
echo "PASS: priorities, tags, option terminator and invalid input"
