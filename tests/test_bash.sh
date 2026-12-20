#!/bin/sh
set -eu
bash_path=$(command -v bash) || { echo 'bash not found'; exit 77; }
if [ "${TEST_STRICT:-0}" = 1 ] && [ "$(uname -s)" = Darwin ]; then
    bash_path=/bin/bash
fi
export PATH="${1%/*}:$PATH" SCRIPT="$PWD/completions/tama.bash"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir tasks
tama new outer >/dev/null
mkdir -p inner/tasks inner/sub
cd inner/sub
title='中文 $HOME * $(touch executed)'
for id in 20261219-110001 20261219-120002; do
    mkdir "../tasks/$id"
    printf '# %s\n\n- STATUS: OPEN\n- PRIORITY: 100\n- TAGS:\n' "$title" >"../tasks/$id/TASK.md"
done
tama close 20261219-120002 >/dev/null
cp -R ../tasks ../before
# Tab, then Ctrl-A to prefix the completed command with echo before Enter.
{
    echo 'source "$SCRIPT"'
    printf 'tama show \t\025'
    for verb in show edit open close; do
        printf 'tama %s 20261219-12\t\001echo \n' "$verb"
    done
    echo exit
} | INPUTRC=/dev/null TERM=dumb PS1='> ' "$bash_path" --noprofile --norc -i >actual 2>screen
for id in 20261219-110001 20261219-120002; do
    grep -F "$id" screen | grep -F "$title" >/dev/null
done
if grep -F outer screen; then exit 1; fi
for verb in show edit open close; do
    echo "tama $verb 20261219-120002"
done | diff -u - actual
test ! -e executed
diff -r ../before ../tasks

cd "$tmp"
mkdir -p empty/tasks
for dir in empty "$tmp"; do
    # Test outside any store after moving the outer fixture aside.
    if [ "$dir" = "$tmp" ]; then mv tasks saved; fi
    (
        cd "$dir"
        printf 'source "$SCRIPT"\ntama show 2\t\001echo \nexit\n' |
            INPUTRC=/dev/null TERM=dumb PS1='> ' "$bash_path" --noprofile --norc -i >actual 2>screen
        echo 'tama show 2' | diff -u - actual
        if grep -F outer screen; then exit 1; fi
    )
done
