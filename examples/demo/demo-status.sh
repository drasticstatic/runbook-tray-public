#!/bin/sh
# demo-status.sh: the demo tray's check. Every row is made up, except that the practice accounts' days are counted from
# ~/Runbook-Tray-Demo/practice-ledger.txt, which "I used an account today" writes. It reads nothing else and changes nothing.
set -u
D="$HOME/Runbook-Tray-Demo"; today="$(date +%Y-%m-%d)"; now="$(date '+%Y-%m-%d %H:%M:%S')"
days_since() { echo $(( ( $(date -j -f %Y-%m-%d "$today" +%s) - $(date -j -f %Y-%m-%d "$1" +%s) ) / 86400 )); }
row() { printf '  {"name": "%s", "state": "%s", "detail": "%s", "group": "%s"%s},\n' "$1" "$2" "$3" "$4" "${5:-}"; }
printf '{"when": "%s", "rows": [\n' "$now"
# the practice accounts: one trade within N days keeps each open (made-up rules)
for spec in "Practice A:7" "Practice B:14" "Practice C:30"; do
  name="${spec%%:*}"; rule="${spec##*:}"
  last="$(awk -v n="$name" -F '\t' '$1 == n {d = $2} END {print d}' "$D/practice-ledger.txt" 2>/dev/null)"
  if [ -z "$last" ]; then row "$name" unknown "no day yet · one trade every $rule days" "Practice accounts" ', "counted": false'; continue; fi
  left=$(( rule - $(days_since "$last") ))
  by="$(date -j -v+"${left}"d +'%a %b %-d' 2>/dev/null)"; dl="days"; [ "$left" -eq 1 ] && dl="day"
  if [ "$left" -lt 0 ]; then row "$name" bad "missed: the last safe day has passed · one trade every $rule days" "Practice accounts"
  elif [ "$left" -eq 0 ]; then row "$name" bad "trade TODAY · one trade every $rule days" "Practice accounts"
  elif [ "$left" -le 2 ]; then row "$name" look "trade by $by, $left $dl left · one trade every $rule days" "Practice accounts"
  else row "$name" good "trade by $by, $left $dl left · one trade every $rule days" "Practice accounts"; fi
done
row "Practice D" off "not opened yet" "Practice accounts" ', "counted": false'
# jobs and checks, made up; two jobs of one family fold together
row "Nightly backup" good "ran at 02:00, 1.2 GB (made up)" "Jobs"
row "Weekly report" look "did not run on Sunday (made up)" "Jobs"
row "Photos sync" good "every hour (made up)" "Jobs" ', "family": "Sync"'
row "Notes sync" off "turned off (made up)" "Jobs" ', "family": "Sync"'
row "Free disk space" good "412 GB free (made up)" "Checks"
row "Mail server" unknown "cannot be told from here (made up)" "Checks" ', "counted": false'
printf '  {"name": "This is the demo tray", "state": "off", "detail": "Every row is made up. Its files are in ~/Runbook-Tray-Demo.", "group": "Checks", "counted": false}\n'
printf ']}\n'
