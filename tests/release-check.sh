#!/bin/sh
# Run separately with a trusted archive on a release host.
set -eu
. ./tools/checksum.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
file=${1##*/}
tree=$tmp/${file%.tar.gz}
tar -xzf "$1" -C "$tmp"

reject() {
    (
        cd "$tmp"
        COPYFILE_DISABLE=1 tar -czf "$file" "${file%.tar.gz}"
        archive_checksum "$file" > "$file.sha256"
    )
    if make release-check DIST_ARCHIVE="$tmp/$file" >"$tmp/log" 2>&1 ||
       ! grep -F "$1" "$tmp/log"; then
        cat "$tmp/log" >&2
        exit 1
    fi
}

echo stale > "$tree/src/stale.o"
reject "unexpected src/stale.o"
rm "$tree/src/stale.o"

mv "$tree/tests/test_status.sh" "$tmp/saved"
reject 'Missing or invalid file: tests/test_status.sh'
mv "$tmp/saved" "$tree/tests/test_status.sh"

cp "$tree/src/main.c" "$tmp/original"
echo 'static int unused_release_variable;' >> "$tree/src/main.c"
reject 'unused_release_variable'

# Exercise strict skip handling without running the full suites on a bad copy.
for test in "$tree"/tests/test_*.sh; do
    echo 'echo unavailable; exit 77' >"$test"
done
cp "$tmp/original" "$tree/src/main.c"
reject 'Required test skipped: test_status.sh'

printf '#!/bin/sh\necho 0\n' >"$tmp/id"
chmod +x "$tmp/id"
if PATH="$tmp:$PATH" make release-check DIST_ARCHIVE="$tmp/$file" >"$tmp/log" 2>&1 ||
   ! grep -F 'Run release-check as a non-root user' "$tmp/log"; then
    cat "$tmp/log" >&2
    exit 1
fi

cp "$1" "$tmp/before"
cp "$1.sha256" "$tmp/checksum"
# Release artifacts are stored read-only. Their temporary copies must be
# writable so negative checks can mutate copies without touching the input.
mkdir "$tmp/read-only"
cp "$1" "$tmp/read-only/$file"
cp "$1.sha256" "$tmp/read-only/$file.sha256"
chmod 444 "$tmp/read-only/$file" "$tmp/read-only/$file.sha256"
make release-check DIST_ARCHIVE="$tmp/read-only/$file" >"$tmp/read-only.log" 2>&1 ||
    { cat "$tmp/read-only.log" >&2; exit 1; }
grep -Fx "SUMMARY [release] PASS" "$tmp/read-only.log"
cmp "$1" "$tmp/read-only/$file"
cmp "$1.sha256" "$tmp/read-only/$file.sha256"

make release-check DIST_ARCHIVE="$1" >"$tmp/log" 2>&1 || { cat "$tmp/log" >&2; exit 1; }
cat "$tmp/log"
grep -Fx "PASS [release] rejected invalid copies" "$tmp/log"
grep -Fx "PASS [release] archive unchanged" "$tmp/log"
grep -Fx "SUMMARY [release] PASS" "$tmp/log"
for suite in Release Debug; do
    grep -E "^SUMMARY \[$suite\] PASS=[1-9][0-9]* FAIL=0 SKIP=[01]$" "$tmp/log"
done
cmp "$1" "$tmp/before"
cmp "$1.sha256" "$tmp/checksum"
