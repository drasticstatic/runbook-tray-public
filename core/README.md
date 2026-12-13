# Core

`runbook-tray.py` decides every word and colour and writes `menu.json` ([`../CONTRACT.md`](../CONTRACT.md)); the shells
only draw it. `python3 -I core/runbook-tray.py --version` prints the tray's version; its middle number is the newest
`menu.json` version the core can write.

| File | What |
|---|---|
| `runbook-tray.py` | `render`, `act ID`, `doctor`, `stamp`. Python's standard library only |
| `runbook-tray.selftest.sh` | Proves the core, the build and the drawing test, with nothing on screen: `sh core/runbook-tray.selftest.sh`. In a copy that has `scripts/selftest-part.sh` (the author's), it also proves the scripts of the author's own setup; a public copy says in one line that it skips them |
| `runbook-tray.golden.py`, `runbook-tray.golden*.txt` | The same menus, digested: eighteen of versions 1 and 2, six of version 3, four of version 4. Each text file was made from the first core that wrote that version (`be8e310`, `1c03136`, `0ec0e56`; the script's own top says how); the self-test makes the digests again from the core beside it and compares, so an old config is proven to give the old file |
| `status.example.py` | A status command to start from |
| `CHANGELOG.md` | What changed, newest first, in the author's copy. A public copy carries its own changelog at its top level |
