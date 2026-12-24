# Getting started with the Runbook Tray

*A walkthrough for someone who has a Mac, has never seen this tray, and may not write code. Written Dec 12, 2026
for version 0.5.0 of the tray. The first tray's six steps were run again as text on Dec 23, 2026, on version 0.5.3
(`python3 -I core/runbook-tray.py --version` prints yours).*

**The same ground as a procedure:** [`SOP-IT-100`](SOP-IT-100-install-the-runbook-tray.md) has numbered steps, each with
what you should see, plus what "done" looks like, how to undo it and what to do when a step fails. This page is the
friendly way in; the procedure is the one to follow when it matters.

## What it is, in five lines

1. A small item in your Mac's menu bar, at the top of the screen.
2. It runs checks that **you** choose, every minute, and shows what needs you: a green tick, an amber triangle or a red
   cross for each.
3. Under the checks it holds a few buttons that run a script of yours, or open a folder, a file or a web page.
4. It has no account, no sign-in and no server. It sends nothing anywhere. Everything it keeps is in two places on your
   Mac, listed below.
5. It changes nothing by itself. It runs only what your config file names.

## What you need

| You need | Where this comes from |
|---|---|
| A Mac | The tray is built with macOS's own tools (`osacompile`, `plutil`, `codesign`). The build script stops with a message on any other system |
| macOS version | **Not stated in the repository as a minimum.** It was built and tried on one Mac only: Apple silicon, macOS 15.4.1. The author's notes say "Not tried on another Mac or macOS version". An Intel Mac is not mentioned either way |
| Python 3 | The helper uses only Python's standard library. The minimum version is **not stated**; the author's is 3.14. See the note below |
| The folder | This repository, as a clone or an unzipped copy. **The built app points at it**, so put it where it can stay (say `~/runbook-tray`) and do not move it afterwards |
| Xcode | Not needed. Nothing is installed or downloaded |
| Homebrew | Not needed, but the build looks for its `python3` among the first places (see below) |

**About Python.** The build picks the first `python3` on your path that is not `/usr/bin/python3`, because the first
run of Apple's own `/usr/bin/python3` can open a window that offers to install developer tools. If you have no other
Python, install one the way you prefer, or name one with `--python PATH`. To see what you have, run `which python3`
in Terminal.

**Where to type commands.** Open the Terminal app (Applications, Utilities, Terminal). Lines that start with `sh`,
`python3`, `cd`, `mkdir`, `cp`, `mv` or `open` are typed there, one at a time. Press Return after each.

**What was run for this walkthrough.** The doctor, `render --print`, one `act` and `build.sh --print`, on macOS
15.4.1, with a made-up home folder so nothing real was touched. **Not run:** the build itself and the app on screen; those
parts come from the build script's own words and the READMEs, and say so. The self-test was run later (Dec 13; see
the end of this page).

## A first tray in ten minutes

This gives you a working menu with nothing in it that belongs to anyone else. You do not build the app yet; you
check the menu as text first, which is the safe way to try any change.

**1. Go to the folder.** Replace the path with wherever you put it.

```sh
cd ~/runbook-tray
```

**2. Make a try-out folder in your home folder and copy the three example files into it.** Keep your own scripts out
of Desktop, Documents, Downloads and iCloud Drive: macOS asks permission before a program touches those, and a menu
that runs every minute should not raise a prompt.

```sh
mkdir -p ~/Runbook-Tray-Try
cp examples/first-tray.config.json examples/first-tray-status.sh examples/first-tray-hello.sh ~/Runbook-Tray-Try/
```

**3. Run the doctor.** It checks your config and says what the tray would run. It runs nothing itself.

```sh
python3 -I core/runbook-tray.py doctor --config ~/Runbook-Tray-Try/first-tray.config.json
```

What it printed when this was tried (the made-up home folder is shown as `~`; yours will show your own):

```text
config   ~/Runbook-Tray-Try/first-tray.config.json   (only you can write it)
name     My first tray
PATH     /opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin   (what the commands below are given)
status   /bin/sh ~/Runbook-Tray-Try/first-tray-status.sh   [found; up to 20 s]
layout   classic   (one column, as before)
entry    open-folder: "Open the try-out folder" opens ~/Runbook-Tray-Try   [there]
entry    say-hello: "Run the hello script" runs /bin/sh ~/Runbook-Tray-Try/first-tray-hello.sh   [found; up to 30 s]
entry    open-help: "Open Apple's Mac help" opens https://support.apple.com/guide/mac-help/welcome/mac   [an address]
doctor: the config is usable
```

The last line is the one that matters. "found" means the file is there and can run.

**4. See the menu as text.** `render` runs your status command and writes the menu file. `--print` also shows it.
The `--state` folder is a scratch folder for this test; the real app keeps its own.

```sh
python3 -I core/runbook-tray.py render --config ~/Runbook-Tray-Try/first-tray.config.json --state ~/Runbook-Tray-Try/state --print
```

```text
[checklist]    My first tray: all good, checked 19:41:34
  ✓ All good  ·  checked 19:41:34
  YOUR MAC
  ✓ Free disk space  ·  998 GB free, 44% used
  ✓ Today  ·  Saturday 12 December 2026
  – Tip: after you edit the config, choose Refresh now  ·  A grey dash is a note. It is shown and never counted.
  ────────────────────
  ▸ Open the try-out folder
  ▸ Run the hello script
  ▸ Open Apple's Mac help
```

Your free-space figure and date will differ. The real menu adds three more lines at the bottom, *Refresh now*,
*About and help…* and *Quit*, which the app draws itself.

That is the whole first tray: one **group** ("Your Mac") with three rows, one **note** (the grey dash row, a row the
tray shows and never counts), and three **entries** (the buttons). `[checklist]` is the picture the menu-bar button
wears.

**5. Try one button without the app.** `act` does what clicking that entry would do. This one runs the harmless
hello script.

```sh
python3 -I core/runbook-tray.py act say-hello --config ~/Runbook-Tray-Try/first-tray.config.json --state ~/Runbook-Tray-Try/state
```

```text
say-hello: exit 0 · It ran at 19:41:38 and changed nothing.
```

The two "open" entries are not tried this way, because they would open a folder and a web page on your screen.

**6. Ask the build what it would do, writing nothing.**

```sh
sh shells/applescript/build.sh --config ~/Runbook-Tray-Try/first-tray.config.json --print
```

It runs the doctor again, then prints where the app would go, which Python and helper it would use, how often it
would check and where its files would live, and ends with `build: printed only; nothing was written`. If it says
`no python3 found other than /usr/bin/python3`, see "About Python" above.

## Building the app and starting it

```sh
sh shells/applescript/build.sh --config ~/Runbook-Tray-Try/first-tray.config.json
open -g ~/Applications/"Runbook Tray.app"
```

An item appears in the menu bar. There is no window and no Dock icon.

- **The app** is `~/Applications/Runbook Tray.app`. It is signed "ad hoc", for your Mac only, and is not notarised.
  Do not copy the app to another Mac: build it there from this folder.
- **Its files** are in `~/Library/Application Support/Runbook Tray/`, readable by you alone: `menu.json` (what it
  draws), `status.json` (the last check), `tray.log` (its own notes), `actions/` (each entry's last output),
  `last-build.*` (what the last build compiled), `previous-builds/` (any earlier app), and, if you switch on the
  Mac's own section, `history.json` and `days/`.
- **Your config is read at every refresh.** Changing it needs no rebuild. Changing the app's own source (not something
  you need to do) does.
- **The build refuses while the app is running**, and says so. Quit it from its menu first. An app already in that
  place is moved aside into `previous-builds/`, never deleted.
- **It adds nothing to Login Items.** To have it start when you log in: System Settings, General, Login Items, then
  the plus button under *Open at Login*, and choose the app. That is your choice, not the script's.
- **Options.** `--name "My Other Tray"` (the app and its files take that name, so you can have two trays),
  `--every 120` (check every two minutes; 15 seconds is the least), `--python PATH`, `--out DIR`, `--state DIR`.

### Stopping it, and removing it completely

**Stop:** click the menu-bar item, then **Quit Runbook Tray** at the bottom of the menu.

**Remove it completely:** quit it first, then move these to the Bin. The commands use `mv` so you can still change
your mind.

```sh
mv ~/Applications/"Runbook Tray.app" ~/.Trash/
mv ~/Library/Application\ Support/"Runbook Tray" ~/.Trash/
```

Then, if you used them: remove *Runbook Tray* from System Settings, General, Login Items; move `~/Runbook-Tray-Try` to
the Bin; and last, move the `runbook-tray` folder itself. Nothing else was installed, so nothing else is left.

## The two layouts and the panel

*To feel where this is going, open `shells/drawer/demo/index.html` in a browser: the drawer, a desktop app still to
come, with this first tray in it. It only reads, and its buttons say what they would run.*

The config says `"layout": "classic"` (the default) or `"layout": "wide"`.

**Classic** is one column, an ordinary Mac menu. Click the menu-bar item and you see, top to bottom: the result line
("All good" or "2 need a look: ..."), your groups and their rows, a divider, your entries, then *Refresh now* and
*Quit*. It works with the arrow keys and Return, as any menu does.

**Wide** is two columns under the one button. What you name goes on the **left** (a title, a picture, some groups, some
entries); everything else goes on the right. Each group is one row that opens to show its rows. Below the columns,
*Every row, in one column* holds the classic menu, for the keyboard. The button can show the left side's short text
first, then a picture, then a count.

**The panel** is `"board": "panel"` in a wide config. A click on the button opens the two columns in a panel that
**stays open** until you click outside, press Escape, or click the button again. A right click on the button opens the
one-column menu instead. In the panel, a row you can choose is lit under the pointer and under the keyboard's choice,
in a colour for its kind. Colour is never the only sign: a row you can choose also has a ring and a chevron or a
heavier title. One word takes you back: `"board": "menu"`.

### What each kind of row is, and what a click does

| You see | It is | A click does |
|---|---|---|
| a tick, triangle, octagon, dash or question mark, then a name and a line | a **row** from your status command | nothing. Hover for the whole line when it is cut short |
| a row with a count ("Linear (8)"), or a group's name | a **group** or a **family** | opens its rows. In the panel they open as a card in the middle of the screen |
| an entry (a button) | an **entry** | runs your script, or opens the folder, file or page. The last line it printed shows under it |
| an entry whose click opens a window first | an entry that **asks first** | shows its lines and your yes word, and runs only on yes. Some questions also hold one line you can copy |
| plain text | a **note** | nothing. It is only to read |
| a window that appears by itself, once | an **offer** | asks once, unasked, and never while the menu is open. Return is not an answer. Your answer is remembered |
| an entry that only tells you something | a **notice** | shows its words and runs nothing |
| a bar or a small graph | the Mac's own section (memory, swap, processor, disk) | nothing; it is for looking |

The state marks: **green tick** good; **amber triangle** needs a look; **red octagon** bad; **grey dash** off (not
running and not expected to be); **grey question mark** unknown (the check cannot tell from where it runs). Off and
unknown rows are shown and never counted. The shape carries the state as well as the colour.

The menu-bar picture is plain when all is good, and turns amber or red with a count when something needs a look.

### Keyboard

- In a menu: Up and Down, Return to choose, Escape to close.
- In the panel: Up and Down move; Left and Right change column (inside a card: back, and into a family); Return
  chooses; Escape closes the card, then the panel.
- In a card with rows to tick: a click on a row, or Return on a row the arrow keys have lit, ticks it. The row's whole
  line is shown beneath the list, to select or copy.
- In a group's card where each row has buttons of its own: a click on the row itself opens the card to tick, with that
  row shown and not ticked.
- In an asking window: Return is not an answer for the careful kinds (the ones that change something). Click the
  yes word.

Notices, offers and the card of rows to tick come from a wide config with a **feed**: a small script of your own that
tells the tray more. They are explained in `CONTRACT.md`. You can leave them alone; the first tray does not use them.

## Making it yours

You change one file, your config, and sometimes one script.

### Your own status command

The status command is a program (a shell script, a Python script, anything) that prints **one JSON object** and
nothing else. `CONTRACT.md` and the top of `core/runbook-tray.py` describe it. The smallest valid one:

```json
{"rows": [{"name": "Backup", "state": "good"}]}
```

Each row needs a `name` and a `state`: `good`, `look`, `bad`, `off` or `unknown`. Useful extras: `"detail"` (words,
kept whole up to 4,000 characters; join its parts with " · " and the tooltip gives each a line), `"group"` (rows with the same group sit together), `"counted": false` (shown, never raises the
mark), `"family"` (rows of one group with the same family fold into one submenu), and `"when"` at the top level. A row
with a state the tray does not know is shown as "look" with a note saying so.

The tray runs your command every minute and stops it after `timeout_seconds` (1 to 600, default 30), so keep it quick.
If it fails, or prints something that is not JSON, the menu says so and gives the reason. The example,
`examples/first-tray-status.sh`, is about twenty lines: copy it and change the rows. `core/status.example.py` is a
Python one that reads macOS's list of scheduled jobs.

### Commands are lists of words

In the config, a command is a **list**, not a line, and its first word must be a full path (a start of `~/` is
allowed):

```json
"command": ["/bin/sh", "~/Runbook-Tray-Try/first-tray-hello.sh"]
```

The words never pass through a shell, so quotes and pipes do nothing there. Put the logic in a script and name the
script. A command gets a small, clean environment: your `HOME`, the config's `PATH` and your account name.

### Entries

Each entry has a lower-case `id` (letters, digits and hyphens), a `title`, and **exactly one** of `command` or `open`:

- `"command": [...]` runs it. Add `"timeout_seconds"` (default 300), `"summary": "first-line"` or `"last-line"` (which
  line shows under the entry), and `"ok_exit_codes": [0, 2]` if some non-zero exits are fine.
- `"open": "..."` opens a folder, a file or an address with macOS's `open`. In a path, `{date}` is today as
  `2026-12-12` and `{date:%Y%m%d}` is today in the form you give (`20261212`). `"open_with": ["/usr/bin/open", "-a",
  "Console"]` picks another program for that one entry.
- `"confirm": {"title": "...", "lines": ["..."], "button": "Run it", "copy": "one line to copy"}` makes it ask first.
- `"symbol": "pause.circle"` gives it a picture (the name of an SF Symbol).
- `{"separator": true}` is a divider.

### Groups, the left side, and the bar (wide layout)

```json
"layout": "wide",
"board": "panel",
"left":   {"title": "Your Mac", "symbol": "desktopcomputer", "groups": ["Your Mac"]},
"groups": {"Your Mac": {"symbol": "gauge", "bar": true}}
```

`left.groups` puts those status groups in the left column. `groups` gives one group its own picture, and `"bar":
true` gives it **its own part of the menu-bar button**, with its own count. Add `"side": "left"` to an entry to put
it in the left column. `"layout": "classic"` is the one word back.

Other config words: `"machine": true` adds the Mac's own section (memory, swap, processor, disk and the apps holding
the most memory; it reads `sysctl`, `vm_stat`, `top` and `ps`, names apps only, and keeps six hours of samples plus
one line a minute in `days/<date>.csv`, the newest 366 days of them). `"stale_after_seconds"` says when the menu looks old.
`"status": {"fold": ["Group name"]}` folds a long group into a submenu.

### A row with its own buttons

An entry can be offered on **each row of one group** (wide layout, shown in the panel's card). It asks first, naming
the row, then runs your command once with the row's name added. This smallest form was proven with the doctor,
`render --print` and `act ... --row` on a wide version of the first tray:

```json
{"id": "say-hello", "title": "Run the hello script",
 "command": ["/bin/sh", "~/Runbook-Tray-Try/first-tray-hello.sh"],
 "each": {"group": "Your Mac", "title": "Say hello", "args": ["{row}"],
          "confirm": {"title": "Say hello about {row}?", "lines": ["It changes nothing."], "button": "Say hello"}}}
```

`args` must hold `{row}`; `{date}` stands for the day. The tray adds only a row name the last check printed in that
group, and a day that is not in the future, so nothing else reaches your command. The panel's card drawing of these
buttons was not seen on a screen for this walkthrough.

Always check a change before you rely on it: run the **doctor** (it names the line it dislikes), then `render
--print`.

## How the author uses it

Said in general words, so you can see what the tray is for.

- **A daily machine check.** One script looks at the Mac (disk, backups, scheduled jobs, a few services) and prints
  rows; the tray shows them as ticks.
- **A clock for each account that must be used within a number of days.** Some accounts close when they sit idle too
  long. Each one is a row that says how many days are left, soonest first, with a button that stamps the day it was
  used. [The inactivity clock](INACTIVITY-CLOCK.md) says how it works and gives you a small one to make.
- **A pause button for a scheduled job, which asks first.** One entry stops a job that runs on a timer, after a
  question that says exactly what it will and will not do. A second one puts it back.
- **A usage meter.** One line on the button, and a page, saying how much of an allowance the day's runs have used.

None of that is in the tray itself. Each is a script of the author's own, and the tray only asks for it. Those
scripts are not part of the tray: a public copy does not carry them, and your first tray does not need them.

## When something looks wrong

Look in this order: the **doctor**, then `tray.log` and `status.json` in the state folder, then
`actions/<entry id>.log` for a button that did not do what you expected.

| You see | Likely cause, and what to do |
|---|---|
| The menu says the status command did not print JSON | Run the command yourself in Terminal (`sh ~/Runbook-Tray-Try/first-tray-status.sh`) and read what it prints. It must be one JSON object, nothing else |
| The doctor says `NOT FOUND` or `its script is NOT FOUND` | A path in the config is wrong, or its first word is not a full path. Fix it and run the doctor again. Real example: `status   /bin/sh ~/Runbook-Tray-Try/nope.sh   [its script is NOT FOUND: ...; up to 20 s]`, then `doctor: 1 command(s) cannot be run as written` |
| `can be written by other accounts on this machine; run chmod go-w on it, then try again` | The config, or the folder it sits in, can be written by other accounts. Run `chmod go-w` on that file or folder. The tray refuses such a config on purpose. Real example from a folder made world-writable |
| `the config has no entry '...'` | A typo in an entry's `id` |
| "The status command stopped after N s without finishing" | The command is too slow. Make it faster, or raise `timeout_seconds` |
| A permission window from macOS appears again and again | The status command touches Desktop, Documents, Downloads or iCloud Drive. Move your scripts out of those folders |
| "This menu is newer than this tray" | The app was built before the helper was updated. Quit, build again, start again |
| The build says the app is running (exit 3) | Quit the tray from its own menu, then build again |
| The build says `osacompile refused the source` ("Internal table overflow") | The AppleScript source is at the compiler's size limit (`shells/applescript/README.md`, "The size limit"). This is for whoever changes that source, not for a user |
| It worked, then I moved the folder | The app remembers where the helper is. Build again from the new place |

The core's own proof, which needs nothing of yours (it uses a made-up home and a temporary folder):

```sh
sh core/runbook-tray.selftest.sh
```

On a Mac it also compiles the app's source and runs a drawing test with nothing on screen, and takes a few minutes.
In the author's copy, which also checks the scripts of the author's own setup, it ran 794 checks; in a public copy,
which leaves those out and says so in one line, it ran 598. Both passed, on Dec 22, 2026 (version 0.5.3), on macOS
15.4.1.

## Glossary

- **Tray**: the item in the menu bar and the menu or panel it opens.
- **Core**: `core/runbook-tray.py`. It reads your config, runs your checks, and decides every word and colour.
- **Shell**: the part that only draws what the core decided. Today's is the AppleScript shell.
- **Config**: your JSON file. It names your status command and your entries.
- **Status command**: your program that prints the rows.
- **Row**: one line of the check: a name, a state and a detail.
- **State**: `good`, `look`, `bad`, `off` or `unknown`.
- **Group**: rows that share a `group` name. A **family** folds some rows of one group into one submenu.
- **Entry**: a button in your config that runs a command or opens something.
- **Note**: a line to read that is never counted and never clicked.
- **Notice**: an entry that only tells you something when chosen.
- **Offer**: a question the tray asks once, by itself, from a feed.
- **Feed**: a small script of yours that tells the wide tray more (a text for the button, lines to read, what an entry should ask).
- **Doctor**: `runbook-tray.py doctor`; it checks the config and runs nothing.
- **Render**: running the status command and writing the menu file.
- **Act**: doing one entry, as a click would.
- **`menu.json`**: the file the core writes and the shell draws. Its format is in `CONTRACT.md`.
- **State folder**: `~/Library/Application Support/Runbook Tray/`, where the app keeps its few files.
- **Panel (board)**: the two columns drawn in a window that stays open.
- **SF Symbol**: one of Apple's built-in pictures, named like `pause.circle`.
- **Ad hoc signed**: signed for this Mac only, which is what a locally built app needs to start on Apple silicon.
