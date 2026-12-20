#!/bin/sh
# Run from the source root. Supply trusted archives rooted at tama-VERSION/.
# git archive --format=tar.gz --prefix=tama-0.1.0/ fd73f51 > old.tar.gz
# sh tools/upgrade-check.sh 0.1.0 old.tar.gz 1.0.0 build/tama-1.0.0.tar.gz
# Swap both (version, archive) pairs for a v1.x downgrade.
set -eu
. ./tools/checksum.sh

if [ "$#" -ne 4 ]; then
    echo "Usage: $0 FROM_VERSION FROM.tar.gz TO_VERSION TO.tar.gz" >&2
    exit 2
fi
from=$1
to=$3
step="validate versions"
tmp=$(mktemp -d)
cleanup() {
    status=$?
    if [ "$status" -ne 0 ]; then
        echo "FAIL: $from -> $to: $step" >&2
    fi
    rm -rf "$tmp"
    exit "$status"
}
trap cleanup EXIT
test "$from" != "$to"
for version in "$from" "$to"; do
    printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'
done

unpack() {
    step="unpack $1"
    archive_checksum "$2"
    tar -xzf "$2" -C "$tmp"
    test -f "$tmp/tama-$1/Makefile"
    test ! -e "$tmp/tama-$1/build"
    test ! -L "$tmp/tama-$1/build"
}
unpack "$from" "$2"
unpack "$to" "$4"

unset PREFIX MAKEFLAGS MAKEOVERRIDES MFLAGS MAKEFILES GNUMAKEFLAGS CDPATH
cd "$tmp"
tmp=$(pwd -P)
export HOME="$tmp/home"
prefix="$tmp/prefix"
exe="$prefix/bin/tama"
manifest="$prefix/share/tama/install.manifest"
mkdir "$HOME" "$prefix"
cd "$prefix"

install_version() {
    step="install $1"
    make -C "$tmp/tama-$1" install PREFIX="$prefix"
    step="verify installation $1"
    test -x "$exe"
    test ! -L "$exe"
    cmp "$tmp/tama-$1/build/tama" "$exe"
    grep -Fx "executable=$exe" "$manifest"
    grep -Fx "version=$1" "$manifest"
    "$exe" --version > "$tmp/version"
    printf 'tama %s\n' "$1" | diff -u - "$tmp/version"
}
install_version "$from"

step="create tasks with $from"
"$exe" init
test -s tasks/README.md
open=$("$exe" new -p 0 -t bug,Bug "Fix login")
closed=$("$exe" new -p 25 -t docs "Write guide")
for path in "$open" "$closed"; do
    printf '%s\n' "$path" | grep -Eq '^tasks/[0-9]{8}-[0-9]{6}/TASK\.md$'
done
open_id=$(basename "${open%/*}")
closed_id=$(basename "${closed%/*}")
"$exe" close "$closed_id"
cat >> "$open" <<'END'
- X-Owner: 测试

Keep the following example verbatim.
- STATUS: OPEN
END
printf 'binary\000data\377' > "tasks/$open_id/attachment.bin"

step="snapshot $from"
mkdir "$tmp/before"
cp -R tasks "$tmp/before/"
cat > "$tmp/list" <<END
$open:1: OPEN [P:0] [bug,Bug] Fix login
$closed:1: CLOSED [P:25] [docs] Write guide
END
cat "$tmp/list"

check_snapshot() {
    step="snapshot after $1"
    diff -ru "$tmp/$2/tasks" tasks
    echo "$step: no differences"
}

read_tasks() {
    step="list with $1"
    "$exe" ls -a > "$tmp/actual"
    diff -u "$tmp/list" "$tmp/actual"
    for id in "$open_id" "$closed_id"; do
        step="show $id with $1"
        "$exe" show "$id" > "$tmp/actual"
        diff -u "$tmp/before/tasks/$id/TASK.md" "$tmp/actual"
    done
}

read_tasks "$from"
install_version "$to"
check_snapshot install before
read_tasks "$to"
check_snapshot read before

step="close $open_id with $to"
cp -R "$tmp/before" "$tmp/after"
# Replace only the first STATUS. The body repeats the original line verbatim.
awk '
    !changed && $0 == "- STATUS: OPEN" { $0 = "- STATUS: CLOSED"; changed = 1 }
    { print }
    END { exit !changed }
' "$tmp/before/$open" > "$tmp/after/$open"
echo "Expected change: $open STATUS OPEN -> CLOSED"
"$exe" close "$open_id"
check_snapshot close after

step="uninstall $to"
"$exe" uninstall --yes
for path in "$exe" "$manifest"; do
    test ! -e "$path"
    test ! -L "$path"
done
check_snapshot uninstall after

step="refuse unowned executable"
mkdir -p "$prefix/bin"
cp "$tmp/tama-$from/build/tama" "$exe"
if make -C "$tmp/tama-$to" install PREFIX="$prefix" > "$tmp/refusal" 2>&1; then
    cat "$tmp/refusal" >&2
    exit 1
fi
grep -F "$exe" "$tmp/refusal" || {
    cat "$tmp/refusal" >&2
    exit 1
}
cmp "$tmp/tama-$from/build/tama" "$exe"
test ! -e "$manifest"
test ! -L "$manifest"
check_snapshot "refused overwrite" after
echo "PASS: $from -> $to"
