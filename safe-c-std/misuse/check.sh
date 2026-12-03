#!/bin/bash
# Misuse of the wrappers: each is rejected, stopped, or harmless (never a HOLE).
H=$(cd "$(dirname "$0")" && pwd); export CC_SAFEC=${SAFEC:-$CC_SAFEC}; [ -n "$CC_SAFEC" ] || unset CC_SAFEC
# The wrappers are not yet written for static bounds: judge them with run-time checks.
out=$(JUDGE_SAFEC_FLAGS=-fsafe-c-bounds=runtime bash "$H/../../clang/utils/safe-c/holes/blind3/judge.sh" "$H"/*.c 2>/dev/null </dev/null)
echo "$out" | awk '{print $1}' | sort | uniq -c
# Each program's verdict is pinned in expected.txt: one that changes (a STOPPED
# turned REJECT because an unrelated rule now fires first, as the const argv
# change did to a4 on 2026-11-30) fails here until it is looked at.
got=$(echo "$out" | awk '{sub(":","",$2); print $2, $1}' | sort)
changed=$(diff <(echo "$got") "$H/expected.txt") || { echo "verdicts differ from expected.txt:"; echo "$changed"; exit 1; }
[ $(echo "$out" | grep -c "^REJECT\|^STOPPED") -gt 30 ] && [ $(echo "$out" | grep -c "^ACCEPT-OK") -ge 5 ] && ! echo "$out" | grep -E "^(HOLE|CHEAT|CRASH|NOASAN)"
