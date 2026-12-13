#!/bin/sh
# first-tray-status.sh: the status command of the "first tray" example. It works on any Mac and changes nothing.
# It prints the one JSON object the tray reads: when, rows (each with a name, a state, a detail and a group).
# States: good, look, bad, off, unknown. "counted": false shows a row and never raises the mark in the menu bar.
set -u
now="$(date '+%Y-%m-%d %H:%M:%S')"
today="$(date '+%A %d %B %Y')"
# Free space on the disk that holds your files (the Data volume), from df: used per cent, and gigabytes left.
set -- $(df -Pk /System/Volumes/Data | awk 'NR==2 {gsub("%","",$5); printf "%d %d", $5, $4/1048576}')
used="$1"; free="$2"
if [ "$used" -ge 95 ]; then state=bad; elif [ "$used" -ge 85 ]; then state=look; else state=good; fi
printf '{"when": "%s", "rows": [\n' "$now"
printf '  {"name": "Free disk space", "state": "%s", "detail": "%s GB free, %s%% used", "group": "Your Mac"},\n' "$state" "$free" "$used"
printf '  {"name": "Today", "state": "good", "detail": "%s", "group": "Your Mac"},\n' "$today"
printf '  {"name": "Tip: after you edit the config, choose Refresh now", "state": "off", "detail": "A grey dash is a note. It is shown and never counted.", "group": "Your Mac", "counted": false}\n'
printf ']}\n'
