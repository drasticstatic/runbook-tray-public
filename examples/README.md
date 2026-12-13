# Examples

Configs and status commands with made-up names, to start from. Nothing here belongs to anyone.

| File | What |
|---|---|
| `first-tray.config.json`, `first-tray-status.sh`, `first-tray-hello.sh` | **The first tray**: one group of three rows, one note and three entries. [`../walkthroughs/GETTING-STARTED.md`](../walkthroughs/GETTING-STARTED.md) copies these three into `~/Runbook-Tray-Try/` and walks through them |
| `config.example.json` | A fuller config: the Mac's own section, the wide layout's words, an entry that asks first, pages to open. Its status command is [`../core/status.example.py`](../core/status.example.py) at `~/runbook-tray/`; the other paths (`~/path/to/...`) are made up, so the doctor says they cannot be run until you change them |

Copy a file somewhere only you can write before you change it, then run the doctor:
`python3 -I core/runbook-tray.py doctor --config YOUR-COPY.json`.
