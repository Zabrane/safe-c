#!/bin/bash
# The Lean gate: the model builds, every file in SafeC/ and SafeCxx/ is imported (lake builds only what SafeC.lean and
# SafeCxx.lean reach), and no proof is skipped or assumed.
set -o pipefail; cd "$(dirname "$0")" || exit 1; bad=0
for lib in SafeC SafeCxx; do
  for f in "$lib"/*.lean; do m=$lib.$(basename "$f" .lean); grep -rqw "import $m" "$lib.lean" "$lib" || { echo "not imported: $f"; bad=1; }; done
done
grep -rnwE --include='*.lean' 'sorry|admit|axiom|native_decide|implemented_by|extern' SafeC SafeC.lean SafeCxx SafeCxx.lean && bad=1
lake build 2>&1 | tail -3 || bad=1
exit $bad
