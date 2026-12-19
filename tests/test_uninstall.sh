#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root=$(pwd)
cd "$tmp"
prefix="$(pwd -P)/local"
exe="$prefix/bin/tama"
share="$prefix/share/tama"
manifest="$share/install.manifest"
reject() {
    status=0
    "$1" uninstall --yes >out 2>err || status=$?
    test "$status" = 1
    test -s err
    test -x "$1"
}
reject "$tama"
"$root/build/installer" "$prefix" "$tama" 2>/dev/null && exit 1
mkdir -p "$prefix/bin" "$share" tasks
"$root/build/installer" "$prefix" "$tama" >/dev/null
echo keep >tasks/attachment
cp "$exe" copy
reject ./copy
cp "$manifest" backup
echo invalid >"$manifest"
reject "$exe"
sed 's/^version=.*/version=9.0.0/' backup >"$manifest"
reject "$exe"
unlink "$manifest"
ln -s "$PWD/backup" "$manifest"
reject "$exe"
unlink "$manifest"
cp backup "$manifest"
ln "$exe" alias
reject "$exe"
unlink alias
mkfifo answer
"$exe" uninstall <answer >out 2>err &
pid=$!
exec 3>answer
for attempt in 1 2 3 4 5; do
    if grep -q Continue out; then break; fi
    sleep 1
done
grep -q Continue out
mv "$manifest" previous
cp previous "$manifest"
echo y >&3
exec 3>&-
status=0
wait "$pid" || status=$?
test "$status" = 1
test -x "$exe"
cmp previous "$manifest"
printf 'y\000n\n' | "$exe" uninstall >out
test -x "$exe"
printf 'yes\n' | "$exe" uninstall >out
grep -F "$exe" out >/dev/null
grep -F 'Continue? [y/N]' out >/dev/null
test -x "$exe"
if test "$(id -u)" != 0; then
    chmod 555 "$share"
    result=0
    "$exe" uninstall --yes >out 2>err || result=$?
    chmod 755 "$share"
    test "$result" = 1
    cmp "$tama" "$exe"
    cmp backup "$manifest"
fi
echo preserved >"$share/other"
printf 'y\n' | "$exe" uninstall >out
test ! -e "$exe"
test ! -e "$manifest"
grep -qx preserved "$share/other"
unlink "$share/other"
"$root/build/installer" "$prefix" "$tama" >/dev/null
"$exe" uninstall --yes </dev/null >out
test ! -e "$exe"
test ! -e "$share"
grep -qx keep tasks/attachment
echo "PASS: uninstall confirmation, ownership and preservation"
