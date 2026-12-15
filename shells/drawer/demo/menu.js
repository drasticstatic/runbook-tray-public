/* The drawer's demo menu, made by shells/drawer/make-demo.py from examples/first-tray.config.json. */
window.MENU = {
 "version": 1,
 "name": "My first tray",
 "epoch": 1797237000,
 "stale_after": 300,
 "bar": {
  "symbol": "checklist",
  "tint": "none",
  "text": "",
  "tooltip": "My first tray: all good, checked 08:30:00"
 },
 "items": [
  {
   "kind": "info",
   "title": "All good",
   "subtitle": "checked 08:30:00",
   "state": "good",
   "symbol": "checkmark.circle.fill",
   "tint": "green",
   "mark": "✓"
  },
  {
   "kind": "header",
   "title": "Your Mac"
  },
  {
   "kind": "info",
   "title": "Free disk space",
   "subtitle": "998 GB free, 44% used",
   "state": "good",
   "symbol": "checkmark.circle.fill",
   "tint": "green",
   "mark": "✓"
  },
  {
   "kind": "info",
   "title": "Today",
   "subtitle": "Monday 14 December 2026",
   "state": "good",
   "symbol": "checkmark.circle.fill",
   "tint": "green",
   "mark": "✓"
  },
  {
   "kind": "info",
   "title": "Tip: after you edit the config, choose Refresh now",
   "subtitle": "A grey dash is a note. It is shown and never counted.",
   "state": "off",
   "symbol": "minus.circle",
   "tint": "grey",
   "mark": "–"
  },
  {
   "kind": "separator"
  },
  {
   "kind": "action",
   "id": "open-folder",
   "title": "Open the try-out folder",
   "subtitle": "",
   "enabled": true,
   "symbol": "arrow.up.right.square"
  },
  {
   "kind": "action",
   "id": "say-hello",
   "title": "Run the hello script",
   "subtitle": "08:29 · It ran at 08:29:18 and changed nothing.",
   "enabled": true,
   "symbol": "play.circle"
  },
  {
   "kind": "action",
   "id": "open-help",
   "title": "Open Apple's Mac help",
   "subtitle": "",
   "enabled": true,
   "symbol": "arrow.up.right.square"
  }
 ]
};
window.DRAWER_DEMO = {
 "title": "A demo of the drawer",
 "lines": [
  "This is the first tray from the walkthrough, rendered once on Dec 14, 2026 and kept as it was.",
  "The drawer only reads. A button here shows what the tray would run, and runs nothing."
 ],
 "rendered": "rendered Dec 14, 2026, 08:30 UTC",
 "back": {
  "text": "Back to the project's page",
  "href": "../../../index.html"
 },
 "runs": {
  "open-folder": "open ~/Runbook-Tray-Try",
  "say-hello": "/bin/sh ~/Runbook-Tray-Try/first-tray-hello.sh",
  "open-help": "open https://support.apple.com/guide/mac-help/welcome/mac"
 }
};
