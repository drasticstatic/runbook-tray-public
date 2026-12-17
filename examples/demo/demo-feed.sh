#!/bin/sh
# demo-feed.sh: the left side's feed for the demo: the button's word, two lines to read, what Pause and Resume ask or
# tell for now, and one offer while the pretend job is paused. It reads ~/Runbook-Tray-Demo/pretend-job.txt only.
set -u
state="$(sed -n 1p "$HOME/Runbook-Tray-Demo/pretend-job.txt" 2>/dev/null)"
case "$state" in
  paused*)
    since="${state#paused }"
    printf '{"text": "PAUSED", "state": "paused since %s", "tint": "amber",\n' "$since"
    printf ' "rows": [{"title": "Paused since %s", "detail": "It waits for you. (A pretend job.)", "symbol": "pause.circle", "tint": "amber"}],\n' "$since"
    printf ' "entries": {"pause": {"notice": {"title": "Already paused", "lines": ["The pretend job has been paused since %s."]}},\n' "$since"
    printf '             "resume": {"confirm": {"title": "Resume the pretend job?", "lines": ["It writes one word in ~/Runbook-Tray-Demo."], "button": "Resume"},\n'
    printf '                        "offer": {"key": "demo paused %s", "title": "The pretend job is paused", "lines": ["Resume it now?", "This is asked once for each pause."], "button": "Resume it", "decline": "Leave it paused"}}}}\n' "$since" ;;
  *)
    printf '{"text": "ON", "state": "the pretend job is on", "tint": "none",\n'
    printf ' "rows": [{"title": "Today: 3 pretend passes", "detail": "Made up, like everything here.", "symbol": "chart.bar"}],\n'
    printf ' "entries": {"resume": {"notice": {"title": "Already on", "lines": ["The pretend job is running."]}}}}\n' ;;
esac
