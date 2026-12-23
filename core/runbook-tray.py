#!/usr/bin/env python3
"""runbook-tray.py: the helper behind the menu-bar runbook tray. Python's standard library only.

    runbook-tray.py render --config FILE --state DIR [--print]   run the status command; write DIR/menu.json for the tray
    runbook-tray.py act ID --config FILE --state DIR             do one entry of the config: run its command, or open its page
    runbook-tray.py doctor --config FILE                         check the config and say what the tray would run; runs nothing
    runbook-tray.py stamp  --source FILE KEY=VALUE ...           print the applet's source with its @@KEY@@ marks filled (build.sh)
    runbook-tray.py --version                                    print the tray's version (the package is named with it)
    runbook-tray.py act runbook-tray-demo --config FILE --state DIR   the help card's "Try the demo tray": start the demo tray

The tray itself (tray.applescript, compiled by build.sh) only draws. What it shows is decided here, so it can be
tested without a screen: runbook-tray.selftest.sh.

The status command is yours. It prints one JSON object:

    {"when": "2026-01-31 08:30:00", "result": "all good", "ok": true,
     "rows": [{"name": "nightly-backup", "state": "good", "detail": "waiting for its time", "group": "Scheduled jobs"}]}

A row's state is good, look, bad, off or unknown. "off" means not running and not expected to be; "unknown" means the
check cannot tell from where it runs. Both are shown and never counted. A row with "counted": false is shown with its
state and never raises the mark in the menu bar. With "fold": ["A group's name"] beside the status command in the
config, that group's rows sit in a submenu of their own, under one row that carries their worst state and counts them.
Rows of one group that carry the same "family" (say "family": "Linear") sit one level further in, in a submenu of
their own titled with the family and how many it holds ("Linear (8)"), at the place of the first of them, with the
worst state of its rows as its mark. That works in a folded group and in the main menu alike. A family of one row,
and a row with no family, stay where they are.

With "machine": true in the config, the menu also carries a section on this Mac itself: memory, swap, processor and
disk as meters, the last hour of memory as a small line, and which apps hold the most memory. It reads sysctl,
vm_stat, top and ps, names apps only (never their arguments), and keeps its samples in DIR/history.json (six hours)
and one line a minute in DIR/days/<date>.csv: a record of each working day, the newest 366 days kept (about 150 KB
a day, so about 55 MB at most).

With "layout": "wide" the menu has two columns under the one button, and the button shows two things. What goes on
the left is named in the config: "left": {"title": ..., "symbol": ..., "groups": [status group names],
"status": {"command": [...]}}, and "side": "left" on an entry. The left side's own status command prints one short
line (its first line is the text), which the button shows before the count. In the wide menu every status group is
one row that opens to its rows, so both columns fit on a screen. "layout": "classic", or no layout, is the one
column of before, and then "left" and "side" are not read. An entry with "confirm" is asked about before it runs,
in either layout: a title, a few lines, and optionally one line the person can copy.

Four more words, read only when the layout is wide (menu.json version 3, CONTRACT.md):

    "groups": {"A group's name": {"symbol": "alarm", "bar": true}}
        symbol: the picture of that group's one row, in place of its state mark (the row keeps its colour).
        bar: the group gets a part of the button to itself, with its own count; the rest is counted beside it.
    "left": {"feed": {"command": [...]}}
        a command that prints one JSON object, in place of left.status:
        {"text": "ON", "state": "a few words for the tooltip", "tint": "none",
         "rows": [{"title": "...", "detail": "...", "symbol": "...", "tint": "..."}],
         "entries": {"an-entry-id": {"confirm": {...}} or {"notice": {...}}, with or without "offer": {...}}}
        text is what the button shows on the left. rows are lines to read at the top of the left column. entries
        says, for now, what an entry asks or tells: a feed may put another question in place of an entry's question,
        or a notice (the shell tells, and does not run the entry), and it may add an offer (the shell asks once,
        unasked). It cannot take the question away from an entry whose config has "confirm". A feed that cannot be
        read gives "?" on the button and leaves every entry with the config's own question.
    "board": "panel"
        the shell draws the two columns in a panel of its own. "menu", or no board, keeps them in the menu.
    an entry's "open_with": [...]
        the opener for that one entry, in place of the config's (say ["/usr/bin/open", "-a", "Console"]).

In an entry's "open", {date} is today as 2026-01-31, and {date:%Y%m%d} is today in the form named (20260131).

An entry that runs a command may serve the rows of one status group, one row at a time (menu.json version 4):

    "each": {"group": "A group's name", "title": "Traded today", "args": ["--choose", "{row}", "--date", "{date}"],
             "confirm": {"title": "Stamp {row}?", "lines": ["Its last trade becomes {date}."], "button": "Stamp"}}

In the wide layout that group's one row then carries "each", and a shell that draws the group's rows offers the
entry on each of them. It asks first (the shell fills {row} and {date} into the question), and then calls
`act ID --row NAME --date 2026-01-31`: the entry's command runs with the words of "args" added, {row} being the row's
name and {date} the day. The row must be one the last check printed in that group, and the day cannot be in the
future, so nothing but a known name and a real day ever reaches the command.

"each" may also name a command that knows more about those rows than the check does:
    "facts": {"command": [...]}    prints {"rows": {"A row's name": {"detail": "...", "aside": "...", "offer": false}}}
detail takes the place of that row's detail (what is true of it, where the check's own words are not), aside is a
few words shown small beside the row (when its market closes), and "offer": false means the entry is not offered on
that row. Facts that cannot be read change nothing: the rows stay as the check printed them.

"each" may also say that the entry itself, when chosen, shows those rows to tick (menu.json version 5):
    "pick": {"title": "I traded today", "lines": ["Tick each one ..."],
             "confirm": {"title": "Stamp these accounts?", "lines": ["Their last trade becomes {date}."], "button": "Stamp"}}
or "pick": true for the shell's own words. The entry then carries "pick" in menu.json. A shell that can show a card
of the group's rows with a tick on each does so, asks first (under the names of the rows ticked, with {date} filled
in; one row ticked is asked with "each"'s own question), and calls `act ID --row A --row B --date 2026-01-31`: one
run of the command, with the words of "args" added once for each row, in order. A shell that cannot show such a card
runs the entry as before.
Every row is checked as one row is, and one that fails refuses them all, so nothing runs for half of them.

What this never does: schedule, edit or stop a scheduled job; ask for a password; run anything the config does not
name. Commands are lists of words and never pass through a shell. A config that another account on the machine could
write is refused. A command that runs past its timeout is stopped.

Exit: 0 done and good · 1 done, and something needs a look · 2 usage or config error.
"""
import argparse
import datetime
import fcntl
import json
import os
import re
import signal
import stat
import subprocess
import sys
import time

# The tray's version (Dec 13, 2026: the first public copy). The minor number follows menu.json's newest contract
# version (CONTRACT.md); the last number counts changes that leave the contract alone. core/CHANGELOG.md says why.
VERSION = "0.5.3"

STATES = ("good", "look", "bad", "off", "unknown")
# state -> (SF Symbol, tint, mark used where a symbol cannot be drawn). Shape and colour both carry the state.
LOOKS = {
    "good": ("checkmark.circle.fill", "green", "✓"),
    "look": ("exclamationmark.triangle.fill", "amber", "!"),
    "bad": ("xmark.octagon.fill", "red", "✕"),
    "off": ("minus.circle", "grey", "–"),
    "unknown": ("questionmark.circle", "grey", "?"),
}
BAR_SYMBOL = "checklist"
DEFAULT_PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
DEFAULT_OPENER = ["/usr/bin/open"]
ID_RE = re.compile(r"^[a-z0-9][a-z0-9-]{0,39}$")
# The one entry id the tray keeps for itself (Dec 17, 2026): the help card's "Try the demo tray". A config may not use it.
DEMO_ID = "runbook-tray-demo"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
URL_RE = re.compile(r"^[a-z][a-z0-9+.-]*://")
MARK_RE = re.compile(r"@@([A-Z_]+)@@")
RUNNER_RE = re.compile(r"^(sh|bash|zsh|dash|python[\d.]*|node|ruby|perl|osascript)$")
MAX_OUTPUT = 1_000_000
LOG_TAIL = 200_000
TOP_KEYS = {"name", "path", "status", "entries", "stale_after_seconds", "open_with", "machine", "comment", "layout", "left",
            "groups", "board"}
LAYOUTS = ("classic", "wide")
BOARDS = ("menu", "panel")
LEFT_KEYS = {"title", "symbol", "groups", "status", "feed", "comment"}
LEFT_STATUS_KEYS = {"command", "timeout_seconds", "comment"}
GROUP_KEYS = {"symbol", "bar", "comment"}
SIDES = ("left", "right")
CONFIRM_KEYS = {"title", "lines", "copy", "button"}
OFFER_KEYS = {"key", "title", "lines", "button", "decline"}
EACH_KEYS = {"group", "title", "args", "confirm", "facts", "pick", "comment"}
PICK_KEYS = {"title", "lines", "confirm", "comment"}
FEED_KEYS = {"text", "state", "tint", "rows", "entries"}
FEED_ROW_KEYS = {"title", "detail", "symbol", "tint"}
FEED_ENTRY_KEYS = {"confirm", "notice", "offer"}
TINTS = ("none", "green", "amber", "red", "grey", "blue")
OFFER_KEY_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9 :._-]{0,79}$")
DATE_RE = re.compile(r"\{date(?::([^{}]*))?\}")
DATE_FORM_RE = re.compile(r"^(?:%[YymdHMSjbaA]|[-_. ])+$")   # {date:%Y%m%d}: these parts of a date, and - _ . between them
MACHINE_KEYS = {"processes", "processes_every_seconds", "disk", "comment"}
GIB = 1024 ** 3
PRESSURE = {1: "normal", 2: "warning", 4: "critical"}       # kern.memorystatus_vm_pressure_level
PRESSURE_TINT = {1: "blue", 2: "amber", 4: "red"}           # a meter's fill carries severity; blue is "no alarm"
TINT_RANK = {"none": 0, "amber": 1, "red": 2}
ALIASES = {"com.apple.WebKit.WebContent": "WebKit web content", "com.apple.WebKit.GPU": "WebKit graphics",
           "com.apple.WebKit.Networking": "WebKit networking"}
HISTORY_SECONDS = 6 * 3600
# What the tray writes stays small (Dec 17, 2026: "most people don't have over 1TB"). README.md, "Footprint", has the numbers.
DAYS_KEPT = 366               # days/<date>.csv: one file a day, about 150 KB; the newest 366 are kept
LOG_KEPT = 256 * 1024         # tray.log turns over into tray.log.1 past this, so the two together stay under 512 KB
DAY_HEADER = ("time,memory_used_gb,memory_total_gb,pressure,available_percent,swap_gb,app_gb,wired_gb,compressed_gb,"
              "held_in_compressed_gb,cached_gb,free_gb,processor_busy_percent,load_1m")
# Memory's parts are told apart by hue, never by a state colour: amber, red and green stay with state. Each is
# (light menu, dark menu). The three hues pass the charting validator as neighbours in this order, in both modes;
# cached files and free memory are greys, because they are what is not committed.
PART_COLOURS = {"app": ("#2a78d6", "#3987e5"), "wired": ("#e87ba4", "#d55181"), "compressed": ("#6250d6", "#9085e9"),
                "cached": ("#9a9aa0", "#7d7d83"), "free": ("#d4d4d8", "#4a4a4e")}
STATUS_KEYS = {"command", "timeout_seconds", "fold", "comment"}
# how the row of a folded group counts what is under it, in this order
FOLD_WORDS = (("good", "good"), ("off", "off"), ("look", "to look at"), ("bad", "failing"), ("unknown", "not checked"))
ENTRY_KEYS = {"id", "title", "command", "open", "timeout_seconds", "summary", "ok_exit_codes", "separator", "comment", "symbol",
              "side", "confirm", "open_with", "each"}
SYMBOL_RE = re.compile(r"^[a-z0-9]+(\.[a-z0-9]+)*$")


class ConfigError(Exception):
    """The config cannot be used; the message says why in words for the person who wrote it."""


# ---------- small helpers ----------

def one_line(text, limit):
    """Any value as one line of printable text, cut to limit characters."""
    flat = " ".join("".join(ch if ch.isprintable() else " " for ch in str(text)).split())
    return flat if len(flat) <= limit else flat[: limit - 1].rstrip() + "…"


# A row's detail is kept whole. The limit only stops a runaway check; at 300 it cut the clocks' rows (Dec 22, 2026).
DETAIL_LIMIT = 4000


def home(text):
    return os.path.expanduser(text) if text == "~" or text.startswith("~/") else text


def clock(epoch, now):
    """09:41 for today, Nov 12 23:10 for another day."""
    then, today = datetime.datetime.fromtimestamp(epoch), datetime.datetime.fromtimestamp(now)
    if then.date() == today.date():
        return f"{then:%H:%M}"
    return f"{then:%b} {then.day} {then:%H:%M}"


def write_json(path, data):
    """Whole file or nothing: written beside the target, then moved over it."""
    tmp = f"{path}.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    os.replace(tmp, path)


def read_json(path):
    try:
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return None


def ensure_dir(path):
    """The tray's own folder, readable by its owner alone: it holds the output of the commands it ran."""
    os.makedirs(path, mode=0o700, exist_ok=True)
    try:
        os.chmod(path, 0o700)
    except OSError:
        pass
    return path


# ---------- the config ----------

def only_mine(path):
    st = os.stat(path)
    if st.st_uid not in (os.getuid(), 0):
        raise ConfigError(f"{path} belongs to another account; the tray runs only a config that is yours")
    if st.st_mode & (stat.S_IWGRP | stat.S_IWOTH):
        raise ConfigError(f"{path} can be written by other accounts on this machine; run chmod go-w on it, then try again")


def whole(value, low, high, default, where):
    if value is None:
        return default
    if isinstance(value, bool) or not isinstance(value, int) or not low <= value <= high:
        raise ConfigError(f"{where} must be a whole number from {low} to {high}")
    return value


def words(value, where):
    if not isinstance(value, list) or not value or not all(isinstance(a, str) and a for a in value):
        raise ConfigError(f'{where} must be a list of words, like ["/bin/sh", "/path/to/script.sh"]')
    argv = [home(a) for a in value]
    if not os.path.isabs(argv[0]):
        raise ConfigError(f"{where}: the first word must be a full path, and {value[0]!r} is not")
    return argv


def known(data, allowed, where):
    if not isinstance(data, dict):
        raise ConfigError(f"{where} must be a set of named values in braces")
    extra = sorted(set(data) - allowed)
    if extra:
        raise ConfigError(f"{where} has a name the tray does not know: {', '.join(extra)}")


def left_of(value):
    """The left side of the wide menu: a title, a picture, the status groups that go there, and the command whose first
    line the button shows. Read only when the layout is wide; checked whatever the layout."""
    known(value, LEFT_KEYS, "left")
    title = value.get("title", "")
    if not isinstance(title, str) or len(title) > 40:
        raise ConfigError("left.title must be at most 40 characters")
    symbol = value.get("symbol")
    if symbol is not None and (not isinstance(symbol, str) or len(symbol) > 60 or not SYMBOL_RE.match(symbol)):
        raise ConfigError("left.symbol must be the name of an SF Symbol, like waveform.path.ecg")
    groups = value.get("groups", [])
    if not isinstance(groups, list) or not all(isinstance(g, str) and g.strip() and len(g) <= 60 for g in groups):
        raise ConfigError("left.groups must be a list of group names")
    status = None
    if "status" in value:
        known(value["status"], LEFT_STATUS_KEYS, "left.status")
        status = {"command": words(value["status"].get("command"), "left.status.command"),
                  "timeout": whole(value["status"].get("timeout_seconds"), 1, 60, 10, "left.status.timeout_seconds")}
    left = {"title": title.strip(), "symbol": symbol, "groups": [g.strip() for g in groups], "status": status}
    if "feed" in value:   # version 3: one JSON object in place of the status command's one line
        known(value["feed"], LEFT_STATUS_KEYS, "left.feed")
        left["feed"] = {"command": words(value["feed"].get("command"), "left.feed.command"),
                        "timeout": whole(value["feed"].get("timeout_seconds"), 1, 60, 10, "left.feed.timeout_seconds")}
    return left


def groups_of(value):
    """What the config says about a status group by name: its own picture, and whether it has its own part of the
    button. Read only when the layout is wide; checked whatever the layout."""
    known(value, set(value) if isinstance(value, dict) else set(), "groups")
    out = {}
    for name, opts in value.items():
        where = f"groups: {name!r}"
        if not name.strip() or len(name) > 60:
            raise ConfigError("groups: a group's name must be 1 to 60 characters")
        known(opts, GROUP_KEYS, where)
        symbol = opts.get("symbol")
        if symbol is not None and (not isinstance(symbol, str) or len(symbol) > 60 or not SYMBOL_RE.match(symbol)):
            raise ConfigError(f"{where}: symbol must be the name of an SF Symbol, like alarm")
        if not isinstance(opts.get("bar", False), bool):
            raise ConfigError(f"{where}: bar is true or false")
        out[name.strip()] = {"symbol": symbol, "bar": opts.get("bar", False)}
    return out


def confirm_of(value, where, word="confirm", default_button="Go ahead"):
    """What a shell asks before it runs an entry: a title, a few plain lines, optionally one line to copy, and the
    word on the button that says yes. A notice has the same shape (word="notice"): the shell tells it and runs
    nothing, and its one button says OK."""
    where = f"{where}: {word}"
    known(value, CONFIRM_KEYS, where)
    title, lines = value.get("title"), value.get("lines", [])
    if not isinstance(title, str) or not title.strip() or len(title) > 80:
        raise ConfigError(f"{where}.title must be 1 to 80 characters")
    if not isinstance(lines, list) or len(lines) > 12 or not all(isinstance(x, str) and x.strip() and len(x) <= 300 for x in lines):
        raise ConfigError(f"{where}.lines must be a list of up to 12 lines, each 1 to 300 characters")
    out = {"title": one_line(title, 80), "lines": [one_line(x, 300) for x in lines]}
    if "copy" in value:
        copy = value["copy"]
        if not isinstance(copy, str) or not copy.strip() or len(copy) > 300 or "\n" in copy or "\r" in copy:
            raise ConfigError(f"{where}.copy must be one line of 1 to 300 characters")
        out["copy"] = copy.strip()
    button = value.get("button", default_button)
    if not isinstance(button, str) or not button.strip() or len(button) > 30:
        raise ConfigError(f"{where}.button must be 1 to 30 characters")
    out["button"] = one_line(button, 30)
    return out


def offer_of(value, where):
    """What a shell asks unasked, once: a key (asked once for each key, ever), a title, a few plain lines, the word
    that says yes and the word that says no."""
    where = f"{where}: offer"
    known(value, OFFER_KEYS, where)
    key, title, lines = value.get("key"), value.get("title"), value.get("lines", [])
    if not isinstance(key, str) or not OFFER_KEY_RE.match(key):
        raise ConfigError(f"{where}.key must be 1 to 80 letters, digits, spaces and : . _ -")
    if not isinstance(title, str) or not title.strip() or len(title) > 80:
        raise ConfigError(f"{where}.title must be 1 to 80 characters")
    if not isinstance(lines, list) or len(lines) > 12 or not all(isinstance(x, str) and x.strip() and len(x) <= 300 for x in lines):
        raise ConfigError(f"{where}.lines must be a list of up to 12 lines, each 1 to 300 characters")
    out = {"key": key, "title": one_line(title, 80), "lines": [one_line(x, 300) for x in lines]}
    for name, default in (("button", "Yes"), ("decline", "Not now")):
        said = value.get(name, default)
        if not isinstance(said, str) or not said.strip() or len(said) > 30:
            raise ConfigError(f"{where}.{name} must be 1 to 30 characters")
        out[name] = one_line(said, 30)
    return out


def each_of(value, where, title):
    """How an entry serves the rows of one status group, one row at a time: the group, the words on the row's
    button, the words added to the command ({row} is the row's name, {date} the day), and what is asked first."""
    where = f"{where}: each"
    known(value, EACH_KEYS, where)
    group, words_, said = value.get("group"), value.get("args"), value.get("title", title)
    if not isinstance(group, str) or not group.strip() or len(group) > 60:
        raise ConfigError(f"{where}.group must be the name of a status group")
    if not isinstance(said, str) or not said.strip() or len(said) > 40:
        raise ConfigError(f"{where}.title must be 1 to 40 characters")
    if (not isinstance(words_, list) or not words_ or len(words_) > 12
            or not all(isinstance(a, str) and a and len(a) <= 200 for a in words_) or not any("{row}" in a for a in words_)):
        raise ConfigError(f'{where}.args must be a list of words, one of them holding {{row}}, like ["--choose", "{{row}}"]')
    out = {"group": group.strip(), "title": one_line(said, 40), "args": list(words_)}
    if "confirm" in value:
        out["confirm"] = confirm_of(value["confirm"], where, "confirm", out["title"])
    if "facts" in value:
        known(value["facts"], LEFT_STATUS_KEYS, f"{where}.facts")
        out["facts"] = {"command": words(value["facts"].get("command"), f"{where}.facts.command"),
                        "timeout": whole(value["facts"].get("timeout_seconds"), 1, 60, 10, f"{where}.facts.timeout_seconds")}
    if "pick" in value and value["pick"] is not False:
        out["pick"] = pick_of(value["pick"], where, out)
    return out


def pick_of(value, where, each):
    """The entry itself shows the rows of its group to tick (version 5): the card's title and lines, and what is asked
    before several rows are given to the entry at once ({date} is filled in by the shell). true is the
    shell's own words."""
    where = f"{where}.pick"
    if value is True:
        value = {}
    known(value, PICK_KEYS, where)
    out = {}
    if "title" in value:
        if not isinstance(value["title"], str) or not value["title"].strip() or len(value["title"]) > 80:
            raise ConfigError(f"{where}.title must be 1 to 80 characters")
        out["title"] = one_line(value["title"], 80)
    lines = value.get("lines", [])
    if not isinstance(lines, list) or len(lines) > 12 or not all(isinstance(x, str) and x.strip() and len(x) <= 300 for x in lines):
        raise ConfigError(f"{where}.lines must be a list of up to 12 lines, each 1 to 300 characters")
    out["lines"] = [one_line(x, 300) for x in lines]
    if "confirm" in value:
        said = each.get("confirm", {}).get("button", each["title"])
        out["confirm"] = confirm_of(value["confirm"], where, "confirm", said)
    return out


def facts_of(data):
    """What a facts command printed about a group's rows, tidied: {name: {"detail", "aside", "offer": False}}, each
    part only when it is there and is what it should be. Anything else is left out, never guessed."""
    rows = data.get("rows") if isinstance(data, dict) else None
    out = {}
    for name, said in (rows.items() if isinstance(rows, dict) else ()):
        if not isinstance(said, dict):
            continue
        row = {}
        for key, limit in (("detail", DETAIL_LIMIT), ("aside", 40)):
            if isinstance(said.get(key), str) and one_line(said[key], limit):
                row[key] = one_line(said[key], limit)
        if said.get("offer") is False:
            row["offer"] = False
        if row:
            out[name] = row
    return out


def read_facts(cfg, each):
    """The facts for the rows an entry serves, or {} when there is no such command, it failed, or it did not print
    JSON. Rows the facts do not name stay exactly as the check printed them."""
    facts = each.get("facts")
    if not facts:
        return {}
    code, out, _, _ = run_words(facts["command"], child_env(cfg), facts["timeout"], merge=False)
    if code != 0:
        return {}
    try:
        return facts_of(json.loads(out))
    except ValueError:
        return {}


def feed_of(data, ids):
    """(feed, why not). What the left side's feed printed, checked part by part, so the shells can trust its shape:
    {"text", "state", "tint", "rows": [{"title", "detail", "tint"[, "symbol"]}], "entries": {id: {...}}}. One part
    that is not what the contract says makes the whole feed unusable: (None, the reason in words). ids are the
    config's entries; a feed's word about any other id is dropped."""
    try:
        known(data, FEED_KEYS, "its JSON")
        text = data.get("text")
        if not isinstance(text, str) or not one_line(text, 40):
            raise ConfigError("text must be a short line")
        state = data.get("state", "")
        if not isinstance(state, str):
            raise ConfigError("state must be a few words")
        tint = data.get("tint", "none")
        if tint not in TINTS:
            raise ConfigError(f"tint must be one of {', '.join(TINTS)}")
        rows = data.get("rows", [])
        if not isinstance(rows, list) or len(rows) > 8:
            raise ConfigError("rows must be a list of up to 8 rows")
        notes = []
        for n, item in enumerate(rows, 1):
            where = f"row {n}"
            known(item, FEED_ROW_KEYS, where)
            title, detail = item.get("title"), item.get("detail", "")
            if not isinstance(title, str) or not one_line(title, 120) or not isinstance(detail, str):
                raise ConfigError(f"{where} needs a title, and its detail must be text")
            note = {"title": one_line(title, 120), "detail": one_line(detail, 300), "tint": item.get("tint", "none")}
            if note["tint"] not in TINTS:
                raise ConfigError(f"{where}: tint must be one of {', '.join(TINTS)}")
            if "symbol" in item:
                if not isinstance(item["symbol"], str) or len(item["symbol"]) > 60 or not SYMBOL_RE.match(item["symbol"]):
                    raise ConfigError(f"{where}: symbol must be the name of an SF Symbol")
                note["symbol"] = item["symbol"]
            notes.append(note)
        entries = data.get("entries", {})
        if not isinstance(entries, dict):
            raise ConfigError("entries must be a set of entry ids")
        swaps = {}
        for ident, said in entries.items():
            where = f"entry {ident!r}"
            known(said, FEED_ENTRY_KEYS, where)
            if "confirm" in said and "notice" in said:
                raise ConfigError(f"{where} has a question and a notice; it is one or the other")
            swap = {}
            if "confirm" in said:
                swap["confirm"] = confirm_of(said["confirm"], where)
            if "notice" in said:
                swap["notice"] = confirm_of(said["notice"], where, "notice", "OK")
            if "offer" in said:
                if "notice" in said:
                    raise ConfigError(f"{where} has a notice and an offer; an entry that only tells cannot be offered")
                swap["offer"] = offer_of(said["offer"], where)
            if ident in ids:
                swaps[ident] = swap
    except ConfigError as exc:
        return None, f"the left side's feed is not as the contract says: {exc}"
    return {"text": one_line(text, 40), "state": one_line(state, 120), "tint": tint, "rows": notes, "entries": swaps}, ""


def load_config(path):
    path = os.path.abspath(home(path))
    if not os.path.isfile(path):
        raise ConfigError(f"no config at {path}")
    only_mine(path)
    only_mine(os.path.dirname(path))
    try:
        with open(path, encoding="utf-8") as fh:
            raw = json.load(fh)
    except (OSError, ValueError) as exc:
        raise ConfigError(f"{path} is not readable JSON: {exc}")
    known(raw, TOP_KEYS, "the config")
    name = raw.get("name", "Runbook")
    if not isinstance(name, str) or not name.strip() or len(name) > 40:
        raise ConfigError("name must be 1 to 40 characters")
    search = raw.get("path", DEFAULT_PATH)
    if not isinstance(search, str) or not search:
        raise ConfigError("path must be a colon-separated list of folders")
    if "status" not in raw:
        raise ConfigError("the config needs a status command")
    known(raw["status"], STATUS_KEYS, "status")
    fold = raw["status"].get("fold", [])
    if not isinstance(fold, list) or not all(isinstance(g, str) and g.strip() and len(g) <= 60 for g in fold):
        raise ConfigError("status.fold must be a list of group names")
    cfg = {
        "file": path, "name": name.strip(), "path": search,
        "status": {"command": words(raw["status"].get("command"), "status.command"),
                   "timeout": whole(raw["status"].get("timeout_seconds"), 1, 600, 30, "status.timeout_seconds"),
                   "fold": [g.strip() for g in fold]},
        "stale_after": whole(raw.get("stale_after_seconds"), 60, 86400, 300, "stale_after_seconds"),
        "opener": words(raw.get("open_with", DEFAULT_OPENER), "open_with"),
        "machine": None,
        "entries": [],
        "layout": raw.get("layout", "classic"),
        "left": None,
    }
    if cfg["layout"] not in LAYOUTS:
        raise ConfigError('layout is "classic" (one column, as before) or "wide" (two columns, and the button shows '
                          "the left side's text)")
    if "left" in raw:
        cfg["left"] = left_of(raw["left"])
    if "groups" in raw:
        cfg["groups"] = groups_of(raw["groups"])
    if "board" in raw:
        if raw["board"] not in BOARDS:
            raise ConfigError('board is "menu" (the two columns inside the menu) or "panel" (in a panel of their own)')
        cfg["board"] = raw["board"]
    machine = raw.get("machine", False)
    if machine is True:
        machine = {}
    if machine is not False:
        known(machine, MACHINE_KEYS, "machine")
        disk = machine.get("disk", "")
        if not isinstance(disk, str):
            raise ConfigError("machine.disk must be a folder on the disk to measure")
        cfg["machine"] = {
            "processes": whole(machine.get("processes"), 0, 20, 8, "machine.processes"),
            "processes_every": whole(machine.get("processes_every_seconds"), 60, 3600, 300,
                                     "machine.processes_every_seconds"),
            "disk": home(disk)}
    entries = raw.get("entries", [])
    if not isinstance(entries, list):
        raise ConfigError("entries must be a list")
    seen = set()
    for n, item in enumerate(entries, 1):
        where = f"entry {n}"
        known(item, ENTRY_KEYS, where)
        if item.get("separator") is True:
            cfg["entries"].append({"separator": True})
            continue
        ident, title = item.get("id"), item.get("title")
        if not isinstance(ident, str) or not ID_RE.match(ident):
            raise ConfigError(f"{where}: id must be lower-case letters, digits and hyphens, at most 40")
        if ident in seen:
            raise ConfigError(f"{where}: the id {ident!r} is used twice")
        if ident == DEMO_ID:
            raise ConfigError(f"{where}: the id {DEMO_ID!r} is the tray's own (its help card's demo); choose another")
        seen.add(ident)
        where = f"entry {ident!r}"
        if not isinstance(title, str) or not title.strip() or len(title) > 80:
            raise ConfigError(f"{where}: title must be 1 to 80 characters")
        if ("command" in item) == ("open" in item):
            raise ConfigError(f"{where} needs exactly one of command or open")
        entry = {"id": ident, "title": title.strip()}
        if "symbol" in item:
            if not isinstance(item["symbol"], str) or len(item["symbol"]) > 60 or not SYMBOL_RE.match(item["symbol"]):
                raise ConfigError(f"{where}: symbol must be the name of an SF Symbol, like pause.circle")
            entry["symbol"] = item["symbol"]
        entry["side"] = item.get("side", "right")
        if entry["side"] not in SIDES:
            raise ConfigError(f'{where}: side is "left" or "right"')
        if "confirm" in item:
            entry["confirm"] = confirm_of(item["confirm"], where)
        if "open_with" in item and "open" not in item:
            raise ConfigError(f"{where}: open_with goes with open; a command needs no opener")
        if "open" in item:
            if not isinstance(item["open"], str) or not item["open"]:
                raise ConfigError(f"{where}: open must be a path or an address")
            for form in DATE_RE.findall(item["open"]):
                if form and not DATE_FORM_RE.match(form):
                    raise ConfigError(f"{where}: {{date:{form}}} can hold %Y %y %m %d %H %M %S %j %b %a %A and - _ . between them")
            entry.update(kind="open", open=item["open"])
            if "open_with" in item:
                entry["opener"] = words(item["open_with"], f"{where}: open_with")
        else:
            summary = item.get("summary", "last-line")
            if summary not in ("first-line", "last-line"):
                raise ConfigError(f"{where}: summary is first-line or last-line")
            codes = item.get("ok_exit_codes", [0])
            if not isinstance(codes, list) or not codes or not all(isinstance(c, int) and not isinstance(c, bool) for c in codes):
                raise ConfigError(f"{where}: ok_exit_codes must be a list of whole numbers")
            entry.update(kind="command", command=words(item["command"], f"{where}: command"), summary=summary, ok=codes,
                         timeout=whole(item.get("timeout_seconds"), 1, 3600, 300, f"{where}: timeout_seconds"))
        if "each" in item:
            if "command" not in item:
                raise ConfigError(f"{where}: each goes with command; a page cannot be opened for a row")
            entry["each"] = each_of(item["each"], where, entry["title"])
        cfg["entries"].append(entry)
    return cfg


# ---------- running things ----------

def child_env(cfg):
    env = {"PATH": cfg["path"], "HOME": os.path.expanduser("~"), "LANG": "en_US.UTF-8", "LC_ALL": "en_US.UTF-8"}
    for key in ("USER", "LOGNAME", "TMPDIR", "SHELL"):
        if key in os.environ:
            env[key] = os.environ[key]
    return env


def run_words(argv, env, timeout, merge):
    """Run a command. Returns (exit code or None, stdout text, stderr text, note). Never raises, never uses a shell."""
    try:
        proc = subprocess.Popen(argv, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT if merge else subprocess.PIPE,
                                env=env, cwd=env["HOME"], start_new_session=True)
    except OSError as exc:
        return None, "", "", f"could not start: {exc.strerror or exc}"
    note = ""
    try:
        out, err = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        note = f"stopped after {timeout} s without finishing"
        for sig, wait in ((signal.SIGTERM, 5), (signal.SIGKILL, None)):
            try:
                os.killpg(proc.pid, sig)
            except OSError:
                pass
            try:
                out, err = proc.communicate(timeout=wait)
                break
            except subprocess.TimeoutExpired:
                continue
    text = lambda b: (b or b"")[:MAX_OUTPUT].decode("utf-8", "replace")
    return (None if note else proc.returncode), text(out), text(err), note


def read_status(cfg):
    """(status or None, why not). The status is checked and tidied, so the tray can trust its shape."""
    code, out, err, note = run_words(cfg["status"]["command"], child_env(cfg), cfg["status"]["timeout"], merge=False)
    if code is None:
        return None, f"the status command {note}"
    try:
        data = json.loads(out)
    except ValueError:
        said = one_line(err or out, 120)
        return None, f"the status command did not print JSON (exit {code})" + (f": {said}" if said else "")
    if not isinstance(data, dict) or not isinstance(data.get("rows"), list):
        return None, 'the status command printed JSON without a "rows" list'
    rows = []
    for row in data["rows"]:
        if not isinstance(row, dict) or not one_line(row.get("name", ""), 80):
            continue
        state, detail = row.get("state"), one_line(row.get("detail", ""), DETAIL_LIMIT)
        if state not in STATES:
            detail, state = one_line(f"state {state!r} is not one the tray knows; {detail}", DETAIL_LIMIT), "look"
        tidy = {"name": one_line(row["name"], 80), "state": state, "detail": detail,
                "group": one_line(row.get("group", ""), 60), "counted": row.get("counted") is not False}
        family = one_line(row.get("family", ""), 60) if isinstance(row.get("family"), str) else ""
        if family:
            tidy["family"] = family
        rows.append(tidy)
    need = [r for r in rows if r["counted"] and r["state"] in ("bad", "look")]
    if need:
        line = f"{len(need)} need{'s' if len(need) == 1 else ''} a look: " + ", ".join(r["name"] for r in need)
    else:
        line = "all good"
    return {"when": one_line(data.get("when", ""), 40), "result": one_line(line, 200), "rows": rows}, ""


def read_left(cfg):
    """(the text the button shows on its left, why it is "?"). The text is the first line the left side's status
    command printed, cut to 40 characters; "" when the config names no such command."""
    status = (cfg.get("left") or {}).get("status")
    if not status:
        return "", ""
    code, out, err, note = run_words(status["command"], child_env(cfg), status["timeout"], merge=False)
    if code is None:
        return "?", f"the left side's command {note}"
    first = next((ln.strip() for ln in out.splitlines() if ln.strip()), "")
    if not first:
        said = one_line(err, 120)
        return "?", f"the left side's command printed nothing (exit {code})" + (f": {said}" if said else "")
    return one_line(first, 40), ""


def read_feed(cfg):
    """(feed, why not): what the left side's feed printed, checked by feed_of. (None, the reason) when it could not
    run, ran too long, or did not print what the contract says."""
    feed = (cfg.get("left") or {}).get("feed")
    if not feed:
        return None, ""
    code, out, err, note = run_words(feed["command"], child_env(cfg), feed["timeout"], merge=False)
    if code is None:
        return None, f"the left side's feed {note}"
    try:
        data = json.loads(out)
    except ValueError:
        said = one_line(err or out, 120)
        return None, f"the left side's feed did not print JSON (exit {code})" + (f": {said}" if said else "")
    return feed_of(data, {e["id"] for e in cfg["entries"] if e.get("id")})


def dated(text, now):
    """An entry's page with today's date in it: {date} is 2026-01-31, {date:%Y%m%d} is 20260131."""
    today = datetime.datetime.fromtimestamp(now)
    return DATE_RE.sub(lambda m: today.strftime(m.group(1) or "%Y-%m-%d"), text)


# ---------- this Mac: memory, swap, processor, disk ----------

def tool_text(argv, timeout=10):
    """What one of macOS's own tools prints, or an empty string. Numbers are asked for in the C locale."""
    env = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": os.path.expanduser("~"), "LANG": "C", "LC_ALL": "C"}
    code, out, _, _ = run_words(argv, env, timeout, merge=False)
    return out if code == 0 else ""


def parse_sysctl(text):
    facts = {}
    for line in text.splitlines():
        key, sep, value = line.partition(":")
        if sep:
            facts[key.strip()] = value.strip()
    return facts


def parse_vm_stat(text):
    """vm_stat's page counts as bytes, keyed by its own labels in lower case."""
    size = re.search(r"page size of (\d+) bytes", text)
    page = int(size.group(1)) if size else 4096
    counts = {}
    for line in text.splitlines():
        key, sep, value = line.partition(":")
        value = value.strip().rstrip(".")
        if sep and value.isdigit():
            counts[key.strip().strip('"').lower()] = int(value) * page
    return counts


def memory_facts(sysctl_text, vm_text):
    """Memory, swap, load and cores from `sysctl` and `vm_stat`. Used is app memory + wired + compressed."""
    facts, pages = parse_sysctl(sysctl_text), parse_vm_stat(vm_text)
    if not facts.get("hw.memsize", "").isdigit() or "pages wired down" not in pages:
        return None
    total = int(facts["hw.memsize"])
    wired, packed = pages["pages wired down"], pages.get("pages occupied by compressor", 0)
    if "anonymous pages" in pages:
        app = max(0, pages["anonymous pages"] - pages.get("pages purgeable", 0))
    else:
        app = pages.get("pages active", 0)
    swap = re.search(r"total = ([\d.]+)M\s+used = ([\d.]+)M", facts.get("vm.swapusage", ""))
    load = re.findall(r"\d+(?:\.\d+)?", facts.get("vm.loadavg", ""))
    level = facts.get("kern.memorystatus_vm_pressure_level", "")
    cores = facts.get("hw.logicalcpu", "")
    headroom = facts.get("kern.memorystatus_level", "")
    return {"total": total, "used": min(total, app + wired + packed), "app": app, "wired": wired, "compressed": packed,
            "cached": pages.get("file-backed pages", 0) + pages.get("pages purgeable", 0),
            "free": pages.get("pages free", 0) + pages.get("pages speculative", 0),
            "stored": pages.get("pages stored in compressor", 0),
            "headroom": int(headroom) if headroom.isdigit() and int(headroom) <= 100 else None,
            "swap_used": int(float(swap.group(2)) * 1024 * 1024) if swap else None,
            "pressure": int(level) if level.isdigit() and int(level) in PRESSURE else 0,
            "cores": int(cores) if cores.isdigit() else 0, "load": float(load[0]) if load else None}


def cpu_ticks():
    """The kernel's running count of processor ticks, [user, system, idle, nice], or None where it cannot be read."""
    if sys.platform != "darwin":
        return None
    try:
        import ctypes
        lib = ctypes.CDLL("/usr/lib/libSystem.B.dylib")
        lib.mach_host_self.restype = ctypes.c_uint
        ticks, count = (ctypes.c_uint * 4)(), ctypes.c_uint(4)
        if lib.host_statistics(lib.mach_host_self(), 3, ctypes.byref(ticks), ctypes.byref(count)) != 0:   # 3: CPU load
            return None
        return list(ticks)
    except Exception:
        return None


def busy_between(before, after):
    """The share of processor time that was not idle between two tick counts (each wraps at 2**32), or None."""
    if not before or not after or len(before) != 4 or len(after) != 4:
        return None
    user, system, idle, nice = ((b - a) % (2 ** 32) for a, b in zip(before, after))
    spent = user + system + idle + nice
    return (user + system + nice) / spent if spent else None


def busy_since(samples, ticks, now):
    """The busy share since the newest earlier sample that is 5 s to 15 min old, or None."""
    recent = [s for s in samples[:-1] if s.get("cpu") and 5 <= now - s["t"] <= 900]
    return busy_between(recent[-1]["cpu"], ticks) if recent else None


def day_line(mem, busy, now):
    """One line of the day's record, in the order of DAY_HEADER: the time, then this Mac's memory in GB."""
    def gb(size):
        return "" if size is None else f"{size / GIB:.2f}"
    return ",".join([
        f"{datetime.datetime.fromtimestamp(now):%Y-%m-%d %H:%M:%S}", gb(mem["used"]), gb(mem["total"]),
        PRESSURE.get(mem["pressure"], ""), "" if mem.get("headroom") is None else str(mem["headroom"]),
        gb(mem["swap_used"]), gb(mem["app"]), gb(mem["wired"]), gb(mem["compressed"]), gb(mem.get("stored")),
        gb(mem.get("cached")), gb(mem.get("free")), "" if busy is None else f"{busy * 100:.0f}",
        "" if mem["load"] is None else f"{mem['load']:.2f}"])


def keep_day(state_dir, line, now):
    """Add the line to today's file, starting the file with its header. When a new day's file starts, the oldest days
    past DAYS_KEPT are removed, so the folder holds about a year at most."""
    days = ensure_dir(os.path.join(state_dir, "days"))
    path = os.path.join(days, f"{datetime.datetime.fromtimestamp(now):%Y-%m-%d}.csv")
    new = not os.path.exists(path)
    with open(path, "a", encoding="utf-8") as fh:
        if new:
            fh.write(DAY_HEADER + "\n")
        fh.write(line + "\n")
    if new:
        old = sorted(n for n in os.listdir(days) if re.fullmatch(r"\d{4}-\d{2}-\d{2}\.csv", n))
        for name in old[:max(0, len(old) - DAYS_KEPT)]:
            try:
                os.remove(os.path.join(days, name))
            except OSError:
                pass


def keep_log_small(state_dir):
    """tray.log (the shell's own notes) turns over into tray.log.1 once it passes LOG_KEPT; the older .1 gives way."""
    path = os.path.join(state_dir, "tray.log")
    try:
        if os.path.getsize(path) > LOG_KEPT:
            os.replace(path, path + ".1")
    except OSError:
        pass


def disk_facts(df_text):
    """Used and free from the last line of `df -k <folder>`, so the figure is the one df and the Finder give."""
    lines = [ln.split() for ln in df_text.strip().splitlines()]
    if len(lines) < 2 or len(lines[-1]) < 5:
        return None
    try:
        used, free = int(lines[-1][2]) * 1024, int(lines[-1][3]) * 1024
        percent = int(lines[-1][4].rstrip("%"))
    except ValueError:
        return None
    if used + free <= 0:
        return None
    return {"used": used, "free": free, "fraction": used / (used + free), "percent": percent}


def parse_top(text):
    """{pid: bytes} from `top -l 1 -stats pid,mem`: top's MEM is the memory an app holds, compressed part included."""
    held, started = {}, False
    for line in text.splitlines():
        parts = line.split()
        if parts[:2] == ["PID", "MEM"]:
            started = True
        elif started and len(parts) == 2 and parts[0].isdigit():
            size = re.fullmatch(r"(\d+(?:\.\d+)?)([BKMG])[+-]?", parts[1])
            if size:
                held[int(parts[0])] = int(float(size.group(1)) * 1024 ** "BKMG".index(size.group(2)))
    return held


def parse_names(text):
    """{pid: name} from `ps -axo pid=,comm=`. A helper is counted with its app; arguments are never read."""
    names = {}
    for line in text.splitlines():
        pid, _, path = line.strip().partition(" ")
        path = path.strip()
        if not pid.isdigit() or not path:
            continue
        app = re.search(r"/([^/]+)\.app/", path)
        name = app.group(1) if app else os.path.basename(path)
        names[int(pid)] = one_line(ALIASES.get(name, name), 60)
    return names


def group_memory(held, names, limit):
    """[name, how many processes, bytes] for the apps holding the most memory, largest first."""
    totals = {}
    for pid, size in held.items():
        if pid in names:
            entry = totals.setdefault(names[pid], [0, 0])
            entry[0] += 1
            entry[1] += size
    rows = sorted(([name, count, size] for name, (count, size) in totals.items()), key=lambda r: (-r[2], r[0]))
    return rows[:limit]


def moved(now_bytes, then_bytes):
    change = (now_bytes - then_bytes) / GIB
    if abs(change) < 0.05:
        return "steady"
    return f"{'up' if change > 0 else 'down'} {abs(change):.1f} GB"


def earlier(samples, now):
    """(the sample to compare with, in words how long ago): about an hour back, or less while the record is short."""
    fit = [s for s in samples if 600 <= now - s["t"] <= 4500]
    if not fit:
        return None, ""
    then = min(fit, key=lambda s: abs(now - s["t"] - 3600))
    age = now - then["t"]
    return then, "in the last hour" if age >= 3000 else f"in the last {round(age / 60)} min"


def last_hour(samples, now):
    """Memory used, as a share of the whole, in one-minute steps over the last hour (steps with no sample left out)."""
    steps = {}
    for s in samples:
        if 0 <= now - s["t"] <= 3600 and s.get("total"):
            steps.setdefault(int((s["t"] - (now - 3600)) // 60), []).append(s["mem"] / s["total"])
    return [round(sum(v) / len(v), 4) for _, v in sorted(steps.items())]


def meter(title, subtitle, value, tint):
    return {"kind": "meter", "title": title, "subtitle": subtitle, "tint": tint,
            "value": round(max(0.0, min(1.0, value)), 4)}


def memory_parts(mem):
    """Memory part by part, as a submenu: one bar split into its parts, a line for each, and the kernel's own reading."""
    total = mem["total"]
    held = f"holding {mem['stored'] / GIB:.1f} GB of app data, squeezed" if mem.get("stored") else "squeezed to make room"
    lines = [("app", "App memory", "what apps hold and are using"),
             ("wired", "Wired", "what macOS must keep in memory; it cannot be squeezed or moved"),
             ("compressed", "Compressed", held),
             ("cached", "Cached files", "kept for speed, and given back the moment something needs it"),
             ("free", "Free", "not in use")]
    parts, rows = [], []
    for key, name, what in lines:
        size = mem.get(key, 0)
        light, dark = PART_COLOURS[key]
        parts.append({"name": name, "value": round(max(0.0, min(1.0, size / total)), 4), "light": light, "dark": dark})
        rows.append({"kind": "swatch", "title": name, "subtitle": f"{size / GIB:.1f} GB · {what}", "light": light, "dark": dark})
    items = [{"kind": "parts", "title": "", "subtitle": "", "parts": parts}] + rows
    word = PRESSURE.get(mem["pressure"], "")
    if word:
        state = {1: "good", 2: "look", 4: "bad"}[mem["pressure"]]
        note = "the kernel's own level, the one the memory bar's colour follows"
        if mem.get("headroom") is not None:
            note = f"the kernel counts {mem['headroom']}% of memory as available"
        items += [{"kind": "separator"}, info(f"Pressure: {word}", note, state)]
    short = " · ".join(f"{name.split()[0].lower()} {mem.get(key, 0) / GIB:.1f}" for key, name, _ in lines[:4]) + " GB"
    return {"kind": "group", "title": "Memory, part by part", "subtitle": short, "parts": parts, "items": items}


def machine_section(mem, disk, ticks, samples, groups, groups_at, now):
    """(menu items, what the menu bar shows). Pure: everything it needs is handed to it."""
    used, total = mem["used"], mem["total"]
    word = PRESSURE.get(mem["pressure"], "")
    items = [{"kind": "header", "title": "This Mac"}]
    note = f"{used / GIB:.1f} of {total / GIB:.0f} GB used" + (f" · pressure {word}" if word else "")
    items.append(meter("Memory", note, used / total, PRESSURE_TINT.get(mem["pressure"], "blue")))
    if "cached" in mem:
        items.append(memory_parts(mem))
    then, span = earlier(samples, now)
    if mem["swap_used"] is not None:
        note = f"{mem['swap_used'] / GIB:.1f} GB in use"
        if then and then.get("swap") is not None:
            note += f" · {moved(mem['swap_used'], then['swap'])} {span}"
        items.append(meter("Swap", note, mem["swap_used"] / total, "blue"))     # against the size of memory
    busy = busy_since(samples, ticks, now)
    load = f"load {mem['load']:.1f} on {mem['cores']} cores" if mem["load"] is not None and mem["cores"] else ""
    if busy is not None:
        items.append(meter("Processor", f"{busy:.0%} busy since the last check" + (f" · {load}" if load else ""), busy, "blue"))
    elif load:
        items.append(meter("Processor", load, mem["load"] / mem["cores"], "blue"))
    if disk:
        items.append(meter("Disk", f"{disk['percent']}% used · {disk['free'] / GIB:.0f} GiB free",
                           disk["fraction"], "blue"))
    line = last_hour(samples, now)
    if len(line) >= 3:
        note = f"between {min(line):.0%} and {max(line):.0%}"
        if then:
            note += f" · {moved(used, then['mem'])} {span}"
        minutes = round((now - min(s["t"] for s in samples if now - s["t"] <= 3600)) / 60)
        title = "Memory, last hour" if minutes >= 50 else f"Memory, last {minutes} min"
        items.append({"kind": "spark", "title": title, "subtitle": note, "values": line, "tint": "blue"})
    if groups:
        top = groups[0][2] or 1
        rows = [meter(name if count == 1 else f"{name} × {count}", f"{size / GIB:.1f} GB", size / top, "grey")
                for name, count, size in groups]
        items.append({"kind": "group", "title": "What is holding the most memory",
                      "subtitle": f"as of {clock(groups_at, now)}", "items": rows})
    bar = {"gauge": round(used / total, 4), "tint": {2: "amber", 4: "red"}.get(mem["pressure"], "none"),
           "tooltip": f"memory {used / total:.0%} used" + (f", pressure {word}" if word else "")}
    return items, bar


def read_machine(cfg, state_dir, now):
    """This Mac's section, read now. ([], None) where it is not asked for or cannot be read (another system)."""
    opts = cfg["machine"]
    if opts is None or sys.platform != "darwin":
        return [], None
    mem = memory_facts(tool_text(["/usr/sbin/sysctl", "hw.memsize", "hw.logicalcpu", "vm.loadavg", "vm.swapusage",
                                  "kern.memorystatus_vm_pressure_level", "kern.memorystatus_level"]),
                       tool_text(["/usr/bin/vm_stat"]))
    if mem is None:
        return [], None
    ticks = cpu_ticks()
    kept = read_json(os.path.join(state_dir, "history.json"))
    samples = [s for s in (kept.get("samples", []) if isinstance(kept, dict) else [])
               if isinstance(s, dict) and isinstance(s.get("t"), (int, float)) and isinstance(s.get("mem"), (int, float))
               and 0 <= now - s["t"] <= HISTORY_SECONDS]
    samples.append({"t": int(now), "mem": mem["used"], "total": mem["total"], "swap": mem["swap_used"], "cpu": ticks})
    samples = samples[-720:]
    write_json(os.path.join(state_dir, "history.json"), {"samples": samples})
    keep_day(state_dir, day_line(mem, busy_since(samples, ticks, now), now), now)
    groups, groups_at = [], now
    if opts["processes"]:
        cache_path = os.path.join(state_dir, "processes.json")
        cache = read_json(cache_path)
        if not (isinstance(cache, dict) and isinstance(cache.get("groups"), list)
                and 0 <= now - cache.get("t", 0) < opts["processes_every"]):
            held = parse_top(tool_text(["/usr/bin/top", "-l", "1", "-o", "mem", "-stats", "pid,mem"], timeout=30))
            names = parse_names(tool_text(["/bin/ps", "-axo", "pid=,comm="]))
            if held and names:
                cache = {"t": int(now), "groups": group_memory(held, names, 20)}
                write_json(cache_path, cache)
        if isinstance(cache, dict) and isinstance(cache.get("groups"), list):
            groups, groups_at = cache["groups"][:opts["processes"]], cache.get("t", now)
    disk_path = opts["disk"] or ("/System/Volumes/Data" if os.path.isdir("/System/Volumes/Data") else "/")
    disk = disk_facts(tool_text(["/bin/df", "-k", disk_path]))
    return machine_section(mem, disk, ticks, samples, groups, groups_at, now)


# ---------- what the tray draws ----------

def info(title, subtitle, state):
    symbol, tint, mark = LOOKS[state]
    return {"kind": "info", "title": title, "subtitle": subtitle, "state": state,
            "symbol": symbol, "tint": tint, "mark": mark}


def is_running(lock_path):
    """True while another process holds the entry's lock."""
    try:
        with open(lock_path, "a") as fh:
            try:
                fcntl.flock(fh, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError:
                return True
            fcntl.flock(fh, fcntl.LOCK_UN)
    except OSError:
        pass
    return False


def entry_note(rec, running, now):
    """(subtitle, can it be chosen) for one entry, from the record of its last run."""
    if not isinstance(rec, dict) or not isinstance(rec.get("started"), (int, float)):
        return ("running", False) if running else ("", True)
    if running:
        return f"running since {clock(rec['started'], now)}", False
    if rec.get("running"):
        return f"started {clock(rec['started'], now)} and did not finish", True
    when = clock(rec.get("finished") or rec["started"], now)
    # Whole lines, up to 300 characters (Dec 8, 2026: a cut at 100 or 120 here ended tooltips in "Her pas…").
    if rec.get("kind") == "open":
        return (f"opened {when}" if rec.get("ok") else f"{when} · {one_line(rec.get('note', 'not opened'), 300)}"), True
    bits = [when]
    if rec.get("note"):
        bits.append(one_line(rec["note"], 300))
    else:
        if rec.get("summary"):
            summary = one_line(rec["summary"], 300)
            if summary.startswith(when):   # the command's own line already begins with the time
                bits = []
            bits.append(summary)
        if not rec.get("ok"):
            bits.append(f"exit {rec.get('exit')}")
    return " · ".join(bits), True


def fold_group(title, rows, items=None):
    """One row for a folded group: the worst state among its rows as its mark, and how many rows are in each state.
    items are what sits under it; by default one row each, in order."""
    worst = next(s for s in ("bad", "look", "good", "off", "unknown") if any(r["state"] == s for r in rows))
    symbol, tint, mark = LOOKS[worst]
    counts = [(sum(1 for r in rows if r["state"] == state), word) for state, word in FOLD_WORDS]
    return {"kind": "group", "title": title, "subtitle": " · ".join(f"{n} {word}" for n, word in counts if n),
            "state": worst, "symbol": symbol, "tint": tint, "mark": mark,
            "items": items if items is not None else [info(r["name"], r["detail"], r["state"]) for r in rows]}


def with_families(rows):
    """The rows of one group as menu items. Rows that share a family sit in one submenu, "Family (n)", at the place
    of the first of them; a family of one row, and a row with no family, stay as they are."""
    families = {}
    for r in rows:
        if r.get("family"):
            families.setdefault(r["family"], []).append(r)
    items, placed = [], set()
    for r in rows:
        family = r.get("family")
        if family and len(families[family]) > 1:
            if family not in placed:
                placed.add(family)
                items.append(fold_group(f"{family} ({len(families[family])})", families[family]))
        else:
            items.append(info(r["name"], r["detail"], r["state"]))
    return items


def build_model(cfg, status, problem, state_dir, now, machine=None, left_bar=None, feed=None, facts=None):
    """machine is (items, bar) from machine_section, or None to read this Mac now when the config asks for it.
    left_bar is (text, why) from read_left, or None to run the left side's command now when the layout is wide.
    feed is (feed, why not) from read_feed or feed_of, or None to run the left side's feed now when it has one.
    facts is what facts_of gives for the rows an entry serves, or None to run that entry's facts command now.

    The wide layout changes three things and nothing else: every status group is folded, a few items carry
    "side": "left", and the bar carries "left". The order of the items is the same as in the classic layout, so a
    shell that knows nothing of sides still draws a sensible single column.

    Version 3's words are written only in the wide layout, and only where the config asks: the bar's "segments",
    "note" rows and an entry's "notice" and "offer" (from the left side's feed), a group's own picture, "board"."""
    wide = cfg.get("layout") == "wide"
    left = (cfg.get("left") or {}) if wide else {}
    left_groups = set(left.get("groups", []))
    groups = (cfg.get("groups") or {}) if wide else {}
    said, feed_why = None, ""
    if left.get("feed"):
        said, feed_why = feed if feed is not None else read_feed(cfg)
    swaps = said["entries"] if said else {}
    items = []
    if status is None:
        bar = {"symbol": BAR_SYMBOL, "tint": "none", "text": "?", "tooltip": f"{cfg['name']}: {problem}"}
        items.append(info("The check did not run", one_line(problem, 300), "unknown"))
    else:
        counted = [r for r in status["rows"] if r.get("counted", True)]
        bad = sum(1 for r in counted if r["state"] == "bad")
        look = sum(1 for r in counted if r["state"] == "look")
        worst = "bad" if bad else "look" if look else "good"
        checked = f"checked {datetime.datetime.fromtimestamp(now):%H:%M:%S}"
        bar = {"symbol": BAR_SYMBOL, "tint": {"bad": "red", "look": "amber", "good": "none"}[worst],
               "text": str(bad + look) if bad + look else "",
               "tooltip": f"{cfg['name']}: {status['result']}, {checked}"}
        head = status["result"][:1].upper() + status["result"][1:]
        items.append(info(head, checked, worst))
        fold = (cfg.get("status") or {}).get("fold", [])
        if wide:   # every group is one row that opens to its rows, in the order the check printed them
            fold = []
            for row in status["rows"]:
                if row["group"] and row["group"] not in fold:
                    fold.append(row["group"])
        runs = []   # the main menu's rows, as (group, rows) for each run of rows in one group
        for row in status["rows"]:
            if row["group"] in fold:
                continue
            if not runs or runs[-1][0] != row["group"]:
                runs.append((row["group"], []))
            runs[-1][1].append(row)
        for group, rows in runs:
            items.append({"kind": "header", "title": group} if group else {"kind": "separator"})
            items += with_families(rows)
        folded = [(name, [r for r in status["rows"] if r["group"] == name]) for name in fold]
        if any(rows for _, rows in folded):
            items.append({"kind": "separator"})
        for name, rows in folded:
            if rows:
                items.append(fold_group(name, rows, with_families(rows)))
                if name in left_groups:
                    items[-1]["side"] = "left"
                if (groups.get(name) or {}).get("symbol"):   # its own picture, in the colour of its worst row
                    items[-1]["symbol"] = groups[name]["symbol"]
    if said:   # the feed's lines to read, under the first line: the top of the left column
        notes = []
        for row in said["rows"]:
            note = {"kind": "note", "title": row["title"], "subtitle": row["detail"]}
            if row.get("symbol"):
                note["symbol"] = row["symbol"]
            note.update(tint=row["tint"], mark="·", side="left")
            notes.append(note)
        items[1:1] = notes
    more, gauge = machine if machine is not None else read_machine(cfg, state_dir, now)
    items += more
    if gauge:
        bar["gauge"] = gauge["gauge"]
        bar["tooltip"] += " · " + gauge["tooltip"]
        if TINT_RANK[gauge["tint"]] > TINT_RANK[bar["tint"]]:
            bar["tint"] = gauge["tint"]
    if cfg["entries"]:
        items.append({"kind": "separator"})
    for entry in cfg["entries"]:
        if entry.get("separator"):
            items.append({"kind": "separator"})
            continue
        base = os.path.join(state_dir, "actions", entry["id"])
        subtitle, free = entry_note(read_json(base + ".json"), is_running(base + ".lock"), now)
        own = entry.get("symbol") or ("play.circle" if entry["kind"] == "command" else "arrow.up.right.square")
        symbol = "hourglass" if not free else own
        items.append({"kind": "action", "id": entry["id"], "title": entry["title"], "subtitle": subtitle,
                      "enabled": free, "symbol": symbol})
        if wide and entry.get("side") == "left":
            items[-1]["side"] = "left"
        # What the entry asks or tells. The feed may put a notice or another question in its place for now; with
        # no word from the feed, the config's own question stands, so a feed can never make an entry run unasked.
        swap = swaps.get(entry["id"], {})
        if swap.get("notice"):
            items[-1]["notice"] = dict(swap["notice"])
        elif swap.get("confirm"):
            items[-1]["confirm"] = dict(swap["confirm"])
        elif entry.get("confirm"):
            items[-1]["confirm"] = dict(entry["confirm"])
        if swap.get("offer"):
            items[-1]["offer"] = dict(swap["offer"])
        action = items[-1]
        if wide and entry.get("each"):   # version 4: the entry is offered on each row of its group
            for target in items:
                if target["kind"] == "group" and target.get("title") == entry["each"]["group"] and "state" in target and "each" not in target:
                    target["each"] = {"id": entry["id"], "title": entry["each"]["title"],
                                      "date": any("{date}" in a for a in entry["each"]["args"])}
                    if entry["each"].get("confirm"):
                        target["each"]["confirm"] = dict(entry["each"]["confirm"])
                    # what the entry's own facts say of a row: its true words, a few words beside it, no offer
                    told = facts if facts is not None else read_facts(cfg, entry["each"])
                    for child in target["items"]:
                        fact = told.get(child.get("title")) if child["kind"] == "info" else None
                        if fact:
                            if "detail" in fact:
                                child["subtitle"] = fact["detail"]
                            if "aside" in fact:
                                child["aside"] = fact["aside"]
                            if fact.get("offer") is False:
                                child["each"] = False
                    # version 5: chosen itself, the entry shows those rows to tick, where a shell can
                    if entry["each"].get("pick") is not None:
                        pick = entry["each"]["pick"]
                        action["pick"] = {"group": entry["each"]["group"], "title": pick.get("title", entry["title"]),
                                          "lines": list(pick["lines"])}
                        if pick.get("confirm"):
                            action["pick"]["confirm"] = dict(pick["confirm"])
    left_tint = "none"
    if wide and cfg.get("left"):
        if left.get("feed"):   # the feed stands in for the status command; unreadable, it is "?" and says why
            text, why = (said["text"], said["state"]) if said else ("?", feed_why)
            left_tint = said["tint"] if said else "none"
        else:
            text, why = left_bar if left_bar is not None else read_left(cfg)
        bar["left"] = {"title": left.get("title", "")}
        if left.get("symbol"):
            bar["left"]["symbol"] = left["symbol"]
        if text:
            bar["left"]["text"] = text
            said = f"{left.get('title') or 'Left'}: {text}" + (f" ({why})" if why else "")
            bar["tooltip"] = f"{said} · {bar['tooltip']}"
    if wide and (left.get("feed") or any(g["bar"] for g in groups.values())):
        bar["segments"] = segments(status, groups, left, bar, left_tint, gauge)
    model = {"version": 1, "name": cfg["name"], "epoch": int(now), "stale_after": cfg["stale_after"],
             "bar": bar, "items": items}
    # Version 2 only where its words are used, so a shell that knows version 1 keeps working with a classic config,
    # and refuses (rather than half-draws) a menu whose entry must ask before it runs.
    if wide or any(i.get("confirm") for i in items):
        model["version"] = 2
    if wide:
        model["layout"] = "wide"
        if cfg.get("board") == "panel":
            model["board"] = "panel"
    # Version 3 in the same way: only where one of its words is written. A shell that knows version 2 would run an
    # entry that carries a notice, which must only be told.
    if "segments" in bar or "board" in model or any(i["kind"] == "note" or i.get("notice") or i.get("offer") for i in items):
        model["version"] = 3
    # Version 4: an entry offered on each row of a group. A shell that does not know it would still draw a true
    # menu, but the contract changes only with its version, so the file says 4.
    if any(i.get("each") for i in items):
        model["version"] = 4
    # Version 5: an entry that, chosen itself, shows its group's rows to tick. A shell that knows version 4 would run
    # the entry instead of showing them, which is safe, but the contract changes only with its version.
    if any(i.get("pick") for i in items):
        model["version"] = 5
    return model


def segments(status, groups, left, bar, left_tint, gauge):
    """The button in parts, left to right: a part for each group the config gives one ("bar": true) that the check
    printed, with that group's own count; the left side's picture and text; then the rest of the check, with its
    count and the memory gauge. The counts of the parts add up to the whole count, bar["text"]."""
    rows = status["rows"] if status else []
    counted = [r for r in rows if r.get("counted", True)]
    own = [name for name, opts in groups.items() if opts["bar"] and any(r["group"] == name for r in rows)]

    def part(key, symbol, mine):
        bad = sum(1 for r in mine if r["state"] == "bad")
        look = sum(1 for r in mine if r["state"] == "look")
        worst = "bad" if bad else "look" if look else "good"
        return {"key": key, "symbol": symbol or LOOKS[worst][0], "tint": {"bad": "red", "look": "amber", "good": "none"}[worst],
                "text": str(bad + look) if bad + look else ""}

    parts = [part(f"group:{name}", groups[name]["symbol"], [r for r in counted if r["group"] == name]) for name in own]
    if (bar.get("left") or {}).get("text"):
        parts.append({"key": "left", "symbol": left.get("symbol") or "", "tint": left_tint, "text": bar["left"]["text"]})
    main = part("main", BAR_SYMBOL, [r for r in counted if r["group"] not in own])
    if status is None:
        main["text"] = "?"
    if gauge:
        main["gauge"] = gauge["gauge"]
        if TINT_RANK[gauge["tint"]] > TINT_RANK[main["tint"]]:
            main["tint"] = gauge["tint"]
    return parts + [main]


def problem_model(name, problem, now):
    return {"version": 1, "name": name, "epoch": int(now), "stale_after": 300,
            "bar": {"symbol": BAR_SYMBOL, "tint": "none", "text": "?", "tooltip": f"{name}: {problem}"},
            "items": [info("The tray's config has a problem", one_line(problem, 300), "unknown")]}


def as_text(model):
    """The menu as plain text, for --print and for people without the tray in front of them."""
    bar = model["bar"]
    out = [f"[{bar['symbol']}{' ' + bar['tint'] if bar['tint'] != 'none' else ''}] {bar['text']}".rstrip()
           + f"    {bar['tooltip']}"]
    if "gauge" in bar:
        out[0] += f"    [gauge {bar['gauge']:.0%}]"
    if (bar.get("left") or {}).get("text"):
        out[0] = f"[{bar['left'].get('symbol', '')}] {bar['left']['text']}  |  " + out[0]
    if bar.get("segments"):   # version 3: the button in parts, as a shell that knows them draws it
        out.insert(0, "the button, in parts:  " + "  ".join(
            f"[{p['symbol']}{' ' + p['tint'] if p['tint'] != 'none' else ''}]" + (f" {p['text']}" if p["text"] else "")
            for p in bar["segments"]))

    def line(item, indent):
        tail = f"  ·  {item['subtitle']}" if item.get("subtitle") else ""
        if item["kind"] == "separator":
            out.append(indent + "─" * 20)
        elif item["kind"] == "header":
            out.append(indent + item["title"].upper())
        elif item["kind"] == "meter":
            filled = round(item["value"] * 10)
            out.append(f"{indent}{'▰' * filled}{'▱' * (10 - filled)} {item['title']}{tail}")
        elif item["kind"] == "spark":
            low, high = min(item["values"]), max(item["values"])
            steps = "".join("▁▂▃▄▅▆▇█"[min(7, int((v - low) / ((high - low) or 1) * 8))] for v in item["values"])
            out.append(f"{indent}{steps} {item['title']}{tail}")
        elif item["kind"] == "parts":
            cells = "".join(mark * round(part["value"] * 30) for mark, part in zip("█▓▒░·", item["parts"]))
            out.append(f"{indent}{cells}")
        elif item["kind"] == "swatch":
            out.append(f"{indent}■ {item['title']}{tail}")
        elif item["kind"] == "group":
            each = f"  (on each row: {item['each']['title']})" if item.get("each") else ""
            out.append(f"{indent}▾ {item['mark'] + ' ' if item.get('mark') else ''}{item['title']}{each}{tail}")
            for child in item["items"]:
                line(child, indent + "    ")
        elif item["kind"] == "note":
            out.append(f"{indent}{item.get('mark', '·')} {item['title']}{tail}")
        elif item["kind"] == "info" and (item.get("aside") or item.get("each") is False):
            beside = (f"  [{item['aside']}]" if item.get("aside") else "") + ("  (not offered)" if item.get("each") is False else "")
            out.append(f"{indent}{item['mark']} {item['title']}{beside}{tail}")
        else:
            lead = item["mark"] if item["kind"] == "info" else ("▸" if item.get("enabled", True) else "…")
            asks = "  (asks first)" if item.get("confirm") else ""
            if item.get("notice"):
                asks = f"  (tells, and does not run: {item['notice']['title']})"
            if item.get("offer"):
                asks += f"  (offers once: {item['offer']['title']})"
            if item.get("pick"):
                asks += f"  (shows the rows of {item['pick']['group']} to tick)"
            out.append(f"{indent}{lead} {item['title']}{asks}{tail}")

    if model.get("layout") == "wide":
        out.append(f"  ◀ LEFT COLUMN: {(bar.get('left') or {}).get('title') or '(no title)'}")
        for item in model["items"]:
            if item.get("side") == "left":
                line(item, "    ")
        out.append("  ▶ RIGHT COLUMN")
        for item in model["items"]:
            if item.get("side") != "left":
                line(item, "    ")
    else:
        for item in model["items"]:
            line(item, "  ")
    return "\n".join(out)


# ---------- the commands ----------

def cmd_render(args):
    now = time.time()
    state_dir = ensure_dir(os.path.abspath(home(args.state)))
    try:
        cfg = load_config(args.config)
    except ConfigError as exc:
        model = problem_model("Runbook", str(exc), now)
        write_json(os.path.join(state_dir, "menu.json"), model)
        print(f"runbook-tray: {exc}", file=sys.stderr)
        return 2
    status, problem = read_status(cfg)
    model = build_model(cfg, status, problem, state_dir, now)
    write_json(os.path.join(state_dir, "menu.json"), model)
    if status is not None:
        write_json(os.path.join(state_dir, "status.json"), status)
    keep_log_small(state_dir)
    write_about(args.config, state_dir, model)
    if args.print:
        print(as_text(model))
    return 0 if status is not None and model["bar"]["text"] == "" else 1


def demo_script():
    """The demo tray's start script in this copy (RUNBOOK_TRAY_DEMO_SCRIPT for the self-test), or None."""
    path = os.environ.get("RUNBOOK_TRAY_DEMO_SCRIPT") or os.path.join(ROOT, "examples", "demo", "start-demo.sh")
    return path if os.path.isfile(path) else None


def demo_entry():
    """The help card's "Try the demo tray", run like any entry: its output and its last line are kept in actions/."""
    script = demo_script()
    if script is None:
        return None
    return {"id": DEMO_ID, "title": "Try the demo tray", "kind": "command", "command": ["/bin/sh", script, "--from-tray"],
            "timeout": 600, "summary": "last-line", "ok": [0]}


def footprint(state_dir):
    """What this tray keeps in its state folder, by part: (label, files, bytes). Read with stat only."""
    parts = {"menu, check and history": 0, "log": 0, "each entry's last output": 0, "day files": 0, "earlier builds": 0,
             "the last build's source": 0, "other": 0}
    counts = dict.fromkeys(parts, 0)
    for d, _, names in os.walk(state_dir):
        rel = os.path.relpath(d, state_dir).split(os.sep)[0]
        for n in names:
            try:
                size = os.lstat(os.path.join(d, n)).st_size
            except OSError:
                continue
            part = ("day files" if rel == "days" else "earlier builds" if rel == "previous-builds"
                    else "each entry's last output" if rel == "actions" else "log" if n.startswith("tray.log")
                    else "the last build's source" if n.startswith("last-build.")
                    else "menu, check and history" if n in ("menu.json", "status.json", "history.json", "processes.json", "about.json")
                    else "other")
            parts[part] += size
            counts[part] += 1
    return [(k, counts[k], v) for k, v in parts.items() if counts[k]]


def write_about(config_path, state_dir, model):
    """about.json beside menu.json: the words of the help card ("About and help..." in the menu), which the shell
    shows as a question whose yes is "Try the demo tray". Not part of menu.json, so the menu's digests are untouched."""
    def size(b):
        return f"{b / 1048576:.1f} MB" if b >= 1048576 else f"{max(1, round(b / 1024))} KB"
    parts = footprint(state_dir)
    total = sum(b for _, _, b in parts)
    newest = max(int(x) for x in re.findall(r'model\["version"\] = (\d+)', open(os.path.abspath(__file__), encoding="utf-8").read()) or [1])
    script = demo_script()
    lines = [
        f"Version {VERSION}. This menu is written in contract version {model.get('version', 1)}; this core writes up to {newest}.",
        "The button: its picture and a count. Plain when all is good; amber or red, with how many need a look. A group with "
        "its own part of the button has its own picture and count.",
        "A row: a tick is good, a triangle needs a look, an octagon is bad, a grey dash is off, a question mark could not be "
        "told. Off and unknown rows are shown and never counted.",
        "An entry runs only what your config names. One with a question asks first; one that only tells runs nothing.",
        f"Your config: {config_path}. It is read at every check: after an edit, choose Refresh now.",
        f"What it writes: {state_dir} holds {size(total)} now ("
        + "; ".join(f"{label} {size(b)}" for label, _, b in parts)
        + f"). The day files keep the newest {DAYS_KEPT}, the log turns over at {LOG_KEPT // 1024} KB, five earlier builds "
        "are kept, and the rest is written over each minute. Nothing is sent anywhere.",
        f"How to: {os.path.join(ROOT, 'walkthroughs', 'GETTING-STARTED.md')}, and SOP-IT-100 beside it.",
    ]
    about = {"title": f"Runbook Tray {VERSION}", "version": VERSION, "contract": newest, "menu_version": model.get("version", 1),
             "config": config_path, "state": state_dir, "docs": os.path.join(ROOT, "walkthroughs"),
             "footprint": [{"part": label, "files": n, "bytes": b} for label, n, b in parts], "lines": lines}
    if script:
        lines.append("The demo tray has made-up rows, every part of the panel and folders of its own: it never touches "
                     "this tray's files. The first time, it is built, which takes about a minute.")
        about.update(demo=script, button="Try the demo tray", copy=f"sh {script}")
    else:
        about.update(button="OK")
    write_json(os.path.join(state_dir, "about.json"), about)


def cmd_act(args):
    now = time.time()
    try:
        cfg = load_config(args.config)
    except ConfigError as exc:
        print(f"runbook-tray: {exc}", file=sys.stderr)
        return 2
    entry = next((e for e in cfg["entries"] if e.get("id") == args.id), None)
    if entry is None and args.id == DEMO_ID and args.row is None and args.date is None:
        entry = demo_entry()
        if entry is None:
            print("runbook-tray: the demo tray is not in this copy (examples/demo/start-demo.sh)", file=sys.stderr)
            return 2
    if entry is None:
        print(f"runbook-tray: the config has no entry {args.id!r}", file=sys.stderr)
        return 2
    state_dir = os.path.abspath(home(args.state))
    extra = []
    if args.row is not None or args.date is not None:
        # For rows of the entry's group: each name must be one the last check printed there, and the day a real day
        # that is not in the future. Nothing else is ever added to the command. Several rows (version 5) only for an
        # entry whose "each" has "pick"; one row that fails refuses them all, so nothing runs for half of them.
        each = entry.get("each")
        if not each or args.row is None:
            print(f"runbook-tray: the entry {args.id!r} is not run for a row" if not each else "runbook-tray: --date goes with --row", file=sys.stderr)
            return 2
        rows = list(dict.fromkeys(args.row))   # in the order given, each once
        if len(rows) > 1 and each.get("pick") is None:
            print(f"runbook-tray: the entry {args.id!r} takes one row at a time (its each has no pick)", file=sys.stderr)
            return 2
        last = read_json(os.path.join(state_dir, "status.json")) or {}
        names = {r.get("name") for r in last.get("rows", []) if isinstance(r, dict) and r.get("group") == each["group"]}
        for row in rows:
            if row not in names:
                print(f"runbook-tray: {row!r} is not a row the last check printed in {each['group']!r}", file=sys.stderr)
                return 2
        told = read_facts(cfg, each)
        for row in rows:
            if told.get(row, {}).get("offer") is False:
                print(f"runbook-tray: the entry {args.id!r} is not offered on the row {row!r}", file=sys.stderr)
                return 2
        day = args.date or f"{datetime.datetime.fromtimestamp(now):%Y-%m-%d}"
        try:
            if datetime.date.fromisoformat(day) > datetime.datetime.fromtimestamp(now).date():
                raise ValueError
        except ValueError:
            print(f"runbook-tray: --date is a day like 2026-01-31, today or earlier; got {day!r}", file=sys.stderr)
            return 2
        extra = [a.replace("{row}", row).replace("{date}", day) for row in rows for a in each["args"]]
    base = os.path.join(ensure_dir(os.path.join(state_dir, "actions")), entry["id"])
    env = child_env(cfg)
    if entry["kind"] == "open":
        target = home(dated(entry["open"], now))
        rec = {"id": entry["id"], "kind": "open", "started": int(now), "finished": int(now), "target": target}
        if not URL_RE.match(target) and not os.path.exists(target):
            rec.update(ok=False, note="not there yet")
        else:
            code, out, _, note = run_words(entry.get("opener", cfg["opener"]) + [target], env, 20, merge=True)
            rec.update(ok=code == 0, note="" if code == 0 else (note or one_line(out, 120) or f"exit {code}"))
        write_json(base + ".json", rec)
        print(f"{entry['id']}: {'opened ' + target if rec['ok'] else rec['note'] + ': ' + target}")
        return 0 if rec["ok"] else 1
    lock = open(base + ".lock", "a")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        print(f"{entry['id']}: already running")
        return 0
    rec = {"id": entry["id"], "kind": "command", "running": True, "pid": os.getpid(), "started": int(now)}
    write_json(base + ".json", rec)
    code, out, _, note = run_words(entry["command"] + extra, env, entry["timeout"], merge=True)
    done = time.time()
    with open(base + ".log", "w", encoding="utf-8") as fh:
        fh.write(f"{datetime.datetime.fromtimestamp(now):%Y-%m-%d %H:%M:%S}  {' '.join(entry['command'] + extra)}\n")
        fh.write(out[-LOG_TAIL:])
        fh.write(f"\n[{note or 'exit ' + str(code)}, {done - now:.1f} s]\n")
    lines = [ln.strip().lstrip("#").strip() for ln in out.splitlines()]
    lines = [ln for ln in lines if ln]
    summary = one_line(lines[0] if entry["summary"] == "first-line" else lines[-1], 300) if lines else ""
    rec.update(running=False, finished=int(done), exit=code, ok=code in entry["ok"], summary=summary, note=note)
    write_json(base + ".json", rec)
    print(f"{entry['id']}: {note or 'exit ' + str(code)}" + (f" · {summary}" if summary else ""))
    return 0 if rec["ok"] else 1


def cmd_doctor(args):
    try:
        cfg = load_config(args.config)
    except ConfigError as exc:
        print(f"runbook-tray: {exc}", file=sys.stderr)
        return 2
    trouble = 0

    def found(argv):
        nonlocal trouble
        if not (os.path.isfile(argv[0]) and os.access(argv[0], os.X_OK)):
            trouble += 1
            return "NOT FOUND or not runnable"
        if RUNNER_RE.match(os.path.basename(argv[0])):      # sh, python and the like: the script they are handed
            script = next((word for word in argv[1:] if not word.startswith("-")), None)
            if script and not os.path.isfile(script):
                trouble += 1
                return f"its script is NOT FOUND: {script}"
        return "found"

    print(f"config   {cfg['file']}   (only you can write it)")
    print(f"name     {cfg['name']}")
    print(f"PATH     {cfg['path']}   (what the commands below are given)")
    print(f"status   {' '.join(cfg['status']['command'])}   [{found(cfg['status']['command'])}; up to {cfg['status']['timeout']} s]")
    wide = cfg["layout"] == "wide"
    print(f"layout   {cfg['layout']}   " + ("(two columns; the button shows the left side's text, then the count)" if wide
                                          else "(one column, as before)"))
    if cfg["left"]:
        left, quiet = cfg["left"], "" if wide else "   (read only when the layout is wide)"
        print(f"left     \"{left['title']}\": groups {', '.join(left['groups']) or 'none'}{quiet}")
        if left["status"]:
            print(f"left     the button's text comes from {' '.join(left['status']['command'])}   "
                  f"[{found(left['status']['command'])}; up to {left['status']['timeout']} s]"
                  + ("   (not run: the feed stands in for it)" if left.get("feed") else ""))
        if left.get("feed"):
            print(f"left     its text, its lines and what its entries ask come from the feed {' '.join(left['feed']['command'])}   "
                  f"[{found(left['feed']['command'])}; up to {left['feed']['timeout']} s]")
    for name, opts in (cfg.get("groups") or {}).items():
        quiet = "" if wide else "   (read only when the layout is wide)"
        print(f"group    \"{name}\": " + " · ".join(
            ([f"its picture is {opts['symbol']}"] if opts["symbol"] else []) + (["its own part of the button"] if opts["bar"] else [])
            or ["nothing asked"]) + quiet)
    if cfg.get("board"):
        print(f"board    {cfg['board']}   " + ("(the two columns in a panel of their own)" if cfg["board"] == "panel"
                                              else "(the two columns inside the menu)") + ("" if wide else "   (read only when the layout is wide)"))
    for entry in cfg["entries"]:
        if entry.get("separator"):
            continue
        marks = ("   · left" if wide and entry["side"] == "left" else "") + ("   · asks first" if entry.get("confirm") else "")
        if entry.get("each"):
            marks += f"   · also on each row of \"{entry['each']['group']}\" ({entry['each']['title']})"
            if entry["each"].get("facts"):
                marks += f", with facts from {' '.join(entry['each']['facts']['command'])} [{found(entry['each']['facts']['command'])}]"
            if entry["each"].get("pick") is not None:
                marks += "; chosen itself, it shows those rows to tick"
        if entry["kind"] == "open":
            target = home(entry["open"])
            there = "an address" if URL_RE.match(target) else ("a dated page" if DATE_RE.search(target) else
                                                               "there" if os.path.exists(target) else "not there yet")
            using = f" with {' '.join(entry['opener'])}   [{found(entry['opener'])}]" if entry.get("opener") else ""
            print(f"entry    {entry['id']}: \"{entry['title']}\" opens {target}{using}   [{there}]{marks}")
        else:
            print(f"entry    {entry['id']}: \"{entry['title']}\" runs {' '.join(entry['command'])}   "
                  f"[{found(entry['command'])}; up to {entry['timeout']} s]{marks}")
    print("doctor: " + ("the config is usable" if not trouble else f"{trouble} command(s) cannot be run as written"))
    return 0 if not trouble else 2


def cmd_stamp(args):
    try:
        with open(args.source, encoding="utf-8") as fh:
            source = fh.read()
    except OSError as exc:
        print(f"runbook-tray: cannot read {args.source}: {exc.strerror}", file=sys.stderr)
        return 2
    values = {}
    for pair in args.pairs:
        key, sep, value = pair.partition("=")
        if not sep or not re.fullmatch(r"[A-Z_]+", key) or "\n" in value or "\r" in value:
            print(f"runbook-tray: stamp wants KEY=VALUE on one line, got {pair!r}", file=sys.stderr)
            return 2
        values[key] = value.replace("\\", "\\\\").replace('"', '\\"')   # as it must read inside an AppleScript string
    missing = sorted(set(MARK_RE.findall(source)) - set(values))
    if missing:
        print(f"runbook-tray: no value given for {', '.join(missing)}", file=sys.stderr)
        return 2
    sys.stdout.write(MARK_RE.sub(lambda m: values[m.group(1)], source))
    return 0


def main(argv):
    parser = argparse.ArgumentParser(prog="runbook-tray.py", description="The helper behind the menu-bar runbook tray.")
    parser.add_argument("--version", action="version", version=f"runbook-tray {VERSION}")
    sub = parser.add_subparsers(dest="what", required=True)
    for name in ("render", "act", "doctor"):
        p = sub.add_parser(name)
        if name == "act":
            p.add_argument("id")
            p.add_argument("--row", action="append")   # more than once only for an entry whose each has pick
            p.add_argument("--date")
        p.add_argument("--config", required=True)
        if name != "doctor":
            p.add_argument("--state", required=True)
        if name == "render":
            p.add_argument("--print", action="store_true")
    p = sub.add_parser("stamp")
    p.add_argument("--source", required=True)
    p.add_argument("pairs", nargs="*")
    args = parser.parse_args(argv)
    return {"render": cmd_render, "act": cmd_act, "doctor": cmd_doctor, "stamp": cmd_stamp}[args.what](args)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
