#!/bin/sh
set -eu
command -v zsh >/dev/null || { echo 'zsh not found'; exit 77; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export FPATH="$PWD/completions:$(zsh -fc 'print -r -- "$FPATH"')"
ln -s "$1" "$tmp/tama"
export PATH="$tmp:$PATH" HOME="$tmp" TERM=dumb
cd "$tmp"
mkdir -p tasks/20260101-000001 sub
for lang in C.UTF-8 en_US.UTF-8; do
    if [ "$(LC_ALL=$lang locale charmap 2>/dev/null)" = UTF-8 ]; then
        export LC_ALL=$lang
        break
    fi
done
title='中文 task: * $(touch BAD)'
printf '# %s\n\n- STATUS: OPEN\n- PRIORITY: 100\n- TAGS:\n\n' "$title" >tasks/20260101-000001/TASK.md
mkdir tasks/20260201-000001
sed 's/STATUS: OPEN/STATUS: CLOSED/' tasks/20260101-000001/TASK.md >tasks/20260201-000001/TASK.md
cp -R tasks before
export title
cd sub
zsh -f <<'ZSH'
set -e
zmodload zsh/zpty
zpty -b shell zsh -fi
read_until() {
    local chunk
    integer attempt
    result=''
    for (( attempt=0; attempt<500; attempt++ )); do
        if zpty -r shell chunk; then
            result+=$chunk
            [[ $result == *"$1"* ]] && return 0
        else
            sleep 0.02
        fi
    done
    print -ru2 -- "$result"
    return 1
}
zpty -w shell 'autoload -Uz compinit; compinit -D -u; dump() { print -r -- "<$BUFFER>" }; zle -N dump; bindkey "^X" dump; PS1=REA"DY"'
# Wait for ZLE before sending Ctrl-D, which canonical input can consume.
read_until READY
# List matches, then inspect the editing buffer without accepting the line.
zpty -wn shell $'tama show \x04\x18'
read_until '>'
for id in 20260101-000001 20260201-000001; do
    [[ $result == *"$id  $title"* ]] || { print -r -- "$result"; exit 1; }
done
zpty -wn shell $'\x15'
for verb in show edit open close; do
    zpty -wn shell "tama $verb 202601"$'\t\x18'
    read_until '>'
    [[ $result == *"<tama $verb 20260101-000001 >"* ]] || { print -r -- "$result"; exit 1; }
    zpty -wn shell $'\x15'
done
# An empty nearer store must hide the parent tasks.
mkdir tasks
zpty -wn shell $'tama show 202601\t\x18'
read_until '>'
[[ $result == *'<tama show 202601>'* ]]
ZSH
test ! -e BAD
diff -r ../before ../tasks
