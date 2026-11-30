#!/bin/bash
# The races gate. ok/: thread programs Safe C accepts; each must build, and its
# plain build (Safe C's marks expanded to nothing) must show no data race under
# ThreadSanitizer. racy/: programs with a real race; Safe C must reject each,
# and its plain build must race, which shows the oracle still sees races. Fails
# when fewer programs are found than exist today.
H=$(cd "$(dirname "$0")" && pwd); bad=0
ok=$(bash "$H/judge.sh" "$H"/ok/*.c 2>/dev/null)
echo "$ok" | grep -v "^CLEAN" | sed 's/^/ok: /'
racy=$(bash "$H/judge.sh" "$H"/racy/*.c 2>/dev/null)
echo "$racy" | grep -v "^REJECT" | sed 's/^/racy: /'
seen=$(RACES_PLAIN=1 bash "$H/judge.sh" "$H"/racy/*.c 2>/dev/null)
echo "$seen" | grep -v "^RACE" | sed 's/^/oracle: /'
nok=$(echo "$ok" | grep -c "^CLEAN"); nrej=$(echo "$racy" | grep -c "^REJECT"); nseen=$(echo "$seen" | grep -c "^RACE")
nall=$(ls "$H"/ok/*.c | wc -l | tr -d " "); nracy=$(ls "$H"/racy/*.c | wc -l | tr -d " ")
[ "$nok" -eq "$nall" ] && [ "$nall" -ge 5 ] || bad=1
[ "$nrej" -eq "$nracy" ] && [ "$nseen" -eq "$nracy" ] && [ "$nracy" -ge 5 ] || bad=1
echo "races: $nok of $nall race-free, $nrej of $nracy racy rejected (oracle saw $nseen)"
exit $bad
