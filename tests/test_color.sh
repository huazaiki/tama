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
mkdir -p demo/tasks demo/sub/deep
cd demo
task() {
    mkdir "tasks/$1"
    printf '# %s\n\n- STATUS: %s\n- PRIORITY: %s\n- TAGS: %s\n' "$2" "$3" "$4" "$5" >"tasks/$1/TASK.md"
}
long=$(printf '%0200d' 1)
task 20261219-000001 "修复😀$long" OPEN 10 "日本語,bug 日本語,$long"
task 20261219-000002 Later CLOSED 010 ''
task 20261219-235959 Last OPEN 10000000000000000000000 ''
task 20251219-123456 Older OPEN 0 old
task 20251119-121900 November OPEN 1 ''
cat >expected <<END
tasks/
├── 2026-12-19
│   ├── 00:00:02 CLOSED [P:010] Later
│   ├── 00:00:01 OPEN [P:10] [日本語,bug,日本語,$long] 修复😀$long
│   └── 23:59:59 OPEN [P:10000000000000000000000] Last
├── 2025-12-19
│   └── 12:34:56 OPEN [P:0] [old] Older
└── 2025-11-19
    └── 12:19:00 OPEN [P:1] November
END
terminal 'stty -opost && echo && NO_COLOR=1 "$tama" ls -a'
tail -n +2 tty | diff -u expected -
terminal '"$tama" ls -a'
color 90 'tasks/'
color 90 '├── '
color 36 '2026-12-19'
color 90 '│   └── '
color 36 '23:59:59'
terminal 'stty -opost && echo && "$tama" ls 99999999'
tail -n +2 tty | cmp /dev/null -
terminal 'stty -opost && echo && "$tama" ls 1219 --ids -a'
printf '%s\n' 20251219-123456 20261219-000002 20261219-000001 20261219-235959 >ids
tail -n +2 tty | cmp ids -
terminal 'stty -opost && echo && "$tama" ls 1119 | cat'
echo 'tasks/20251119-121900/TASK.md:1: OPEN [P:1] [] November' >flat
tail -n +2 tty | cmp flat -
"$tama" ls --json 1219 >json
terminal 'stty -opost && echo && "$tama" ls --json 1219'
tail -n +2 tty | cmp json -
"$tama" ls --completion >completion
terminal 'stty -opost && echo && "$tama" ls --completion'
tail -n +2 tty | cmp completion -
mkdir tasks/20200101-000000
terminal 'stty -opost && echo && (cd sub/deep && NO_COLOR=1 "$tama" ls 1119 2>err)' 1
grep -Fq 20200101 sub/deep/err
cat >expected <<END
../../tasks/
└── 2025-11-19
    └── 12:19:00 OPEN [P:1] November
END
tail -n +2 tty | diff -u expected -
cd ..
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
color 90 'tasks/'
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
