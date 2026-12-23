# The AppleScript shell

`build.sh` joins `panel.applescript` to the end of `tray.applescript`, compiles it and signs the app for this Mac. The
app is `~/Applications/Runbook Tray.app` unless `--out` or `--name` says otherwise; it reads its config at every refresh, so config changes need no rebuild. A change to
`tray.applescript` needs one: quit the tray from its menu, then `sh build.sh --config FILE`, then `open -g` the app.

**The wide layout** (`"layout": "wide"`, Dec 8, 2026). A menu has one column, so the two columns are one menu item whose
view is built from plain controls (labels, buttons, pictures) laid out by hand. An entry is a button; a group is a
button that opens its rows as a menu of their own once the tray's menu has closed. Below the board, *Every row, in one
column* holds the classic menu, for the keyboard. If the board cannot be built, or is taller than the screen, the
classic menu is drawn with a row that says why. The button shows the left side's text, a thin rule, the picture, then
the count.

**Asking first.** An entry with `confirm` is asked about before `act` runs, from the menu or the board: an alert with
its lines, the yes word and Cancel, and its one line with a Copy button that does not close the alert.

**Version 3** (Dec 11, 2026). The button is drawn in parts when `menu.json` carries `bar.segments`: each part's picture
and its own count, a thin rule before the last part, and the last count as the button's own words. It is a template
picture when no part has a colour. On the board every title is a label in the system's label colour, and one button
with no title and no border lies over each whole row that can be chosen, so a click on the picture counts. An entry's
title is semibold, a group ends in a chevron, a note is plain text. An entry with `notice` is told and never run. An
entry with `offer` is asked about once for its key, after a render and never while the menu is open, with no answer
on Return; the keys answered are kept in `offers.seen` in the tray's state folder. The shell refuses version 4 and up.

**The panel** (`"board": "panel"`, Dec 12, 2026). `panel.applescript` is joined to the end of `tray.applescript` before
the source is stamped (`build.sh` and the self-test both do it). With `"board": "panel"` in a wide config the panel has
the menu-bar button: a click opens the board in a panel that stays up, a right click opens the one-column menu.

- **Colours by category.** A row that can be chosen is lit under the pointer and under the keyboard's choice with a
  wash and a ring: the left side (blue), the clocks (orange), the system's groups (aqua), this Mac (yellow), the actions
  (magenta). The set is one checked for people who see colour differently, and colour is never the only sign: a row
  that can be chosen also has its chevron or its heavier title, and the ring. A row that only tells is quiet text.
- **Keys.** Up and Down move, Left and Right change column (in a card: back, and into a family), Return chooses,
  Escape closes the card, then the board. A menu owns the keyboard; a panel does not, so each panel holds six buttons
  one point square with key equivalents.
- **Cards.** A group's rows, a question, a notice and an offer open in the centre of the screen, in the drawer's
  colours, with the board still up. An offer waits for an answer and has none on Return.
- **Each row of a group** (contract version 4). Where an entry serves a group's rows, the card gives each row two
  buttons ("Traded today", "Another date"), asks first with the row's name and the day, and calls
  `act ID --row NAME --date DAY`.
- **What a row may carry.** A few words beside it, small, at its right end (when its market closes), and no buttons
  at all where the entry is not offered (an account not opened yet). Both come from the entry's facts, through the
  core. A long card gives each row's detail fewer lines (three, then two, then one) so that it fits the screen
  without scrolling when it can; eighteen clocks fit a screen 1260 points tall with two lines each.
- **Two orders.** A card whose rows say how many days are left ("trade by Mon Dec 14, 2 days left", "trade TODAY",
  "missed") has one button, "Sort: soonest first" or "Sort: as laid out". As laid out is the order the check printed.
  Soonest first puts the rows with no date last. The last one chosen is kept in `panel.order` in the state folder.
- **Closing.** There is no event monitor (it would need a block). When a panel stops being the key window, a moment
  later the tray looks at which window is key now: its own card, the board stays; its own board, the card closes;
  anything else, both close. A click on the button within 0.3 s of that is left alone.
- **The spike** (in the author's copy only; a public copy leaves it out). `sh shells/applescript/spike/run-spike.sh` builds and opens "Runbook Tray Spike": the same code on a
  made-up config, with every step of the panel written to
  `~/Library/Application Support/Runbook Tray Spike/tray.log`.

The one word back is `"board": "menu"` in the config: no rebuild.

**The picker** (contract version 5, Dec 12, 2026). An entry that carries `pick` ("I traded today") opens, when chosen
on the board or in the one column while the panel has the button, a card of its group's rows: soonest first, each
with its state picture and a tick (none on an account not opened yet), one line of detail a row. A click on a row, or
Return on it, ticks it; the two buttons that ask are on only when something is ticked. "Traded today" or "Another
date" asks first, under the names ticked and the day, with no answer on Return; Escape or Cancel goes back with the
ticks kept. Yes calls `act ID --row A --row B --date DAY` once. One row ticked is asked with that row's own question.
Where the panel does not have the button, the entry runs as before. The word back: `"pick": false` in the config.
The shell draws version 5 and refuses version 6 and up.

**A row's whole line** (Dec 22, 2026). Every row's tooltip is its name, then its whole detail: one part a line at the
" · " joins, a part past 90 characters broken between words (`tipLines`). That holds on the board, in the cards, where
the button that covers a row carries it, and in the one-column menu, where a clock's shortened title leaves words out.
Beneath the picker's rows the row clicked, or reached with Up and Down, is shown whole, to select, with a *Copy* button.
When the rows do not fit the screen they scroll by themselves, and that part and the buttons stay in sight. In a
group's card a click on a row (or Return on it) opens the picker with that row lit and shown, and **not** ticked: reading
is not a step towards stamping. Cancel or Escape goes back to the group. The row's own two buttons ask at once, as
before, and the question for one row holds that row's whole line too. Where an entry has no `pick`, a click on a row asks
as before.

**The one-column clocks drawer.** The drawer titled "Inactivity clocks" (in the one column, and on a board drawn in
the menu) lists its rows soonest first, always: missed, today, the fewest days left, no date last. The panel's card
uses the same sort for its "Sort: soonest first". In files of version 3 and up its rows are off, so they do not light
up, and keep their state's picture in colour (macOS fades the words of a row that is off, so a coloured letter would
fade with them). Files of version 1 and 2 keep the coloured dot in the words, as before.

**About and help** (Dec 17, 2026). The menu holds *About and help…* between *Refresh now* and *Quit*, in every layout
(with the panel, it is in the one-column menu a right click opens). It shows `about.json`, which the helper writes beside
`menu.json` at each check: what the parts of the button and the board mean, the version and the contract version,
where the config and the docs are, and what the tray writes on the disk, with its caps. Its yes button is *Try the demo
tray*, which calls `act runbook-tray-demo` (the tray's one id of its own); the helper runs
`examples/demo/start-demo.sh`, which builds the demo app the first time and starts it. Without the demo in the copy, the
card only tells.

**The demo tray** ([`../../examples/demo/`](../../examples/demo/)) is the spike's successor for anyone: the same app on a
made-up config, with its own name, app and state folder, started from the package (`sh examples/demo/start-demo.sh`) or
from the help card.

**The size limit.** AppleScript refuses to compile a script past a certain size: `osacompile` says "storage error:
Internal table overflow. (-2707)". It is about the whole script, not one handler, and **not about bytes alone**. Measured
on Dec 17, 2026 on this Mac, by adding small four-line handlers to the stamped source until the compiler refused:

| What is compiled | Compiled size | Room left (small handlers) | Refused at |
|---|---|---|---|
| The app before Dec 17 (`tray` + `panel`, tests inside) | 935,140 bytes | about 23 | 949,160 bytes (last that compiled) |
| **The app now** (`tray` + `panel`, the tests moved out) | **757,724 bytes** | **about 304** | 945,628 bytes |
| The same, full-line comments left out | 663,744 bytes | about 351 | 880,836 bytes |
| The self-test's source (`tray` + `panel` + `selftest`) | 938,772 bytes | about 23 | 952,792 bytes |
| The same, full-line comments left out (what the self-test compiles) | 833,622 bytes | about 93 | 890,550 bytes |

Measured again on Dec 22, 2026, the same way, after the whole line was added:

| What is compiled | Compiled size | Room left (small handlers) | Last that compiled |
|---|---|---|---|
| **The app now** | **about 819,000 bytes** | **about 221** | 934,784 bytes |
| What the drawing test compiles | 871,988 bytes | about 34 | 889,642 bytes |
| What `build.sh --with-tests` compiles | 781,130 bytes | about 187 | 879,020 bytes |

The tests no longer fit in one script, so each of the two compiles leaves out what only the other uses, between the
marks in `selftest.applescript` (`>>> applet only`, `>>> drawing test only`).

So comments count, and so does code, each its own way. **What was done:** the self-test's and the drawing test's
handlers (`runSelfTest`, `runDrawTest`, `dumpAll`, `dumpBoard`, `savePictures`, `panelDrawTest` and their helpers, 632
lines) moved into [`selftest.applescript`](selftest.applescript), joined only by the self-test and by `build.sh
--with-tests` (the self-test's own app for `--with-applet`); those two compile it without full-line comments. A person's
app keeps its comments. **The guard:** `build.sh` refuses an app whose script compiles past 900,000 bytes, with a message
that says why, and prints the size of every build ("size  the app's script is N bytes compiled ..."); the self-test
checks the app's own source against the same limit. To measure by hand: compile `cat tray.applescript
panel.applescript`, stamped, with `osacompile -o FILE.scpt` and look at the file's size.

**The drawing test, with nothing on screen.** `osacompile -o tray.scpt STAMPED.applescript` then
`osascript tray.scpt --drawtest FOLDER REPORT`: every `menu.json` in the folder is built with no menu-bar item and no
window, every entry and board button is chosen as a click would (nothing runs, no question shows), and pictures of the
button and the board are saved beside the report. The core's self-test runs it on macOS; `RUNBOOK_TRAY_KEEP=DIR` keeps
the pictures. It is not the real menu: the menu's own chrome, its highlight, clicks inside the board and the alert are
seen only in the app.
