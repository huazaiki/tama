#!/bin/sh
# Run separately after make dist so the packaged test suite never recurses.
set -eu
. ./tools/checksum.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
archive="$tmp/${1##*/}"
cp "$1" "$archive"
cp "$1.sha256" "$archive.sha256"
# A matching checksum does not prove this is the intended release.
wrong=tama-0.3.0.tar.gz
cp "$1" "$tmp/$wrong"
(cd "$tmp" && archive_checksum "$wrong" > "$wrong.sha256")
if make dist-check DIST_ARCHIVE="$tmp/$wrong" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -F "Version mismatch in $wrong" "$tmp/log"
sed "s/${archive##*/}/$wrong/" "$1.sha256" >"$archive.sha256"
if make dist-check DIST_ARCHIVE="$archive" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -F 'SHA-256 mismatch' "$tmp/log"
cp "$1.sha256" "$archive.sha256"
printf 'damaged' >> "$archive"
if make dist-check DIST_ARCHIVE="$archive" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -F 'SHA-256 mismatch' "$tmp/log"
cmp "$1.sha256" "$archive.sha256"
# A valid checksum must not let prebuilt artifacts bypass a clean build.
cp "$1" "$archive"
(
    cd "$tmp"
    file=${archive##*/}
    root=${file%.tar.gz}
    tar -xzf "$file"
    mkdir "$root/build"
    COPYFILE_DISABLE=1 tar -czf "$file" "$root"
    archive_checksum "$file" > "$file.sha256"
)
if make dist-check DIST_ARCHIVE="$archive" >"$tmp/log" 2>&1; then
    echo "accepted an archive containing build/" >&2
    exit 1
fi
grep -F 'unexpected build/' "$tmp/log"
make dist-check DIST_ARCHIVE="$1"
