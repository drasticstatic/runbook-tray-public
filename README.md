<!-- readme-standard: 2026-11-02 -->
<!-- This page is the public copy's front door. It is written in the private repository's public-lane/ folder and
     travels to the top of the public copy, where its paths (assets/...) are right. -->
<div align="center">

<img src="assets/banner.svg" width="100%" alt="Runbook Tray: a Mac menu bar with one item lit, and its menu opening beneath it, row by row: free disk space and today with green ticks, a grey note, then three buttons. Maroon on dark navy.">

# Runbook Tray

*A small item in your Mac's menu bar that shows the checks you choose, and keeps a few of your own buttons one click away.*

![Version](https://img.shields.io/badge/Version-0.5.3-800020?style=flat-square)
![Platform](https://img.shields.io/badge/macOS-menu_bar-5c1a2b?style=flat-square)
[![Licence: MIT](https://img.shields.io/badge/Licence-MIT-1a1a2e?style=flat-square)](./LICENSE)
![Account](https://img.shields.io/badge/Account-none-1a1a2e?style=flat-square)
![For](https://img.shields.io/badge/For-Anyone_with_a_Mac-64748b?style=flat-square)

<img src="assets/icons/map-pin.svg" width="16" height="16" alt=""> **You are here:** drasticstatic › `runbook-tray-public` · public · `main` · a public copy of the author's private repository, one commit per sync

</div>

## <img src="assets/icons/compass.svg" width="24" height="24" alt=""> TL;DR

1. <img src="assets/icons/monitor-smartphone.svg" width="16" height="16" alt=""> **What it is.** One item in the menu bar. Every minute it runs checks that **you** choose and shows each as a green tick, an amber triangle or a red octagon. Under them sit a few buttons that run a script of yours or open a folder, a file or a page.
2. <img src="assets/icons/shield-check.svg" width="16" height="16" alt=""> **What it is not.** It has no account, no sign-in and no server, and it sends nothing anywhere. It changes nothing by itself: it runs only what your config file names.
3. <img src="assets/icons/wrench.svg" width="16" height="16" alt=""> **How it is made.** You build it on your own Mac from this folder, with what macOS ships (AppleScript, `osacompile`, `codesign`) and Python 3's standard library. No Xcode, nothing downloaded, nothing installed.
4. <img src="assets/icons/door-open.svg" width="16" height="16" alt=""> **Start here.** [`walkthroughs/GETTING-STARTED.md`](walkthroughs/GETTING-STARTED.md) gives you a first tray in ten minutes, as text first. [`SOP-IT-100`](walkthroughs/SOP-IT-100-install-the-runbook-tray.md) is the same ground as numbered steps you can check, undo and fix.
5. <img src="assets/icons/eye.svg" width="16" height="16" alt=""> **See it first.** [A screen recording by the author](https://youtu.be/s1MCuE3hsw8) (YouTube), [the project's page](https://drasticstatic.github.io/runbook-tray-public/) with its [guide](https://drasticstatic.github.io/runbook-tray-public/guide.html) and [changelog](https://drasticstatic.github.io/runbook-tray-public/changelog.html), and [the drawer to try](shells/drawer/demo/index.html), the desktop app to come, with the first tray in it.

## <img src="assets/icons/list-checks.svg" width="24" height="24" alt=""> A first look, in four lines

```sh
cd ~/runbook-tray                                    # wherever you put this folder; the app will remember it
python3 -I core/runbook-tray.py --version            # runbook-tray 0.5.3
mkdir -p ~/Runbook-Tray-Try && cp examples/first-tray.* examples/first-tray-*.sh ~/Runbook-Tray-Try/
python3 -I core/runbook-tray.py doctor --config ~/Runbook-Tray-Try/first-tray.config.json   # runs nothing; ends "the config is usable"
```

Then `render --print` shows the menu as text, and `sh shells/applescript/build.sh --config ... --print` says what a
build would do, writing nothing. The walkthrough takes it from there.

## <img src="assets/icons/files.svg" width="24" height="24" alt=""> What is in the box

| Path | What |
|---|---|
| [`walkthroughs/`](walkthroughs/) | [`GETTING-STARTED.md`](walkthroughs/GETTING-STARTED.md), the friendly way in; [`SOP-IT-100`](walkthroughs/SOP-IT-100-install-the-runbook-tray.md), the procedure; and [`INACTIVITY-CLOCK.md`](walkthroughs/INACTIVITY-CLOCK.md), a worked example: how many days each trading account has left before it is closed for inactivity |
| [`core/`](core/) | `runbook-tray.py`, which reads your config, runs your checks and decides every word and colour; its self-test; a Python status command to start from |
| [`shells/applescript/`](shells/applescript/) | The menu-bar app's source and `build.sh`, which compiles it and signs it for your Mac only |
| [`examples/`](examples/) | The first tray (three small files, nothing of anyone's in them), a fuller config, and [`demo/`](examples/demo/): the demo tray, with made-up rows and every part of the panel (`sh examples/demo/start-demo.sh`) |
| [`CONTRACT.md`](CONTRACT.md) | `menu.json` and `act ID`: the one interface between the core and any app that draws it |
| [`shells/drawer/`](shells/drawer/) | The drawer, a web page drawn from the same menu: what the desktop app will feel like. [`demo/`](shells/drawer/demo/index.html) has the first tray in it; it only reads |
| [`CHANGELOG.md`](CHANGELOG.md) | Every version, newest first, back to the first design; each has a [release](https://github.com/drasticstatic/runbook-tray-public/releases) |
| [`index.html`](index.html), [`guide.html`](guide.html), [`changelog.html`](changelog.html), [`assets/`](assets/) | The project's page, with `GETTING-STARTED.md` and `CHANGELOG.md` as pages beside it (made from those two files, which are the originals), the banner, the icons, a picture of the demo tray and a still of the author's recording |

## <img src="assets/icons/lock.svg" width="24" height="24" alt=""> What it keeps to

- **It reads and runs only what you name.** Commands are lists of words in your config and never pass through a shell.
  A config that another account on the Mac could write is refused. A command gets only your `HOME`, the config's
  `PATH` and your account name.
- **It never schedules, edits or stops a scheduled job,** never asks for a password, and adds nothing to Login Items.
  The one thing it stops is its own command when it runs past its time.
- **It asks first when you tell it to.** An entry with `confirm` shows its question and runs only on yes.
- **Its files stay on your Mac,** in `~/Library/Application Support/Runbook Tray/`, readable by you alone. Removing it
  is two folders moved to the Bin ([how](walkthroughs/SOP-IT-100-install-the-runbook-tray.md#-undo-removing-it-completely)).

## <img src="assets/icons/monitor-smartphone.svg" width="24" height="24" alt=""> Footprint: what the tray costs a Mac

Measured on Dec 17, 2026 on the author's Mac (Apple silicon, macOS 15.4.1), with the tray running since Dec 14.

| What | How much | How it stays small |
|---|---|---|
| The app, `~/Applications/Runbook Tray.app` | 1.1 MB on disk; its script about 820 KB compiled | One app; a build moves the one before into `previous-builds/` |
| Its memory | 17 to 42 MB resident (two readings on Dec 17, after two to three days running) | A menu-bar app with no window; nothing kept in memory but the menu |
| The check, once a minute | The core runs for under a tenth of a second and peaks at about 23 MB, then exits | Nothing stays running between checks |
| `menu.json`, `status.json`, `about.json`, `processes.json` | About 60 KB together | Written over at every check |
| `history.json` (the last hour of memory, with `"machine": true`) | About 60 KB | Six hours of samples, no more |
| `actions/` (each entry's last output) | 76 KB for the author's 16 entries | One `.json` and one `.log` an entry, written over; a log keeps the last 200 KB of output at most |
| `tray.log` (the app's own notes) | 4 KB after five days | Turns over into `tray.log.1` past 256 KB: 512 KB at most |
| `days/` (one line a minute, with `"machine": true`) | About 140 KB a day: 4.3 MB for 35 days | The newest 366 day files are kept: about 55 MB at most |
| `previous-builds/` (each earlier app) | About 0.5 MB a build: 4.8 MB for 10 builds | The newest five are kept: about 2.5 MB |
| `last-build.*` (the source the last build compiled) | About 360 KB | Written over at each build |

**In all:** 9.7 MB on Dec 17. After a year of daily use with the Mac's own section on, about 60 MB at most; without it
(no day files, no history), under 5 MB. Everything is in `~/Library/Application Support/Runbook Tray/`, readable by you
alone, and nothing is sent anywhere. The demo tray keeps the same shape in its own folder,
`~/Library/Application Support/Runbook Tray Demo/`, and a few KB in `~/Runbook-Tray-Demo/`. *About and help…* in the
tray's menu shows these figures for your own Mac.

## <img src="assets/icons/triangle-alert.svg" width="24" height="24" alt=""> Limits, stated plainly

- Built and run on one Mac only: Apple silicon, macOS 15.4.1. No minimum macOS version is known. An Intel Mac has not
  been tried.
- The app is signed "ad hoc" for the Mac it is built on and is not notarised. Build it on each Mac; never copy the
  built app to another one.
- It needs a Python 3 other than Apple's `/usr/bin/python3`, or one named with `--python`.
- The AppleScript source is close to the compiler's size limit; `shells/applescript/README.md` says how close.

## <img src="assets/icons/scroll-text.svg" width="24" height="24" alt=""> Where this copy comes from

The tray is developed in the author's private repository, beside scripts that belong to the author's own setup.
This repository is a public copy of the parts a stranger needs to build and use the tray. Each sync from the private
side is one new commit here, with a history of its own; only the files on the private side's list travel, and a
tripwire reads every one of them before it does. A zip of the same files, named with the version, is attached to each
[release](https://github.com/drasticstatic/runbook-tray-public/releases).

## <img src="assets/icons/git-pull-request.svg" width="24" height="24" alt=""> Suggest a change

- **Found a mistake, or something unclear?** Open an [issue](https://github.com/drasticstatic/runbook-tray-public/issues)
  and say which file and line, and what you expected.
- **A pull request is welcome too.** It is read here, then made in the private repository by its author, and the next
  sync brings it back; so it may come back reworded, with your name in the changelog if you want it there.
- **Not on GitHub?** Tell whoever shared this page with you.

The author decides what changes.

## <img src="assets/icons/book-open.svg" width="24" height="24" alt=""> Licence

MIT ([`LICENSE`](LICENSE)): use it, change it, share it. The icons are [Phosphor](https://phosphoricons.com), MIT,
with their own licence in [`assets/icons/LICENSE`](assets/icons/LICENSE).
