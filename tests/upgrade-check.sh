#!/bin/sh
# Run separately with the same two trusted source archives as tools/upgrade-check.sh.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

reject() {
    reason=$1
    shift
    if sh tools/upgrade-check.sh "$@" >"$tmp/log" 2>&1 ||
       ! grep -Fxq "FAIL: $1 -> $3: $reason" "$tmp/log"; then
        cat "$tmp/log" >&2
        exit 1
    fi
    echo "Rejected as expected: $reason"
}

reject "unpack $1" "$1" "$tmp/missing" "$3" "$4"

# A successful make invocation alone cannot establish which executable ran.
tar -xzf "$2" -C "$tmp"
printf '\ninstall:\n\t@echo skipped\n' >> "$tmp/tama-$1/Makefile"
COPYFILE_DISABLE=1 tar -czf "$tmp/empty.tar.gz" -C "$tmp" "tama-$1"
reject "verify installation $1" "$1" "$tmp/empty.tar.gz" "$3" "$4"

# Damage the store during installation from a throwaway archive.
tar -xzf "$4" -C "$tmp"
cat >> "$tmp/tama-$3/Makefile" <<'END'

install: damage
damage:
	printf 'changed' >> "$$PREFIX/tasks/README.md"
END
COPYFILE_DISABLE=1 tar -czf "$tmp/damaged.tar.gz" -C "$tmp" "tama-$3"
reject "snapshot after install" "$1" "$2" "$3" "$tmp/damaged.tar.gz"

sh tools/upgrade-check.sh "$@" > "$tmp/result" || { cat "$tmp/result" >&2; exit 1; }
cat "$tmp/result"
grep -Fxq 'snapshot after read: no differences' "$tmp/result"
grep -Fxq 'snapshot after close: no differences' "$tmp/result"
grep -Fxq 'snapshot after uninstall: no differences' "$tmp/result"
grep -Fxq 'snapshot after refused overwrite: no differences' "$tmp/result"
grep -Fxq "PASS: $1 -> $3" "$tmp/result"
