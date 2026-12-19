#!/bin/sh
set -eu
command -v fish >/dev/null || { echo 'fish not found'; exit 77; }
export script="$PWD/completions/tama.fish"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ln -s "$1" "$tmp/tama"
export PATH="$tmp:$PATH" HOME="$tmp"
cd "$tmp"
candidates() {
    fish --no-config -c 'source "$script"; complete -C "$argv[1]"' "$1" >out 2>err
    test ! -s err
}
export EDITOR="$tmp/editor" VISUAL="$tmp/editor"
printf '#!/bin/sh\ntouch "$HOME/executed"\n' >editor
chmod +x editor
candidates 'tama show '
test ! -s out
mkdir tasks
tama new outer >/dev/null
mkdir -p inner/tasks inner/sub
cd inner/sub
candidates 'tama edit '
test ! -s out

title='中文 task (touch "$HOME/executed"); * $PATH'
for pair in 20261218-154230:OPEN 20261218-154231:CLOSED; do
    id=${pair%:*}
    mkdir "../tasks/$id"
    printf '# %s\n\n- STATUS: %s\n- PRIORITY: 100\n- TAGS:\n' "$title" "${pair#*:}" >"../tasks/$id/TASK.md"
    printf '%s\t%s\n' "$id" "$title" >>expected
done
cp -R ../tasks before
for action in show edit open close; do
    candidates "tama $action "
    sort out | diff -u expected -
    candidates "tama $action 20261218-154230 "
    test ! -s out
done
diff -r before ../tasks
test ! -e "$tmp/executed"
