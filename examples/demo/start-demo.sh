#!/bin/sh
# start-demo.sh: the demo tray. Made-up rows and every part of the panel (a group with its own part of the button,
# rows to tick, a question, a notice, an offer, notes), so anyone can feel the tray without a setup of their own.
#
#   sh examples/demo/start-demo.sh            copy the demo into ~/Runbook-Tray-Demo, build "Runbook Tray Demo" the
#                                             first time (about a minute), and start it
#   sh examples/demo/start-demo.sh --print    copy, run the doctor and say what the build would do; build nothing
#   sh examples/demo/start-demo.sh --rebuild  build it again (after the tray's own source changed)
#
# The tray's "About and help..." card runs it with --from-tray. It never touches your own tray: the demo's app is
# ~/Applications/Runbook Tray Demo.app, its state ~/Library/Application Support/Runbook Tray Demo/, its scripts and
# pretend files ~/Runbook-Tray-Demo/. To remove it: Quit it from its menu, then move those three to the Bin.
# Exit: 0 started (or printed) · 1 a step failed · 2 usage.
set -u
here="$(cd "$(dirname "$0")" && pwd -P)"; root="$(cd "$here/../.." && pwd -P)"
DEMO="$HOME/Runbook-Tray-Demo"; NAME="Runbook Tray Demo"; APP="$HOME/Applications/$NAME.app"
PRINT=0; REBUILD=0
for a in "$@"; do
  case "$a" in
    --print) PRINT=1 ;; --rebuild) REBUILD=1 ;; --from-tray) ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "demo: unknown option: $a" >&2; exit 2 ;;
  esac
done
mkdir -p "$DEMO" && chmod 700 "$DEMO" || exit 1
for f in demo-status.sh demo-feed.sh demo-facts.sh demo-job.sh; do cp "$here/$f" "$DEMO/$f" || exit 1; done
cp "$here/demo.config.json" "$DEMO/demo.config.json" && chmod 600 "$DEMO/demo.config.json" || exit 1
# the pretend job starts on, and the practice accounts with made-up last days (kept if they are there already)
[ -f "$DEMO/pretend-job.txt" ] || echo "on" > "$DEMO/pretend-job.txt"
if [ ! -f "$DEMO/practice-ledger.txt" ]; then
  printf 'Practice A\t%s\nPractice B\t%s\n' "$(date -j -v-6d +%Y-%m-%d)" "$(date -j -v-3d +%Y-%m-%d)" > "$DEMO/practice-ledger.txt"
fi
echo "demo: its files are in $DEMO"
if [ "$PRINT" = 1 ]; then
  sh "$root/shells/applescript/build.sh" --config "$DEMO/demo.config.json" --name "$NAME" --bundle-id local.runbook-tray-demo --print
  exit $?
fi
if [ ! -d "$APP" ] || [ "$REBUILD" = 1 ]; then
  echo "demo: building $NAME (about a minute) ..."
  sh "$root/shells/applescript/build.sh" --config "$DEMO/demo.config.json" --name "$NAME" --bundle-id local.runbook-tray-demo
  rc=$?
  [ "$rc" = 3 ] && echo "demo: it is running; quit it from its own menu, then run this again with --rebuild"
  [ "$rc" = 0 ] || exit 1
fi
open -g "$APP" || exit 1
echo "demo: $NAME is in the menu bar. Every row is made up; quit it from its own menu."
