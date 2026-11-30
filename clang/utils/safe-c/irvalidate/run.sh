#!/bin/bash
# run.sh: validate all compiled IR in out/, print merged counts
cd "$(dirname "$0")"
ls out/*.ll | xargs -P 10 -n 40 bun validate.ts > run.txt 2>&1
grep COUNTS run.txt | sed 's/COUNTS //' | bun -e 'const t={};for(const l of require("fs").readFileSync(0,"utf8").trim().split("\n")){for(const [k,v] of Object.entries(JSON.parse(l)))t[k]=(t[k]||0)+v}console.log(JSON.stringify(t))'
grep -v COUNTS run.txt | cut -f4 | sed -E 's/%[A-Za-z0-9_.$"-]+/%X/g; s/-?[0-9]+/N/g' | sort | uniq -c | sort -rn | head -25
