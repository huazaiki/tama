#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
id=20261218-154230
dir=tasks/$id
file=$dir/TASK.md
mkdir -p "$dir"
printf '# Original\n\n- PRIORITY: 1\n- TAGS:\n- STATUS: OPEN\n\n' >original
cp original "$file"
export TAMA_EDITOR=true
reject_links() {
    for command in edit close open; do
        status=0
        "$tama" "$command" "$id" >out 2>err || status=$?
        test "$status" = 1
        test -s err
        test ! -s out
    done
    cmp original "$file"
}
for target in "$file" "$dir" tasks; do
    mv "$target" saved
    ln -s "$PWD/saved" "$target"
    reject_links
    unlink "$target"
    mv saved "$target"
done

# Stop the writer during the copy so directory replacement can finish first.
for change in append replace; do
    for size in 8 32 64; do
        cp original "$file"
        dd if=/dev/zero bs=1048576 count=$size >>"$file" 2>/dev/null
        "$tama" close "$id" >out 2>err &
        pid=$!
        paused=no
        while kill -0 "$pid" 2>/dev/null; do
            set -- "$dir"/.*.tmp
            if test -f "$1" && kill -STOP "$pid" 2>/dev/null; then
                if test -f "$1"; then
                    paused=yes
                    break
                fi
                kill -CONT "$pid" 2>/dev/null || :
            fi
        done
        if test "$paused" = yes; then break; fi
        wait "$pid"
    done
    test "$paused" = yes
    trap 'kill -CONT "$pid" 2>/dev/null || :; rm -rf "$tmp"' EXIT
    if test "$change" = append; then
        echo external >>"$file"
    else
        mv "$dir" moved
        mkdir "$dir"
        cp original "$file"
    fi
    kill -CONT "$pid"
    trap 'rm -rf "$tmp"' EXIT
    status=0
    wait "$pid" || status=$?
    test "$status" = 1
    grep -i retry err >/dev/null
    test ! -s out
    if test "$change" = append; then
        tail -c 9 "$file" | grep -qx external
    else
        cmp original "$file"
        head -n 5 moved/TASK.md | grep -qx -- '- STATUS: OPEN'
        test "$(ls -A moved)" = TASK.md
    fi
    test "$(ls -A "$dir")" = TASK.md
done
echo "PASS: link rejection and concurrent editing"
