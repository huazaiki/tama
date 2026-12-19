#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
unset NO_COLOR
export tama
esc=$(printf '\033')
terminal() {
    command="$1; echo \$? >status"
    case $(uname) in
        Darwin) script -q /dev/null sh -c "$command" </dev/null >tty ;;
        Linux) script -q -c "$command" /dev/null </dev/null >tty ;;
    esac
    test "$(cat status)" = "${2:-0}"
}
color() {
    grep -F "$esc[${1}m$2" tty >/dev/null
}
plain() {
    if grep -F "$esc" "$1" >/dev/null; then exit 1; fi
}
terminal '"$tama" init'
color 32 'Initialize Successfully.'
mv tasks/README.md tasks/original
mkdir tasks/README.md
terminal '"$tama" init' 1
color 36 tasks/README.md
color 31 ': '
terminal '"$tama" new -t bug Title'
plain tty
set -- tasks/*/TASK.md
export id=$(basename "$(dirname "$1")")
terminal '"$tama" show "$id"'
plain tty
printf '%s\n' "$id" >expected
"$tama" ls --ids | cmp expected -
# Separate script's initial EOF echo on macOS and disable LF conversion.
terminal 'stty -opost && echo && "$tama" ls --ids'
tail -n +2 tty | cmp expected -
"$tama" ls --json >expected
terminal 'stty -opost && echo && "$tama" ls --json'
tail -n +2 tty | cmp expected -
terminal '"$tama" ls'
color 36 "tasks/$id/TASK.md"
color 32 OPEN
color 33 '[P:100]'
color 35 '[bug]'
color 0 ' Title'
terminal '"$tama" close "$id"'
color 32 'Close Successfully.'
terminal '"$tama" ls -c'
color 90 CLOSED
terminal 'NO_COLOR=1 "$tama" ls -a'
plain tty
terminal '"$tama" ls -a | cat'
plain tty
mkdir tasks/20200101-000000
terminal '"$tama" ls -a >out' 1
color 31 ''
plain out
grep -F CLOSED out >/dev/null
terminal '"$tama" ls -a 2>err' 1
color 90 CLOSED
plain err
grep -F 20200101 err >/dev/null
terminal '"$tama" invalid' 2
color 31 'Unknown command'
terminal 'NO_COLOR=1 "$tama" invalid' 2
plain tty
echo "PASS: ANSI colors, NO_COLOR, raw output and independent streams"
