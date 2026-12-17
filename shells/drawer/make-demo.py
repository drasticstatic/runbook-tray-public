#!/usr/bin/env python3
"""make-demo.py: the drawer's demo menu, made from the first tray example and nothing else.

    python3 -I -B shells/drawer/make-demo.py          writes shells/drawer/demo/menu.js

It reads examples/first-tray.config.json, gives it the three rows that example's status script prints (with a fixed
disk figure and a fixed day, so the file is the same on every run and on every Mac), and has the core beside it build
the menu exactly as `render` would, at a fixed moment. Nothing is run and nothing on this Mac is read: not its disk,
not its jobs, not its apps. Beside the menu it writes window.DRAWER_DEMO: a note for the drawer to show, and for each
entry what the core would run if the drawer could ask it to. The drawer only shows those words; it runs nothing.
"""
import importlib.util, json, os, shutil, sys, tempfile, time

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(os.path.dirname(here))
os.environ["TZ"] = "UTC"
time.tzset()
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("tray_core", os.path.join(root, "core", "runbook-tray.py"))
t = importlib.util.module_from_spec(spec)
spec.loader.exec_module(t)

NOW = 1_797_237_000          # 2026-12-14 08:30:00 UTC: the moment the demo menu was "checked"
example = os.path.join(root, "examples", "first-tray.config.json")
raw = json.load(open(example, encoding="utf-8"))

work = tempfile.mkdtemp(prefix="runbook-tray-demo.")
os.chmod(work, 0o700)
cfg_path = os.path.join(work, "first-tray.config.json")
with open(cfg_path, "w", encoding="utf-8") as fh:
    json.dump(raw, fh)
os.chmod(cfg_path, 0o600)
cfg = t.load_config(cfg_path)
state = os.path.join(work, "state")
os.makedirs(os.path.join(state, "actions"), mode=0o700)
# the hello script's own words, as it printed them once (examples/first-tray-hello.sh)
with open(os.path.join(state, "actions", "say-hello.json"), "w", encoding="utf-8") as fh:
    json.dump({"id": "say-hello", "kind": "command", "running": False, "started": NOW - 42, "finished": NOW - 42, "exit": 0,
               "ok": True, "summary": "It ran at 08:29:18 and changed nothing.", "note": ""}, fh)


def row(name, state_word, detail, counted=True):
    return {"name": name, "state": state_word, "detail": detail, "group": "Your Mac", "counted": counted}


# what examples/first-tray-status.sh prints, with its two changing figures fixed
rows = [row("Free disk space", "good", "998 GB free, 44% used"),
        row("Today", "good", "Monday 14 December 2026"),
        row("Tip: after you edit the config, choose Refresh now", "off",
            "A grey dash is a note. It is shown and never counted.", counted=False)]
status = {"when": "2026-12-14 08:30:00", "result": "all good", "rows": rows}
model = t.build_model(cfg, status, "", state, NOW, machine=([], None))

runs = {}
for e in raw.get("entries", []):
    if "command" in e:
        runs[e["id"]] = " ".join(e["command"])
    elif "open" in e:
        runs[e["id"]] = "open " + e["open"]
demo = {
    "title": "A demo of the drawer",
    "lines": ["This is the first tray from the walkthrough, rendered once on Dec 14, 2026 and kept as it was.",
              "The drawer only reads. A button here shows what the tray would run, and runs nothing."],
    "rendered": "rendered Dec 14, 2026, 08:30 UTC",
    "back": {"text": "Back to the project's page", "href": "../../../index.html"},
    "runs": runs,
}
out = os.path.join(here, "demo", "menu.js")
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, "w", encoding="utf-8") as fh:
    fh.write("/* The drawer's demo menu, made by shells/drawer/make-demo.py from examples/first-tray.config.json. */\n")
    fh.write("window.MENU = " + json.dumps(model, ensure_ascii=False, indent=1) + ";\n")
    fh.write("window.DRAWER_DEMO = " + json.dumps(demo, ensure_ascii=False, indent=1) + ";\n")
print(f"wrote {out} ({os.path.getsize(out)} bytes): {len(model['items'])} items, {len(runs)} entries")
# the made-up config and state it made for this, a few KB: removed now that the menu is written (Dec 17, 2026)
if os.path.basename(work).startswith("runbook-tray-demo."):
    shutil.rmtree(work)
    print(f"removed its work folder {work}")
