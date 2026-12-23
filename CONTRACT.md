# The contract: `menu.json` v5 and `act ID`

> Every shell (the AppleScript menu, the drawer, the desktop app, the Swift shell) builds against this page and
> nothing else. Written Dec 4, 2026 from the live file (`~/Library/Application Support/Runbook Tray/menu.json`,
> 24 KB, 39 top-level items) and `runbook-tray.py`. The core is the authority; where they disagree, fix this page.

## Producing it

```sh
python3 -I core/runbook-tray.py render --config CONFIG --state STATE    # writes STATE/menu.json, whole or not at all
python3 -I core/runbook-tray.py act ID --config CONFIG --state STATE    # runs the entry ID, then render again
python3 -I core/runbook-tray.py act ID --row NAME [--date 2026-01-31] --config CONFIG --state STATE    # v4: for one row of the entry's group
python3 -I core/runbook-tray.py act ID --row A --row B [--date 2026-01-31] --config CONFIG --state STATE  # v5: for several rows, in one run
```

Exit codes: 0 all good · 1 something needs a look, or the check did not run · 2 config error (`menu.json` then
carries a problem menu).

## Top level

| Field | Type | Meaning |
|---|---|---|
| `version` | int | `1`; `2`, `3`, `4` or `5` when the menu uses a word of that version (all below) |
| `name` | str | the tray's name ("Runbook") |
| `epoch` | int | when it was rendered (Unix seconds) |
| `stale_after` | int | seconds after which a shell should show the menu as stale |
| `layout` | str | v2, only when `"wide"`: two columns under the one button. Absent means one column, as in v1 |
| `board` | str | v3, only when `"panel"` and the layout is wide: the shell draws the two columns in a panel of its own. Absent means inside the menu |
| `bar` | object | the menu-bar button: `symbol` (SF Symbol), `tint`, `text`, `tooltip`, `gauge` (0 to 1); in the wide layout also `left`, and in v3 `segments` (both below) |
| `items` | list | the menu, in order (below) |

### Version 2: what it adds, and when a file is written as version 2

A menu that uses none of these words is still written as `"version": 1`, exactly as before, so a shell that knows
only version 1 keeps working with a classic config. A menu that uses one of them is `"version": 2`, and a shell that
knows only version 1 must not draw it: it would run an entry that has to ask first without asking. A shell that meets
a version above the one it knows says so instead of drawing (the AppleScript shell: "This menu is newer than this
tray"). The AppleScript shell knows version 5; the Swift shell knows version 1; the drawer draws what it knows and never acts.

| Where | Word | Meaning |
|---|---|---|
| top level | `layout: "wide"` | two columns under one button. The items keep the order of the one-column menu, so a shell without columns still draws them sensibly; every status group is one `group` row that opens to its rows, so both columns fit on a screen |
| `bar` | `left` | the left side of the wide button: `title` (the left column's heading, say "Agent"), `symbol` (SF Symbol, optional), `text` (optional: the first line of the left side's own status command, at most 40 characters, `?` when it printed nothing or could not run). Drawn before the picture and the count, in one button |
| an item | `side: "left"` | it belongs in the left column. Absent means the right column. Only top-level items carry it |
| an `action` | `confirm` | ask before calling `act`: `title`, `lines` (a list of plain lines), `button` (the word on the yes button), `copy` (optional: one line the person may copy, offered with a Copy button that does not close the question). Call `act` only on yes. It travels in either layout |

### Version 3: what it adds, and when a file is written as version 3

The same rule again. A menu that uses none of these words is written as version 1 or 2, byte for byte as before
(`core/runbook-tray.golden.txt` holds the digests that prove it, and the self-test compares them). A menu that uses
one of them is `"version": 3`, and a shell that knows only version 2 must not draw it: it would run an entry that
carries a `notice`, which must only be told. All of them are written only in the wide layout, so `"layout": "classic"`
in the config is still the one word back to version 2 or lower.

| Where | Word | Fields | What a shell does |
|---|---|---|---|
| `bar` | `segments` | an ordered list of `{key, symbol, tint, text, gauge?}`. `key` is `group:<name>` (a status group with a part of the button to itself), `left` (the left side: its picture and text) or `main` (the rest of the check, with the memory gauge). `text` is that part's own count, empty when nothing needs a look; for `left` it is the left side's text | Draw the parts left to right, with a thin rule before the last. When every `tint` is `none` the picture is a template, so the menu bar inks it. The counts of the `group:` parts and of `main` add up to `bar.text`. A shell may draw the last part's text as the button's own words. If the parts cannot be drawn, draw the version 2 picture |
| an item | `kind: "note"` | `title`, `subtitle`, `symbol` (optional), `tint`, `mark` (`·`), `side` | A line to read. Never counted, never clickable, and it should not look as if it were |
| an `action` | `notice` | `title`, `lines`, `button` (default `OK`), `copy` (optional) | Choosing the entry tells this and does nothing else: never call `act`. An action carries `notice` or `confirm`, never both |
| an `action` | `offer` | `key`, `title`, `lines`, `button` (the yes word), `decline` (the no word) | Ask unasked, once for each `key`, with neither answer as the Return default, and never while the menu is open. Yes calls `act` for that entry without asking again. Either answer adds the key as a line to `STATE/offers.seen`; a key found there is never offered again |
| top level | `board: "panel"` | only in the wide layout | Draw the two columns in a panel of the shell's own. A shell that cannot build one draws the board in the menu. The AppleScript shell's panel (Dec 12, 2026) stays up, lights a row that can be chosen in its category's colour, takes the arrow keys, and shows a group's rows, a question, a notice and an offer as cards in the centre of the screen |

`bar.symbol`, `bar.tint`, `bar.text` (the whole count), `bar.gauge` and `bar.left` stay exactly as version 2 writes
them, so a shell that ignores `segments` still draws a true button.

Where they come from (config words, read only when the layout is wide; the top of `core/runbook-tray.py` says more):

- `"groups": {"A group": {"symbol": "alarm", "bar": true}}`. `symbol` is that group's picture in its one row, in the
  colour of its worst row. `bar: true` gives it a part of the button.
- `"left": {"feed": {"command": [...]}}`. A command that prints one JSON object, in place of `left.status`:
  `{"text", "state", "tint", "rows": [{"title", "detail", "symbol", "tint"}], "entries": {"<id>": {"confirm" or "notice", "offer"}}}`.
  `text` is the left part's text, `state` a few words for the tooltip, `rows` become `note` items at the top of the
  left column. `entries` says what an entry asks or tells for now. A feed may put another question or a notice in
  place of an entry's question, and may add an offer. It can never take the question away from an entry whose config
  has `confirm`: with no word from the feed, the config's own question is written. A feed that cannot be run or is
  not shaped like this gives `?` as the left text, says why in the tooltip, and leaves every entry its config's
  question. What an entry asks is decided at render (when the menu opens, after each `act`, every minute), not at the
  click, so the entry's own command must still answer sensibly when its state has just changed.
- `"board": "panel"` or `"menu"`.
- An entry's `"open_with": [...]` is the opener for that one entry (say `["/usr/bin/open", "-a", "Console"]`), and
  `{date:%Y%m%d}` in `open` is today in the form named. Neither is written into `menu.json`.

### Version 4: an entry on each row of a group

One word, written only in the wide layout, and only when the config asks. A menu without it is written exactly as
before (`core/runbook-tray.golden-v3.txt` holds the digests of version 3 from the core that first wrote it, and the
self-test compares them).

| Where | Word | Fields | What a shell does |
|---|---|---|---|
| a `group` item | `each` | `id` (an entry of this menu), `title` (the words on each row's button, "Traded today"), `date` (true when the entry takes a day), `confirm` (optional: `title`, `lines`, `button`, in which `{row}` and `{date}` stand for the row's name and the day) | Where it shows the group's rows, offer the entry on each row that is a plain row (`info`), and, when `date` is true, a second way that lets the person choose an earlier day. Ask first, with the row's name and the day filled into `confirm`, and with no answer on the Return key. On yes call `act ID --row NAME --date YYYY-MM-DD`, NAME being that row's `title`. A shell that does not show a group's rows of its own may ignore the word: the entry itself is still in the menu |

An `info` row under such a group may carry two more words, both from the entry's own facts (below):

| Where | Word | What a shell does |
|---|---|---|
| an `info` row of the group | `aside` | A few words (at most 40 characters) shown small beside the row: when that account's market closes |
| an `info` row of the group | `each: false` | The entry is not offered on this row (an account that is not opened yet). The core refuses `act --row` for it too |

`act ID --row NAME --date DAY` runs the entry's command with the words of its config's `each.args` added, `{row}`
being NAME and `{date}` the day (today when `--date` is left out). The core refuses (exit 2, nothing runs) a row the
last check did not print in that group, a day in the future, a day that is not a day, `--date` without `--row`, and
`--row` for an entry with no `each`. Config: on an entry that runs a command,
`"each": {"group": "A group", "title": "...", "args": ["--choose", "{row}", "--date", "{date}"], "confirm": {...}, "facts": {"command": [...]}}`.

`facts` is optional: a command that prints `{"rows": {"<a row's name>": {"detail": "...", "aside": "...", "offer": false}}}`.
The core lays it over the group's rows at each render: `detail` takes the place of the row's `subtitle` (what is true
of the row, where the check's own words are not), `aside` is written as the row's `aside`, and `"offer": false` as
`each: false`. Facts that cannot be run or read change nothing: the rows stay as the check printed them, and the menu
is still drawn.

### Version 5: the entry itself shows its group's rows to tick

One word, written only in the wide layout, only when the config asks, and only when the check printed the group. A
menu without it is written exactly as before (`core/runbook-tray.golden-v4.txt` holds the digests of version 4 from
the core that first wrote it, `0ec0e56`, and the self-test compares them).

| Where | Word | Fields | What a shell does |
|---|---|---|---|
| an `action` | `pick` | `group` (the group whose `each` names this entry), `title`, `lines` (a list, may be empty), `confirm` (optional: `title`, `lines`, `button`, in which `{date}` stands for the day and `{row}` for the names ticked) | When chosen, show that group's `info` rows (a family's rows among them) with a tick on each, soonest first. A row with `each: false` has no tick. Then ask first, with no answer on Return: one row ticked with the group's `each.confirm`, as that row's own buttons ask; several with this `confirm`, under the names of every row ticked. On yes call `act ID --row A --row B --date YYYY-MM-DD` once, the rows in the order shown. A shell that cannot show such a card runs the entry as before (`act ID`), so the entry's own command still answers: for "I traded today" it shows macOS's list. An entry that carries `notice` is told first, as always |

`act ID --row A --row B --date DAY` runs the entry's command once, with the words of `each.args` added once for each
row, in the order given (a row named twice is given once). Every row is checked as one row is; one that fails refuses
them all (exit 2), so nothing runs for half of them. Several `--row` for an entry whose `each` has no `pick` are
refused. Config: `"each": {..., "pick": {"title": "...", "lines": [...], "confirm": {...}}}`, or `"pick": true` for the
shell's own words, or `"pick": false` for none.

## Beside `menu.json`: `about.json`, and the tray's own entry (Dec 17, 2026)

Not a word of `menu.json`, so no version of it changes and the digests stay as they are.

- **`STATE/about.json`**, written by `render` after `menu.json`: the help card. `title`, `lines` (plain lines: what the
  button and the rows mean, the version, the config, what the tray writes on the disk and its caps, the docs), and
  `button`; with the demo in the copy also `demo` (its script) and `copy` (the line that starts it). Also `version`,
  `contract` (the newest `menu.json` version the core writes), `menu_version`, `config`, `state`, `docs` and `footprint`
  (`part`, `files`, `bytes` for each part of the state folder). A shell shows it when *About and help…* is chosen: as a
  question whose yes calls `act runbook-tray-demo` when `demo` is there, else as a notice.
- **`act runbook-tray-demo`**: the one entry id the tray keeps for itself. It runs `examples/demo/start-demo.sh
  --from-tray` as an entry runs (its output in `actions/runbook-tray-demo.log`, its last line its summary). A config may
  not use the id.

## Items (`kind`), as found in the live file

| `kind` | Fields | Draw as |
|---|---|---|
| `header` | `title` | a section heading |
| `separator` | — | a divider |
| `info` | `title`, `subtitle`, `state`, `symbol`, `tint`, `mark` | a row with a state mark; `subtitle` is the detail (today a tooltip: see the brief) |
| `group` | `title`, `subtitle`, `state`, `symbol`, `tint`, `mark`, `items`, `parts`; v4: `each` | a submenu (folded groups, families such as "Linear (12)"); carries its worst state |
| `meter` | `title`, `subtitle`, `tint`, `value` | a bar (memory, swap, processor, disk) |
| `parts` | `title`, `subtitle`, `parts` | a stacked bar of parts (memory, part by part) |
| `swatch` | `title`, `subtitle`, `light`, `dark` | a legend row with its colour in both themes |
| `spark` | `title`, `subtitle`, `tint`, `values` | a sparkline (the last hour of memory) |
| `action` | `id`, `title`, `subtitle`, `symbol`, `enabled`; v2: `side`, `confirm`; v3: `notice`, `offer`; v5: `pick` | a button; choosing it calls `act ID` (after asking, when it carries `confirm`; never, when it carries `notice`; with `pick`, the rows to tick come first) |
| `note` | v3: `title`, `subtitle`, `symbol`, `tint`, `mark`, `side` | a line to read, with its detail under it; not counted, not clickable |

States: `good`, `look`, `bad`, `off`, `unknown`. Tints are names the core chose (e.g. `blue`); a shell maps them to
its own palette in light and dark.

A `subtitle` is the whole detail. A row's detail (the check's own, or its entry's facts) is up to 4,000 characters since
Dec 22, 2026; before that it was cut at 300, with "…". An entry's last line, a feed's line and a problem's are still up to
300. A shell that cannot show it all shows what fits and gives the whole as a tooltip, in lines: a detail's parts are
joined with " · ", so one part a line, and a long part broken between words. No word is dropped or changed.

## History

| Version | Date | Change |
|---|---|---|
| 1 | 2026-12-04 | Written down from the live file; no change to the core |
| 2 | 2026-12-08 | `layout: "wide"`, `bar.left`, `side` on an item, `confirm` on an action (asked for on Dec 8: an agent's items on the left and the system's on the right under one button, the agent's state in the menu bar, and a question before a pause). Written as version 2 only when one of them is used. Subtitles are whole up to 300 characters |
| 3 | 2026-12-11 | `bar.segments`, `kind: "note"`, `notice` and `offer` on an action, `board: "panel"` (asked for on Dec 11: the menu bar in three parts, a different alert when there is nothing to pause or resume, an offer to resume after a restart, the board in a panel). Written as version 3 only when one of them is used, and only in the wide layout. Config: `groups`, `left.feed`, `board`, an entry's `open_with`, `{date:FORM}` |
| 4 | 2026-12-12 | `each` on a group, and `act ID --row NAME --date DAY` (asked for on Dec 12: the card of a group's rows offers the entry on each row). Written as version 4 only when an entry's config has `each`, and only in the wide layout |
| 5 | 2026-12-12 | `pick` on an action, and `act ID --row A --row B --date DAY` (asked for on Dec 12: the entry itself opens the same card of rows to tick, in place of macOS's own list). Written as version 5 only when an entry's `each` has `pick`, only in the wide layout, and only when the check printed the group |
| 5 | 2026-12-22 | No new word. A row's `subtitle` may be up to 4,000 characters (it was 300). A menu whose details are all shorter is written byte for byte as before. An older shell draws the longer ones and cuts what it cannot show |
| 5 | 2026-12-17 | No new word. `about.json` beside `menu.json` (the help card) and `act runbook-tray-demo` (the demo tray), both outside `menu.json` |
