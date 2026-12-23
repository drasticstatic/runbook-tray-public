---
id: IT-100
title: "Install, check and remove the Runbook Tray on a Mac"
status: draft
department: IT
owner: whoever uses the tray on that Mac
supersedes: []
supersededBy: ""
tags: [runbook-tray, macos, menu-bar, install]
---

# SOP-IT-100 · Install, check and remove the Runbook Tray on a Mac

![SOP](https://img.shields.io/badge/SOP-IT--100-800020?style=flat-square)
![Status](https://img.shields.io/badge/Status-draft-5c1a2b?style=flat-square)
![Changed](https://img.shields.io/badge/Changed-2026--12--14-1a1a2e?style=flat-square)
![For](https://img.shields.io/badge/For-Anyone_with_a_Mac-64748b?style=flat-square)

**Department:** IT · **ID:** 100 · **Status:** draft · **Owner:** whoever uses the tray on that Mac · **Last changed:** 2026-12-22 · **For version:** 0.5.3

> The friendly way in is [`GETTING-STARTED.md`](GETTING-STARTED.md): what the tray is, what each row means, how to
> make it yours. This page is the same ground as steps you can check one by one, with how to undo them and what to do
> when one fails. It has no account, no sign-in and no server, and it sends nothing anywhere.

## <img src="../assets/icons/compass.svg" width="24" height="24" alt=""> Purpose

Put the Runbook Tray on one Mac, prove it works before it is built, start it, and be able to take it off again
completely, with every step checked as you go.

## <img src="../assets/icons/map.svg" width="24" height="24" alt=""> Scope

- **In:** one Mac, one person's account, the first tray from `examples/` (nothing in it belongs to anyone), the build
  into `~/Applications`, starting it, stopping it, removing it.
- **Out:** writing your own status command and entries (see `GETTING-STARTED.md`, "Making it yours", and
  `CONTRACT.md`), the wide layout and the panel, starting it at login (a choice in System Settings, below), any other
  Mac. The app is built for the Mac it is built on and is never copied to another one.

## <img src="../assets/icons/users.svg" width="24" height="24" alt=""> Roles

| Role | Does |
|---|---|
| The person who will use the tray | Every step, in Terminal, in their own account. No administrator password is asked for at any step |

## <img src="../assets/icons/list-checks.svg" width="24" height="24" alt=""> Prerequisites

Check each before step 1. If one is not true, stop here.

| # | Must be true | How to check it | You should see |
|---|---|---|---|
| P1 | A Mac running macOS. It was built and tried on Apple silicon with macOS 15.4.1 only; no minimum version is stated | Apple menu, About This Mac | A macOS version |
| P2 | The tray's folder, unzipped or cloned, in a place where it can stay. This page uses `~/runbook-tray`. **The built app remembers where the folder is**, so do not move it afterwards | `ls ~/runbook-tray` | `CONTRACT.md`, `README.md`, `core`, `examples`, `shells`, `walkthroughs` among the names |
| P3 | A Python 3 that is not Apple's `/usr/bin/python3` (its first run can open a window offering developer tools), or the path of one to name with `--python` | `which python3` | A path such as `/opt/homebrew/bin/python3`. If it says `/usr/bin/python3` or nothing, install a Python 3 the way you prefer, or name one with `--python PATH` in steps 9 and 10 |
| P4 | Terminal is open (Applications, Utilities, Terminal) | | A prompt |
| P5 | Your own scripts and this try-out stay out of Desktop, Documents, Downloads and iCloud Drive, which macOS guards with a permission prompt | | |

Nothing in these steps is downloaded or installed. Xcode is not needed.

## <img src="../assets/icons/workflow.svg" width="24" height="24" alt=""> How it works

```mermaid
flowchart LR
  F[The folder<br/>~/runbook-tray] --> D[doctor<br/>checks the config<br/>runs nothing]
  D --> R[render --print<br/>the menu as text]
  R --> P[build --print<br/>writes nothing]
  P --> B[build<br/>the app in ~/Applications]
  B --> O[open<br/>an item in the menu bar]
  O -.->|undo| U[Quit, then two folders<br/>moved to the Bin]
```

The core (`core/runbook-tray.py`) reads your config, runs your status command and decides every word and colour; the
app only draws what it wrote. So everything up to step 9 can be checked as text, with nothing on screen.

## <img src="../assets/icons/list-checks.svg" width="24" height="24" alt=""> Steps

Type each line in Terminal and press Return. After each step, compare with *You should see*. If it differs, go to
[When a step fails](#-when-a-step-fails) before going on.

**Part A: the folder**

1. Go to the folder: `cd ~/runbook-tray`
   *You should see:* no output, and the prompt now ends in `runbook-tray`.
2. Ask the tray its version: `python3 -I core/runbook-tray.py --version`
   *You should see:* `runbook-tray 0.5.3` (or the version the package's name carries).

**Part B: the first tray, as text (nothing is built, nothing appears on screen)**

3. Make a try-out folder and copy the three example files into it:
   `mkdir -p ~/Runbook-Tray-Try && cp examples/first-tray.config.json examples/first-tray-status.sh examples/first-tray-hello.sh ~/Runbook-Tray-Try/`
   *You should see:* no output. `ls ~/Runbook-Tray-Try` lists the three files.
4. Make sure only you can write the config and its folder (the tray refuses a config anyone else could change):
   `chmod go-w ~/Runbook-Tray-Try ~/Runbook-Tray-Try/first-tray.config.json`
   *You should see:* no output.
5. Run the doctor. It checks the config and says what the tray would run; it runs nothing itself:
   `python3 -I core/runbook-tray.py doctor --config ~/Runbook-Tray-Try/first-tray.config.json`
   *You should see:* a few lines naming the status command and three entries, each `[found]`, `[there]` or
   `[an address]`, and last `doctor: the config is usable`. Then `echo $?` prints `0`.
6. See the menu as text. This runs the example's status command once (it reads free disk space and the date) and
   writes the menu into a scratch folder inside the try-out folder:
   `python3 -I core/runbook-tray.py render --config ~/Runbook-Tray-Try/first-tray.config.json --state ~/Runbook-Tray-Try/state --print`
   *You should see:* a first line starting `[checklist]    My first tray: all good`, then `YOUR MAC` with
   `Free disk space`, `Today` and a grey `– Tip` row, a rule, and three lines starting `▸`. If your disk is 85 per
   cent full or more, the first line says `1 needs a look: Free disk space` instead: that is the tray working.
7. Try one entry without the app. It runs the harmless hello script:
   `python3 -I core/runbook-tray.py act say-hello --config ~/Runbook-Tray-Try/first-tray.config.json --state ~/Runbook-Tray-Try/state`
   *You should see:* `say-hello: exit 0 · It ran at HH:MM:SS and changed nothing.`
8. (Skip if you like.) The tray's own proof, with a made-up home in a temporary folder:
   `sh core/runbook-tray.selftest.sh | tail -2`
   *You should see:* a note that the author's own scripts are not in this copy, and last `598 passed, 0 failed` (for
   version 0.5.3). It compiles the app's source to check it and draws every test menu with nothing on screen. It takes
   a few minutes.
9. Ask the build what it would do, writing nothing:
   `sh shells/applescript/build.sh --config ~/Runbook-Tray-Try/first-tray.config.json --print`
   *You should see:* the doctor's lines again, then `app`, `python`, `helper`, `state` and `checks every 60 s`, and
   last `build: printed only; nothing was written`.

**Part C: build it and start it**

10. Build the app: `sh shells/applescript/build.sh --config ~/Runbook-Tray-Try/first-tray.config.json`
    *You should see:* the same lines as step 9, then `built    ~/Applications/Runbook Tray.app` (with your home
    folder's full path) and lines saying how to start it, stop it and where its files are. Exit `0`.
11. Start it: `open -g ~/Applications/"Runbook Tray.app"`
    *You should see:* within a minute, a new item in the menu bar (a checklist picture). No window, no Dock icon.
12. Click the item.
    *You should see:* "All good", the group "Your Mac" with its three rows, the three entries, then *Refresh now*,
    *About and help…* (what each part means, and what the tray writes on your disk) and *Quit Runbook Tray*.
13. Choose **Run the hello script**.
    *You should see:* after a moment, the line under that entry reads `It ran at ... and changed nothing.`
14. Optional, and your choice: to start it when you log in, System Settings, General, Login Items, the plus button
    under *Open at Login*, then choose `Runbook Tray` in your `Applications` folder. The build never does this.

## <img src="../assets/icons/circle-check.svg" width="24" height="24" alt=""> What "done" looks like

All of these are true:

- `ls -d ~/Applications/"Runbook Tray.app"` prints the app's path.
- `ls -l ~/Library/Application\ Support/"Runbook Tray"/menu.json` shows a file changed within the last minute or two
  (the tray checks every 60 seconds).
- The menu-bar item opens the menu of step 12.
- `python3 -I core/runbook-tray.py doctor --config ~/Runbook-Tray-Try/first-tray.config.json` still ends with
  `doctor: the config is usable`.

## <img src="../assets/icons/history.svg" width="24" height="24" alt=""> Undo: removing it completely

Nothing else was installed, so these four moves remove everything. They use `mv` to the Bin, so you can still change
your mind until you empty it.

1. Stop it: click the menu-bar item, then **Quit Runbook Tray**.
   *You should see:* the item leaves the menu bar.
2. Move the app and its files to the Bin:
   `mv ~/Applications/"Runbook Tray.app" ~/.Trash/` and then
   `mv ~/Library/Application\ Support/"Runbook Tray" ~/.Trash/`
   *You should see:* no output. `ls ~/Applications/"Runbook Tray.app"` now says `No such file or directory`.
3. If you added it in step 14: System Settings, General, Login Items, select *Runbook Tray*, the minus button.
4. Move the try-out folder, and last the tray's own folder: `mv ~/Runbook-Tray-Try ~/.Trash/` and
   `mv ~/runbook-tray ~/.Trash/` (run the second from another folder, for example after `cd ~`).
   *You should see:* no output.

To undo only the build (steps 10 to 13) and keep trying things as text, do 1 and 2 and stop.

## <img src="../assets/icons/wrench.svg" width="24" height="24" alt=""> When a step fails

Look in this order: the **doctor** (step 5), then `tray.log` and `status.json` in
`~/Library/Application Support/Runbook Tray/`, then `actions/<entry id>.log` there for an entry that did not do what
you expected.

| Step | Symptom | Likely cause | What to do |
|---|---|---|---|
| 2 | `python3: command not found`, or a window offering developer tools | No Python 3 other than Apple's (P3) | Install a Python 3, or use its full path in place of `python3` |
| 5 | `doctor` says `NOT FOUND` or `its script is NOT FOUND`, and ends `cannot be run as written` | A path in the config is wrong, or the files were not copied in step 3 | Repeat step 3, then step 5 |
| 5 | `can be written by other accounts on this machine; run chmod go-w on it, then try again` | The config or its folder can be changed by another account | Repeat step 4, then step 5 |
| 5 | `the config has no entry '...'`, or a word the tray does not know | A typo in an edited config | Copy the example again (step 3) |
| 6 | The menu says the status command did not print JSON | The status script failed | Run it alone, `sh ~/Runbook-Tray-Try/first-tray-status.sh`, and read what it prints: it must be one JSON object |
| 6 | "The status command stopped after N s without finishing" | The command is too slow | Make it faster, or raise its `timeout_seconds` in the config |
| 8 | A line starting `FAIL` | Something in this copy or on this Mac differs from where it was proven | Keep the output; the tray may still work. Steps 5 to 7 are the ones that matter for your own tray |
| 9, 10 | `no python3 found other than /usr/bin/python3; name one with --python` | P3 | Add `--python /full/path/to/python3` to the line |
| 10 | Exit `3`: the app is running | A tray built earlier is open | Quit it from its own menu (Undo, step 1), then repeat step 10. The app that was there is moved to `previous-builds/` in its files' folder, never deleted |
| 10 | `osacompile refused the source` | The app's source is at the AppleScript compiler's size limit | This is for whoever changes the source (`shells/applescript/README.md`, "The size limit"), not for a user of an unchanged copy |
| 11 | No item appears | The menu bar is full, or the app did not start | Quit other menu-bar items to make room; look at `tray.log` in its files' folder |
| 12 | "This menu is newer than this tray" | The core was updated after the app was built | Quit, repeat step 10, then step 11 |
| 12 | A permission window from macOS, again and again | A command touches Desktop, Documents, Downloads or iCloud Drive (P5) | Move your scripts out of those folders |
| any | It worked, then the folder was moved | The app remembers where the core is | Repeat step 10 from the new place |

## <img src="../assets/icons/book-marked.svg" width="24" height="24" alt=""> Related

- [`GETTING-STARTED.md`](GETTING-STARTED.md): the friendly walkthrough, the two layouts, the panel, making it yours, a
  glossary.
- [`../CONTRACT.md`](../CONTRACT.md): `menu.json` and `act ID`, the interface every shell builds against.
- [`../shells/applescript/README.md`](../shells/applescript/README.md): the app itself, the panel, the size limit.
- [`../examples/README.md`](../examples/README.md): the first tray, and a fuller config to start from.

## <img src="../assets/icons/history.svg" width="24" height="24" alt=""> Change log

| Date | Change | By |
|---|---|---|
| 2026-12-22 | For version 0.5.3: the version in step 2, and the self-test's count in step 8 | Claude Code, a helper, for the author |
| 2026-12-17 | For version 0.5.2: *About and help…* in step 12, and the self-test's count in step 8 | Claude Code, a helper, for the author |
| 2026-12-14 | For version 0.5.1: the version in steps 2 and 8. Nothing else in the steps changed | Claude Code, a helper, for the author |
| 2026-12-13 | Drafted from `GETTING-STARTED.md` for version 0.5.0. Steps 1 to 6 and 9 were run in a public copy on macOS 15.4.1 with a made-up home folder; step 8 was run there too. Steps 7 and 10 to 14 come from the build script's own words and the walkthrough, and were not run for this page | Claude Code, a helper, for the author |
