#!/bin/sh
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo 'exit 0' >"$tmp/test_ok.sh"

sh tools/run-tests.sh Linux Release "$1" "$tmp/test_ok.sh" >"$tmp/log"
grep -Fxq 'PASS [Release] test_ok.sh' "$tmp/log"
grep -Fxq 'SUMMARY [Release] PASS=1 FAIL=0 SKIP=0' "$tmp/log"

echo 'echo broken; exit 3' >"$tmp/test_bad.sh"
if sh tools/run-tests.sh Linux Debug "$1" "$tmp/test_bad.sh" "$tmp/test_ok.sh" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -Fxq 'broken' "$tmp/log"
grep -Fxq 'FAIL [Debug] test_bad.sh (exit 3)' "$tmp/log"
grep -Fxq 'SUMMARY [Debug] PASS=1 FAIL=1 SKIP=0' "$tmp/log"

# Keep only sh on PATH so none of the completion shells can be found.
ln -s /bin/sh "$tmp/sh"
TEST_STRICT=0 PATH="$tmp" sh tools/run-tests.sh Linux Release "$1" \
    tests/test_bash.sh tests/test_zsh.sh tests/test_fish.sh >"$tmp/log"
for shell in bash zsh fish; do
    grep -Fxq "SKIP [Release] test_$shell.sh: $shell not found" "$tmp/log"
done
grep -Fxq 'SUMMARY [Release] PASS=0 FAIL=0 SKIP=3' "$tmp/log"

TEST_STRICT=1 PATH="$tmp" sh tools/run-tests.sh Darwin Debug "$1" tests/test_fish.sh >"$tmp/log"
grep -Fxq 'SUMMARY [Debug] PASS=0 FAIL=0 SKIP=1' "$tmp/log"
for pair in Darwin:bash Darwin:zsh Linux:bash Linux:zsh Linux:fish; do
    script=test_${pair#*:}.sh
    if TEST_STRICT=1 PATH="$tmp" sh tools/run-tests.sh "${pair%:*}" Debug "$1" "tests/$script" >"$tmp/log" 2>&1; then
        exit 1
    fi
    grep -Fxq "Required test skipped: $script" "$tmp/log"
    grep -Fxq 'SUMMARY [Debug] PASS=0 FAIL=0 SKIP=1' "$tmp/log"
done

# Simulate the uid reported by id -u in a root environment.
printf '#!/bin/sh\necho 0\n' >"$tmp/id"
chmod +x "$tmp/id"
if TEST_STRICT=1 PATH="$tmp:$PATH" sh tools/run-tests.sh Linux Debug "$1" \
    tests/test_uninstall_rollback.sh >"$tmp/log" 2>&1; then
    exit 1
fi
grep -Fxq 'SKIP [Debug] test_uninstall_rollback.sh: root can bypass directory permissions' "$tmp/log"
grep -Fxq 'Required test skipped: test_uninstall_rollback.sh' "$tmp/log"
