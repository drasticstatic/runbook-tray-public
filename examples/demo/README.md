# The demo tray

The tray with made-up rows, so anyone can try every part of it without a setup of their own: the button in parts, the
panel, a group's card, rows to tick ("I used an account today"), a question before a pretend pause, a notice when there
is nothing to do, an offer to resume, lines to read, and a family of rows folded together.

```sh
sh examples/demo/start-demo.sh --print    # copies the demo into ~/Runbook-Tray-Demo, runs the doctor, builds nothing
sh examples/demo/start-demo.sh            # builds "Runbook Tray Demo" the first time (about a minute) and starts it
```

The tray's own **About and help…** (in its menu, beside *Refresh now*) has a **Try the demo tray** button that runs the
same script.

**It never touches your own tray.** The demo has its own app (`~/Applications/Runbook Tray Demo.app`), its own state
folder (`~/Library/Application Support/Runbook Tray Demo/`) and its own folder of scripts and pretend files
(`~/Runbook-Tray-Demo/`: `pretend-job.txt`, one word; `practice-ledger.txt`, one line each time you mark an account).

**Its days left are for show.** The demo counts plain days: it can name a weekend, a closed day or a day that closes
early. For a clock to rely on, start from [the inactivity clock](../../walkthroughs/INACTIVITY-CLOCK.md), which steps back
from all three.

**To remove it:** quit it from its own menu, then move those three to the Bin.

| File | What |
|---|---|
| `demo.config.json` | the wide layout and the panel, a feed, a group with its own part of the button, a picker, questions |
| `demo-status.sh` | the made-up rows; the practice accounts' days are counted from the demo's ledger |
| `demo-feed.sh` | the left side's word, lines to read, a notice in place of a question, and an offer while paused |
| `demo-facts.sh` | a close time beside two accounts, and no button on the one not opened yet |
| `demo-job.sh` | the pretend job (pause, resume, backup) and the ledger (stamp) |
| `start-demo.sh` | copies these into `~/Runbook-Tray-Demo`, builds the demo's app once, starts it |
