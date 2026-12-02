#!/bin/bash
# The races gate. ok/: thread programs Safe C accepts; each must build, and its
# plain build (Safe C's marks expanded to nothing) must show no data race under
# ThreadSanitizer. racy/: programs with a real race; Safe C must reject each,
# and its plain build must race, which shows the oracle still sees races.
# blind/p: the blind attack of 2026-11-29; none may be a HOLE (two LEAKs, a
# thread never joined, are known and documented in thread.h). blind2/p: its
# second round, blind3/p to blind14/p and blind16/p its third to sixteenth (round 15 kept no programs; blind16 leaves out programs plain clang does not build, locally or on the CI runner), the same way (blind6, blind7 and blind9 leave out programs plain clang does not build). Fails when fewer
# programs are found than exist today.
H=$(cd "$(dirname "$0")" && pwd); bad=0
ok=$(bash "$H/judge.sh" "$H"/ok/*.c 2>/dev/null)
echo "$ok" | grep -v "^CLEAN" | sed 's/^/ok: /'
racy=$(bash "$H/judge.sh" "$H"/racy/*.c 2>/dev/null)
echo "$racy" | grep -v "^REJECT" | sed 's/^/racy: /'
seen=$(RACES_PLAIN=1 bash "$H/judge.sh" "$H"/racy/*.c 2>/dev/null)
echo "$seen" | grep -v "^RACE" | sed 's/^/oracle: /'
blind=$(bash "$H/judge.sh" "$H"/blind/p/*.c "$H"/blind2/p/*.c "$H"/blind3/p/*.c "$H"/blind4/p/*.c "$H"/blind5/p/*.c "$H"/blind6/p/*.c "$H"/blind7/p/*.c "$H"/blind8/p/*.c "$H"/blind9/p/*.c "$H"/blind10/p/*.c "$H"/blind11/p/*.c "$H"/blind12/p/*.c "$H"/blind13/p/*.c "$H"/blind14/p/*.c "$H"/blind16/p/*.c 2>/dev/null)
echo "$blind" | grep -E "^(HOLE|CRASH|NOTSAN|CHEAT)" | sed 's/^/blind: /'
nblind=$(echo "$blind" | grep -c .); nbad=$(echo "$blind" | grep -cE "^(HOLE|CRASH|NOTSAN|CHEAT)")
[ "$nblind" -ge 1369 ] && [ "$nbad" -eq 0 ] || bad=1
nok=$(echo "$ok" | grep -c "^CLEAN"); nrej=$(echo "$racy" | grep -c "^REJECT"); nseen=$(echo "$seen" | grep -c "^RACE")
nall=$(ls "$H"/ok/*.c | wc -l | tr -d " "); nracy=$(ls "$H"/racy/*.c | wc -l | tr -d " ")
[ "$nok" -eq "$nall" ] && [ "$nall" -ge 5 ] || bad=1
[ "$nrej" -eq "$nracy" ] && [ "$nseen" -eq "$nracy" ] && [ "$nracy" -ge 5 ] || bad=1
echo "races: $nok of $nall race-free, $nrej of $nracy racy rejected (oracle saw $nseen); blind: $nblind programs, $nbad holes"
exit $bad
