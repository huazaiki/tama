#!/bin/sh
set -eu
. ./tools/checksum.sh

# Check the exact archive selected by the caller, never a path from the checksum file.
archive=${DIST_ARCHIVE##*/}
version=1.0.0
tools=$PWD/tools
if [ "$archive" != "tama-$version.tar.gz" ]; then
    echo "Version mismatch in $archive (expected tama-$version.tar.gz)" >&2
    exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp "$DIST_ARCHIVE" "$tmp/$archive"
cp "$DIST_ARCHIVE.sha256" "$tmp/$archive.sha256"
(
    cd "$tmp"
    archive_checksum "$archive" > actual
    cmp -s actual "$archive.sha256" || {
        echo "SHA-256 mismatch: $archive" >&2
        exit 1
    }

    tar -xzf "$archive"
    unset PREFIX MAKEFLAGS MAKEOVERRIDES MFLAGS
    export HOME="$PWD/home"
    mkdir "$HOME"
    cd "${archive%.tar.gz}"
    python3 "$tools/check-docs.py" "$version"
    # Both suites exercise installation, upgrade and safe removal in temporary prefixes.
    test -f tests/test_install.sh
    test -f tests/test_uninstall.sh
    make install PREFIX="$HOME/prefix"
    sh "$tools/version-check.sh" "$version" "$HOME/prefix"
    make test
    make test-debug
)
