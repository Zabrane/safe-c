#!/bin/bash
# check-cases.sh: known-good cases must exit 0, known-bad must exit 1 with FLAGGED.
# good: *.s24.ll (fixed compiler) + snap23 outputs without the bug; bad: bad_*.ll + arrow_pk.s23.ll
cd "$(dirname "$0")/cases"; fail=0
for f in arrow_pk.s24.ll idx_param.s2?.ll stack_const.s2?.ll stack_var.s2?.ll; do
  bun ../validate.ts "$f" >/dev/null; [ $? -eq 0 ] && echo "ok   good $f" || { echo "FAIL good $f"; fail=1; }
done
for f in arrow_pk.s23.ll bad_*.ll; do
  bun ../validate.ts "$f" >/dev/null; [ $? -eq 1 ] && echo "ok   bad  $f" || { echo "FAIL bad  $f"; fail=1; }
done
exit $fail
