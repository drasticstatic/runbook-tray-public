#!/bin/sh
# demo-job.sh: the demo tray's pretend job and ledger. It writes only in ~/Runbook-Tray-Demo:
#   pause | resume          one word in pretend-job.txt
#   stamp NAME DAY [...]    one line a name in practice-ledger.txt ("I used an account today")
#   backup                  nothing: it says it ran
set -u
D="$HOME/Runbook-Tray-Demo"; what="${1:-}"; [ $# -gt 0 ] && shift
case "$what" in
  pause)
    if sed -n 1p "$D/pretend-job.txt" 2>/dev/null | grep -q '^paused'; then echo "Already paused."; exit 0; fi
    echo "paused $(date '+%b %-d %H:%M')" > "$D/pretend-job.txt"; echo "Paused the pretend job. Nothing else changed." ;;
  resume)
    echo "on" > "$D/pretend-job.txt"; echo "Resumed the pretend job. Nothing else changed." ;;
  stamp)
    [ $# -ge 2 ] || { echo "stamp needs a name and a day"; exit 2; }
    n=0
    while [ $# -ge 2 ]; do printf '%s\t%s\n' "$1" "$2" >> "$D/practice-ledger.txt"; n=$((n + 1)); shift 2; done
    echo "Marked $n account(s) as used. The demo ledger is ~/Runbook-Tray-Demo/practice-ledger.txt." ;;
  backup)
    echo "The pretend backup ran at $(date +%H:%M:%S) and changed nothing." ;;
  *) echo "demo-job.sh: pause, resume, stamp NAME DAY, or backup"; exit 2 ;;
esac
