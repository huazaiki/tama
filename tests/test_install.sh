#!/bin/sh
set -eu
tama=$1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root=$(pwd)
cd "$tmp"
unset PREFIX MAKEFLAGS MAKEOVERRIDES MFLAGS
export HOME="$PWD/home"
mkdir "$HOME"
echo original >"$HOME/.profile"
make -C "$root" install >log
"$HOME/.local/bin/tama" --version | grep -qx 'tama 0.1.1'
grep -F PATH log >/dev/null
grep -qx original "$HOME/.profile"
prefix="$(pwd -P)/custom prefix"
exe="$prefix/bin/tama"
manifest="$prefix/share/tama/install.manifest"
install_tama() {
    make -C "$root" install PREFIX="$prefix" >log 2>err
}
mkdir -p "$prefix/bin" outside
ln -s "$PWD/outside" "$prefix/share"
if install_tama; then exit 1; fi
test ! -e outside/tama
unlink "$prefix/share"
ln -s "$PWD/missing" "$exe"
if install_tama; then exit 1; fi
test -L "$exe"
unlink "$exe"
echo unrelated >"$exe"
if install_tama; then exit 1; fi
grep -qx unrelated "$exe"
unlink "$exe"
install_tama
grep -Fx "executable=$exe" "$manifest" >/dev/null
grep -Fx version=0.1.1 "$manifest" >/dev/null
sed 's/^version=.*/version=0.1.0/' "$manifest" >old
cp old "$manifest"
PATH="$prefix/bin/:$PATH" install_tama
grep -Fx version=0.1.1 "$manifest" >/dev/null
if grep -F PATH log; then exit 1; fi
cmp "$root/build/tama" "$exe"
"$root/build/installer" "$prefix" "$tama" >/dev/null
cmp "$tama" "$exe"
"$exe" uninstall --yes >/dev/null
install_tama
echo unrelated >"$exe"
if install_tama; then exit 1; fi
grep -qx unrelated "$exe"
echo "PASS: installation, upgrade and collision protection"
