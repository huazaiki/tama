#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/tasks/ignored" "$tmp/sub"
cd "$tmp/sub"
check() {
    expected=$1
    shift
    status=0
    "$tama" "$@" >out 2>err || status=$?
    test "$status" = "$expected"
    if test "$expected" = 0; then test ! -s err; else test -s err; fi
}
check 0 ls
test ! -s out
task() {
    dir=../tasks/20261218-15423$1
    mkdir "$dir"
    printf '# Task %s\n\n- STATUS: %s\n- PRIORITY: %s\n- TAGS: %s' "$1" "$2" "$3" "${4-bug Bug,bug}" >"$dir/TASK.md"
}
task 0 OPEN 10000000000000000000000
task 1 OPEN 10
task 2 CLOSED 2
task 3 OPEN 010
cat >open <<'END'
../tasks/20261218-154233/TASK.md:1: OPEN [P:010] [bug,Bug,bug] Task 3
../tasks/20261218-154231/TASK.md:1: OPEN [P:10] [bug,Bug,bug] Task 1
../tasks/20261218-154230/TASK.md:1: OPEN [P:10000000000000000000000] [bug,Bug,bug] Task 0
END
echo '../tasks/20261218-154232/TASK.md:1: CLOSED [P:2] [bug,Bug,bug] Task 2' >closed
cat closed open >all
check 0 ls 1218
diff -u open out
check 0 ls 1542
test ! -s out
check 0
diff -u open out
check 0 ls --closed
diff -u closed out
check 0 ls -a
diff -u all out
for fragment in 8 18 218 6121 26121 202612 0261218 20261218; do
    TZ=JST-9 check 0 ls "$fragment" --closed
    cmp closed out
done
for invalid in '' '１２' bad 123456789 12-19; do
    check 2 ls "$invalid"
    test ! -s out
done
check 2 ls 12 --all 18
test ! -s out
check 2 ls --completion 1218
test ! -s out
check 2 ls 1218 --completion
test ! -s out
check 2 ls --all -c
task 7 OPEN 1 bug
task 8 OPEN 1 debug,Bug
task 9 OPEN 1 ''
printf '%s\n' 20261218-154232 20261218-154233 20261218-154231 20261218-154230 >ids
check 0 ls --ids -a 1218 -t bug --tag Bug --search Task
cmp ids out
check 0 ls --ids -a -t bug --tag Bug
cmp ids out
check 0 ls --search 'ask ' -a -t bug --ids -t Bug
cmp ids out
check 0 ls --search 'sk 2' -c
diff -u closed out
check 0 ls --search Task -t bug -t Bug
diff -u open out
check 0 ls --closed --ids -t Bug
printf '%s\n' 20261218-154232 | cmp - out
check 0 ls --ids -t missing
test ! -s out
check 2 ls --completion --ids
check 2 ls --ids --completion
check 0 ls --tag Bug -c -t bug
diff -u closed out
check 0 ls --all -t BUG
test ! -s out
check 0 ls -t bug --tag Bug -t bug
diff -u open out
for flag in -t --tag; do
    check 2 ls "$flag"
    grep -q TAG err
    check 2 ls "$flag" ''
done
check 2 ls --search
check 2 ls --search ''
printf '# 修复 Login.* 问题\n\n- STATUS: OPEN\n- PRIORITY: 1\n- TAGS: marker\n\n正文内容\n' >../tasks/20261218-154239/TASK.md
check 0 ls --search '复 Login.* 问' --ids
echo 20261218-154239 | cmp - out
for query in login 'Task.*' 正文 marker 20261218; do
    check 0 ls --search "$query"
    test ! -s out
    check 0 ls --ids --search "$query"
    test ! -s out
done
mkdir ../tasks/20261218-154234
task 5 OPEN -1
ln -s 20261218-154231 ../tasks/20261218-154236
check 1 ls --all -t bug -t Bug 1218
cmp all out
grep -Fq "154235/TASK.md:4: invalid PRIORITY" err
check 1 ls --all -t bug -t Bug
diff -u all out
grep -Fq "../tasks/20261218-154235/TASK.md:4: invalid PRIORITY" err
for i in 4 6; do grep -F "../tasks/20261218-15423$i/TASK.md: " err >/dev/null; done
check 1 ls --all -t bug --ids -t Bug
cmp ids out
grep -Fq "../tasks/20261218-154235/TASK.md:4: invalid PRIORITY" err
check 1 ls --search 'Login.*' --ids
echo 20261218-154239 | cmp - out
grep -Fq "../tasks/20261218-154235/TASK.md:4: invalid PRIORITY" err
echo "PASS: filtering, ordering and incomplete lists"
