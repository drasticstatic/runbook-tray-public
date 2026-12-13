#!/usr/bin/env python3
"""runbook-tray.golden.py: the same menus, digested, to prove an old config still gives the old menu.json.

    python3 -I -B core/runbook-tray.golden.py CORE.py [FOLDER]    print two lines a case: "<sha256>  <case>"

A config that uses no word of contract version 3 (groups, left.feed, board, an entry's open_with) must render byte
for byte as it did at commit be8e310, the last core that knew only versions 1 and 2. The lines in
runbook-tray.golden.txt were made once from that core:

    git show be8e310:core/runbook-tray.py > OLD.py
    python3 -I -B core/runbook-tray.golden.py OLD.py > core/runbook-tray.golden.txt

and the self-test makes them again from the core beside it and compares. Each case is a config written to a made-up
folder and read by the core's own load_config, a status as the core's read_status returns it, and a fixed time in
UTC. Two digests a case: the menu.json text as write_json writes it, and the menu as --print shows it. Nothing here
runs a command or reads this Mac.
"""
import hashlib, importlib.util, json, os, sys, tempfile, time

os.environ["TZ"] = "UTC"
time.tzset()
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("tray_core", sys.argv[1])
t = importlib.util.module_from_spec(spec)
spec.loader.exec_module(t)

NOW = 1_797_000_000          # a fixed moment; every "checked 12:34:56" and "opened Dec 4" below hangs on it
G = t.GIB
# its made-up folder: the one named as the second word (the self-test names one inside its own, and removes that), or a new one
work = sys.argv[2] if len(sys.argv) > 2 else tempfile.mkdtemp(prefix="runbook-tray-golden.")
os.makedirs(work, mode=0o700, exist_ok=True)
os.chmod(work, 0o700)
state = os.path.join(work, "state")
os.makedirs(os.path.join(state, "actions"), mode=0o700, exist_ok=True)


def config(name, data):
    path = os.path.join(work, name + ".config")
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh)
    os.chmod(path, 0o600)
    return t.load_config(path)


def row(name, state_word, detail, group="", **more):
    return dict({"name": name, "state": state_word, "detail": detail, "group": group, "counted": True}, **more)


def status(rows):
    need = [r for r in rows if r["counted"] and r["state"] in ("bad", "look")]
    line = (f"{len(need)} need{'s' if len(need) == 1 else ''} a look: " + ", ".join(r["name"] for r in need)) if need else "all good"
    return {"when": "2026-12-11 08:30:00", "result": line, "rows": rows}


ENTRIES = [
    {"id": "job", "title": "Run the job", "command": ["/bin/sh", "/made-up/job.sh"], "timeout_seconds": 20},
    {"id": "first", "title": "Run the job, first line", "command": ["/bin/sh", "/made-up/job.sh"], "summary": "first-line",
     "ok_exit_codes": [0, 1], "symbol": "pause.circle"},
    {"separator": True},
    {"id": "runbook", "title": "Open the runbook", "open": "/made-up/RUNBOOK.md"},
    {"id": "today", "title": "Open today", "open": "/made-up/{date}.md"},
    {"id": "site", "title": "Open the site", "open": "https://example.org/runbook"},
]
BASE = {"name": "Runbook", "path": "/usr/bin:/bin", "status": {"command": ["/bin/sh", "/made-up/status.sh"], "timeout_seconds": 5}}
CONFIRM = {"title": "Run the job?", "lines": ["It writes one line.", "Nothing else changes."], "copy": "sh ~/bin/job.sh --look", "button": "Run"}
LEFT = {"title": "Agent", "symbol": "waveform.path.ecg", "groups": ["Side list"],
        "status": {"command": ["/bin/sh", "/made-up/left.sh"], "timeout_seconds": 5}}
WIDE_ENTRIES = [
    {"id": "job", "title": "Run the job", "command": ["/bin/sh", "/made-up/job.sh"], "side": "left", "confirm": CONFIRM},
    {"id": "runbook", "title": "Open the runbook", "open": "/made-up/RUNBOOK.md", "side": "right"},
]

GOOD = [row("nightly-backup", "good", "waiting for its time", "Scheduled jobs"), row("watcher", "good", "running, pid 41", "Scheduled jobs"),
        row("disk", "good", "35% used", "Checks")]
TROUBLE = [row("a", "good", "fine"), row("b", "look", "slow"), row("c", "bad", "stopped"), row("d", "off", "not set up"),
           row("e", "unknown", "cannot be told"), row("f", "look", "not counted", counted=False), row("g", "good", "x" * 299 + "…")]
SIDE = [row("a", "good", "fine", "Jobs"), row("s1", "good", "ready", "Side list", counted=False),
        row("s2", "off", "not started", "Side list", counted=False), row("s3", "look", "its file is gone", "Side list", counted=False),
        row("s4", "unknown", "cannot be told from here", "Side list", counted=False), row("b", "good", "fine", "Jobs")]
FAMILY = [row("a", "good", "fine", "Jobs", family="Pair"), row("b", "good", "fine", "Jobs"), row("c", "look", "slow", "Jobs", family="Pair"),
          row("s0", "good", "ready", "Side list", counted=False), row("k1", "good", "ready", "Side list", counted=False, family="Kin"),
          row("k2", "look", "its file is gone", "Side list", counted=False, family="Kin"),
          row("k3", "unknown", "remote", "Side list", counted=False, family="Kin"),
          row("lone", "off", "not started", "Side list", counted=False, family="Solo")]
WIDE_TROUBLE = [row("b", "look", "slow", "Checks"), row("c", "bad", "stopped", "Checks"), row("s1", "good", "ready", "Side list", counted=False),
                row("s2", "bad", "down", "Side list")]

sysctl = ("hw.memsize: 34359738368\nhw.logicalcpu: 10\nvm.loadavg: { 2.50 2.00 1.50 }\n"
          "vm.swapusage: total = 4096.00M  used = 2048.00M  free = 2048.00M  (encrypted)\n"
          "kern.memorystatus_vm_pressure_level: 2\nkern.memorystatus_level: 40\n")
vm = ("Mach Virtual Memory Statistics: (page size of 16384 bytes)\nPages free: 16384.\nPages active: 400000.\n"
      "Pages speculative: 16384.\nPages wired down: 131072.\nPages purgeable: 65536.\nFile-backed pages: 196608.\n"
      "Anonymous pages: 589824.\nPages stored in compressor: 1310720.\nPages occupied by compressor: 262144.\n")
mem = t.memory_facts(sysctl, vm)
hour = [{"t": NOW - 3600 + 60 * i, "mem": (20 + i / 30) * G, "total": 32 * G, "swap": (1 + i / 60) * G, "cpu": [10 * i, 5 * i, 85 * i, 0]}
        for i in range(61)]
apps = [["WindowServer", 1, 2 * G], ["Example Browser", 2, G + G // 2]]
MACHINE = t.machine_section(mem, {"used": 3 * G, "free": 5 * G, "fraction": 0.375, "percent": 38}, [700, 350, 5950, 0], hour, apps, NOW - 120, NOW)
CALM = t.machine_section(dict(mem, pressure=1), None, None, hour, apps, NOW - 120, NOW)
NONE = ([], None)


def records():
    """What four entries left behind: one that ended well, one with an exit code, a page opened, a page not there."""
    def put(ident, rec):
        with open(os.path.join(state, "actions", ident + ".json"), "w", encoding="utf-8") as fh:
            json.dump(rec, fh)
    put("job", {"id": "job", "kind": "command", "running": False, "started": NOW - 600, "finished": NOW - 590, "exit": 0, "ok": True,
                "summary": "last line of the job", "note": ""})
    put("first", {"id": "first", "kind": "command", "running": False, "started": NOW - 90000, "finished": NOW - 89990, "exit": 3,
                  "ok": False, "summary": "first line of the job", "note": ""})
    put("runbook", {"id": "runbook", "kind": "open", "started": NOW - 300, "finished": NOW - 300, "ok": True, "note": ""})
    put("today", {"id": "today", "kind": "open", "started": NOW - 200, "finished": NOW - 200, "ok": False, "note": "not there yet"})


def clear():
    for name in os.listdir(os.path.join(state, "actions")):
        os.replace(os.path.join(state, "actions", name), os.path.join(work, "was." + name))


cases = []


def case(name, cfg, stat, problem="", machine=NONE, left_bar=None, with_records=False):
    if with_records:
        records()
    kwargs = {"machine": machine}
    if left_bar is not None:
        kwargs["left_bar"] = left_bar
    model = t.build_model(cfg, stat, problem, state, NOW, **kwargs)
    if with_records:
        clear()
    cases.append((name, model))


classic = config("classic", dict(BASE, open_with=["/made-up/opener.sh"], entries=ENTRIES))
fold = config("fold", dict(BASE, status=dict(BASE["status"], fold=["Side list", "Never seen"])))
asks = config("asks", dict(BASE, entries=[dict(ENTRIES[0], confirm=CONFIRM), ENTRIES[3]]))
wide = config("wide", dict(BASE, layout="wide", left=LEFT, entries=WIDE_ENTRIES,
                           status=dict(BASE["status"], fold=["Side list"])))
wide_bare = config("wide-bare", dict(BASE, layout="wide", left={"title": "Agent", "groups": []}, entries=WIDE_ENTRIES))
wide_none = config("wide-none", dict(BASE, layout="wide", entries=[ENTRIES[0]]))
back = config("back", dict(BASE, layout="classic", left=LEFT, entries=WIDE_ENTRIES, status=dict(BASE["status"], fold=["Side list"])))

case("v1 classic, all good, six entries", classic, status(GOOD))
case("v1 classic, trouble, rows with no group", classic, status(TROUBLE))
case("v1 classic, the check did not run", classic, None, problem="the status command did not print JSON (exit 3): Traceback: it broke")
case("v1 classic, what the entries left behind", classic, status(GOOD), with_records=True)
case("v1 classic, this Mac under pressure", classic, status(GOOD), machine=MACHINE)
case("v1 classic, this Mac calm", classic, status(TROUBLE), machine=CALM)
case("v1 folded group", fold, status(SIDE))
case("v1 folded group with families", fold, status(FAMILY))
case("v2 classic, an entry that asks first", asks, status(GOOD), with_records=True)
case("v2 wide, all good", wide, status(SIDE), left_bar=("ON · 1 open", ""))
case("v2 wide, trouble, this Mac under pressure", wide, status(WIDE_TROUBLE), machine=MACHINE, left_bar=("PAUSED", ""))
case("v2 wide, families, what the entries left behind", wide, status(FAMILY), left_bar=("ON", ""), with_records=True)
case("v2 wide, the left side's command printed nothing", wide, status(SIDE),
     left_bar=("?", "the left side's command printed nothing (exit 0)"))
case("v2 wide, the check did not run", wide, None, problem="the status command stopped after 5 s without finishing", left_bar=("ON", ""))
case("v2 wide, a left side with no command", wide_bare, status(SIDE))
case("v2 wide, no left side at all", wide_none, status(GOOD))
case("v2 classic again, the left side unread", back, status(SIDE))
cases.append(("v1 a config with a problem", t.problem_model("Runbook", "status.command: the first word must be a full path", NOW)))

# Version 3 (Dec 11, 2026) is digested the same way from the first core that wrote it, the merge 1c03136:
#     python3 -I -B core/runbook-tray.golden.py CORE.py FOLDER v3 > core/runbook-tray.golden-v3.txt
# Only these cases are printed when the third word is v3, so each text file holds one core's digests.
if len(sys.argv) > 3 and sys.argv[3] == "v3":
    cases = []
    V3 = dict(BASE, layout="wide", groups={"Side list": {"symbol": "alarm", "bar": True}, "Never seen": {"bar": True}},
              left=dict(LEFT, feed={"command": ["/bin/sh", "/made-up/feed.sh"]}),
              entries=WIDE_ENTRIES + [{"id": "resume", "title": "Resume", "command": ["/bin/sh", "/made-up/job.sh"], "side": "left"},
                                      {"id": "log", "title": "Open the log", "open": "/made-up/runs_{date:%Y%m%d}.log",
                                       "open_with": ["/usr/bin/open", "-a", "Console"], "side": "left"}])
    ids = {"job", "runbook", "resume", "log"}
    PAUSED = t.feed_of({"text": "PAUSED", "state": "paused since the restart", "tint": "amber",
                        "rows": [{"title": "Paused since the restart", "detail": "It waits for you.", "symbol": "pause.circle", "tint": "amber"},
                                 {"title": "Today: 9 passes"}],
                        "entries": {"job": {"notice": {"title": "Already done", "lines": ["Nothing was changed."]}},
                                    "resume": {"confirm": {"title": "Resume?", "lines": ["It runs at once."], "button": "Resume"},
                                               "offer": {"key": "login Dec 4 07:27", "title": "Paused since the restart",
                                                         "lines": ["Resume it?"], "button": "Resume it", "decline": "Stay paused"}}}}, ids)
    ON = t.feed_of({"text": "ON", "state": "its passes are on", "tint": "none", "rows": [{"title": "Today: 9 passes", "symbol": "chart.bar"}],
                    "entries": {"resume": {"notice": {"title": "Already running", "lines": ["Its passes are on."]}}}}, ids)
    v3 = config("v3", V3)
    v3_panel = config("v3-panel", dict(V3, board="panel"))
    v3_bare = config("v3-bare", dict(BASE, layout="wide", groups={"Side list": {"bar": True}}, entries=[ENTRIES[0]]))

    def case3(name, cfg, stat, feed, machine=NONE, problem=""):
        cases.append((name, t.build_model(cfg, stat, problem, state, NOW, machine=machine, feed=feed)))

    case3("v3 the button in parts, all good, a notice", v3, status(SIDE), ON)
    case3("v3 paused: notes, a notice, an offer, this Mac under pressure", v3, status(WIDE_TROUBLE), PAUSED, machine=MACHINE)
    case3("v3 a feed that cannot be read", v3, status(SIDE), (None, "the left side's feed did not print JSON (exit 1)"))
    case3("v3 the check did not run", v3, None, ON, problem="the status command stopped after 5 s without finishing")
    case3("v3 the board in a panel", v3_panel, status(FAMILY), PAUSED)
    case3("v3 a group with its own part and no feed", v3_bare, status(WIDE_TROUBLE), None)

# Version 4 (Dec 12, 2026) the same way, from the first core that wrote it, the merge 0ec0e56:
#     python3 -I -B core/runbook-tray.golden.py CORE.py FOLDER v4 > core/runbook-tray.golden-v4.txt
# A config whose "each" has no "pick" must go on giving these files byte for byte.
if len(sys.argv) > 3 and sys.argv[3] == "v4":
    cases = []
    EACH = {"group": "Side list", "title": "Traded today", "args": ["--choose", "{row}", "--date", "{date}"],
            "confirm": {"title": "Stamp {row}?", "lines": ["Its last trade becomes {date}."], "button": "Stamp"},
            "facts": {"command": ["/bin/sh", "/made-up/facts.sh"]}}
    STAMP = {"id": "stamp", "title": "I traded today", "command": ["/bin/sh", "/made-up/stamp.sh"], "side": "left", "each": EACH}
    V4 = dict(BASE, layout="wide", board="panel", groups={"Side list": {"symbol": "alarm", "bar": True}},
              left=dict(LEFT, feed={"command": ["/bin/sh", "/made-up/feed.sh"]}), entries=WIDE_ENTRIES + [STAMP])
    ids = {"job", "runbook", "stamp"}
    ON = t.feed_of({"text": "ON", "state": "its passes are on", "tint": "none", "rows": [{"title": "Today: 9 passes", "symbol": "chart.bar"}],
                    "entries": {"job": {"offer": {"key": "login Dec 6 09:00", "title": "Run it now?", "lines": ["Asked once."]}}}}, ids)
    v4 = config("v4", V4)
    v4_bare = config("v4-bare", dict(BASE, layout="wide", entries=[dict(STAMP, each={"group": "Side list", "args": ["{row}"]})]))
    CLOCKS = [row("b", "look", "slow", "Checks"),
              row("s1", "good", "trade by Fri Dec 18, 6 days left · one trade every 14 calendar days", "Side list"),
              row("s2", "unknown", "no date in the ledger yet · one trade every 30 calendar days", "Side list", counted=False),
              row("s3", "bad", "missed: the last safe day was Mon Dec 7 · 7 calendar days", "Side list"),
              row("s4", "look", "trade by Mon Dec 14, 2 days left · weekly", "Side list")]
    FACTS = t.facts_of({"rows": {"s1": {"aside": "closes 16:10 ET"}, "s2": {"offer": False, "detail": "Not opened yet.", "aside": "closes 16:10 ET"},
                                 "s4": {"detail": "Last trade Wed Dec 9, 2026. No trade-by day is given."}}})

    def case4(name, cfg, stat, feed=None, facts=None, problem=""):
        cases.append((name, t.build_model(cfg, stat, problem, state, NOW, machine=NONE, feed=feed, facts=facts)))

    case4("v4 a stamp on each row, with facts", v4, status(CLOCKS), ON, FACTS)
    case4("v4 a stamp on each row, no facts printed", v4, status(CLOCKS), ON, {})
    case4("v4 a stamp on each row, the group not printed", v4, status(GOOD), ON, {})
    case4("v4 the shortest each, no question", v4_bare, status(CLOCKS), None, {})

for name, model in cases:
    text = json.dumps(model, ensure_ascii=False, indent=1) + "\n"
    print(f"{hashlib.sha256(text.encode('utf-8')).hexdigest()}  {name}: menu.json (version {model['version']})")
    print(f"{hashlib.sha256(t.as_text(model).encode('utf-8')).hexdigest()}  {name}: --print")
