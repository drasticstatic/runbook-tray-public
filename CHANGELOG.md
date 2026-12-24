# Changelog

Every version of the Runbook Tray, newest first. Each one is a pass of work: what it brought, in a sentence or two,
then the details. A version's date is the day its pass reached the author's main line.

## What this changelog covers, and what it does not

- **It covers** the tray itself: the core (`core/runbook-tray.py`), the app's source and its build, the contract
  (`menu.json` and `act`), the drawer, the examples, the walkthrough and the procedure.
- **It does not cover** the author's own scripts and settings, which the tray only runs and which never travel here,
  and it is not a manual: the walkthrough and the procedure are that.

## How versions are numbered

`0.<contract>.<n>`. The middle number is the newest `menu.json` version the core can write
([`CONTRACT.md`](CONTRACT.md)); the last counts the passes since, which leave the contract alone. It starts at 0
because the tray is promised to no one yet. `python3 -I core/runbook-tray.py --version` prints it.

The tray had no version numbers until 0.5.0. **The versions before it were given afterwards, on Dec 14, 2026,** one for
each pass, by the rule above. 0.5.0 was published before that, so it gathers the three passes that led to the first
public copy.

## Where each version's files are

| Versions | In this repository |
|---|---|
| 0.5.0 and later | The source, at the tag `vX.Y.Z`, and a zip on that version's [release](https://github.com/drasticstatic/runbook-tray-public/releases) |
| 0.0.1 to 0.4.0 | **Notes only.** Their source was never published in this repository, and will not be. Each one's tag holds a single file with its notes |

## What the tray can do today (0.5.3)

- **One column** (`"layout": "classic"`, the default): an ordinary Mac menu with the result line, your groups and their
  rows, your entries, *Refresh now* and *Quit*.
- **Two columns under one button** (`"layout": "wide"`), and **a panel** (`"board": "panel"`) that stays open, with a
  colour for each kind of row under the pointer and the keys, and cards in the middle of the screen.
- **The button in parts**, a group with its own part of the menu-bar button and its own count.
- **Entries that ask first** (`confirm`), **only tell** (`notice`) or **offer once** (`offer`), and **notes**, lines
  that are never counted.
- **An entry on each row of a group** (`each`) and **one card to tick several rows** (`pick`).
- **This Mac's own section** (`"machine": true`): memory, swap, processor, disk, the last hour of memory.
- **The drawer**, a web page drawn from the same `menu.json`, read only: [try it with the first tray](shells/drawer/demo/index.html).
- **About and help…** in the menu: what each part means, the version, where the config and the docs are, and what the
  tray writes on the disk.
- **The demo tray** (`sh examples/demo/start-demo.sh`, or *Try the demo tray* in the help card): made-up rows and every
  part of the panel, in an app and folders of its own.

---

## v0.5.3 · 2026-12-22 · Current

**A row's whole line can be read.** The contract is still version 5, with no new word.

- **No more "…" in the middle of a detail:** the core cut every row's detail at 300 characters, before the app saw it.
  It keeps up to 4,000 now.
- **Tooltips in lines:** a row's tooltip is its name and its whole detail, one part a line at the " · " joins, a long
  part broken near 90 characters. On the board, in the cards and in the one-column menu.
- **The card to tick shows a line whole:** beneath the rows, the row you clicked or moved to, to select, with a *Copy*
  button. When there are more rows than the screen holds, the rows scroll and the rest stays in sight.
- **A click on a row of a group's card** opens that card with the row shown and nothing ticked. It used to ask at once;
  the row's own two buttons still do. The question for one row shows its whole line.
- **For whoever changes the source:** the app's script compiles to about 820 KB. The two tests that draw the app are
  compiled apart now, each without the other's code.
- **Dec 23, the inactivity clock on weekends and holidays:** its walkthrough
  ([`walkthroughs/INACTIVITY-CLOCK.md`](walkthroughs/INACTIVITY-CLOCK.md)) now says it as one rule: the clock never names a
  day you cannot trade on. Weekends it has stepped back from since its first version, on Dec 21. New is that a holiday
  the exchange lists counts as closed even when the market trades for part of that day, because those trades carry the
  next session's date. CME Group publishes the days; you type them into the clock's `closed` list, and renew it every year.
- **Dec 23, the inactivity clock on days that close early:** the walkthrough's small clock takes a `short` list beside
  `closed`. It names the full session before a short day, and shows the short day itself only as the last chance.
- **Where those rules live:** in the walkthrough and its small clock, not in the tray. The core and the app did not change
  for them and know no calendar: they show the days your own check counts. The clocks on the author's Mac follow the
  same rules in the author's own check, which is not in this package. The demo counts plain days, and its page now
  says so.
- **Dec 23, a picture of the tray on the page:** the demo tray, open, near the top, and a card with it for a link's
  preview. Both are drawn from the demo's made-up rows; neither is a photograph of a screen.
- **Dec 23, a guide and this changelog as pages** (after the release, so they are in this repository and not in the 0.5.3
  zip): [`guide.html`](guide.html) and [`changelog.html`](changelog.html), both linked from the front page. A script makes
  them from [`walkthroughs/GETTING-STARTED.md`](walkthroughs/GETTING-STARTED.md) and from this file, which stay the
  originals. The walkthrough's line on day files now says that the newest 366 are kept, as they have been since 0.5.2.

## v0.5.2 · 2026-12-17 · Published

**A help card, a demo tray, room in the app's source, and a tray that stays small on any Mac.** The contract is still
version 5: what is new sits beside `menu.json`, not in it.

- **About and help…** in the menu: what the button's parts and the rows mean, the version and the contract version,
  where your config and the docs are, and what the tray writes on your disk, with its caps. Its yes is *Try the demo
  tray*. The helper writes its words into `about.json`, beside `menu.json`.
- **The demo tray** (`examples/demo/`): made-up rows and every part of the panel (a group with its own part of the
  button, rows to tick, a question, a notice, an offer, lines to read, a family), in an app, a state folder and a folder
  of its own. It never touches your own tray. Start it from the package with `sh examples/demo/start-demo.sh`, or from
  the help card.
- **What the tray writes stays small:** the day files keep the newest 366, the log turns over at 256 KB, and the build
  keeps five earlier apps. The README's *Footprint* has the numbers.
- **Room in the app's source:** the self-test's and the drawing test's code (632 lines) moved into
  `shells/applescript/selftest.applescript`, joined only for the tests. The app's script compiles to about 760 KB, far
  from where the compiler stops (about 945 KB, measured); the build refuses past 900 KB and says why.
- **Temp folders:** the build and `make-demo.py` remove theirs after a finished run, and say so.
- **Dec 21, a walkthrough of the inactivity clock** (words only, after the release, so it is in this repository and not in the 0.5.2 zip):
  [`walkthroughs/INACTIVITY-CLOCK.md`](walkthroughs/INACTIVITY-CLOCK.md), how the author's clock for trading accounts
  that close when they sit idle works, with a small one to make yourself.

## v0.5.1 · 2026-12-14 · Published

**A truer page, a drawer you can try, and every version written down.** Nothing in the tray's behaviour changed; the
contract is still version 5.

- **The page:** rewritten in plain sentences, with one first step. The author's screen recording is in its first
  screen as a still kept in this repository, so the page asks nothing of YouTube until you choose to watch.
- **The first tray, drawn as its panel looks:** the button, the board with its two columns and the colours under the
  pointer, from the example config only, moving gently unless your system asks for less motion.
- **The drawer, to try:** `shells/drawer/demo/` is the drawer with the first tray's menu, rendered once at a fixed
  time. Its buttons say what they would run, and run nothing. It works from the page and from the unzipped package.
- **The drawer, general:** an empty tab says how to fill it; a demo can say what each button would run.
- **This changelog:** every pass since the first design has a version and an entry, in the shape above.

## v0.5.0 · 2026-12-13 · Published, the first public copy

**One card to tick several rows, a walkthrough for a new Mac, and the first public copy.** Contract version 5. The
first version with a number of its own and a zip.

- **Dec 12, the picker:** an entry whose `each` has `pick` opens a card of its group's rows, soonest first, each with a
  tick; a click or Return ticks a row; one question for all of them, and one `act ID --row A --row B --date DAY`.
- **Dec 12, soonest first:** the one-column drawer of rows with days left is always soonest first, and keeps its
  colours.
- **Dec 12, the walkthrough:** `walkthroughs/GETTING-STARTED.md` and the first tray example, which holds nothing of
  anyone's.
- **Dec 13, the first public copy:** this repository, the procedure (`SOP-IT-100`), the page, the MIT licence, a
  version number (`--version`) and a zip of exactly these files. Self-test: 562 checks in a public copy.

## v0.4.0 · 2026-12-12 · Notes only

**The panel.** Contract version 4.

- **The board in a panel of its own** (`"board": "panel"`): it stays open until a click outside, Escape or a second
  click on the button; a row that can be chosen is lit in its kind's colour under the pointer and the keys; a group's
  rows, a question, a notice and an offer are cards in the middle of the screen.
- **An entry on each row of a group** (`each`): every row gets its own buttons, which ask first, naming the row and
  the day, then call `act ID --row NAME --date DAY`.
- **What is known of each row** (`facts`): a few words beside a row, and no buttons on a row the entry is not for.
- **Two orders** for a card of rows with days left: as the check printed them, or soonest first, remembered.
- **Quiet rows:** in the one-column menu a row that only tells is no longer lit as if it could be chosen.

## v0.3.0 · 2026-12-11 · Notes only

**The button in parts, and lines that only tell.** Contract version 3.

- **The button in parts** (`bar.segments`): a group with `"bar": true` gets its own picture and count on the button.
- **Notes** (`kind: "note"`): lines to read, never counted, never clickable.
- **A notice in place of a question, and an offer** (from a feed): an entry may only tell; an offer is asked once,
  unasked, with no answer on Return.
- **Titles that read on a dark menu**, and whole rows that take the click.
- **An entry's own opener** (`open_with`) and today's date in any form (`{date:%Y%m%d}`).
- **Proof that old configs are untouched:** digests of the menus earlier versions wrote, compared on every self-test.

## v0.2.0 · 2026-12-11 · Notes only

**Two columns under one button, and a question before an entry runs.** Contract version 2. Built on Dec 8.

- **The wide layout** (`"layout": "wide"`): what the config names on the left, the rest on the right; the button shows
  the left side's short text before the picture and the count. `"classic"` is the one word back.
- **A question first** (`confirm`): a title, a few lines, the yes word, and one line to copy.
- **Whole lines:** an entry's last line is kept up to 300 characters.
- **A drawing test** that builds every menu with nothing on screen.

## v0.1.8 · 2026-12-08 · Notes only

**An entry's own picture.** `"symbol"` on an entry names an SF Symbol, say a pause sign, in place of the play sign.

## v0.1.7 · 2026-12-05 · Notes only

**Tooltips, counts and the drawer from the menu.** A trimmed detail is whole in its tooltip; section headings carry a
count; a row with a deadline wears a dot in its state's colour. "Open the drawer" from the menu, and a timeline of
deadlines in the drawer.

## v0.1.6 · 2026-12-04 · Notes only

**A repository of its own, the contract written down, and the drawer's first page.**

- **Its own repository**, with its history; `menu.json` and `act ID` written down as the contract, version 1.
- **Row details as subtitles** in the menu, and deadlines in the titles of a group of them.
- **The drawer:** a web page drawn from `menu.json`, with six tabs and a side pane, light and dark, read only.

## v0.1.5 · 2026-11-17 · Notes only

**Fixtures for other shells.** The self-test can write its made-up menus for another shell's own tests, and run that
shell's self-test on them.

## v0.1.4 · 2026-11-16 · Notes only

**Families, and a changelog.** Rows of one group with the same `family` fold one level further in, as `Name (n)`. A
changelog written back from the history, and a proposed design for shells on macOS, Windows and Linux around the same
core.

## v0.1.3 · 2026-11-13 · Notes only

**Groups that fold, rows that are not counted, and *unknown*.** `"fold"` puts a group's rows in a submenu under one row
with their worst state; `"counted": false` shows a row without raising the mark; a fifth state, `unknown`, for what a
check cannot tell from where it runs.

## v0.1.2 · 2026-11-13 · Notes only

**Memory part by part, and a record of each day.** Memory split into its parts with the kernel's own pressure level,
in three hues checked for colour-blind readers; one line a minute kept for each day. Not added, on purpose: a button
that "frees" memory.

## v0.1.1 · 2026-11-13 · Notes only

**Notes for the next editor:** what to know before editing the app's AppleScript source.

## v0.1.0 · 2026-11-13 · Notes only

**Built, with nothing installed.** The first working tray: an AppleScript app in the menu bar that draws what a Python
helper (standard library only) decides. A mark for each scheduled job, your own checks, the Mac's meters, the last
hour of memory, and entries that run a script or open a page. Built with `osacompile`, `plutil` and `codesign`; it starts
nothing and adds nothing to Login Items. The doctor checks a config and runs nothing. Self-test: 182 checks.

## v0.0.1 · 2026-11-12 · Notes only

**Designed, not built.** A sketch of a menu-bar item with a mark for each scheduled job and a few buttons, the
Shortcuts route as another way, and a Windows counterpart for later. No code.
