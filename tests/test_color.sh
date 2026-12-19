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
# Separate script's initial EOF echo on macOS and disable LF conversion.
terminal_bytes() {
    terminal "stty -opost && echo && $1" "${2:-0}"
    tail -n +2 tty >actual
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
terminal_bytes 'NO_COLOR=1 "$tama" ls -a'
diff -u expected actual
terminal '"$tama" ls -a'
color 90 'tasks/'
color 90 '├── '
color 36 '2026-12-19'
color 90 '│   └── '
color 36 '23:59:59'
terminal_bytes '"$tama" ls 99999999'
cmp /dev/null actual
terminal_bytes '"$tama" ls 1219 --ids -a'
printf '%s\n' 20251219-123456 20261219-000002 20261219-000001 20261219-235959 >ids
cmp ids actual
terminal_bytes '"$tama" ls 1119 | cat'
echo 'tasks/20251119-121900/TASK.md:1: OPEN [P:1] [] November' >flat
cmp flat actual
"$tama" ls --json 1219 >json
terminal_bytes '"$tama" ls --json 1219'
cmp json actual
"$tama" ls --completion >completion
terminal_bytes '"$tama" ls --completion'
cmp completion actual
mkdir tasks/20200101-000000
terminal_bytes '(cd sub/deep && NO_COLOR=1 "$tama" ls 1119 2>err)' 1
grep -Fq 20200101 sub/deep/err
cat >expected <<END
../../tasks/
└── 2025-11-19
    └── 12:19:00 OPEN [P:1] November
END
diff -u expected actual
cd ..
mkdir -p filters/tasks
cd filters
task 20261219-101112 'Fix parser' CLOSED 10 bug
task 20261218-101112 'Fix parser' CLOSED 10 bug
task 20261219-101113 'Review parser' CLOSED 10 bug
task 20261219-101114 'Fix parser' OPEN 10 bug
task 20261219-101115 'Fix parser' CLOSED 10 docs
"$tama" ls 1219 --closed -t bug --search Fix >out 2>err
test ! -s err
echo 'tasks/20261219-101112/TASK.md:1: CLOSED [P:10] [bug] Fix parser' >expected
diff -u expected out
terminal_bytes 'NO_COLOR=1 "$tama" ls 1219 --closed -t bug --search Fix 2>err'
test ! -s err
cat >expected <<END
tasks/
└── 2026-12-19
    └── 10:11:12 CLOSED [P:10] [bug] Fix parser
END
diff -u expected actual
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
terminal_bytes '"$tama" ls --ids'
cmp expected actual
"$tama" ls --json >expected
terminal_bytes '"$tama" ls --json'
cmp expected actual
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
