#!/bin/sh
# runbook-tray.selftest.sh: proves the runbook tray's helper, its build, and (when asked) the applet itself.
#
#   sh runbook-tray.selftest.sh                 the helper, the stamp, and on macOS a compile and a build into a temporary
#                                               folder, and the drawing test: the applet's code, run by osascript with no
#                                               menu-bar item and no window, builds every menu (the wide board too) and
#                                               says what it built. Nothing appears on screen.
#   RUNBOOK_TRAY_KEEP=DIR sh ...                also copy the drawing test's report and its pictures (the button and the
#                                               wide board, on a light and a dark ground) into DIR
#   sh runbook-tray.selftest.sh --with-applet   also start the built applet in its self-test mode: an item appears in the
#                                               menu bar for about a second. It starts no helper and opens nothing.
#   RUNBOOK_TRAY_KEEP=DIR sh ... --with-applet  also copy the applet's report and its pictures of each menu into DIR
#   RUNBOOK_TRAY_FIXTURES=DIR sh ...            also write the menu.json fixtures (01-good … 07-family) into DIR, for a
#                                               native shell's tests to decode. Nothing is started; nothing appears.
#   RUNBOOK_TRAY_NATIVE=APP sh ...              also start a native shell in its self-test mode on the same fixtures
#                                               (a native macOS shell built elsewhere, as Runbook Tray Native.app).
#                                               An item appears in the menu bar for a few seconds; it runs and opens
#                                               nothing. RUNBOOK_TRAY_KEEP=DIR keeps its report and pictures too.
#
# Everything happens in a temporary folder with a made-up home; the status command, the entries and the opener are
# small scripts written there. It never reads your config, your jobs or ~/Applications. The folder is removed afterwards.
#
# Exit codes: 0 every case as expected · 1 a case failed.
set -u
here="$(cd "$(dirname "$0")" && pwd -P)"
root="$(cd "$here/.." && pwd -P)"
tool="$here/runbook-tray.py"
[ -f "$tool" ] || { echo "selftest: $tool not found" >&2; exit 1; }
WITH_APPLET=0
[ "${1:-}" = "--with-applet" ] && WITH_APPLET=1

PY="$(command -v python3 || true)"
if [ "$(uname)" = Darwin ] && { [ -z "$PY" ] || [ "$PY" = /usr/bin/python3 ]; }; then
  PY=""
  for p in /opt/homebrew/bin/python3 /usr/local/bin/python3; do [ -x "$p" ] && PY="$p" && break; done
fi
[ -n "$PY" ] || { echo "selftest: no python3 found" >&2; exit 1; }

work="$(mktemp -d "${TMPDIR:-/tmp}/runbook-tray-selftest.XXXXXX")" || exit 1
work="$(cd "$work" && pwd -P)"
trap '"$PY" -I -c "import shutil,sys; shutil.rmtree(sys.argv[1], ignore_errors=True)" "$work"' EXIT INT TERM
export HOME="$work/home"
mkdir -p "$HOME/bin" "$work/cfg" "$work/state" "$HOME/pages"
chmod 700 "$work/cfg"
export PLANTED_IN_THE_CALLER="tray-selftest-token-5417"

fails=0; passes=0
ok()    { passes=$((passes+1)); echo "ok    $1"; }
bad()   { fails=$((fails+1)); echo "FAIL  $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/      /'; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected [$3]
got      [$2]"; fi; }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "expected to find [$3]
in       [$2]" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1" "did not expect [$3]
in       [$2]" ;; *) ok "$1" ;; esac; }

# ---- the made-up status command, entry and opener ----
cat > "$HOME/bin/status.sh" <<'EOF'
#!/bin/sh
d="$(dirname "$0")"
[ -f "$d/status.sleep" ] && sleep "$(cat "$d/status.sleep")"
cat "$d/status.out"
[ -f "$d/status.err" ] && cat "$d/status.err" >&2
exit "$(cat "$d/status.code" 2>/dev/null || echo 0)"
EOF
cat > "$HOME/bin/job.sh" <<'EOF'
#!/bin/sh
d="$(dirname "$0")"
echo run >> "$d/job.runs"
echo "# first line of the job"
echo "PATH=$PATH"
echo "planted=${PLANTED_IN_THE_CALLER:-none}"
echo "arg=${1:-}"
[ -f "$d/job.sleep" ] && sleep "$(cat "$d/job.sleep")"
echo "last line of the job"
exit "$(cat "$d/job.code" 2>/dev/null || echo 0)"
EOF
cat > "$HOME/bin/opener.sh" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$(dirname "$0")/opened.txt"
EOF
chmod 755 "$HOME/bin/status.sh" "$HOME/bin/job.sh" "$HOME/bin/opener.sh"
echo "the runbook" > "$HOME/pages/RUNBOOK.md"

good_status='{"when": "2026-01-31 08:30:00", "result": "ignored", "ok": true, "rows": [
 {"name": "nightly-backup", "state": "good", "detail": "waiting for its time", "group": "Scheduled jobs"},
 {"name": "watcher", "state": "good", "detail": "running, pid 41", "group": "Scheduled jobs"},
 {"name": "disk", "state": "good", "detail": "35% used", "group": "Checks"}]}'
printf '%s\n' "$good_status" > "$HOME/bin/status.out"

# mkcfg FILE JSON: write a config, with WORK and HOMEDIR filled in, readable and writable by the owner only
mkcfg() { printf '%s\n' "$2" | sed "s|HOMEDIR|$HOME|g" > "$1"; chmod 600 "$1"; }
cfg="$work/cfg/tray.json"
base_cfg='{"name": "Runbook", "path": "/usr/bin:/bin",
 "status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5},
 "open_with": ["HOMEDIR/bin/opener.sh"],
 "entries": [
  {"id": "job", "title": "Run the job", "command": ["HOMEDIR/bin/job.sh", "$(touch HOMEDIR/pwned); touch HOMEDIR/pwned"], "timeout_seconds": 20},
  {"id": "first", "title": "Run the job, first line", "command": ["~/bin/job.sh"], "summary": "first-line", "ok_exit_codes": [0, 1], "symbol": "pause.circle"},
  {"separator": true},
  {"id": "runbook", "title": "Open the runbook", "open": "~/pages/RUNBOOK.md"},
  {"id": "today", "title": "Open today", "open": "HOMEDIR/pages/{date}.md"},
  {"id": "site", "title": "Open the site", "open": "https://example.org/runbook"}
 ]}'
mkcfg "$cfg" "$base_cfg"

run() { "$PY" -I "$tool" "$@"; }
# q EXPRESSION: evaluate against the menu the helper wrote (m), the status (s) and a helper for entries
q() { "$PY" -I -c '
import json, sys
m = json.load(open(sys.argv[1] + "/menu.json"))
items = m["items"]
def item(title):
    return next(i for i in items if i.get("title") == title)
def act(ident):
    return next(i for i in items if i.get("id") == ident)
print(eval(sys.argv[2]))' "$work/state" "$1" 2>&1; }
rec() { "$PY" -I -c 'import json,sys; r=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$work/state/actions/$1.json" "$2" 2>&1; }

# ---- doctor ----
out="$(run doctor --config "$cfg" 2>&1)"; check "doctor: a good config passes" "$?" 0
has "doctor: says the config is usable" "$out" "the config is usable"
has "doctor: shows what the status command is" "$out" "$HOME/bin/status.sh"
has "doctor: a dated page is named as one" "$out" "a dated page"
out="$(run doctor --config "$work/cfg/none.json" 2>&1)"; check "doctor: no config is exit 2" "$?" 2
chmod 620 "$cfg"; out="$(run doctor --config "$cfg" 2>&1)"; check "doctor: a config others can write is refused" "$?" 2
has "doctor: and says how to fix it" "$out" "chmod go-w"
chmod 600 "$cfg"; chmod 770 "$work/cfg"; out="$(run doctor --config "$cfg" 2>&1)"
check "doctor: a config in a folder others can write is refused" "$?" 2
chmod 700 "$work/cfg"
badcfg="$work/cfg/bad.json"
tryc() { mkcfg "$badcfg" "$2"; out="$(run doctor --config "$badcfg" 2>&1)"; check "doctor: $1 is exit 2" "$?" 2; has "doctor: $1, in words" "$out" "$3"; }
tryc "a command that is not a full path" '{"status": {"command": ["status.sh"]}}' "full path"
tryc "a command written as one string" '{"status": {"command": "HOMEDIR/bin/status.sh --x"}}' "list of words"
tryc "an entry with both command and open" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "open": "/tmp"}]}' "exactly one"
tryc "an id used twice" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp"}, {"id": "a", "title": "B", "open": "/tmp"}]}' "used twice"
tryc "an id with a space" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "Full Check", "title": "A", "open": "/tmp"}]}' "lower-case"
tryc "a name the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "colour": "red"}' "does not know"
tryc "a fold that is not a list of names" '{"status": {"command": ["HOMEDIR/bin/status.sh"], "fold": "Side list"}}' "list of group names"
tryc "no status command" '{"entries": []}' "needs a status command"
tryc "a status command whose script is not there" '{"status": {"command": ["/bin/sh", "HOMEDIR/bin/gone.sh"]}}' "its script is NOT FOUND"
tryc "a status command that is not there" '{"status": {"command": ["HOMEDIR/bin/gone.sh"]}}' "cannot be run"
printf 'not json\n' > "$badcfg"; chmod 600 "$badcfg"
out="$(run doctor --config "$badcfg" 2>&1)"; check "doctor: a config that is not JSON is exit 2" "$?" 2

# ---- the version: one line, and its middle number is the newest menu.json version the core can write ----
ver="$(sed -n 's/^VERSION = "\(.*\)"$/\1/p' "$tool")"
check "version: --version prints the tray's version" "$("$PY" -I "$tool" --version 2>&1)" "runbook-tray $ver"
newest="$(grep -oE 'model\["version"\] = [0-9]+' "$tool" | grep -oE '[0-9]+$' | sort -n | tail -1)"
check "version: its middle number follows the newest contract version (CONTRACT.md)" "$(printf '%s' "$ver" | cut -d. -f2)" "$newest"

# ---- render ----
out="$(run render --config "$cfg" --state "$work/state" --print 2>&1)"; check "render: all good is exit 0" "$?" 0
check "render: the bar has no count when all is good" "$(q 'repr(m["bar"]["text"])')" "''"
check "render: and is drawn in the menu bar's own colour" "$(q 'm["bar"]["tint"]')" "none"
check "render: the first line says all good" "$(q 'items[0]["title"] + "|" + items[0]["state"] + "|" + items[0]["symbol"]')" "All good|good|checkmark.circle.fill"
check "render: the status command's own result line is not trusted" "$(q '"ignored" in json.dumps(m)')" "False"
check "render: one header per group, in order" "$(q '[i["title"] for i in items if i["kind"] == "header"]')" "['Scheduled jobs', 'Checks']"
check "render: a row carries its detail" "$(q 'item("watcher")["subtitle"]')" "running, pid 41"
check "render: the entries follow, in order" "$(q '[i["id"] for i in items if i["kind"] == "action"]')" "['job', 'first', 'runbook', 'today', 'site']"
check "render: an entry never run has no note and can be chosen" "$(q 'repr(act("job")["subtitle"]) + str(act("job")["enabled"])')" "''True"
check "render: a command and a page each get their own picture" "$(q 'act("job")["symbol"] + " " + act("runbook")["symbol"]')" "play.circle arrow.up.right.square"
check "render: an entry that names a picture gets that one" "$(q 'act("first")["symbol"]')" "pause.circle"
has "render: --print shows the menu as text" "$out" "✓ All good"
has "render: --print shows a header" "$out" "SCHEDULED JOBS"
check "render: status.json is written" "$([ -f "$work/state/status.json" ] && echo yes)" "yes"
check "render: no half-written file is left" "$(ls "$work/state" | grep -c tmp)" "0"

printf '%s\n' '{"rows": [
 {"name": "a", "state": "good", "detail": "fine"},
 {"name": "b", "state": "look", "detail": "slow"},
 {"name": "c", "state": "bad", "detail": "stopped"},
 {"name": "d", "state": "off", "detail": "not set up"},
 {"name": "e", "state": "purple", "detail": "odd"},
 {"state": "bad", "detail": "a row with no name"},
 {"name": "f", "state": "good", "detail": "one\ntwo\tthree\u0007four"},
 {"name": "g", "state": "good", "detail": "'"$("$PY" -I -c 'print("x" * 600)')"'"},
 {"name": "h", "state": "good", "detail": "'"$("$PY" -I -c 'print("x" * 5000)')"'"}]}' > "$HOME/bin/status.out"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "render: something needs a look is exit 1" "$?" 1
check "render: the count is bad plus look" "$(q 'm["bar"]["text"]')" "3"
check "render: red when anything is bad" "$(q 'm["bar"]["tint"]')" "red"
check "render: the first line names what needs a look" "$(q 'items[0]["title"]')" "3 need a look: b, c, e"
check "render: an off row is shown in grey and not counted" "$(q 'item("d")["tint"] + "|" + item("d")["symbol"]')" "grey|minus.circle"
has "render: a state the tray does not know becomes a look" "$(q 'item("e")["state"] + " " + item("e")["subtitle"]')" "look state 'purple' is not one the tray knows"
check "render: a row with no name is dropped" "$(q 'len([i for i in items if i["kind"] == "info"])')" "9"
check "render: a detail is made one printable line" "$(q 'item("f")["subtitle"]')" "one two three four"
check "render: a detail of 600 characters is kept whole (at 300 it lost its end, Dec 22, 2026)" "$(q 'item("g")["subtitle"] == "x" * 600')" "True"
check "render: a runaway detail is cut at 4000" "$(q 'str(len(item("h")["subtitle"])) + item("h")["subtitle"][-1]')" "4000…"
check "render: rows with no group get a rule, not a header" "$(q 'items[1]["kind"] + str(sum(1 for i in items if i["kind"] == "header"))')" "separator0"
foldcfg="$work/cfg/fold.json"
mkcfg "$foldcfg" '{"name": "Runbook", "path": "/usr/bin:/bin", "status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5, "fold": ["Side list", "Never seen"]}}'
side_status='{"rows": [
 {"name": "a", "state": "good", "detail": "fine", "group": "Jobs"},
 {"name": "s1", "state": "good", "detail": "ready", "group": "Side list", "counted": false},
 {"name": "s2", "state": "off", "detail": "not started", "group": "Side list", "counted": false},
 {"name": "s3", "state": "look", "detail": "its file is gone", "group": "Side list", "counted": false},
 {"name": "s4", "state": "unknown", "detail": "cannot be told from here", "group": "Side list", "counted": false},
 {"name": "b", "state": "good", "detail": "fine", "group": "Jobs"}]}'
printf '%s\n' "$side_status" > "$HOME/bin/status.out"
out="$(run render --config "$foldcfg" --state "$work/state" --print 2>&1)"; check "fold: rows that are not counted leave the check good" "$?" 0
check "fold: and the menu bar has no count and its own colour" "$(q 'repr(m["bar"]["text"]) + m["bar"]["tint"]')" "''none"
check "fold: the first line still says all good" "$(q 'items[0]["title"]')" "All good"
check "fold: the group is one row after a rule, and its rows are not in the main menu" "$(q '[i["kind"] for i in items]')" "['info', 'header', 'info', 'info', 'separator', 'group']"
check "fold: the row counts each state" "$(q 'item("Side list")["subtitle"]')" "1 good · 1 off · 1 to look at · 1 not checked"
check "fold: and carries the worst state as its mark" "$(q 'item("Side list")["state"] + "|" + item("Side list")["symbol"] + "|" + item("Side list")["tint"]')" "look|exclamationmark.triangle.fill|amber"
check "fold: its rows sit under it, in order, each with its own mark" "$(q '[(i["title"], i["mark"]) for i in item("Side list")["items"]]')" "[('s1', '✓'), ('s2', '–'), ('s3', '!'), ('s4', '?')]"
check "fold: a row the check cannot judge is a grey question mark, and is no fault" "$(q 'item("Side list")["items"][3]["symbol"] + "|" + item("Side list")["items"][3]["tint"] + "|" + item("Side list")["items"][3]["subtitle"]')" "questionmark.circle|grey|cannot be told from here"
check "fold: a group the config names and the check does not print adds nothing" "$(q 'sum(1 for i in items if i["kind"] == "group")')" "1"
has "fold: --print shows the group with its mark and its count" "$out" "▾ ! Side list  ·  1 good · 1 off · 1 to look at · 1 not checked"
has "fold: --print shows its rows under it" "$out" "    – s2  ·  not started"
printf '%s\n' '{"rows": [{"name": "s1", "state": "bad", "detail": "down", "group": "Side list"}, {"name": "s2", "state": "look", "detail": "slow", "group": "Side list", "counted": false}]}' > "$HOME/bin/status.out"
run render --config "$foldcfg" --state "$work/state" >/dev/null 2>&1; check "fold: a folded row is counted unless it says otherwise" "$?" 1
check "fold: the count leaves out the row that is not counted" "$(q 'm["bar"]["text"] + m["bar"]["tint"] + "|" + items[0]["title"]')" "1red|1 needs a look: s1"
check "fold: the group's mark is its worst row, counted or not" "$(q 'item("Side list")["state"] + "|" + item("Side list")["subtitle"]')" "bad|1 to look at · 1 failing"
check "fold: with only folded rows the menu is the first line, a rule and the group" "$(q '[i["kind"] for i in items]')" "['info', 'separator', 'group']"
printf '%s\n' "$side_status" > "$HOME/bin/status.out"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
check "fold: without fold in the config the same rows stay in the main menu, under their header" "$(q '[i["title"] for i in items if i["kind"] == "header"]')" "['Jobs', 'Side list', 'Jobs']"
check "fold: and a row that is not counted is still not counted there" "$(q 'repr(m["bar"]["text"])')" "''"
family_status='{"rows": [
 {"name": "a", "state": "good", "detail": "fine", "group": "Jobs", "family": "Pair"},
 {"name": "b", "state": "good", "detail": "fine", "group": "Jobs"},
 {"name": "c", "state": "look", "detail": "slow", "group": "Jobs", "family": "Pair"},
 {"name": "s0", "state": "good", "detail": "ready", "group": "Side list", "counted": false},
 {"name": "k1", "state": "good", "detail": "ready", "group": "Side list", "counted": false, "family": "Kin"},
 {"name": "k2", "state": "look", "detail": "its file is gone", "group": "Side list", "counted": false, "family": "Kin"},
 {"name": "k3", "state": "unknown", "detail": "remote", "group": "Side list", "counted": false, "family": "Kin"},
 {"name": "lone", "state": "off", "detail": "not started", "group": "Side list", "counted": false, "family": "Solo"},
 {"name": "odd", "state": "good", "detail": "fine", "group": "Side list", "counted": false, "family": ["not", "words"]}]}'
printf '%s\n' "$family_status" > "$HOME/bin/status.out"
out="$(run render --config "$foldcfg" --state "$work/state" --print 2>&1)"; check "family: rows of a family render, and c's look is counted" "$?" 1
q2() { q "next(i for i in item(\"Side list\")[\"items\"] if i.get(\"title\") == \"Kin (3)\")$1"; }
check "family: in a folded group, a family of three is one submenu among its rows, in place" "$(q '[(i["kind"], i["title"]) for i in item("Side list")["items"]]')" "[('info', 's0'), ('group', 'Kin (3)'), ('info', 'lone'), ('info', 'odd')]"
check "family: the submenu holds its three rows, in order, each with its own mark" "$(q 'list((i["title"], i["mark"]) for i in item("Side list")["items"][1]["items"])')" "[('k1', '✓'), ('k2', '!'), ('k3', '?')]"
check "family: its mark is the worst of its rows" "$(q2 '["state"]')" "look"
check "family: and it counts each state" "$(q2 '["subtitle"]')" "1 good · 1 to look at · 1 not checked"
check "family: its mark carries shape and colour" "$(q2 '["symbol"]')|$(q2 '["tint"]')|$(q2 '["mark"]')" "exclamationmark.triangle.fill|amber|!"
check "family: the folded group still counts every row, the family's too" "$(q 'item("Side list")["subtitle"] + "|" + item("Side list")["state"]')" "3 good · 1 off · 1 to look at · 1 not checked|look"
check "family: a family of one row stays a row" "$(q 'sum(1 for i in item("Side list")["items"] if i.get("title", "").startswith("Solo"))')" "0"
check "family: in the main menu too, at the place of its first row" "$(q '[(i["kind"], i.get("title")) for i in items[1:4]]')" "[('header', 'Jobs'), ('group', 'Pair (2)'), ('info', 'b')]"
check "family: and the main menu's family carries its worst row" "$(q 'item("Pair (2)")["state"] + "|" + item("Pair (2)")["subtitle"]')" "look|1 good · 1 to look at"
has "family: --print shows the submenu inside the folded group" "$out" "    ▾ ! Kin (3)  ·  1 good · 1 to look at · 1 not checked"
has "family: --print shows its rows one level further in" "$out" "        ? k3  ·  remote"
check "family: the status keeps the family, and leaves it out where none is set" "$("$PY" -I -c 'import json,sys; r=json.load(open(sys.argv[1]))["rows"]; print([x.get("family") for x in r])' "$work/state/status.json")" "['Pair', None, 'Pair', None, 'Kin', 'Kin', 'Kin', 'Solo', None]"
check "family: the menu is still version 1" "$(q 'm["version"]')" "1"

# ---- the wide layout: two columns, the left side's text on the button, and a question before an entry runs ----
cat > "$HOME/bin/left.sh" <<'EOF'
#!/bin/sh
cat "$(dirname "$0")/left.out" 2>/dev/null
exit 0
EOF
chmod 755 "$HOME/bin/left.sh"
printf '\nON · 1 open\nsecond line, never shown\n' > "$HOME/bin/left.out"
widecfg="$work/cfg/wide.json"
wide_rest='"status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5, "fold": ["Side list"]},
 "open_with": ["HOMEDIR/bin/opener.sh"],
 "left": {"title": "Agent", "symbol": "waveform.path.ecg", "groups": ["Side list"], "status": {"command": ["HOMEDIR/bin/left.sh"], "timeout_seconds": 5}},
 "entries": [
  {"id": "job", "title": "Run the job", "command": ["HOMEDIR/bin/job.sh"], "side": "left",
   "confirm": {"title": "Run the job?", "lines": ["It writes one line.", "Nothing else changes."], "copy": "sh ~/bin/job.sh --look", "button": "Run"}},
  {"id": "runbook", "title": "Open the runbook", "open": "~/pages/RUNBOOK.md", "side": "right"}
 ]}'
mkcfg "$widecfg" "{\"name\": \"Runbook\", \"path\": \"/usr/bin:/bin\", \"layout\": \"wide\", $wide_rest"
out="$(run doctor --config "$widecfg" 2>&1)"; check "wide: doctor passes a wide config" "$?" 0
has "wide: doctor names the layout" "$out" "layout   wide"
has "wide: doctor names the left side and its groups" "$out" 'left     "Agent": groups Side list'
has "wide: doctor names the command behind the button's text" "$out" "the button's text comes from $HOME/bin/left.sh"
has "wide: doctor marks an entry on the left that asks first" "$out" "· left   · asks first"
printf '%s\n' "$side_status" > "$HOME/bin/status.out"
out="$(run render --config "$widecfg" --state "$work/state" --print 2>&1)"; check "wide: renders, all good" "$?" 0
check "wide: the menu is version 2 and says it is wide" "$(q 'str(m["version"]) + " " + m["layout"]')" "2 wide"
check "wide: the button's left side: title, picture, and the first line printed" "$(q 'json.dumps(m["bar"]["left"], ensure_ascii=False, sort_keys=True)')" '{"symbol": "waveform.path.ecg", "text": "ON · 1 open", "title": "Agent"}'
check "wide: the count stays on the right, where it was" "$(q 'repr(m["bar"]["text"]) + m["bar"]["symbol"]')" "''checklist"
has "wide: the tooltip reads left to right, the left side first" "$(q 'm["bar"]["tooltip"]')" "Agent: ON · 1 open · Runbook: all good, checked "
check "wide: every group is one row, in the order the check printed them" "$(q '[(i["kind"], i.get("title", "")) for i in items]')" "[('info', 'All good'), ('separator', ''), ('group', 'Jobs'), ('group', 'Side list'), ('separator', ''), ('action', 'Run the job'), ('action', 'Open the runbook')]"
check "wide: a group named on the left says so, and the others say nothing" "$(q '[i.get("side") for i in items]')" "[None, None, None, 'left', None, 'left', None]"
check "wide: a folded group still counts its rows" "$(q 'item("Jobs")["subtitle"] + "|" + item("Side list")["subtitle"]')" "2 good|1 good · 1 off · 1 to look at · 1 not checked"
check "wide: an entry that asks first carries its question whole" "$(q 'json.dumps(act("job")["confirm"], sort_keys=True)')" '{"button": "Run", "copy": "sh ~/bin/job.sh --look", "lines": ["It writes one line.", "Nothing else changes."], "title": "Run the job?"}'
check "wide: an entry that does not ask carries no question" "$(q '"confirm" in act("runbook")')" "False"
has "wide: --print shows the left column under its title" "$out" "  ◀ LEFT COLUMN: Agent"
has "wide: --print shows the left side's text on the button line" "$out" "[waveform.path.ecg] ON · 1 open  |  [checklist]"
has "wide: --print marks the entry that asks first" "$out" "▸ Run the job  (asks first)"
printf 'a line of more than forty characters, which the button cannot hold\n' > "$HOME/bin/left.out"
run render --config "$widecfg" --state "$work/state" >/dev/null 2>&1
check "wide: the button's text is cut to 40 characters" "$(q 'str(len(m["bar"]["left"]["text"])) + m["bar"]["left"]["text"][-1]')" "40…"
: > "$HOME/bin/left.out"
run render --config "$widecfg" --state "$work/state" >/dev/null 2>&1
check "wide: a left command that prints nothing shows a question mark" "$(q 'm["bar"]["left"]["text"]')" "?"
has "wide: and the tooltip says why" "$(q 'm["bar"]["tooltip"]')" "Agent: ? (the left side's command printed nothing (exit 0))"
mkcfg "$widecfg" "{\"name\": \"Runbook\", \"path\": \"/usr/bin:/bin\", \"layout\": \"wide\", $(printf '%s' "$wide_rest" | sed 's|HOMEDIR/bin/left.sh|HOMEDIR/bin/gone.sh|')"
run render --config "$widecfg" --state "$work/state" >/dev/null 2>&1
check "wide: a left command that cannot start shows a question mark" "$(q 'm["bar"]["left"]["text"]')" "?"
has "wide: and the tooltip says it could not start" "$(q 'm["bar"]["tooltip"]')" "the left side's command could not start"
printf 'ON\n' > "$HOME/bin/left.out"
mkcfg "$widecfg" "{\"name\": \"Runbook\", \"path\": \"/usr/bin:/bin\", \"layout\": \"classic\", $wide_rest"
out="$(run render --config "$widecfg" --state "$work/state" --print 2>&1)"
check "classic: one word back: no layout, no sides, no text on the button's left" "$(q '"layout" in m, any("side" in i for i in items), "left" in m["bar"]')" "(False, False, False)"
check "classic: the groups fold as the config says, as before" "$(q '[i["kind"] for i in items]')" "['info', 'header', 'info', 'info', 'separator', 'group', 'separator', 'action', 'action']"
check "classic: a question still travels with its entry, so the menu is version 2" "$(q 'str(m["version"]) + " " + act("job")["confirm"]["title"]')" "2 Run the job?"
has "classic: doctor says the left side waits for the wide layout" "$(run doctor --config "$widecfg" 2>&1)" "(read only when the layout is wide)"
tryc "a layout the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "layout": "double"}' 'layout is "classic"'
tryc "a side that is neither left nor right" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp", "side": "middle"}]}' 'side is "left" or "right"'
tryc "a question with no title" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp", "confirm": {"lines": ["x"]}}]}' "confirm.title must be"
tryc "a line to copy on two lines" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp", "confirm": {"title": "Sure?", "copy": "one\ntwo"}}]}' "confirm.copy must be one line"
tryc "a word in a question the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp", "confirm": {"title": "Sure?", "colour": "red"}}]}' "does not know: colour"
tryc "left groups that are not a list of names" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "left": {"groups": "Side list"}}' "left.groups must be a list"
tryc "a left side with a word the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "left": {"colour": "red"}}' "does not know: colour"
tryc "a left command that is not a full path" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "left": {"status": {"command": ["left.sh"]}}}' "left.status.command: the first word must be a full path"

# ---- the same menus, digested: a config with no word of version 3 renders byte for byte as the core before it did ----
golden="$here/runbook-tray.golden.txt"
gout="$("$PY" -I -B "$here/runbook-tray.golden.py" "$tool" "$work/golden" 2>&1)"
check "golden: every version 1 and 2 menu is byte for byte what the core at be8e310 wrote (36 digests)" "$gout" "$(cat "$golden")"
check "golden: nine menus of each version, and each also as --print shows it" "$(grep -c 'menu.json (version 1)' "$golden") $(grep -c 'menu.json (version 2)' "$golden") $(grep -c ': --print$' "$golden")" "9 9 18"
gout="$("$PY" -I -B "$here/runbook-tray.golden.py" "$tool" "$work/golden3" v3 2>&1)"
check "golden: every version 3 menu is byte for byte what the core at 1c03136 wrote (12 digests)" "$gout" "$(cat "$here/runbook-tray.golden-v3.txt")"
check "golden: six menus of version 3, and each also as --print shows it" "$(grep -c 'menu.json (version 3)' "$here/runbook-tray.golden-v3.txt") $(grep -c ': --print$' "$here/runbook-tray.golden-v3.txt")" "6 6"
gout="$("$PY" -I -B "$here/runbook-tray.golden.py" "$tool" "$work/golden4" v4 2>&1)"
check "golden: every version 4 menu (an each with no pick) is byte for byte what the core at 0ec0e56 wrote (8 digests)" "$gout" "$(cat "$here/runbook-tray.golden-v4.txt")"
check "golden: three menus of version 4 and one where the group was not printed, each also as --print shows it" "$(grep -c 'menu.json (version 4)' "$here/runbook-tray.golden-v4.txt") $(grep -c 'menu.json (version 3)' "$here/runbook-tray.golden-v4.txt") $(grep -c ': --print$' "$here/runbook-tray.golden-v4.txt")" "3 1 4"

# ---- version 3: the button in parts, lines to read, a notice in place of a question, an offer, the board ----
cat > "$HOME/bin/feed.sh" <<'EOF'
#!/bin/sh
d="$(dirname "$0")"
cat "$d/feed.out" 2>/dev/null
exit "$(cat "$d/feed.code" 2>/dev/null || echo 0)"
EOF
chmod 755 "$HOME/bin/feed.sh"
v3cfg="$work/cfg/v3.json"
v3_rest='"status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5},
 "open_with": ["HOMEDIR/bin/opener.sh"],
 "groups": {"Side list": {"symbol": "alarm", "bar": true}, "Never seen": {"bar": true}, "Checks": {}},
 "left": {"title": "Agent", "symbol": "waveform.path.ecg", "groups": ["Side list"],
          "status": {"command": ["HOMEDIR/bin/left.sh"], "timeout_seconds": 5},
          "feed": {"command": ["HOMEDIR/bin/feed.sh"], "timeout_seconds": 5}},
 "entries": [
  {"id": "job", "title": "Run the job", "command": ["HOMEDIR/bin/job.sh"], "side": "left",
   "confirm": {"title": "Run the job?", "lines": ["It writes one line."], "button": "Run"}},
  {"id": "resume", "title": "Resume", "command": ["HOMEDIR/bin/job.sh"], "side": "left"},
  {"id": "runbook", "title": "Open the runbook", "open": "~/pages/RUNBOOK.md", "side": "right"},
  {"id": "log", "title": "Open the log", "open": "HOMEDIR/pages/runs_{date:%Y%m%d}.log", "open_with": ["HOMEDIR/bin/opener.sh", "-a", "Console"], "side": "left"}
 ]}'
mkv3() { mkcfg "$v3cfg" "{\"name\": \"Runbook\", \"path\": \"/usr/bin:/bin\", \"layout\": \"$1\", ${2:-}$v3_rest"; }
v3_status='{"rows": [
 {"name": "b", "state": "look", "detail": "slow", "group": "Checks"},
 {"name": "c", "state": "bad", "detail": "stopped", "group": "Checks"},
 {"name": "s1", "state": "bad", "detail": "missed", "group": "Side list"},
 {"name": "s2", "state": "unknown", "detail": "no date", "group": "Side list", "counted": false},
 {"name": "s3", "state": "look", "detail": "soon", "group": "Side list", "counted": false}]}'
v3_calm='{"rows": [
 {"name": "b", "state": "good", "detail": "fine", "group": "Checks"},
 {"name": "s1", "state": "good", "detail": "in time", "group": "Side list"},
 {"name": "s2", "state": "unknown", "detail": "no date", "group": "Side list", "counted": false}]}'
feed_paused='{"text": "PAUSED", "state": "paused since the restart", "tint": "amber",
 "rows": [{"title": "Paused since the restart", "detail": "It waits for you.", "symbol": "pause.circle", "tint": "amber"},
          {"title": "Today: 9 passes"}],
 "entries": {"job": {"notice": {"title": "Already done", "lines": ["Nothing was changed."]}},
             "resume": {"confirm": {"title": "Resume?", "lines": ["It runs at once."], "button": "Resume"},
                        "offer": {"key": "login Dec 4 07:27", "title": "Paused since the restart", "lines": ["Resume it?", "Nobody acts on a trigger."], "button": "Resume it", "decline": "Stay paused"}},
             "stranger": {"notice": {"title": "Not an entry here", "lines": []}}}}'
feed_on='{"text": "ON", "state": "its passes are on", "tint": "none",
 "rows": [{"title": "Today: 9 passes · 6.6M tokens · $6.13 list · 0 failed", "detail": "Week since Tue Dec 8 09:00: 136 passes. List price.", "symbol": "chart.bar"}],
 "entries": {"resume": {"notice": {"title": "Already running", "lines": ["Its passes are on."], "copy": "sh ~/bin/job.sh status"}}}}'
printf 'FROM THE STATUS COMMAND\n' > "$HOME/bin/left.out"
printf '%s\n' "$feed_paused" > "$HOME/bin/feed.out"; printf '%s\n' "$v3_status" > "$HOME/bin/status.out"
mkv3 wide
out="$(run doctor --config "$v3cfg" 2>&1)"; check "v3: doctor passes a config with groups, a feed and an opener of its own" "$?" 0
has "v3: doctor names the feed" "$out" "come from the feed $HOME/bin/feed.sh   [found; up to 5 s]"
has "v3: doctor says the status command is not run beside a feed" "$out" "(not run: the feed stands in for it)"
has "v3: doctor names a group's picture and its part of the button" "$out" 'group    "Side list": its picture is alarm · its own part of the button'
has "v3: doctor names an entry's own opener, and a dated page in another form" "$out" "runs_{date:%Y%m%d}.log with $HOME/bin/opener.sh -a Console   [found]   [a dated page]"
out="$(run render --config "$v3cfg" --state "$work/state" --print 2>&1)"; check "v3: renders, and something needs a look" "$?" 1
check "v3: the menu is version 3" "$(q 'm["version"]')" "3"
check "v3: the button in three parts, in order: the group, the left side, the rest" "$(q '[p["key"] for p in m["bar"]["segments"]]')" "['group:Side list', 'left', 'main']"
check "v3: the group's part wears the picture the config names, with its own count and colour" "$(q 'json.dumps(m["bar"]["segments"][0], sort_keys=True)')" '{"key": "group:Side list", "symbol": "alarm", "text": "1", "tint": "red"}'
check "v3: the left part carries the feed's text and tint" "$(q 'json.dumps(m["bar"]["segments"][1], sort_keys=True)')" '{"key": "left", "symbol": "waveform.path.ecg", "text": "PAUSED", "tint": "amber"}'
check "v3: the rest counts what is left" "$(q 'json.dumps(m["bar"]["segments"][2], sort_keys=True)')" '{"key": "main", "symbol": "checklist", "text": "2", "tint": "red"}'
check "v3: the parts' counts add up to the whole count" "$(q 'sum(int(p["text"] or 0) for p in m["bar"]["segments"] if p["key"] != "left") == int(m["bar"]["text"]) == 3')" "True"
check "v3: the whole count, colour and left side stay as version 2 writes them" "$(q 'm["bar"]["text"] + m["bar"]["tint"] + m["bar"]["symbol"] + "|" + json.dumps(m["bar"]["left"], sort_keys=True)')" '3redchecklist|{"symbol": "waveform.path.ecg", "text": "PAUSED", "title": "Agent"}'
has "v3: the tooltip carries the feed's few words" "$(q 'm["bar"]["tooltip"]')" "Agent: PAUSED (paused since the restart) · Runbook: 3 need a look: b, c, s1"
hasnt "v3: the status command of the left side is not run beside a feed" "$(q 'json.dumps(m)')" "FROM THE STATUS COMMAND"
check "v3: a group the config gives a picture wears it, in the colour of its worst row" "$(q 'item("Side list")["symbol"] + "|" + item("Side list")["tint"] + "|" + item("Side list")["state"]')" "alarm|red|bad"
check "v3: a group with no picture of its own keeps its state mark" "$(q 'item("Checks")["symbol"]')" "xmark.octagon.fill"
check "v3: the feed's lines are notes under the first line, on the left" "$(q '[(i["kind"], i.get("side")) for i in items[:4]]')" "[('info', None), ('note', 'left'), ('note', 'left'), ('separator', None)]"
check "v3: a note has its words, picture, colour and a quiet mark" "$(q 'json.dumps(items[1], sort_keys=True, ensure_ascii=False)')" '{"kind": "note", "mark": "·", "side": "left", "subtitle": "It waits for you.", "symbol": "pause.circle", "tint": "amber", "title": "Paused since the restart"}'
check "v3: a note with no picture has none" "$(q '"symbol" in items[2], items[2]["tint"], items[2]["subtitle"]')" "(False, 'none', '')"
check "v3: a note is never counted" "$(q 'm["bar"]["text"] + "|" + items[0]["title"]')" "3|3 need a look: b, c, s1"
check "v3: a notice from the feed stands in place of the entry's question" "$(q '"notice" in act("job"), "confirm" in act("job"), act("job")["notice"]["title"], act("job")["notice"]["button"]')" "(True, False, 'Already done', 'OK')"
check "v3: the feed may give an entry a question, and an offer beside it" "$(q 'act("resume")["confirm"]["title"] + "|" + json.dumps(act("resume")["offer"], sort_keys=True)')" 'Resume?|{"button": "Resume it", "decline": "Stay paused", "key": "login Dec 4 07:27", "lines": ["Resume it?", "Nobody acts on a trigger."], "title": "Paused since the restart"}'
check "v3: the offer's key passes through as written" "$(q 'act("resume")["offer"]["key"]')" "login Dec 4 07:27"
hasnt "v3: the feed's word about an id the config does not have is dropped" "$(q 'json.dumps(m)')" "Not an entry here"
has "v3: --print shows the button in parts" "$out" "the button, in parts:  [alarm red] 1  [waveform.path.ecg amber] PAUSED  [checklist red] 2"
has "v3: --print shows a note as a line to read" "$out" "    · Paused since the restart  ·  It waits for you."
has "v3: --print marks an entry that only tells" "$out" "▸ Run the job  (tells, and does not run: Already done)"
has "v3: --print marks an offer" "$out" "▸ Resume  (asks first)  (offers once: Paused since the restart)"
printf '%s\n' '{"text": "ON", "entries": {"job": {}}}' > "$HOME/bin/feed.out"
run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
check "v3: a feed that says nothing of an entry leaves it the config's question" "$(q 'act("job")["confirm"]["title"], "notice" in act("job")')" "('Run the job?', False)"
check "v3: with no notes and no notice the menu is still version 3, for its parts" "$(q 'm["version"], any(i["kind"] == "note" for i in items)')" "(3, False)"
printf '%s\n' '{"text": "ON", "entries": {"job": {"confirm": {"title": "Sure, now?", "lines": ["Its last pass was 3 min ago."], "button": "Run"}}}}' > "$HOME/bin/feed.out"
run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
check "v3: a feed may put another question in place of the config's" "$(q 'act("job")["confirm"]["title"]')" "Sure, now?"
# a feed that cannot be used: ? on the button, the reason in the tooltip, and the config's own question on every entry
badfeed() {
  printf '%s\n' "$2" > "$HOME/bin/feed.out"
  run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
  check "v3, a bad feed ($1): ? on the button, and the entry keeps the config's question" "$(q 'm["bar"]["left"]["text"], act("job")["confirm"]["title"], "notice" in act("job"), "offer" in act("resume"), any(i["kind"] == "note" for i in items)')" "('?', 'Run the job?', False, False, False)"
  has "v3, a bad feed ($1): the tooltip says why" "$(q 'm["bar"]["tooltip"]')" "$3"
}
badfeed "not JSON" 'Traceback: it broke' "Agent: ? (the left side's feed did not print JSON (exit 0): Traceback: it broke)"
badfeed "no text" '{"rows": []}' "the left side's feed is not as the contract says: text must be a short line"
badfeed "rows that are not a list" '{"text": "ON", "rows": "one line"}' "rows must be a list of up to 8 rows"
badfeed "a question and a notice for one entry" '{"text": "ON", "entries": {"job": {"confirm": {"title": "A?"}, "notice": {"title": "B"}}}}' "has a question and a notice; it is one or the other"
badfeed "a notice with no title" '{"text": "ON", "entries": {"job": {"notice": {"lines": ["x"]}}}}' "notice.title must be 1 to 80 characters"
badfeed "an offer with no key" '{"text": "ON", "entries": {"resume": {"offer": {"title": "Resume?"}}}}' "offer.key must be"
badfeed "a notice and an offer for one entry" '{"text": "ON", "entries": {"job": {"notice": {"title": "B"}, "offer": {"key": "k", "title": "C"}}}}' "an entry that only tells cannot be offered"
badfeed "a word the contract does not have" '{"text": "ON", "colour": "red"}' "does not know: colour"
badfeed "a colour the contract does not have" '{"text": "ON", "tint": "purple"}' "tint must be one of"
check "v3, a bad feed: the button's left part is the question mark, in the bar's own colour" "$(q 'json.dumps(m["bar"]["segments"][1], sort_keys=True)')" '{"key": "left", "symbol": "waveform.path.ecg", "text": "?", "tint": "none"}'
echo 3 > "$HOME/bin/feed.code"; badfeed "it ended with an error and printed no JSON" '' "the left side's feed did not print JSON (exit 3)"; echo 0 > "$HOME/bin/feed.code"
printf '%s\n' "$feed_on" > "$HOME/bin/feed.out"; printf '%s\n' "$v3_calm" > "$HOME/bin/status.out"
run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1; check "v3: all good is exit 0" "$?" 0
check "v3: all good: three parts, none with a colour or a count" "$(q '[(p["key"], p["tint"], p["text"]) for p in m["bar"]["segments"]]')" "[('group:Side list', 'none', ''), ('left', 'none', 'ON'), ('main', 'none', '')]"
check "v3: a notice may carry a line to copy" "$(q 'act("resume")["notice"]["copy"]')" "sh ~/bin/job.sh status"
printf 'Traceback: it broke\n' > "$HOME/bin/status.out"
run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
check "v3: when the check did not run, the rest is a question mark and the left side still speaks" "$(q '[(p["key"], p["text"]) for p in m["bar"]["segments"]], items[1]["kind"]')" "([('left', 'ON'), ('main', '?')], 'note')"
printf '%s\n' "$v3_status" > "$HOME/bin/status.out"; printf '%s\n' "$feed_paused" > "$HOME/bin/feed.out"
mkv3 wide '"board": "panel", '
run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
check "v3: board panel is written for the shell" "$(q 'm["board"]')" "panel"
has "v3: doctor names the board" "$(run doctor --config "$v3cfg" 2>&1)" "board    panel   (the two columns in a panel of their own)"
mkv3 wide '"board": "menu", '
run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
check "v3: board menu is the menu as before, so nothing is written" "$(q '"board" in m')" "False"
mkv3 classic '"board": "panel", '
out="$(run render --config "$v3cfg" --state "$work/state" --print 2>&1)"
check "v3: classic is the one word back: version 2 or lower, and no word of version 3" "$(q 'm["version"] <= 2, "segments" in m["bar"], "board" in m, any(i["kind"] == "note" or "notice" in i or "offer" in i for i in items), act("job")["confirm"]["title"]')" "(True, False, False, False, 'Run the job?')"
check "v3: classic: a group keeps its state mark, and the feed is not run" "$(q 'sum(1 for i in items if i.get("symbol") == "alarm"), "PAUSED" in json.dumps(m)')" "(0, False)"
has "v3: classic: doctor says the groups wait for the wide layout" "$(run doctor --config "$v3cfg" 2>&1)" 'its own part of the button   (read only when the layout is wide)'
# version 3 only where one of its words is written: a group's picture alone is drawn by a version 2 shell as it is
mkcfg "$work/cfg/v2pic.json" '{"name": "Runbook", "path": "/usr/bin:/bin", "layout": "wide", "status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5}, "groups": {"Side list": {"symbol": "alarm"}}}'
run render --config "$work/cfg/v2pic.json" --state "$work/state" >/dev/null 2>&1
check "v3: a group's own picture alone is still version 2, with no parts" "$(q 'm["version"], item("Side list")["symbol"], "segments" in m["bar"]')" "(2, 'alarm', False)"
# ---- version 4: an entry that serves the rows of a group, one row at a time ("each") ----
v4cfg="$work/cfg/v4.json"
v4_json='{"name": "Runbook", "path": "/usr/bin:/bin", "layout": "LAYOUT", "board": "panel",
 "status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5},
 "groups": {"Side list": {"symbol": "alarm", "bar": true}},
 "left": {"title": "Agent", "symbol": "waveform.path.ecg", "groups": ["Side list"], "feed": {"command": ["HOMEDIR/bin/feed.sh"], "timeout_seconds": 5}},
 "entries": [
  {"id": "job", "title": "Run the job", "command": ["HOMEDIR/bin/job.sh"], "side": "left", "confirm": {"title": "Run the job?", "lines": ["It writes one line."], "button": "Run"}},
  {"id": "resume", "title": "Resume", "command": ["HOMEDIR/bin/job.sh"], "side": "left"},
  {"id": "stamp", "title": "I traded today", "command": ["HOMEDIR/bin/job.sh", "list"], "side": "left",
   "each": {"group": "Side list", "title": "Traded today", "args": ["--choose", "{row}", "--date", "{date}"],
            "confirm": {"title": "Stamp {row}?", "lines": ["Its last trade becomes {date}."], "button": "Stamp"},
            "facts": {"command": ["HOMEDIR/bin/facts.sh"], "timeout_seconds": 5}}},
  {"id": "runbook", "title": "Open the runbook", "open": "~/pages/RUNBOOK.md"}]}'
mkv4() { mkcfg "$v4cfg" "$(printf '%s' "$v4_json" | sed "s/LAYOUT/$1/")"; }
feed_v4='{"text": "ON", "state": "its passes are on", "tint": "none", "rows": [{"title": "Today: 9 passes", "symbol": "chart.bar"}],
 "entries": {"resume": {"notice": {"title": "Already running", "lines": ["Its passes are on."]}},
             "job": {"offer": {"key": "login Dec 6 09:00", "title": "Run it now?", "lines": ["Asked once."], "button": "Run it", "decline": "Not now"}}}}'
cat > "$HOME/bin/facts.sh" <<'EOF'
#!/bin/sh
d="$(dirname "$0")"
cat "$d/facts.out" 2>/dev/null
exit "$(cat "$d/facts.code" 2>/dev/null || echo 0)"
EOF
chmod 755 "$HOME/bin/facts.sh"; printf '{"rows": {}}\n' > "$HOME/bin/facts.out"
printf '%s\n' "$feed_v4" > "$HOME/bin/feed.out"; printf '%s\n' "$v3_status" > "$HOME/bin/status.out"; mkv4 wide
out="$(run doctor --config "$v4cfg" 2>&1)"; check "v4: doctor passes an entry that serves a group's rows" "$?" 0
has "v4: doctor says which group, and the words on each row" "$out" '· also on each row of "Side list" (Traded today)'
out="$(run render --config "$v4cfg" --state "$work/state" --print 2>&1)"
check "v4: the menu is version 4, and the board is a panel" "$(q 'm["version"], m["board"]')" "(4, 'panel')"
check "v4: the group's one row carries the entry, its words, that it takes a day, and its question" "$(q 'json.dumps(item("Side list")["each"], sort_keys=True)')" '{"confirm": {"button": "Stamp", "lines": ["Its last trade becomes {date}."], "title": "Stamp {row}?"}, "date": true, "id": "stamp", "title": "Traded today"}'
check "v4: no other group carries it, and the entry itself is still an entry" "$(q 'sum(1 for i in items if "each" in i), act("stamp")["title"]')" "(1, 'I traded today')"
has "v4: --print marks the group" "$out" "Side list  (on each row: Traded today)"
run act stamp --row s2 --date 2026-12-10 --config "$v4cfg" --state "$work/state" >/dev/null 2>&1; check "v4: act for one row and a day is exit 0" "$?" 0
has "v4: the entry's command ran with the row and the day added, each as one word" "$(head -1 "$work/state/actions/stamp.log")" "job.sh list --choose s2 --date 2026-12-10"
run act stamp --row s3 --config "$v4cfg" --state "$work/state" >/dev/null 2>&1
has "v4: with no day given, the day is today" "$(head -1 "$work/state/actions/stamp.log")" "--choose s3 --date $(date +%Y-%m-%d)"
run act stamp --config "$v4cfg" --state "$work/state" >/dev/null 2>&1; check "v4: with no row, the entry runs as it always did" "$? $(head -1 "$work/state/actions/stamp.log" | grep -c -e '--choose')" "0 0"
tryact() { out="$(run act "$@" --config "$v4cfg" --state "$work/state" 2>&1)"; check "v4: $label is refused, exit 2" "$?" 2; }
label="a row the last check did not print in that group"; tryact stamp --row nobody; has "v4: and it says so" "$out" "is not a row the last check printed in 'Side list'"
label="a row of another group"; tryact stamp --row b
label="a day in the future"; tryact stamp --row s2 --date 2999-01-01; has "v4: and it says what a day is" "$out" "today or earlier"
label="a day that is not a day"; tryact stamp --row s2 --date tomorrow
label="a day with no row"; tryact stamp --date 2026-12-10
label="a row for an entry that serves no group"; tryact job --row s2
check "v4: a refusal runs nothing: the last run is still the one with no row" "$(head -1 "$work/state/actions/stamp.log" | grep -c -e '--choose')" "0"
# facts: what the entry's own command knows about the rows, laid over what the check printed
rows3() { q '[(c["title"], c["subtitle"], c.get("aside"), c.get("each")) for c in item("Side list")["items"]]'; }
asprinted="[('s1', 'missed', None, None), ('s2', 'no date', None, None), ('s3', 'soon', None, None)]"
run render --config "$v4cfg" --state "$work/state" >/dev/null 2>&1
check "v4 facts: with none, the rows are as the check printed them" "$(rows3)" "$asprinted"
printf '%s\n' '{"rows": {"s1": {"aside": "closes 16:10 ET"}, "s2": {"detail": "Last trade Wed Dec 9, 2026. Its rule cannot be counted from one date.", "aside": "closes 16:59 ET"}, "s3": {"offer": false, "detail": "Not opened yet."}, "nobody": {"aside": "x"}, "s9": "not a set", "s8": {"offer": "no"}}}' > "$HOME/bin/facts.out"
out="$(run render --config "$v4cfg" --state "$work/state" --print 2>&1)"
check "v4 facts: a few words beside a row, true words in place of the check's, and a row the entry is not offered on" "$(rows3)" "[('s1', 'missed', 'closes 16:10 ET', None), ('s2', 'Last trade Wed Dec 9, 2026. Its rule cannot be counted from one date.', 'closes 16:59 ET', None), ('s3', 'Not opened yet.', None, False)]"
has "v4 facts: --print shows the words beside, and the row that is not offered" "$out" "✕ s1  [closes 16:10 ET]  ·  missed"
has "v4 facts: --print marks the row that is not offered" "$out" "s3  (not offered)  ·  Not opened yet."
has "v4 facts: doctor names the command" "$(run doctor --config "$v4cfg" 2>&1)" "with facts from $HOME/bin/facts.sh [found]"
label="a row the facts do not offer"; tryact stamp --row s3; has "v4 facts: and it says so" "$out" "is not offered on the row 's3'"
printf 'not json\n' > "$HOME/bin/facts.out"; run render --config "$v4cfg" --state "$work/state" >/dev/null 2>&1
check "v4 facts: facts that are not JSON change nothing, and the menu is still drawn" "$(rows3) $(q 'm["version"]')" "$asprinted 4"
printf '{"rows": ["s1"]}\n' > "$HOME/bin/facts.out"; run render --config "$v4cfg" --state "$work/state" >/dev/null 2>&1
check "v4 facts: facts of another shape change nothing" "$(rows3)" "$asprinted"
printf '{"rows": {"s1": {"aside": "closes 16:10 ET"}}}\n' > "$HOME/bin/facts.out"; echo 3 > "$HOME/bin/facts.code"; run render --config "$v4cfg" --state "$work/state" >/dev/null 2>&1
check "v4 facts: a facts command that fails changes nothing" "$(rows3)" "$asprinted"
echo 0 > "$HOME/bin/facts.code"; printf '{"rows": {}}\n' > "$HOME/bin/facts.out"
mkv4 classic
run render --config "$v4cfg" --state "$work/state" >/dev/null 2>&1
check "v4: classic is the one word back: version 2 or lower, and no group carries the entry" "$(q 'm["version"] <= 2, any("each" in i for i in items), "board" in m')" "(True, False, False)"
mkv4 wide
tryc "each on an entry that opens a page" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp", "each": {"group": "G", "args": ["{row}"]}}]}' "each goes with command"
tryc "each with no place for the row" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "each": {"group": "G", "args": ["--all"]}}]}' "one of them holding {row}"
tryc "each with no group" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "each": {"args": ["{row}"]}}]}' "each.group must be the name of a status group"
# ---- version 5: the entry itself shows its group's rows to tick ("pick"), and act takes several rows in one run ----
v5cfg="$work/cfg/v5.json"
# mkv5 LAYOUT PICK: the version 4 config, with PICK (JSON) as the pick of the entry that serves each row
mkv5() { mkv4 "$1"; "$PY" -I -c 'import json,sys; c=json.load(open(sys.argv[1])); next(e for e in c["entries"] if e["id"] == "stamp")["each"]["pick"] = json.loads(sys.argv[3]); json.dump(c, open(sys.argv[2], "w"))' "$v4cfg" "$v5cfg" "$2"; chmod 600 "$v5cfg"; }
pick_words='{"title": "I traded today", "lines": ["Tick each one you traded."], "confirm": {"title": "Stamp these?", "lines": ["Their last trade becomes {date}."], "button": "Stamp"}}'
printf '%s\n' "$v3_status" > "$HOME/bin/status.out"; printf '%s\n' '{"rows": {"s2": {"offer": false}}}' > "$HOME/bin/facts.out"
mkv5 wide "$pick_words"
out="$(run doctor --config "$v5cfg" 2>&1)"; check "v5: doctor passes an entry that shows its rows to tick" "$?" 0
has "v5: doctor says so" "$out" "chosen itself, it shows those rows to tick"
out="$(run render --config "$v5cfg" --state "$work/state" --print 2>&1)"
check "v5: the menu is version 5" "$(q 'm["version"]')" "5"
check "v5: the entry carries pick: its group, the card's words and the question for several rows" "$(q 'json.dumps(act("stamp")["pick"], sort_keys=True)')" '{"confirm": {"button": "Stamp", "lines": ["Their last trade becomes {date}."], "title": "Stamp these?"}, "group": "Side list", "lines": ["Tick each one you traded."], "title": "I traded today"}'
check "v5: the group still carries each, exactly as version 4 writes it" "$(q 'json.dumps(item("Side list")["each"], sort_keys=True)')" '{"confirm": {"button": "Stamp", "lines": ["Its last trade becomes {date}."], "title": "Stamp {row}?"}, "date": true, "id": "stamp", "title": "Traded today"}'
check "v5: no other item carries pick" "$(q 'sum(1 for i in items if "pick" in i)')" "1"
has "v5: --print says the entry shows the rows to tick" "$out" "I traded today  (shows the rows of Side list to tick)"
run act stamp --row s3 --row s1 --row s3 --date 2026-12-10 --config "$v5cfg" --state "$work/state" >/dev/null 2>&1; check "v5: act for two rows and a day is exit 0" "$?" 0
has "v5: one run, the words added once for each row, in the order given; a row named twice is given once" "$(head -1 "$work/state/actions/stamp.log")" "job.sh list --choose s3 --date 2026-12-10 --choose s1 --date 2026-12-10"
check "v5: and nothing more" "$(head -1 "$work/state/actions/stamp.log" | grep -o -e '--choose' | wc -l | tr -d ' ')" "2"
tryact5() { out="$(run act "$@" --config "$v5cfg" --state "$work/state" 2>&1)"; check "v5: $label is refused, exit 2" "$?" 2; }
label="two rows, one the last check did not print"; tryact5 stamp --row s1 --row nobody; has "v5: and it names that row" "$out" "'nobody' is not a row the last check printed"
label="two rows, one the facts do not offer"; tryact5 stamp --row s1 --row s2; has "v5: and it names that row too" "$out" "is not offered on the row 's2'"
label="two rows and a day in the future"; tryact5 stamp --row s1 --row s3 --date 2999-01-01
check "v5: a refusal runs nothing for any of them: the last run is still the one of two rows" "$(head -1 "$work/state/actions/stamp.log" | grep -c -e '--choose s3 --date 2026-12-10 --choose s1 --date 2026-12-10')" "1"
label="several rows for an entry whose each has no pick"; tryact stamp --row s1 --row s3; has "v5: and it says why" "$out" "takes one row at a time"
run act stamp --row s1 --date 2026-12-10 --config "$v5cfg" --state "$work/state" >/dev/null 2>&1
check "v5: one row is still one row" "$? $(head -1 "$work/state/actions/stamp.log" | grep -o -e '--choose' | wc -l | tr -d ' ')" "0 1"
mkv5 wide true; run render --config "$v5cfg" --state "$work/state" >/dev/null 2>&1
check "v5: pick true: the entry's own title, no lines, no question of its own" "$(q 'json.dumps(act("stamp")["pick"], sort_keys=True)')" '{"group": "Side list", "lines": [], "title": "I traded today"}'
mkv5 wide false; run render --config "$v5cfg" --state "$work/state" >/dev/null 2>&1
check "v5: pick false is no pick: version 4, and the entry carries nothing new" "$(q 'm["version"], "pick" in act("stamp")')" "(4, False)"
mkv5 classic "$pick_words"; run render --config "$v5cfg" --state "$work/state" >/dev/null 2>&1
check "v5: classic is the one word back: version 2 or lower, no pick and no each" "$(q 'm["version"] <= 2, "pick" in act("stamp"), any("each" in i for i in items)')" "(True, False, False)"
printf '%s\n' "$good_status" > "$HOME/bin/status.out"; mkv5 wide "$pick_words"; run render --config "$v5cfg" --state "$work/state" >/dev/null 2>&1
check "v5: when the check did not print the group, the entry carries no pick and runs as before" "$(q 'm["version"] < 5, "pick" in act("stamp"), act("stamp")["title"]')" "(True, False, 'I traded today')"
printf '%s\n' "$v3_status" > "$HOME/bin/status.out"; printf '{"rows": {}}\n' > "$HOME/bin/facts.out"; mkv4 wide
tryc "a pick that is not true or a set of words" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "each": {"group": "G", "args": ["{row}"], "pick": "yes"}}]}' "each.pick must be a set of named values in braces"
tryc "a pick with a word the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "each": {"group": "G", "args": ["{row}"], "pick": {"colour": "red"}}}]}' "does not know: colour"
tryc "pick lines that are not a list" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "each": {"group": "G", "args": ["{row}"], "pick": {"lines": "Tick"}}}]}' "pick.lines must be a list of up to 12 lines"
tryc "a pick question with no title" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "each": {"group": "G", "args": ["{row}"], "pick": {"confirm": {"lines": ["x"]}}}}]}' "pick: confirm.title must be 1 to 80 characters"

today8="$(date +%Y%m%d)"; echo log > "$HOME/pages/runs_$today8.log"; mkv3 wide
run act log --config "$v3cfg" --state "$work/state" >/dev/null 2>&1; check "v3: an entry with its own opener opens" "$?" 0
check "v3: {date:%Y%m%d} is today in that form, and the entry's own opener is given the page" "$(tail -1 "$HOME/bin/opened.txt")" "-a Console $HOME/pages/runs_$today8.log"
run act runbook --config "$v3cfg" --state "$work/state" >/dev/null 2>&1
check "v3: an entry with no opener of its own uses the config's" "$(tail -1 "$HOME/bin/opened.txt")" "$HOME/pages/RUNBOOK.md"
tryc "groups that are not named values" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "groups": ["Side list"]}' "groups must be a set of named values"
tryc "a group with a word the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "groups": {"Side list": {"colour": "red"}}}' "does not know: colour"
tryc "a group whose bar is not true or false" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "groups": {"Side list": {"bar": "yes"}}}' "bar is true or false"
tryc "a board the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "board": "window"}' 'board is "menu"'
tryc "a feed command that is not a full path" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "left": {"feed": {"command": ["feed.sh"]}}}' "left.feed.command: the first word must be a full path"
tryc "an opener on an entry that runs a command" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "command": ["/bin/ls"], "open_with": ["/usr/bin/open"]}]}' "open_with goes with open"
tryc "an opener that is not a list of words" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp", "open_with": "open -a Console"}]}' "open_with must be a list of words"
tryc "a date form the tray does not know" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "a", "title": "A", "open": "/tmp/{date:%Q}.md"}]}' "can hold %Y %y %m %d"

printf '%s\n' '{"rows": [{"name": "x", "state": "look", "detail": "slow"}]}' > "$HOME/bin/status.out"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
check "render: amber when the worst is a look" "$(q 'm["bar"]["tint"] + m["bar"]["text"] + "|" + items[0]["title"]')" "amber1|1 needs a look: x"

before="$(cat "$work/state/status.json")"
printf 'Traceback: it broke\n' > "$HOME/bin/status.out"; echo 3 > "$HOME/bin/status.code"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "render: a status that is not JSON is exit 1" "$?" 1
check "render: the bar shows a question mark" "$(q 'm["bar"]["text"] + m["bar"]["tint"]')" "?none"
has "render: the menu says the check did not run, and why" "$(q 'items[0]["title"] + ": " + items[0]["subtitle"]')" "The check did not run: the status command did not print JSON (exit 3)"
check "render: the last good status is left as it was" "$(cat "$work/state/status.json")" "$before"
check "render: the entries are still there" "$(q 'len([i for i in items if i["kind"] == "action"])')" "5"
echo 0 > "$HOME/bin/status.code"
printf '%s\n' '{"result": "no rows here"}' > "$HOME/bin/status.out"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
has "render: JSON without rows is said so" "$(q 'items[0]["subtitle"]')" 'without a "rows" list'

printf '%s\n' "$good_status" > "$HOME/bin/status.out"; echo 30 > "$HOME/bin/status.sleep"
slowcfg="$work/cfg/slow.json"
mkcfg "$slowcfg" '{"status": {"command": ["HOMEDIR/bin/status.sh"], "timeout_seconds": 1}}'
t0="$(date +%s)"; run render --config "$slowcfg" --state "$work/state" >/dev/null 2>&1; t1="$(date +%s)"
has "render: a status command that hangs is stopped" "$(q 'items[0]["subtitle"]')" "stopped after 1 s"
check "render: and the helper comes back promptly" "$([ $((t1 - t0)) -le 10 ] && echo yes || echo "no: $((t1 - t0)) s")" "yes"
mv "$HOME/bin/status.sleep" "$HOME/bin/status.sleep.off"

mkcfg "$badcfg" '{"status": {"command": ["HOMEDIR/bin/gone.sh"]}}'
run render --config "$badcfg" --state "$work/state" >/dev/null 2>&1
has "render: a status command that is not there is said so" "$(q 'items[0]["subtitle"]')" "could not start"
mkcfg "$badcfg" '{"status": {"command": ["relative.sh"]}}'
run render --config "$badcfg" --state "$work/state" >/dev/null 2>&1; check "render: a config problem is exit 2" "$?" 2
has "render: and the menu says so instead of going quiet" "$(q 'items[0]["title"] + ": " + items[0]["subtitle"]')" "The tray's config has a problem: status.command: the first word must be a full path"
check "render: the state folder is the owner's alone" "$("$PY" -I -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$work/state")" "0o700"

# ---- act: commands ----
out="$(run act job --config "$cfg" --state "$work/state" 2>&1)"; check "act: a command that ends well is exit 0" "$?" 0
check "act: its record says so" "$(rec job 'str(r["ok"]) + str(r["exit"]) + str(r["running"])')" "True0False"
check "act: the summary is the last line" "$(rec job 'r["summary"]')" "last line of the job"
log="$(cat "$work/state/actions/job.log")"
has "act: the output is kept in its log" "$log" "first line of the job"
has "act: the command is given the config's PATH, not the caller's" "$log" "PATH=/usr/bin:/bin"
has "act: nothing of the caller's environment is passed on" "$log" "planted=none"
hasnt "act: so a secret in the caller's environment cannot reach the log" "$log" "tray-selftest-token-5417"
has "act: a word of the command is passed as written" "$log" 'arg=$(touch'
check "act: and is never run by a shell" "$([ -e "$HOME/pwned" ] && echo ran || echo "not run")" "not run"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
has "act: the menu then shows when it ran and how it ended" "$(q 'act("job")["subtitle"]')" " · last line of the job"

echo 1 > "$HOME/bin/job.code"
run act first --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "act: an exit code the config calls fine is exit 0" "$?" 0
check "act: summary first-line drops the heading mark" "$(rec first 'r["summary"]')" "first line of the job"
check "act: ~ in a command is the home folder" "$(rec first 'r["ok"]')" "True"
echo 3 > "$HOME/bin/job.code"
run act job --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "act: any other exit code is exit 1" "$?" 1
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
has "act: and the menu shows the exit code" "$(q 'act("job")["subtitle"]')" "exit 3"
echo 0 > "$HOME/bin/job.code"

: > "$HOME/bin/job.runs"; echo 3 > "$HOME/bin/job.sleep"
run act job --config "$cfg" --state "$work/state" >/dev/null 2>&1 &
bg=$!
n=0; while [ ! -s "$HOME/bin/job.runs" ] && [ $n -lt 50 ]; do n=$((n+1)); "$PY" -I -c 'import time; time.sleep(0.1)'; done
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
has "act: while it runs, the menu says since when" "$(q 'act("job")["subtitle"]')" "running since"
check "act: and the entry cannot be chosen again" "$(q 'str(act("job")["enabled"]) + " " + act("job")["symbol"]')" "False hourglass"
out="$(run act job --config "$cfg" --state "$work/state" 2>&1)"; check "act: choosing it again anyway is harmless" "$?" 0
has "act: it says it is already running" "$out" "already running"
wait "$bg"
check "act: so the command ran once, not twice" "$(wc -l < "$HOME/bin/job.runs" | tr -d ' ')" "1"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
check "act: afterwards it can be chosen again" "$(q 'act("job")["enabled"]')" "True"

echo 30 > "$HOME/bin/job.sleep"
mkcfg "$slowcfg" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "job", "title": "J", "command": ["HOMEDIR/bin/job.sh"], "timeout_seconds": 1}]}'
run act job --config "$slowcfg" --state "$work/state" >/dev/null 2>&1; check "act: a command that hangs is exit 1" "$?" 1
has "act: and is recorded as stopped" "$(rec job 'r["note"]')" "stopped after 1 s"
mv "$HOME/bin/job.sleep" "$HOME/bin/job.sleep.off"
run act nothing --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "act: an entry the config does not have is exit 2" "$?" 2

# ---- act: pages ----
run act runbook --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "open: a page that is there is exit 0" "$?" 0
check "open: the opener is given the page, with ~ as the home folder" "$(tail -1 "$HOME/bin/opened.txt")" "$HOME/pages/RUNBOOK.md"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
has "open: the menu says when it was opened" "$(q 'act("runbook")["subtitle"]')" "opened "
lines="$(wc -l < "$HOME/bin/opened.txt" | tr -d ' ')"
run act today --config "$cfg" --state "$work/state" >/dev/null 2>&1; check "open: a page that is not there yet is exit 1" "$?" 1
check "open: and the opener is not called" "$(wc -l < "$HOME/bin/opened.txt" | tr -d ' ')" "$lines"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
has "open: the menu says it is not there yet" "$(q 'act("today")["subtitle"]')" "not there yet"
today="$(date +%Y-%m-%d)"; echo note > "$HOME/pages/$today.md"
run act today --config "$cfg" --state "$work/state" >/dev/null 2>&1
check "open: {date} is today's date" "$(tail -1 "$HOME/bin/opened.txt")" "$HOME/pages/$today.md"
run act site --config "$cfg" --state "$work/state" >/dev/null 2>&1
check "open: an address is passed to the opener as it is" "$(tail -1 "$HOME/bin/opened.txt")" "https://example.org/runbook"

# ---- whole lines: an entry's line is kept up to 300 characters (Dec 8, 2026: a cut at 100 ended a tooltip mid-word) ----
cat > "$HOME/bin/long.sh" <<'EOF'
#!/bin/sh
i=0; line=""
while [ $i -lt 50 ]; do line="${line}word "; i=$((i+1)); done
echo "$line"
exit 3
EOF
chmod 755 "$HOME/bin/long.sh"
longcfg="$work/cfg/long.json"
mkcfg "$longcfg" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "long", "title": "Long", "command": ["HOMEDIR/bin/long.sh"], "summary": "first-line"}]}'
run act long --config "$longcfg" --state "$work/state" >/dev/null 2>&1
check "whole lines: a first line of 249 characters is kept whole" "$(rec long 'len(r["summary"])')" "249"
printf '%s\n' "$good_status" > "$HOME/bin/status.out"
run render --config "$longcfg" --state "$work/state" >/dev/null 2>&1
check "whole lines: the menu's detail holds all of it, then the exit code" "$(q '(act("long")["subtitle"].count("word"), act("long")["subtitle"].endswith("word · exit 3"), "…" in act("long")["subtitle"])')" "(50, True, False)"

# ---- the scripts of the owner's own setup (scripts/), when this copy has them; a public copy does not ----
# Their checks live beside them in scripts/selftest-part.sh and are read into this run, so the count includes them.
part="$root/scripts/selftest-part.sh"
if [ -f "$part" ]; then . "$part"; else echo "note  scripts/selftest-part.sh is not in this copy: the checks of the owner's own scripts are skipped"; fi

# ---- stamp ----
printf 'property a : "@@ONE@@"\nproperty b : "@@TWO@@"\n' > "$work/src.txt"
out="$(run stamp --source "$work/src.txt" 'ONE=/a b/c' 'TWO=say "hi" \ there' 2>&1)"; check "stamp: fills every mark" "$?" 0
check "stamp: a quote and a backslash are written as AppleScript needs them" "$out" 'property a : "/a b/c"
property b : "say \"hi\" \\ there"'
out="$(run stamp --source "$work/src.txt" ONE=x 2>&1)"; check "stamp: a mark with no value is exit 2" "$?" 2
has "stamp: and is named" "$out" "TWO"
out="$(run stamp --source "$work/src.txt" ONE=x "TWO=two
lines" 2>&1)"; check "stamp: a value on two lines is refused" "$?" 2
stamped="$work/tray.stamped.applescript"
# the applet's source is tray.applescript with panel.applescript joined to its end, as build.sh joins them; for the
# self-test, selftest.applescript too (since Dec 17, 2026 the tests are not in the app a person runs)
joined="$work/tray.joined.applescript"
cat "$root/shells/applescript/tray.applescript" "$root/shells/applescript/panel.applescript" "$root/shells/applescript/selftest.applescript" > "$joined"
check "stamp: the drawing test's code is not in the app's own source" "$(cat "$root/shells/applescript/tray.applescript" "$root/shells/applescript/panel.applescript" | grep -c -E '^on (runDrawTest|runSelfTest|panelDrawTest|dumpAll)\(')" "0"
check "stamp: the panel's file is joined to the applet's source" "$(grep -c '^on panelSync()' "$joined")" "1"
run stamp --source "$joined" "PYTHON=$PY" "HELPER=$tool" "CONFIG=$cfg" "STATE=$work/state" \
  "NAME=Runbook Tray Test" EVERY=60 > "$stamped" 2>"$work/stamp.err"
check "stamp: the real applet source is filled with these six values" "$?" 0
check "stamp: and no mark is left in it" "$(grep -c '@@[A-Z_]*@@' "$stamped")" "0"

# ---- the two files to start from ----
excfg="$work/cfg/example.json"; cp "$root/examples/config.example.json" "$excfg"; chmod 600 "$excfg"
out="$(run doctor --config "$excfg" 2>&1)"
has "example config: it is a config the tray understands" "$out" 'entry    daily-check: "Run the daily check"'
has "example config: only its made-up paths stop it" "$out" "cannot be run as written"
exout="$("$PY" -I "$here/status.example.py" "local.selftest.not-a-job=Made-up job" 2>&1)"; check "example status: it runs" "$?" 0
exrow="$(printf '%s' "$exout" | "$PY" -I -c 'import json,sys; d=json.load(sys.stdin); r=d["rows"][0]; print(r["name"], "|", r["group"], "|", r["state"] in ("bad", "look"))' 2>&1)"
check "example status: a job launchd does not list is reported, by the name given" "$exrow" "Made-up job | Scheduled jobs | True"
mkcfg "$badcfg" "{\"status\": {\"command\": [\"$PY\", \"-I\", \"$here/status.example.py\", \"local.selftest.not-a-job=Made-up job\"]}}"
run render --config "$badcfg" --state "$work/state" >/dev/null 2>&1; check "example status: the tray reads it, and one row needs a look" "$?" 1
check "example status: the row reaches the menu" "$(q 'item("Made-up job")["state"] in ("bad", "look")')" "True"

# ---- this Mac's section: the parsers and the sums, on made-up tool output (so this part runs on any system) ----
cat > "$work/unit.py" <<'UNIT_EOF'
import importlib.util, json, sys
spec = importlib.util.spec_from_file_location("tray", sys.argv[1]); t = importlib.util.module_from_spec(spec); spec.loader.exec_module(t)
G = t.GIB
def say(name, got, want):
    print(f"{'ok' if got == want else 'FAIL'}|{name}|{got!r}|{want!r}")
sysctl = """hw.memsize: 34359738368
hw.logicalcpu: 10
vm.loadavg: { 2.50 2.00 1.50 }
vm.swapusage: total = 4096.00M  used = 2048.00M  free = 2048.00M  (encrypted)
kern.memorystatus_vm_pressure_level: 2
kern.memorystatus_level: 40
"""
vm = """Mach Virtual Memory Statistics: (page size of 16384 bytes)
Pages free:                               16384.
Pages active:                            400000.
Pages speculative:                        16384.
Pages wired down:                        131072.
Pages purgeable:                          65536.
"Translation faults":                2294384523.
File-backed pages:                       196608.
Anonymous pages:                         589824.
Pages stored in compressor:             1310720.
Pages occupied by compressor:            262144.
"""
m = t.memory_facts(sysctl, vm)
say("memory: the whole is hw.memsize", m["total"], 32 * G)
say("memory: wired is its pages times the page size", m["wired"], 2 * G)
say("memory: app memory leaves out what can be purged", m["app"], 8 * G)
say("memory: used is app + wired + compressed", m["used"], 14 * G)
say("memory: swap in use, from megabytes", m["swap_used"], 2 * G)
say("memory: cached is file-backed pages and what can be purged", m["cached"], 4 * G)
say("memory: free is the free and the speculative pages", m["free"], G // 2)
say("memory: what the compressor holds, at its full size", m["stored"], 20 * G)
say("memory: the kernel's count of memory available", m["headroom"], 40)
say("memory: a count over a hundred per cent is not believed", t.memory_facts(sysctl.replace("level: 40", "level: 400"), vm)["headroom"], None)
g = t.memory_parts(m)
say("parts: five parts, in one fixed order", [x["name"] for x in g["parts"]], ["App memory", "Wired", "Compressed", "Cached files", "Free"])
say("parts: each is its share of the whole", [x["value"] for x in g["parts"]], [0.25, 0.0625, 0.125, 0.125, 0.0156])
say("parts: the colours are the three checked hues, then two greys, each with its dark step",
    [(x["light"], x["dark"]) for x in g["parts"]],
    [("#2a78d6", "#3987e5"), ("#e87ba4", "#d55181"), ("#6250d6", "#9085e9"), ("#9a9aa0", "#7d7d83"), ("#d4d4d8", "#4a4a4e")])
say("parts: the submenu is the bar, a line for each part, a rule, and the kernel's reading",
    [x["kind"] for x in g["items"]], ["parts", "swatch", "swatch", "swatch", "swatch", "swatch", "separator", "info"])
say("parts: a line gives the amount and what the part is", g["items"][1]["subtitle"], "8.0 GB · what apps hold and are using")
say("parts: compressed says how much it is holding", g["items"][3]["subtitle"], "4.0 GB · holding 20.0 GB of app data, squeezed")
say("parts: the kernel's reading has its mark and its words", (g["items"][-1]["title"], g["items"][-1]["state"], g["items"][-1]["subtitle"]),
    ("Pressure: warning", "look", "the kernel counts 40% of memory as available"))
say("parts: the row in the main menu gives the four sizes", g["subtitle"], "app 8.0 · wired 2.0 · compressed 4.0 · cached 4.0 GB")
say("parts: with no count of what the compressor holds, none is claimed", t.memory_parts(dict(m, stored=0))["items"][3]["subtitle"], "4.0 GB · squeezed to make room")
say("memory: the kernel's pressure level", m["pressure"], 2)
say("memory: cores and the one-minute load", (m["cores"], m["load"]), (10, 2.5))
say("memory: tool output that is not what was asked for gives nothing", t.memory_facts("nonsense", "more nonsense"), None)
say("memory: a pressure level the kernel does not define is not guessed", t.memory_facts(sysctl.replace("level: 2", "level: 3"), vm)["pressure"], 0)
say("processor: the busy share between two counts", t.busy_between([100, 50, 800, 0], [160, 90, 1700, 0]), 0.1)
say("processor: a counter that wrapped round is still right", t.busy_between([2**32 - 10, 0, 0, 0], [40, 0, 50, 0]), 0.5)
say("processor: no earlier count, no figure", t.busy_between(None, [1, 2, 3, 4]), None)
say("processor: no time passed, no figure", t.busy_between([1, 2, 3, 4], [1, 2, 3, 4]), None)
top = """Processes: 5 total
PhysMem: 31G used

PID    MEM
377    2048M
400    512M+
401    1G-
402    256K
403    N/A
"""
held = t.parse_top(top)
say("top: megabytes, gigabytes and kilobytes, with top's change marks dropped", held, {377: 2 * G, 400: G // 2, 401: G, 402: 256 * 1024})
ps = """  377 /System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer
  400 /Applications/Example Browser.app/Contents/Frameworks/Example Framework.framework/Helpers/Example Browser Helper (Renderer).app/Contents/MacOS/Example Browser Helper (Renderer)
  401 /Applications/Example Browser.app/Contents/MacOS/Example Browser
  402 /System/Library/Frameworks/WebKit.framework/Versions/A/XPCServices/com.apple.WebKit.WebContent.xpc/Contents/MacOS/com.apple.WebKit.WebContent
  999 -zsh
"""
names = t.parse_names(ps)
say("names: a helper is counted with its app", (names[400], names[401]), ("Example Browser", "Example Browser"))
say("names: a tool is named by its file, never its folder", names[377], "WindowServer")
say("names: WebKit's page processes get a plain name", names[402], "WebKit web content")
groups = t.group_memory(held, names, 2)
say("groups: summed by app, largest first, cut to the number asked for", groups, [["WindowServer", 1, 2 * G], ["Example Browser", 2, G + G // 2]])
say("groups: a process that ended between the two readings is left out", t.group_memory({5: G}, names, 3), [])
say("disk: used, free and the percentage as df prints them", t.disk_facts("Filesystem 1024-blocks Used Available Capacity iused ifree %iused Mounted on\n/dev/disk3s5 1000 300 500 38% 1 2 0% /System/Volumes/Data\n"),
    {"used": 300 * 1024, "free": 500 * 1024, "fraction": 0.375, "percent": 38})
say("disk: df output that is not a table gives nothing", t.disk_facts("df: no such file"), None)
import datetime
say("day: the header names every column of a line", len(t.DAY_HEADER.split(",")), len(t.day_line(m, 0.15, 1_000_000).split(",")))
say("day: a line is the time, then memory in GB, the kernel's words, and the processor",
    t.day_line(m, 0.15, 1_000_000).split(",")[1:], ["14.00", "32.00", "warning", "40", "2.00", "8.00", "2.00", "4.00", "20.00", "4.00", "0.50", "15", "2.50"])
say("day: the time is the local time of the sample", t.day_line(m, None, 1_000_000).split(",")[0], f"{datetime.datetime.fromtimestamp(1_000_000):%Y-%m-%d %H:%M:%S}")
say("day: what was not read is left empty, not written as nought", t.day_line(dict(m, swap_used=None, load=None, headroom=None), None, 1_000_000).split(",")[4:6] + t.day_line(dict(m, load=None), None, 1_000_000).split(",")[-2:], ["", "", "", ""])
say("trend: under a twentieth of a gigabyte is steady", t.moved(10 * G + 1000, 10 * G), "steady")
say("trend: up and down, in gigabytes", (t.moved(11.5 * G, 10 * G), t.moved(9 * G, 10 * G)), ("up 1.5 GB", "down 1.0 GB"))
now = 1_000_000
hour = [{"t": now - 3600 + 60 * i, "mem": (20 + i / 30) * G, "total": 32 * G, "swap": (1 + i / 60) * G, "cpu": [10 * i, 5 * i, 85 * i, 0]} for i in range(61)]
say("trend: the comparison is about an hour back", t.earlier(hour, now)[1], "in the last hour")
say("trend: a short record says how short", t.earlier(hour[-16:], now)[1], "in the last 15 min")
say("trend: a record under ten minutes compares with nothing", t.earlier(hour[-5:], now), (None, ""))
line = t.last_hour(hour, now)
say("line: one step a minute over the hour", (len(line), line[0], line[-1]), (61, 0.625, 0.6875))
items, bar = t.machine_section(m, {"used": 3 * G, "free": 5 * G, "fraction": 0.375, "percent": 38}, [700, 350, 5950, 0], hour, groups, now - 120, now)
kinds = [i["kind"] for i in items]
say("section: a header, memory and its parts, three more meters, the hour's line, and the apps", kinds, ["header", "meter", "group", "meter", "meter", "meter", "spark", "group"])
by = {i["title"]: i for i in items if "title" in i}
say("section: memory's bar is its share of the whole", by["Memory"]["value"], 0.4375)
say("section: memory says what it is in words, state included", by["Memory"]["subtitle"], "14.0 of 32 GB used · pressure warning")
say("section: and its colour follows the kernel's pressure level", by["Memory"]["tint"], "amber")
say("section: swap is measured against the size of memory, with its change", (by["Swap"]["value"], by["Swap"]["subtitle"]), (0.0625, "2.0 GB in use · up 1.0 GB in the last hour"))
say("section: the processor is the busy share since the last sample", (by["Processor"]["value"], by["Processor"]["subtitle"]), (0.15, "15% busy since the last check · load 2.5 on 10 cores"))
say("section: the disk says what df says", by["Disk"]["subtitle"], "38% used · 5 GiB free")
say("section: only memory changes colour; the rest have no rule to change by", sorted({i["tint"] for i in items if i["kind"] == "meter" and i["title"] != "Memory"}), ["blue"])
say("section: the hour's line carries its range and its change", by["Memory, last hour"]["subtitle"], "between 62% and 69% · down 6.0 GB in the last hour")
say("section: the apps are ranked against the largest, in grey", [(r["title"], r["subtitle"], r["value"], r["tint"]) for r in by["What is holding the most memory"]["items"]],
    [("WindowServer", "2.0 GB", 1.0, "grey"), ("Example Browser × 2", "1.5 GB", 0.75, "grey")])
say("section: the menu bar gets the gauge, the colour and the words", bar, {"gauge": 0.4375, "tint": "amber", "tooltip": "memory 44% used, pressure warning"})
calm = dict(m, pressure=1, load=None, swap_used=None)
items2, bar2 = t.machine_section(calm, None, None, [], [], now, now)
say("section: normal pressure is blue, and the menu bar keeps its own colour", (items2[1]["tint"], bar2["tint"]), ("blue", "none"))
say("section: what cannot be read is left out, not guessed", [i.get("title") for i in items2], ["This Mac", "Memory", "Memory, part by part"])
items3, _ = t.machine_section(dict(m, pressure=4), None, None, [], [], now, now)
say("section: critical pressure is red", items3[1]["tint"], "red")
items4, _ = t.machine_section(m, None, None, hour[-1:], [], now, now)
cpu4 = next(i for i in items4 if i.get("title") == "Processor")
say("section: with no earlier count the processor shows its load instead", (cpu4["subtitle"], cpu4["value"]), ("load 2.5 on 10 cores", 0.25))
# the fixture the applet draws in its own self-test: made-up status rows plus this made-up Mac
cfg = {"name": "Runbook", "entries": [], "stale_after": 300, "machine": None}
status = {"when": "", "result": "all good", "rows": [{"name": "nightly-backup", "state": "good", "detail": "waiting for its time", "group": "Scheduled jobs"}]}
model = t.build_model(cfg, status, "", sys.argv[2], now, machine=(items, bar))
say("model: the gauge and the memory words reach the menu bar", (model["bar"]["gauge"], model["bar"]["tint"], model["bar"]["tooltip"].split(" · ")[-1]), (0.4375, "amber", "memory 44% used, pressure warning"))
say("model: pressure raises the menu bar's colour without adding to the count", model["bar"]["text"], "")
json.dump(model, open(sys.argv[2] + "/machine-fixture.json", "w"))
quiet = t.machine_section(dict(m, pressure=1), None, None, hour, groups, now - 120, now)
json.dump(t.build_model(cfg, status, "", sys.argv[2], now, machine=quiet), open(sys.argv[2] + "/machine-calm-fixture.json", "w"))
text = t.as_text(model)
say("text: a meter prints as ten cells", "▰▰▰▰▱▱▱▱▱▱ Memory" in text, True)
say("text: the parts print under their heading", "▾ Memory, part by part" in text and "    ■ Compressed  ·  4.0 GB" in text, True)
say("text: the apps are listed under their heading", "▾ What is holding the most memory" in text and "    ▰▰▰▰▰▰▰▰▰▰ WindowServer" in text, True)
UNIT_EOF
unit="$("$PY" -I -B "$work/unit.py" "$tool" "$work" 2>&1)"   # -B: leave no bytecode beside the tool
[ -n "$unit" ] || bad "machine: the unit checks ran" "no output"
printf '%s\n' "$unit" | while IFS='|' read -r verdict name got want; do
  if [ "$verdict" = ok ]; then echo "ok    $name"; else echo "FAIL  ${name:-$verdict}"; echo "      expected [$want]"; echo "      got      [$got]"; fi
done
passes=$((passes + $(printf '%s\n' "$unit" | grep -c '^ok|')))
fails=$((fails + $(printf '%s\n' "$unit" | grep -c -v '^ok|')))

mkcfg "$badcfg" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "machine": {"processes": 99}}'
out="$(run doctor --config "$badcfg" 2>&1)"; check "machine: more than 20 apps is refused" "$?" 2
mkcfg "$badcfg" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "machine": {"colour": "red"}}'
out="$(run doctor --config "$badcfg" 2>&1)"; check "machine: a name the tray does not know is refused" "$?" 2
printf '%s\n' "$good_status" > "$HOME/bin/status.out"
run render --config "$cfg" --state "$work/state" >/dev/null 2>&1
check "machine: not asked for, not shown" "$(q 'any(i.get("title") == "This Mac" for i in items) or "gauge" in m["bar"]')" "False"
if [ "$(uname)" = Darwin ]; then
  livecfg="$work/cfg/live.json"; live="$work/live-state"
  mkcfg "$livecfg" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "machine": {"processes": 5}}'
  ql() { "$PY" -I -c 'import json,sys; m=json.load(open(sys.argv[1] + "/menu.json")); items=m["items"]; print(eval(sys.argv[2]))' "$live" "$1" 2>&1; }
  run render --config "$livecfg" --state "$live" >/dev/null 2>&1; rc=$?
  check "machine, on this Mac: a render with the section runs" "$([ "$rc" -le 1 ] && echo yes || echo "exit $rc")" "yes"
  check "machine, on this Mac: memory is read as a share between nothing and all" "$(ql '0 < next(i for i in items if i.get("title") == "Memory")["value"] <= 1')" "True"
  check "machine, on this Mac: the menu bar gets its gauge" "$(ql '0 < m["bar"]["gauge"] <= 1')" "True"
  check "machine, on this Mac: memory comes part by part, and the parts are no more than the whole" "$(ql '(lambda g: len(g["parts"]) == 5 and 0.5 < sum(x["value"] for x in g["parts"]) <= 1.02)(next(i for i in items if i.get("title") == "Memory, part by part"))')" "True"
  check "machine, on this Mac: the disk is read" "$(ql '"% used" in next(i for i in items if i.get("title") == "Disk")["subtitle"]')" "True"
  check "machine, on this Mac: up to five apps are listed, largest first" "$(ql '(lambda g: 1 <= len(g) <= 5 and g[0]["value"] == 1.0)(next(i for i in items if i.get("title") == "What is holding the most memory")["items"])')" "True"
  check "machine, on this Mac: a sample is kept" "$("$PY" -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["samples"]))' "$live/history.json")" "1"
  first="$(cat "$live/processes.json")"
  run render --config "$livecfg" --state "$live" >/dev/null 2>&1
  check "machine, on this Mac: a second sample is added" "$("$PY" -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["samples"]))' "$live/history.json")" "2"
  day="$live/days/$(date +%Y-%m-%d).csv"
  check "machine, on this Mac: the day's record has its header and a line for each sample" "$(head -1 "$day" | cut -d, -f1-3) $(wc -l < "$day" | tr -d ' ')" "time,memory_used_gb,memory_total_gb 3"
  check "machine, on this Mac: the apps are not counted again inside five minutes" "$(cat "$live/processes.json")" "$first"
  hasnt "machine, on this Mac: no argument of any process is kept" "$(cat "$live/processes.json" "$live/menu.json")" " --"
else
  echo "skip  the live reading of this machine (it needs macOS)"
fi

# ---- what the tray writes stays small (Dec 17, 2026): a year of day files at most, and its log turns over ----
cap="$work/cap"; mkdir -p "$cap/days"
capout="$("$PY" -I -B - "$tool" "$cap" <<'CAP_EOF' 2>&1
import datetime, importlib.util, os, sys
spec = importlib.util.spec_from_file_location("t", sys.argv[1]); t = importlib.util.module_from_spec(spec); spec.loader.exec_module(t)
d = sys.argv[2]; start = datetime.date(2025, 1, 1)
for i in range(t.DAYS_KEPT + 4):
    open(os.path.join(d, "days", f"{start + datetime.timedelta(days=i)}.csv"), "w").write("x\n")
now = datetime.datetime(2026, 12, 17, 9, 0).timestamp()
t.keep_day(d, "a line", now)
names = sorted(os.listdir(os.path.join(d, "days")))
print(len(names), names[0], names[-1])
open(os.path.join(d, "tray.log"), "w").write("x" * (t.LOG_KEPT + 10))
t.keep_log_small(d)
print(os.path.exists(os.path.join(d, "tray.log")), os.path.getsize(os.path.join(d, "tray.log.1")) == t.LOG_KEPT + 10)
open(os.path.join(d, "tray.log"), "w").write("small\n")
t.keep_log_small(d)
print(open(os.path.join(d, "tray.log")).read().strip())
CAP_EOF
)"
check "footprint: a new day keeps the newest 366 day files, today's among them, and removes the oldest" "$(printf '%s\n' "$capout" | sed -n 1p)" "366 2025-01-06.csv 2026-12-17.csv"
check "footprint: a log past 256 KB turns over into tray.log.1" "$(printf '%s\n' "$capout" | sed -n 2p)" "False True"
check "footprint: a small log is left alone" "$(printf '%s\n' "$capout" | sed -n 3p)" "small"

# ---- the help card (about.json) and the demo tray (Dec 17, 2026) ----
printf '#!/bin/sh\necho "the demo was asked: $*"\n' > "$HOME/bin/fake-demo.sh"
abst="$work/about-state"; mkdir -p "$abst"
RUNBOOK_TRAY_DEMO_SCRIPT="$HOME/bin/fake-demo.sh" run render --config "$cfg" --state "$abst" >/dev/null 2>&1
ab() { "$PY" -I -c 'import json,sys; a=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$abst/about.json" "$1" 2>&1; }
check "about: render writes about.json beside menu.json, with the version" "$(ab 'a["version"]')" "$(sed -n 's/^VERSION = "\(.*\)"$/\1/p' "$tool")"
has "about: it names the config the tray reads" "$(ab '" ".join(a["lines"])')" "Your config: $cfg"
has "about: and what the tray writes, with its caps" "$(ab '" ".join(a["lines"])')" "The day files keep the newest 366, the log turns over at 256 KB, five earlier builds are kept"
check "about: with the demo in the copy, its yes is the demo" "$(ab 'a["button"], a["copy"].startswith("sh ")')" "('Try the demo tray', True)"
out="$(RUNBOOK_TRAY_DEMO_SCRIPT="$HOME/bin/fake-demo.sh" run act runbook-tray-demo --config "$cfg" --state "$abst" 2>&1)"
check "about: act runbook-tray-demo runs the demo's start script, as an entry runs" "$? $out" "0 runbook-tray-demo: exit 0 · the demo was asked: --from-tray"
tryc "an entry that takes the tray's own id" '{"status": {"command": ["HOMEDIR/bin/status.sh"]}, "entries": [{"id": "runbook-tray-demo", "title": "Mine", "open": "/tmp"}]}' "is the tray's own"
if [ "$(uname)" = Darwin ]; then
  demo="$root/examples/demo"; dcfg="$HOME/Runbook-Tray-Demo/demo.config.json"; dst="$work/demo-state"
  out="$(sh "$demo/start-demo.sh" --print 2>&1)"; check "demo: start-demo.sh --print is exit 0 and builds nothing" "$? $([ -e "$HOME/Applications/Runbook Tray Demo.app" ] && echo built || echo nothing)" "0 nothing"
  has "demo: its config passes the doctor" "$out" "doctor: the config is usable"
  run render --config "$dcfg" --state "$dst" >/dev/null 2>&1
  dq() { "$PY" -I -c 'import json,sys; m=json.load(open(sys.argv[1])); a={i.get("id"): i for i in m["items"] if i.get("kind") == "action"}; print(eval(sys.argv[2]))' "$dst/menu.json" "$1" 2>&1; }
  check "demo: the menu is version 5, wide, in the panel, the button in parts" "$(dq 'm["version"], m["layout"], m["board"], len(m["bar"]["segments"])')" "(5, 'wide', 'panel', 3)"
  check "demo: Pause asks first, Resume only tells, and I used an account shows its rows to tick" "$(dq 'sorted(a["pause"]), "notice" in a["resume"], "pick" in a["used-today"]')" "(['confirm', 'enabled', 'id', 'kind', 'side', 'subtitle', 'symbol', 'title'], True, True)"
  run act pause --config "$dcfg" --state "$dst" >/dev/null 2>&1; run render --config "$dcfg" --state "$dst" >/dev/null 2>&1
  check "demo: paused, Pause only tells, Resume asks, and an offer is made once" "$(dq 'm["bar"]["left"]["text"], "notice" in a["pause"], "confirm" in a["resume"], a["resume"]["offer"]["button"]')" "('PAUSED', True, True, 'Resume it')"
  out="$(run act used-today --row "Practice C" --row "Practice A" --config "$dcfg" --state "$dst" 2>&1)"; check "demo: two accounts marked in one act" "$?" 0
  run act used-today --row "Practice D" --config "$dcfg" --state "$dst" >/dev/null 2>&1; check "demo: the account not opened yet is refused" "$?" 2
  check "demo: it wrote only in its own folder" "$(ls "$HOME/Runbook-Tray-Demo" | tr '\n' ' ')" "demo-facts.sh demo-feed.sh demo-job.sh demo-status.sh demo.config.json practice-ledger.txt pretend-job.txt "
fi

# ---- the menu.json fixtures: made-up menus, as the core renders them, for the applet's self-test and native shells ----
# write_fixtures DIR writes 01-good … 06-folded into DIR; 03-broken is not JSON, on purpose.
write_fixtures() {
  mkdir -p "$1" || return 1
  printf '%s\n' "$good_status" > "$HOME/bin/status.out"
  run render --config "$cfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/01-good.json"
  printf '%s\n' '{"rows": [{"name": "b", "state": "look", "detail": "slow", "group": "Checks"}, {"name": "c", "state": "bad", "detail": "stopped", "group": "Checks"}, {"name": "d", "state": "off", "detail": "not set up", "group": "Checks"}]}' > "$HOME/bin/status.out"
  run render --config "$cfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/02-trouble.json"
  printf 'not json\n' > "$1/03-broken.json"
  cp "$work/machine-fixture.json" "$1/04-machine.json"
  cp "$work/machine-calm-fixture.json" "$1/05-machine-calm.json"
  printf '%s\n' "$side_status" > "$HOME/bin/status.out"
  run render --config "$foldcfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/06-folded.json"
}

# write_family DIR adds 07-family, a group inside a group.
write_family() {
  printf '%s\n' "$family_status" > "$HOME/bin/status.out"
  run render --config "$foldcfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/07-family.json"
}
# write_wide DIR adds 08-wide (all good: the button is a template picture), 09-wide-trouble, 10-newer (a menu from a
# core newer than the shell: version 6, since the shell knows 5 from Dec 12) and 11-wide-too-tall. They are version 2
# and 6, so they are kept out of the fixtures for native shells.
write_wide() {
  mkcfg "$widecfg" "{\"name\": \"Runbook\", \"path\": \"/usr/bin:/bin\", \"layout\": \"wide\", $wide_rest"
  printf 'ON · 1 open\n' > "$HOME/bin/left.out"
  printf '%s\n' "$side_status" > "$HOME/bin/status.out"
  run render --config "$widecfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/08-wide.json"
  printf '%s\n' '{"rows": [{"name": "b", "state": "look", "detail": "slow", "group": "Checks"}, {"name": "c", "state": "bad", "detail": "stopped", "group": "Checks"}, {"name": "s1", "state": "good", "detail": "ready", "group": "Side list", "counted": false}]}' > "$HOME/bin/status.out"
  run render --config "$widecfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/09-wide-trouble.json"
  printf '%s\n' '{"version": 6, "name": "Runbook", "epoch": 0, "stale_after": 300, "bar": {"symbol": "checklist", "tint": "none", "text": "", "tooltip": "from a newer core"}, "items": [{"kind": "info", "title": "something new"}]}' > "$1/10-newer.json"
  # two hundred entries on the right: taller than any screen, so the board gives way to the one column
  "$PY" -I -c 'import json,sys; m=json.load(open(sys.argv[1])); m["items"] += [{"kind": "action", "id": "e%d" % i, "title": "Entry %d" % i, "subtitle": "", "enabled": True, "symbol": "play.circle"} for i in range(200)]; json.dump(m, open(sys.argv[2], "w"))' "$1/08-wide.json" "$1/11-wide-too-tall.json"
}

# write_v3 DIR adds the version 3 menus: 12-v3-good (the button in three parts, all good: a template picture),
# 13-v3-paused (a coloured part, two notes, an entry that only tells, and an offer), 14-v3-another-login (the same
# with another offer key) and 15-v3-paused-again (13 once more: its offer was answered, so it is not made again).
write_v3() {
  mkv3 wide
  printf '%s\n' "$feed_on" > "$HOME/bin/feed.out"; printf '%s\n' "$v3_calm" > "$HOME/bin/status.out"
  run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/12-v3-good.json"
  printf '%s\n' "$feed_paused" > "$HOME/bin/feed.out"; printf '%s\n' "$v3_status" > "$HOME/bin/status.out"
  run render --config "$v3cfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/13-v3-paused.json"
  "$PY" -I -c 'import json,sys; m=json.load(open(sys.argv[1])); next(i for i in m["items"] if i.get("offer"))["offer"]["key"] = "login Dec 5 08:00"; json.dump(m, open(sys.argv[2], "w"))' "$1/13-v3-paused.json" "$1/14-v3-another-login.json"
  cp "$1/13-v3-paused.json" "$1/15-v3-paused-again.json"
}
# The group's rows, worded as the clocks are, in an order that is not by days left (16-panel, 17-pick, 18-clocks-classic)
clock_rows='{"rows": [
 {"name": "b", "state": "look", "detail": "slow", "group": "Checks"},
 {"name": "c", "state": "bad", "detail": "stopped", "group": "Checks"},
 {"name": "s1", "state": "good", "detail": "trade by Fri Dec 18, 6 days left · one trade every 14 calendar days", "group": "Side list"},
 {"name": "s2", "state": "unknown", "detail": "no date in the ledger yet · one trade every 30 calendar days", "group": "Side list", "counted": false},
 {"name": "s3", "state": "bad", "detail": "missed: the last safe day was Mon Dec 7 · 7 calendar days with no trade can close it", "group": "Side list"},
 {"name": "s4", "state": "look", "detail": "trade by Mon Dec 14, 2 days left · one trading day each calendar week", "group": "Side list"},
 {"name": "s5", "state": "look", "detail": "trade TODAY, Sat Dec 12 · at least one trade within 8 calendar days", "group": "Side list"},
 {"name": "s6", "state": "unknown", "detail": "no date in the ledger yet · two trading days", "group": "Side list", "counted": false}]}'
# the facts: a close time beside two rows, a placeholder that is not offered a stamp, and a rule the clocks cannot count
clock_facts='{"rows": {"s1": {"aside": "closes 16:10 ET"}, "s2": {"offer": false, "detail": "Not opened yet. There is nothing to stamp.", "aside": "closes 16:10 ET"}, "s6": {"detail": "Last trade Wed Dec 9, 2026. Its rule is two $50 days in a rolling 30 days. One date cannot show that, so no trade-by day is given.", "aside": "closes 16:59 ET"}}}'
# write_panel DIR adds 16-panel: version 4, "board": "panel", an entry that asks, one that tells, an offer, and an
# entry that serves each row of the group with its own part of the button.
write_panel() {
  mkv4 wide
  printf '%s\n' "$feed_v4" > "$HOME/bin/feed.out"
  printf '%s\n' "$clock_rows" > "$HOME/bin/status.out"
  printf '%s\n' "$clock_facts" > "$HOME/bin/facts.out"
  run render --config "$v4cfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/16-panel.json"
}
# write_pick DIR adds 17-pick (version 5: the same, with the group named "Inactivity clocks", so the one column draws
# it as the clocks, and the entry that serves each row shows them to tick when it is chosen itself) and
# 18-clocks-classic (version 1: the same rows folded in a classic config, drawn as before, but soonest first).
pick_clocks='{"title": "I traded today", "lines": ["Tick each account you traded."], "confirm": {"title": "Stamp these accounts?", "lines": ["Their last trade becomes {date}."], "button": "Stamp"}}'
write_pick() {
  mkv4 wide
  "$PY" -I -c '
import json, sys
c = json.load(open(sys.argv[1]))
c["groups"] = {"Inactivity clocks": c["groups"]["Side list"]}
c["left"]["groups"] = ["Inactivity clocks"]
e = next(x for x in c["entries"] if x["id"] == "stamp")
e["each"]["group"] = "Inactivity clocks"
e["each"]["pick"] = json.loads(sys.argv[3])
json.dump(c, open(sys.argv[2], "w"))' "$v4cfg" "$v5cfg" "$pick_clocks"; chmod 600 "$v5cfg"
  printf '%s\n' "$feed_v4" > "$HOME/bin/feed.out"
  printf '%s\n' "$clock_rows" | sed 's/"Side list"/"Inactivity clocks"/' > "$HOME/bin/status.out"
  printf '%s\n' "$clock_facts" > "$HOME/bin/facts.out"
  run render --config "$v5cfg" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/17-pick.json"
  mkcfg "$work/cfg/clocks-classic.json" '{"name": "Runbook", "path": "/usr/bin:/bin", "status": {"command": ["~/bin/status.sh"], "timeout_seconds": 5, "fold": ["Inactivity clocks"]}, "entries": [{"id": "job", "title": "Run the job", "command": ["HOMEDIR/bin/job.sh"]}]}'
  run render --config "$work/cfg/clocks-classic.json" --state "$work/state" >/dev/null 2>&1; cp "$work/state/menu.json" "$1/18-clocks-classic.json"
}

# write_whole DIR adds 19-whole-line (17-pick with a first clock whose detail is about 600 characters, as the real ones
# are) and 20-whole-tall (the same with 30 more rows: taller than a screen, so the picker's rows scroll by themselves).
write_whole() {
  "$PY" -I -c '
import json, sys
m = json.load(open(sys.argv[1]))
g = next(i for i in m["items"] if i.get("title") == "Inactivity clocks")
long = open(sys.argv[4]).read().strip()
g["items"][0]["subtitle"] = long
json.dump(m, open(sys.argv[2], "w"))
g["items"] += [{**g["items"][0], "title": "more %d" % n} for n in range(30)]
json.dump(m, open(sys.argv[3], "w"))' "$1/17-pick.json" "$1/19-whole-line.json" "$1/20-whole-tall.json" "$work/whole.txt"
}
printf '%s\n' 'trade by Wed Dec 23, 1 day left (Thu Dec 24 closes early; the count ends Fri Dec 25, which has no session) · one trading day each calendar week (Sun to Fri), as bought; the plan page says that a week with no trade closes the account, and that a day counts when a position was opened and closed on it. Not in our notes yet: whether a trade that is held over the close counts for the day it was opened or for the day it was closed, so the earlier of the two is the one to stamp here · counted from 2026-12-15 (a trade, stamped from the tray) · positions close by 16:10 ET on a full day and by 12:55 ET on a day that closes early (read Dec 20, 2026)' > "$work/whole.txt"

# ---- on macOS: the applet compiles, and the build makes a signed app without touching ~/Applications ----
if [ "$(uname)" = Darwin ] && [ -x /usr/bin/osacompile ]; then
  # what is compiled for the tests leaves out full-line comments, as build.sh --with-tests does: comments count towards
  # the compiler's ceiling, and the tests need the room (measured Dec 17, 2026)
  compiled_src="$work/tray.compiled.applescript"
  # and the drawing test leaves out what only the applet's own self-test uses, as that app leaves out the drawing test's
  sed -e '/^-- >>> applet only$/,/^-- <<< applet only$/d' -e '/^[[:space:]]*--/d' "$stamped" > "$compiled_src"
  /usr/bin/osacompile -s -o "$work/Compile Check.app" "$compiled_src" >"$work/compile.out" 2>&1
  rc=$?; check "applet: osacompile accepts the source" "$rc" 0
  [ "$rc" = 0 ] || sed 's/^/      /' "$work/compile.out"
  out="$(sh "$root/shells/applescript/build.sh" --config "$cfg" --out "$work/out" --state "$work/tray-state" --name "Runbook Tray Test" --print 2>&1)"
  check "build: --print is exit 0" "$?" 0
  check "build: --print writes nothing" "$([ -e "$work/out" ] || [ -e "$work/tray-state" ] && echo wrote || echo nothing)" "nothing"
  out="$(sh "$root/shells/applescript/build.sh" --config "$cfg" --out "$work/out" --state "$work/tray-state" --name "Runbook Tray Test" --python "$PY" --with-tests 2>&1)"
  check "build: builds (with the tests joined, for --with-applet)" "$?" 0
  # the app a person runs: its own source (no tests, comments kept) compiles under the build's limit, with room
  cat "$root/shells/applescript/tray.applescript" "$root/shells/applescript/panel.applescript" > "$work/app-only.applescript"
  run stamp --source "$work/app-only.applescript" "PYTHON=$PY" "HELPER=$tool" "CONFIG=$cfg" "STATE=$work/state" "NAME=Runbook Tray Test" EVERY=60 > "$work/app-only.stamped" 2>/dev/null
  /usr/bin/osacompile -o "$work/app-only.scpt" "$work/app-only.stamped" >/dev/null 2>&1; check "size: the app's own source compiles" "$?" 0
  appsize="$(wc -c < "$work/app-only.scpt" | tr -d ' ')"; limit="$(sed -n 's/^LIMIT=\([0-9]*\)$/\1/p' "$root/shells/applescript/build.sh")"
  check "size: it is under the build's limit ($limit bytes), the compiler's ceiling being near 945 KB" "$([ "$appsize" -lt "$limit" ] && echo under || echo "$appsize bytes")" "under"
  echo "note  the app's own script compiles to $appsize bytes; the build's limit is $limit"
  app="$work/out/Runbook Tray Test.app"
  check "build: the app is where it was asked for" "$([ -x "$app/Contents/MacOS/applet" ] && echo yes)" "yes"
  check "build: it has no Dock icon" "$(/usr/bin/plutil -extract LSUIElement raw "$app/Contents/Info.plist" 2>&1)" "true"
  check "build: it carries its name" "$(/usr/bin/plutil -extract CFBundleName raw "$app/Contents/Info.plist" 2>&1)" "Runbook Tray Test"
  /usr/bin/codesign --verify "$app" 2>"$work/sign.err"; check "build: its signature for this Mac verifies" "$?" 0
  hasnt "build: it says nothing was added to Login Items" "$out" "added to Login Items"
  has "build: and that opening at login is the owner's choice" "$out" "yours to choose"
  out="$(sh "$root/shells/applescript/build.sh" --config "$cfg" --out "$work/out" --state "$work/tray-state" --name "Runbook Tray Test" --python "$PY" --with-tests 2>&1)"
  check "build: a second build is exit 0" "$?" 0
  check "build: and the first app is kept, moved aside" "$(find "$work/tray-state/previous-builds" -name 'Runbook Tray Test.app' -maxdepth 2 | wc -l | tr -d ' ')" "1"
  out="$(sh "$root/shells/applescript/build.sh" --out "$work/out" 2>&1)"; check "build: no config is exit 2" "$?" 2
  out="$(sh "$root/shells/applescript/build.sh" --config "$cfg" --every 5 2>&1)"; check "build: checking more often than every 15 s is refused" "$?" 2
  out="$(sh "$root/shells/applescript/build.sh" --config "$badcfg" --out "$work/out" 2>&1)"; check "build: a config with a problem is exit 2" "$?" 2

  # ---- the drawing test: the applet's own code builds every menu with no menu-bar item and nothing on screen ----
  dfx="$work/draw-fixtures"; write_fixtures "$dfx"; write_family "$dfx"; write_wide "$dfx"; write_v3 "$dfx"; write_panel "$dfx"; write_pick "$dfx"; write_whole "$dfx"
  /usr/bin/osacompile -o "$work/tray.scpt" "$compiled_src" >"$work/compile-scpt.out" 2>&1
  check "draw: the applet's code compiles as a script too" "$?" 0
  drep="$work/draw-report.txt"
  /usr/bin/osascript "$work/tray.scpt" --drawtest "$dfx" "$drep" >"$work/draw.out" 2>&1
  rep="$(cat "$drep" 2>/dev/null)"
  has "draw: it ran to its end" "$rep" "drawtest: done"
  hasnt "draw: with no error" "$rep" "DRAWTEST ERROR"
  hasnt "draw: and every picture could be drawn" "$rep" "PICTURE ERROR"
  has "draw: classic, as before: a row with its detail and its mark" "$rep" "item: [watcher] sub=[running, pid 41] picture=true enabled=true wired=false header=false id=[]"
  has "draw: classic, as before: a folded group with its count" "$rep" "item: [Side list] sub=[1 good · 1 off · 1 to look at · 1 not checked] picture=true"
  has "draw: classic, as before: the button is a template picture when all is good" "$rep" "bar: title=[] image=18x15 template=true tip=[Runbook: all good, checked "
  has "draw: wide: the button carries the left side's text, all good, as a template picture" "$rep" "template=true tip=[Agent: ON · 1 open · Runbook: all good, checked "
  has "draw: wide, in trouble: the count stays the button's words, and the picture takes the colour" "$rep" "template=false tip=[Agent: ON · 1 open · Runbook: 2 need a look: b, c"
  has "draw: wide: the board is one item, two columns" "$rep" "    board: 652x"
  has "draw: wide: the left column opens with its title and the button's text" "$rep" "L y="
  has "draw: wide: the left column's heading" "$rep" " label: [Agent · ON · 1 open]"
  has "draw: wide: a group on the left is a label, under one cover that opens its rows" "$rep" " label: [Side list] ink=labelColor weight=5"
  has "draw: wide: the group's cover holds its mark, its name, its chevron and its count" "$rep" " cover: id=[group:L2] enabled=true title=[] bordered=false inside=4 outside=0 tip=[Side list"
  has "draw: wide: an entry on the left is a semibold label" "$rep" " label: [Run the job] ink=labelColor weight=8"
  has "draw: wide: under one cover wired to its id, over its picture, its name and its last result" "$rep" " cover: id=[entry:job] enabled=true title=[] bordered=false inside=3 outside=0 tip=[Run the job"
  has "draw: wide: the right column holds the system's group" "$rep" " cover: id=[group:R3] enabled=true title=[] bordered=false inside=4 outside=0 tip=[Jobs"
  has "draw: wide: an entry on the right" "$rep" " cover: id=[entry:runbook] enabled=true title=[] bordered=false inside=3 outside=0 tip=[Open the runbook"
  # what made the titles near-black on a dark menu was a button's own title: no button on the board has one now
  check "draw: board: nothing on the board is a button with a title" "$(printf '%s\n' "$rep" | grep -c -E ' (button|cover): .*title=\[[^]]')" "0"
  check "draw: board: every row that can be chosen has its one cover" "$([ "$(printf '%s\n' "$rep" | grep -c ' cover: id=\[')" -ge 20 ] && echo yes)" "yes"
  check "draw: board: every cover holds its row's picture and labels, and none lies outside" "$(printf '%s\n' "$rep" | grep -c -E ' cover: .*(inside=0 |outside=[1-9])')" "0"
  check "draw: board: no cover has a border" "$(printf '%s\n' "$rep" | grep -c ' cover: .*bordered=true')" "0"
  check "draw: board: every label wears a system label colour" "$(printf '%s\n' "$rep" | grep -c ' label: .* ink=OTHER') $([ "$(printf '%s\n' "$rep" | grep -c -E ' label: .* ink=(labelColor|secondaryLabelColor|tertiaryLabelColor) ')" -ge 40 ] && echo named)" "0 named"
  has "draw: board: a detail is the quieter label colour" "$rep" " label: [1 good · 1 off · 1 to look at · 1 not checked] ink=secondaryLabelColor weight=5"
  has "draw: wide: every row is still there, in one column, for the keyboard" "$rep" "item: [Every row, in one column] sub=[the menu as before, for the keyboard]"
  has "draw: wide: and Refresh now and Quit are still there" "$rep" "item: [Refresh now] sub=[] picture=true enabled=true wired=true header=false id=[_refresh]"
  has "draw: wide: pressing a group opens its rows" "$rep" "would open: [Side list] with 4 rows"
  has "draw: an entry that asks first: the question, its answers and its line to copy" "$rep" "would ask: [Run the job?] yes=[Run] lines=2 copy=[sh ~/bin/job.sh --look]"
  has "draw: a question keeps Return as yes and Escape as Cancel" "$rep" "would ask: [Run the job?] yes=[Run] lines=2 copy=[sh ~/bin/job.sh --look] return=[Run] escape=[Cancel]"
  has "draw: and only then the helper is asked to do it" "$rep" "would run: -I $tool act job --config "
  check "draw: an entry that does not ask is not asked about" "$(printf '%s\n' "$rep" | grep -c 'would ask: \[Open the runbook')" "0"
  has "draw: a menu from a newer core is not drawn, and says why" "$rep" "item: [This menu is newer than this tray (version 6)]"
  has "draw: a board taller than the screen gives way to the one column, and says why" "$rep" "item: [Drawn in one column] sub=[two columns are "
  # ---- version 3 in the shell: the button in parts, notes, a notice, an offer ----
  # part FILE: the report's lines for one menu.json, from its "== FILE" line to the next
  part() { printf '%s\n' "$rep" | awk -v f="== $1 " 'substr($0, 1, 3) == "== " { on = (index($0, f) == 1) } on'; }
  good="$(part 12-v3-good.json)"; paused="$(part 13-v3-paused.json)"
  has "draw: v3: the button in three parts: the group, the left side, the rest" "$good" "bar parts: 3 parts: [group:Side list|alarm|none|] [left|waveform.path.ecg|none|ON] [main|checklist|none|]"
  has "draw: v3: all good, the button is a template picture with no words beside it" "$good" "bar: title=[] image="
  has "draw: v3: all good, a template" "$(printf '%s\n' "$good" | grep '^bar: ')" " template=true tip=[Agent: ON (its passes are on) · Runbook: all good"
  has "draw: v3: in trouble, each part with its own count and colour" "$paused" "bar parts: 3 parts: [group:Side list|alarm|red|1] [left|waveform.path.ecg|amber|PAUSED] [main|checklist|red|2]"
  has "draw: v3: in trouble, the last part's count is the button's own words, and the picture takes colour" "$(printf '%s\n' "$paused" | grep '^bar: ')" "bar: title=[2] image="
  has "draw: v3: in trouble, not a template" "$(printf '%s\n' "$paused" | grep '^bar: ')" " template=false tip=[Agent: PAUSED (paused since the restart)"
  has "draw: v3: a note is plain text on the board, with its detail under it" "$paused" " label: [Paused since the restart] ink=labelColor weight=5"
  check "draw: v3: a note has no cover: it cannot be chosen" "$(printf '%s\n' "$paused" | grep -c 'cover: .*tip=\[Paused since the restart')" "0"
  has "draw: v3: a note is in the one column too" "$paused" "under it: [Paused since the restart] sub=[It waits for you.] picture=true"
  has "draw: v3: an entry that carries a notice is told" "$paused" "would tell: [Already done] button=[OK] lines=1 copy=[] return=[OK] escape=[none]"
  has "draw: v3: and the log says it was told, not run" "$paused" "log: told, not run: job"
  check "draw: v3: and nothing runs for it: would tell, with no would run" "$(printf '%s\n' "$paused" | grep -c 'would run: .* act job ')" "0"
  has "draw: v3: a notice may carry its line to copy" "$good" "would tell: [Already running] button=[OK] lines=1 copy=[sh ~/bin/job.sh status]"
  has "draw: v3: the feed's question is asked, and Return is still yes" "$paused" "would ask: [Resume?] yes=[Resume] lines=1 copy=[] return=[Resume] escape=[Cancel]"
  has "draw: v3: an offer is made after a render, with no answer on Return and the no word on Escape" "$paused" "would offer: [Paused since the restart] yes=[Resume it] no=[Stay paused] lines=2 key=[login Dec 4 07:27] return=[none] escape=[Stay paused]"
  has "draw: v3: the test answers no, and the entry is not run by the offer" "$paused" "log: offer declined: resume (login Dec 4 07:27)"
  check "draw: v3: the offer is made once for its key: twice after a render, and again from the same menu later" "$(printf '%s\n' "$rep" | grep -c 'would offer: .* key=\[login Dec 4 07:27\]')" "1"
  check "draw: v3: another key is another offer, once" "$(printf '%s\n' "$rep" | grep -c 'would offer: .* key=\[login Dec 5 08:00\]')" "1"
  check "draw: v3: three offers in all (the third is the panel menu's own)" "$(printf '%s\n' "$rep" | grep -c '^would offer: ')" "3"
  has "draw: v3: a row that only tells is not lit under the pointer in the one column (not enabled), and keeps its words" "$paused" "under it: [Paused since the restart] sub=[It waits for you.] picture=true enabled=false"
  has "draw: a version 2 menu draws its rows as before" "$(part 08-wide.json)" "under it: [All good] sub=[checked "
  check "draw: a version 2 menu's rows are enabled, as before" "$(part 08-wide.json | grep -c 'under it: \[All good\] .* enabled=true')" "1"
  check "draw: v3: each answered key is written down once, one a line" "$(cat "$drep.offers.seen" 2>/dev/null | tr '\n' '|')" "login Dec 4 07:27|login Dec 5 08:00|login Dec 6 09:00|"
  check "draw: v3: a version 2 menu still draws the version 2 button, with no parts" "$(part 08-wide.json | grep -c '^bar parts: ')" "0"
  check "draw: pictures of the button, of each board and of the panel are saved (30, 12 for the picker's two menus, 26 for the two with a whole line)" "$(ls "$drep".*.png 2>/dev/null | wc -l | tr -d ' ')" "68"
  # >>> panel
  # The panel's own checks (shells/applescript/panel.applescript). They read $rep, the drawing test's report, and
  # the pictures beside $drep. The panel is built and never shown; keys go through the panels themselves.
  pan="$(part 16-panel.json)"
  has "panel: the menu that asks for it is drawn in the menu too, when the panel cannot have the button" "$pan" "    board: 652x"
  has "panel: its test ran to its end" "$pan" "panel: done"
  hasnt "panel: with no error" "$rep" "PANEL ERROR"
  check "panel: only a menu that says board panel builds one (16-panel, 17-pick, 19 and 20, and no other)" "$(printf '%s\n' "$rep" | grep -c '^panel: begin') $(part 16-panel.json | grep -c '^panel: begin') $(part 17-pick.json | grep -c '^panel: begin')" "4 1 1"
  has "panel: the board can be the key window, so the keys reach it" "$pan" " keyable=true"
  has "panel: the clocks' group is the clocks' colour" "$pan" "panel row 1: [group:L2] cat=clocks col=L"
  has "panel: an entry on the left is Agent's colour" "$pan" "[entry:job] cat=left col=L"
  has "panel: a group of the check is the system's colour" "$pan" "[group:R3] cat=system col=R"
  has "panel: an entry on the right is the actions' colour" "$pan" "[entry:runbook] cat=actions col=R"
  has "panel: the foot keeps Refresh, the one column and Quit" "$(printf '%s\n' "$pan" | grep -c 'panel row .*\[foot:\(refresh\|classic\|quit\)\] cat=actions')" "3"
  has "panel: every label wears the drawer's ink, none a system colour" "$pan" "panel labels left in a system colour: 0"
  check "panel: under the pointer a row lights, and goes out when the pointer leaves" "$(printf '%s\n' "$pan" | grep 'panel lit after' | tr '\n' ' ')" "panel lit after enter: [entry:job] panel lit after exit: [none] "
  check "panel: the five arrow keys sent through the panel are all taken" "$(printf '%s\n' "$pan" | grep -c '^panel key \(down\|up\|right\|left\): taken=true')" "5"
  has "panel: Down lights the first row" "$pan" "panel key down: taken=true lit=[group:L2]"
  has "panel: Right lights a row of the right column, and Left comes back" "$(printf '%s\n' "$pan" | grep -A2 '^panel key right' | tr '\n' ' ')" "panel key right: taken=true lit=[group:R3] panel: key left in the board panel key left: taken=true lit=[group:L2]"
  has "panel: Return on a group opens its card, and the board stays" "$pan" "panel key return on a group: taken=true card=[group] title=[Side list] rows=5 board=true"
  has "panel: the look at who has the keys leaves a card alone while it is being drawn (the spike's finding)" "$pan" "card while it is being drawn, after the look at who has the keys: open=true kind=[group] board=true"
  has "panel: Escape closes the card and leaves the board" "$pan" "card key escape: taken=true card open=false board=true"
  has "panel: a question is a card, and Return says yes" "$pan" "card question [Run the job?] for entry:job: Return taken=true card open=false"
  has "panel: and only then the entry runs" "$pan" "would run: -I $tool act job --config "
  has "panel: a notice is a card, and Return closes it" "$pan" "card notice [Already running] for entry:resume: Return taken=true card open=false"
  check "panel: and nothing runs for a notice" "$(printf '%s\n' "$pan" | grep -c 'would run: .* act resume ')" "0"
  has "panel: an offer's card has no answer on Return" "$pan" "card offer [Run it now?]: Return taken=false card open=true"
  has "panel: and Escape is its no word" "$pan" "card offer: Escape taken=true card open=false"
  has "panel: the clocks' card has a row to choose for each account" "$pan" "card each [Side list] cat=clocks rows=5"
  has "panel: the stamp's question names the account, and Return does not answer it" "$pan" "card stamp for [s1]: Return taken=false still asking=true"
  has "panel: yes runs the entry for that one row and today" "$pan" "would run: -I $tool act stamp --row s1 --date $(date +%Y-%m-%d) --config "
  has "panel: afterwards the clocks' card is back" "$pan" "card after the stamp: [group]"
  has "panel: another date brings a day to choose" "$pan" "card stamp with a day to choose for [s3]: picker=true"
  has "panel: six clocks are shown; the one not opened yet has no stamp; three have their close time beside them" "$pan" "card rows: 6 shown, 1 not offered, 3 with words beside"
  check "panel: a rule the clocks cannot count says its last trade, and no trade-by day" "$("$PY" -I -c 'import json,sys; g=next(i for i in json.load(open(sys.argv[1]))["items"] if i.get("each")); r=next(c for c in g["items"] if c["title"] == "s6"); print(r["subtitle"].startswith("Last trade Wed Dec 9, 2026."), "trade by" in r["subtitle"], r["aside"])' "$dfx/16-panel.json")" "True False closes 16:59 ET"
  check "panel: Escape on the stamp writes nothing: one row was run, once" "$(printf '%s\n' "$pan" | grep -c 'would run: .* act stamp --row ') $(printf '%s\n' "$pan" | grep -c 'card after Escape on the stamp: \[group\]')" "1 1"
  has "panel: the clocks' card opens in the order the check printed, the ledger's own" "$pan" "card order laid: s1, s2, s3, s4, s5, s6"
  has "panel: one click sorts soonest first: missed, today, 2 days, 6 days, and no date last" "$pan" "card order soonest: s3, s5, s4, s1, s2, s6"
  has "panel: the order last chosen is kept, and the card opens that way again" "$pan" "card order when opened again: soonest: s3, s5, s4, s1, s2, s6"
  check "panel: it is kept in a file of its own, and one more click goes back" "$(cat "$drep.offers.seen.order" 2>/dev/null) $(printf '%s\n' "$pan" | grep -c 'card order after one more click: laid')" "laid 1"
  has "panel: the foot's one column is still the menu" "$pan" "would show the one-column menu"
  has "panel: Escape on the board closes it" "$pan" "panel after Escape: board=false"
  check "panel: pictures of the board on both grounds, a group's card, the question, the clocks' card in both orders and the stamp" "$(ls "$drep".16-panel.json.panel-*.png 2>/dev/null | wc -l | tr -d ' ')" "7"
  # the words must read on the ground and on every category's wash: 4.5 to 1 or better, on both grounds
  check "panel: ink and the quieter ink read at 4.5 to 1 or better on the ground and on each of the five washes" "$(printf '%s\n' "$pan" | grep '^panel palette ' | "$PY" -I -c '
import sys
def rgb(h): return [int(h[i:i+2], 16) / 255 for i in (1, 3, 5)]
def lum(c): return sum(w * (v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4) for w, v in zip((0.2126, 0.7152, 0.0722), c))
def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)
worst, modes = 99, 0
for line in sys.stdin:
    f = dict(p.split("=") for p in line.split(": ", 1)[1].split())
    ground, alpha = rgb(f["ground"]), float(f["wash"])
    under = [ground] + [[alpha * h + (1 - alpha) * g for h, g in zip(rgb(f[c]), ground)] for c in ("left", "clocks", "system", "mac", "actions")]
    worst = min([worst] + [ratio(rgb(f[t]), u) for t in ("ink", "dim") for u in under]); modes += 1
print(modes, worst >= 4.5)')" "2 True"
  # ---- version 5 in the shell: the picker (17-pick), and the one-column clocks drawer (17-pick, 18-clocks-classic) ----
  pk="$(part 17-pick.json)"; cl="$(part 18-clocks-classic.json)"
  check "picker: the menu is version 5, and this shell draws it" "$("$PY" -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$dfx/17-pick.json") $(printf '%s\n' "$pk" | grep -c 'This menu is newer')" "5 0"
  has "picker: its panel's test ran to its end" "$pk" "panel: done"
  has "picker: where the panel does not take it, the entry runs as before, and its own command shows macOS's list" "$pk" "would run: -I $tool act stamp --config "
  has "picker: chosen on the board, the entry opens a card of its group's rows" "$pk" "panel: card: pick [I traded today]"
  has "picker: the rows soonest first (missed, today, 2 days, 6 days, no date last); five can be ticked, and nothing asks yet" "$pk" "pick opened, in the order s3, s5, s4, s1, s2, s6: open=true kind=[pick] title=[I traded today] ticked=[] asks=false picker=false rows=5"
  has "picker: Down then Return ticks the first row, and the buttons that ask come on" "$pk" "pick Down true, Return true: open=true kind=[pick] title=[I traded today] ticked=[s3] asks=true"
  has "picker: a click on a row ticks it" "$pk" "pick a click on row 3: open=true kind=[pick] title=[I traded today] ticked=[s3, s4] asks=true"
  has "picker: a second click unticks it" "$pk" "pick a second click on row 3: open=true kind=[pick] title=[I traded today] ticked=[s3] asks=true"
  has "picker: the row the entry is not offered on cannot be ticked" "$pk" "pick a click on row 5, which is not offered: open=true kind=[pick] title=[I traded today] ticked=[s3] asks=true"
  has "picker: several rows: the picker's question, under every name ticked, and Return does not answer it" "$pk" "pick Traded today, then Return false: open=true kind=[pickstamp] title=[Stamp these accounts?] ticked=[s3, s5] asks=true picker=false rows=0 said=[s3|s5|Their last trade becomes "
  has "picker: Escape on the question goes back to the rows, with the ticks kept" "$pk" "pick Escape true: open=true kind=[pick] title=[I traded today] ticked=[s3, s5] asks=true"
  has "picker: another date brings a day to choose" "$pk" "pick Another date: open=true kind=[pickstamp] title=[Stamp these accounts?] ticked=[s3, s5] asks=true picker=true"
  has "picker: yes gives every row ticked to the entry in one act, in the card's order, with the day" "$pk" "would run: -I $tool act stamp --row s3 --row s5 --date $(date +%Y-%m-%d) --config "
  has "picker: then the card closes, and nothing is left ticked" "$pk" "pick yes: open=false kind=[] title=[Stamp these accounts?] ticked=[]"
  has "picker: one row ticked is asked with that row's own question" "$pk" "pick opened again, row 1, Traded today: open=true kind=[pickstamp] title=[Stamp s3?] ticked=[s3] asks=true picker=false rows=0 said=[Its last trade becomes "
  has "picker: Cancel goes back to the rows, and Escape closes the card" "$pk" "pick Cancel, then Escape true: open=false"
  check "picker: only yes ran anything: one act for the two rows, beside the clocks' card's own one row" "$(printf '%s\n' "$pk" | grep -c 'would run: .* act stamp --row s3 --row s5 --date ') $(printf '%s\n' "$pk" | grep -c 'would run: .* act stamp --row ')" "1 2"
  check "picker: pictures of the card and of its question" "$(ls "$drep".17-pick.json.panel-pick*.png 2>/dev/null | wc -l | tr -d ' ')" "2"
  check "clocks, one column: soonest first, though the check printed s1 to s6 and the panel's card remembers as laid out" "$(printf '%s\n' "$pk" | awk -F' · |]' '/^clock: /{printf "%s ", $2}')| $(printf '%s\n' "$pk" | grep -c 'card order laid: s1, s2, s3, s4, s5, s6')" "s3 s5 s4 s1 s2 s6 | 1"
  check "clocks, one column (version 3 and up): every row keeps its state's picture in colour, and stays quiet" "$(printf '%s\n' "$pk" | grep -c '^clock: .* on=false colour=true$')" "6"
  has "clocks, one column: a row reads as before, its days first" "$pk" "clock: [2d · s4 · trade by Mon Dec 14] on=false colour=true"
  check "clocks, one column, a classic file (version 1): soonest first too" "$(printf '%s\n' "$cl" | awk -F' · |]' '/^clock: /{printf "%s ", $2}')" "s3 s5 s4 s1 s2 s6 "
  # ---- a clock's whole line: the tooltips, the picker and the question (19-whole-line, 20-whole-tall; Dec 22, 2026) ----
  wh="$(part 19-whole-line.json)"; wt="$(part 20-whole-tall.json)"; printf '%s\n' "$wh" > "$work/whole-report.txt"
  # wq STEP NAME: the report's line for STEP, put back on one line, is NAME and the whole detail; and its lines are short
  wq() { "$PY" -I -c '
import sys
step, name, report, detail = sys.argv[1:5]
said = [ln[len(step) + 2:] for ln in open(report, encoding="utf-8").read().splitlines() if ln.startswith(step + ": ")]
want = " ".join((name + " " + open(detail, encoding="utf-8").read()).split())
rows = said[0].split("¶") if said else []
parts = sum(r.startswith("· ") for r in rows)
print("whole" if len(said) == 1 and " ".join(said[0].replace("¶", " ").split()) == want else said, parts, "short" if max(map(len, rows), default=0) <= 90 else "long")' "$1" "$2" "$work/whole-report.txt" "$work/whole.txt" 2>&1; }
  check "whole: the test's detail is about 600 characters, as the real ones are" "$([ "$(wc -m < "$work/whole.txt")" -gt 600 ] && echo long)" "long"
  check "whole: the row's tooltip on the group's card: every word, one part a line, no line past 90" "$(wq 'whole tip on the card' s1)" "whole 3 short"
  check "whole: the row's tooltip in the picker, the same" "$(wq 'whole tip in the picker' s1)" "whole 3 short"
  check "whole: the row's tooltip in the one-column menu, the same, though its title is shortened" "$(wq 'clock tip [1d · s1 · trade by Wed Dec 23]' s1)" "whole 3 short"
  check "whole: a click on a row of the card opens the picker with that row's whole line" "$(wq 'whole shown' '' | cut -d' ' -f1,2)" "whole 3"
  check "whole: Copy would put the name and the whole detail on the clipboard" "$(wq 'whole copy' s1 | cut -d' ' -f1)" "whole"
  has "whole: beneath the rows it says whose line it is" "$wh" "whole name: s1"
  has "whole: the row is lit and not ticked, and the text can be selected" "$wh" "whole state: pick ticked=0 lit=tick:3 selectable=true trail=1"
  has "whole: Down shows the next row, and ticks nothing" "$wh" "whole after Down: s4 ticked=0"
  has "whole: Escape goes back to the group's card" "$wh" "whole after Escape: group [Inactivity clocks] trail=0"
  has "whole: the question for one row holds its whole line" "$wh" "whole question: stamp s1 s1¶trade by Wed Dec 23, 1 day left (Thu Dec 24 closes early;"
  has "whole: opened from the entry, no row is chosen, and it says how to read one" "$wh" "whole opened from the entry: The whole line lit=none"
  has "whole: a card that fits the screen does not scroll" "$wh" "whole fits: true docH=true scrolls=false"
  has "whole: with too many rows for the screen the rows alone scroll, and the line and the buttons stay in sight" "$wt" "whole fits: true docH=true scrolls=true"
  check "clocks, one column, a classic file: drawn as before, on, with the coloured dot in the words and no picture" "$(printf '%s\n' "$cl" | grep -c '^clock: .* on=true colour=none$')" "6"
  # <<< panel
  if [ -n "${RUNBOOK_TRAY_KEEP:-}" ]; then
    mkdir -p "$RUNBOOK_TRAY_KEEP" && cp "$drep" "$drep".*.png "$RUNBOOK_TRAY_KEEP/" && echo "kept  the drawing test's report and pictures in $RUNBOOK_TRAY_KEEP"
  fi

  if [ "$WITH_APPLET" = 1 ]; then
    fx="$work/fixtures"; write_fixtures "$fx"
    report="$work/applet-report.txt"
    "$app/Contents/MacOS/applet" --selftest "$fx" "$report" >"$work/applet.out" 2>&1 &
    ap=$!
    n=0; while kill -0 "$ap" 2>/dev/null && [ $n -lt 150 ]; do n=$((n+1)); "$PY" -I -c 'import time; time.sleep(0.1)'; done
    if kill -0 "$ap" 2>/dev/null; then kill "$ap"; bad "applet: it quits by itself after its self-test"; else ok "applet: it quits by itself after its self-test"; fi
    rep="$(cat "$report" 2>/dev/null)"
    has "applet: the self-test ran to its end" "$rep" "selftest: done"
    hasnt "applet: with no error" "$rep" "SELFTEST ERROR"
    check "applet: nothing was printed as an error by AppleScript" "$(grep -c -i 'error\|\*\*\*' "$work/applet.out")" "0"
    has "applet: all good, the bar is a picture with no count" "$rep" "bar: title=[] image=true tip=[Runbook: all good, checked "
    has "applet: the first line, with its coloured mark" "$rep" "item: [All good] sub=[checked "
    has "applet: a group header is a real section header" "$rep" "item: [Scheduled jobs · 2] sub=[] picture=false enabled=true wired=false header=true"
    has "applet: a row has its detail and its mark, and does nothing when chosen" "$rep" "item: [watcher] sub=[running, pid 41] picture=true enabled=true wired=false header=false id=[]"
    check "applet: an entry has its picture and its last result" "$(printf '%s\n' "$rep" | grep -c -E 'item: \[Run the job, first line\] sub=\[[0-9:]+ · first line of the job\] picture=true' | sed 's/^[1-9][0-9]*$/found/')" "found"
    has "applet: an entry is wired to its id" "$rep" "item: [Open the runbook] sub=[opened "
    has "applet: Refresh now is always there" "$rep" "item: [Refresh now] sub=[] picture=true enabled=true wired=true header=false id=[_refresh]"
    has "applet: Quit is always there" "$rep" "item: [Quit Runbook Tray Test] sub=[] picture=true enabled=true wired=true"
    has "applet: choosing an entry asks the helper to do that entry" "$rep" "would run: -I $tool act runbook --config $cfg --state $work/tray-state"
    has "applet: choosing Refresh now asks the helper to render" "$rep" "would run: -I $tool render --config $cfg --state $work/tray-state"
    has "applet: trouble shows as a count beside the picture" "$rep" "bar: title=[2] image=true tip=[Runbook: 2 need a look: b, c, checked "
    has "applet: a file that is not JSON is not drawn" "$rep" "== 03-broken.json loaded=false"
    has "applet: and the menu says it is waiting, with Quit still there" "$rep" "item: [Waiting for the first check]"
    check "applet: no helper was started and nothing was opened" "$([ -e "$work/tray-state/menu.json" ] && echo started || echo "not started")" "not started"
    has "applet: a meter row has its bar and its words" "$rep" "item: [Memory] sub=[14.0 of 32 GB used · pressure warning] picture=true enabled=true wired=false"
    has "applet: memory's parts are a row with their own small picture" "$rep" "item: [Memory, part by part] sub=[app 8.0 · wired 2.0 · compressed 4.0 · cached 4.0 GB] picture=true"
    has "applet: under it, the bar split into its parts" "$rep" "under it: [] sub=[] picture=true"
    has "applet: and a line for each part, with its colour" "$rep" "under it: [Compressed] sub=[4.0 GB · holding 20.0 GB of app data, squeezed] picture=true"
    has "applet: and the kernel's own reading" "$rep" "under it: [Pressure: warning] sub=[the kernel counts 40% of memory as available] picture=true"
    has "applet: the hour's line is drawn" "$rep" "item: [Memory, last hour] sub=[between 62% and 69% · down 6.0 GB in the last hour] picture=true"
    has "applet: the apps sit in a submenu, each with its bar" "$rep" "under it: [Example Browser × 2] sub=[1.5 GB] picture=true"
    has "applet: a folded group is one row with its mark and its count" "$rep" "item: [Side list] sub=[1 good · 1 off · 1 to look at · 1 not checked] picture=true"
    has "applet: and its rows are under it, each with its mark" "$rep" "under it: [s4] sub=[cannot be told from here] picture=true"
    hasnt "applet: every picture it was asked for could be drawn" "$rep" "SHEET ERROR"
    check "applet: a picture of each menu is saved for a person to look at" "$(ls "$report".*.png 2>/dev/null | wc -l | tr -d ' ')" "6"
    if [ -n "${RUNBOOK_TRAY_KEEP:-}" ]; then
      mkdir -p "$RUNBOOK_TRAY_KEEP" && cp "$report" "$report".*.png "$RUNBOOK_TRAY_KEEP/" && echo "kept  the applet's report and pictures in $RUNBOOK_TRAY_KEEP"
    fi
  else
    echo "skip  the applet's own self-test (run with --with-applet; an item appears in the menu bar for about a second)"
  fi
else
  echo "skip  the compile and the build (they need macOS)"
fi

# ---- for native shells: RUNBOOK_TRAY_FIXTURES=DIR writes the fixtures there, plus a family (a group in a group) ----
if [ -n "${RUNBOOK_TRAY_FIXTURES:-}" ]; then
  write_fixtures "$RUNBOOK_TRAY_FIXTURES"
  write_family "$RUNBOOK_TRAY_FIXTURES"
  check "fixtures: the seven files are written for native shells" "$(cd "$RUNBOOK_TRAY_FIXTURES" && ls 01-good.json 02-trouble.json 03-broken.json 04-machine.json 05-machine-calm.json 06-folded.json 07-family.json 2>/dev/null | wc -l | tr -d ' ')" "7"
  check "fixtures: the family file holds a group inside a group" "$("$PY" -I -c 'import json,sys; m=json.load(open(sys.argv[1])); print(next((j["title"] for i in m["items"] if i.get("kind") == "group" for j in i.get("items", []) if j.get("kind") == "group"), "none"))' "$RUNBOOK_TRAY_FIXTURES/07-family.json")" "Kin (3)"
  echo "kept  the menu.json fixtures in $RUNBOOK_TRAY_FIXTURES"
fi

# ---- a native shell's own self-test: RUNBOOK_TRAY_NATIVE=APP draws every fixture with it, as --with-applet does ----
# Its report is what AppKit holds after SwiftUI drew each menu: "[title] sub=[…] picture=WxH enabled", one line an item,
# four spaces deeper for each submenu. Every entry is chosen the way a click does; the shell writes down what it would
# run ("would run: …", "would quit") and runs nothing.
if [ -n "${RUNBOOK_TRAY_NATIVE:-}" ]; then
  nat="$RUNBOOK_TRAY_NATIVE"
  [ -d "$nat" ] && nat="$nat/Contents/MacOS/RunbookTray"
  if [ "$(uname)" != Darwin ]; then
    echo "skip  the native shell's self-test (the macOS shell needs macOS)"
  elif [ ! -x "$nat" ]; then
    bad "native: the program is there and can run" "not found: $nat"
  else
    nfx="$work/native-fixtures"; write_fixtures "$nfx"; write_family "$nfx"
    nrep="$work/native-report.txt"
    "$nat" --selftest "$nfx" "$nrep" >"$work/native.out" 2>&1 &
    np=$!
    n=0; while kill -0 "$np" 2>/dev/null && [ $n -lt 300 ]; do n=$((n+1)); "$PY" -I -c 'import time; time.sleep(0.1)'; done
    if kill -0 "$np" 2>/dev/null; then kill "$np"; bad "native: it quits by itself after its self-test"; else ok "native: it quits by itself after its self-test"; fi
    rep="$(cat "$nrep" 2>/dev/null)"
    has "native: the self-test ran to its end" "$rep" "selftest: done"
    hasnt "native: with no error" "$rep" "SELFTEST ERROR"
    hasnt "native: every picture it was asked for could be drawn" "$rep" "SHEET ERROR"
    has "native: all good, the bar is a template picture with no count" "$rep" "bar: title=[] picture="
    has "native: and its tooltip says so" "$rep" " template tooltip=[Runbook: all good, checked "
    has "native: the first line, with its mark" "$rep" "[All good] sub=[checked "
    has "native: a group header is a line that cannot be chosen" "$rep" "[Scheduled jobs] picture=none disabled"
    has "native: a row has its detail and its mark" "$rep" "[watcher] sub=[running, pid 41] picture="
    has "native: an entry has its picture and its last result" "$rep" "[Run the job, first line] sub="
    has "native: Refresh now is always there" "$rep" "[Refresh now] picture="
    has "native: Quit is always there" "$rep" "[Quit "
    has "native: choosing an entry would ask the helper to do that entry" "$rep" "act runbook --config "
    has "native: choosing Refresh now would ask the helper to render" "$rep" "render --config "
    has "native: choosing Quit is written down, not done" "$rep" "would quit"
    has "native: trouble shows as a count beside the picture" "$rep" "bar: title=[2] picture="
    has "native: a file that is not JSON is not drawn" "$rep" "== 03-broken.json loaded=false"
    has "native: and the menu says it is waiting, with Quit still there" "$rep" "[Waiting for the first check] picture="
    has "native: a meter row has its bar and its words" "$rep" "[Memory] sub=[14.0 of 32 GB used · pressure warning] picture="
    has "native: memory's parts are a submenu with their own small picture" "$rep" "[Memory, part by part] sub=[app 8.0 · wired 2.0 · compressed 4.0 · cached 4.0 GB] picture="
    has "native: under it, the bar split into its parts" "$rep" "    [] picture="
    has "native: and a line for each part, with its colour" "$rep" "    [Compressed] sub=[4.0 GB · holding 20.0 GB of app data, squeezed] picture="
    has "native: the hour's line is drawn" "$rep" "[Memory, last hour] sub=[between 62% and 69% · down 6.0 GB in the last hour] picture="
    has "native: the apps sit in a submenu, each with its bar" "$rep" "    [Example Browser × 2] sub=[1.5 GB] picture="
    has "native: a folded group is one row with its mark and its count" "$rep" "[Side list] sub=[1 good · 1 off · 1 to look at · 1 not checked] picture="
    has "native: and its rows are under it, each with its mark" "$rep" "    [s4] sub=[cannot be told from here] picture="
    has "native: a family sits a level further in" "$rep" "        [k3] sub=[remote] picture="
    check "native: a picture of each menu is saved for a person to look at" "$(ls "$nrep".*.png 2>/dev/null | wc -l | tr -d ' ')" "6"
    if [ -n "${RUNBOOK_TRAY_KEEP:-}" ]; then
      mkdir -p "$RUNBOOK_TRAY_KEEP" && cp "$nrep" "$nrep".*.png "$RUNBOOK_TRAY_KEEP/" && echo "kept  the native shell's report and pictures in $RUNBOOK_TRAY_KEEP"
    fi
  fi
fi

echo
echo "$passes passed, $fails failed"
[ "$fails" = 0 ]
