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
chmod u+w "$tmp/$archive" "$tmp/$archive.sha256"
(
    cd "$tmp"
    archive_checksum "$archive" > actual
    cmp -s actual "$archive.sha256" || {
        echo "SHA-256 mismatch: $archive" >&2
        exit 1
    }

    echo "PASS [archive] SHA-256 $(cat actual)"
    python3 "$tools/check-docs.py" "$version" "$archive"
    echo "PASS [archive] contents and offline links"
    unset PREFIX MAKEFLAGS MAKEOVERRIDES MFLAGS
    export HOME="$PWD/home"
    mkdir "$HOME"
    cd "${archive%.tar.gz}"
    make install PREFIX="$HOME/prefix"
    sh "$tools/version-check.sh" "$version" "$HOME/prefix"
    echo "PASS [archive] version $version"
    if [ "${1:-}" = release ]; then
        make check TEST_STRICT=1
    else
        make test
        make test-debug
    fi
)
if [ "${1:-}" = release ]; then
    sh tests/dist-check.sh "$tmp/$archive" --negative-only >"$tmp/negative" || {
        cat "$tmp/negative" >&2
        exit 1
    }
    sed 's/^/Rejected as expected: /' "$tmp/negative"
    echo "PASS [release] rejected invalid copies"
    cmp "$DIST_ARCHIVE" "$tmp/$archive"
    cmp "$DIST_ARCHIVE.sha256" "$tmp/actual"
    echo "PASS [release] archive unchanged"
fi
