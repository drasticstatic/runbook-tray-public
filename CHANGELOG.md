# Changelog

What changed in the Runbook Tray, newest first. The form follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). The version is printed by
`python3 -I core/runbook-tray.py --version`: its middle number is the newest `menu.json` version the core can write
([`CONTRACT.md`](CONTRACT.md)), and the last number counts changes that leave the contract alone.

This is the public copy's changelog. It is written in the author's private repository, which keeps a longer one, and
says the same things in general words.

## [0.5.0] · 2026-12-13 · the first public copy

### Added
- This public copy: the core, the AppleScript app and its build, the contract, the examples, the walkthrough, a
  procedure ([`SOP-IT-100`](walkthroughs/SOP-IT-100-install-the-runbook-tray.md)), a licence (MIT) and a page.
- A version number, `runbook-tray.py --version`, and a zip of this copy named with it.

### What the tray can do at 0.5.0
- **One column** (`"layout": "classic"`, the default): an ordinary Mac menu with the result line, your groups and their
  rows, your entries, *Refresh now* and *Quit*.
- **Two columns under one button** (`"layout": "wide"`): what your config names on the left, everything else on the
  right, every group one row that opens to its rows; the button shows the left side's short text, a picture and a count.
- **A panel** (`"board": "panel"`): the two columns in a window that stays open, a colour for each kind of row under the
  pointer and the keys, cards in the middle of the screen for a group's rows, a question, a notice or an offer.
- **The button in parts** (`"groups": {"A group": {"bar": true}}`): a group with its own part of the menu-bar button and
  its own count.
- **Entries that ask first** (`confirm`), **only tell** (`notice`), or **offer once** after a restart (`offer`, from a
  feed), and **lines to read** (notes) that are never counted.
- **An entry on each row of a group** (`each`, contract version 4) and **one card to tick several rows** (`pick`,
  contract version 5), with the day chosen and a question before anything runs.
- **This Mac's own section** (`"machine": true`): memory as one bar and part by part, swap, processor, disk, the last
  hour of memory, and the apps holding the most.

## Before 0.5.0

The tray had no version numbers; these are the dates the parts arrived.

- **2026-12-12.** The panel; an entry on each row of a group; one card to tick several rows; the one-column drawer of
  rows with days left sorted soonest first, in colour. Contract versions 4 and 5.
- **2026-12-11.** The button in three parts; notes, notices and an offer after a restart from a feed; titles on the wide
  board that read on a dark menu, and whole rows that take the click; an entry's own opener and `{date:FORM}`.
  Contract version 3.
- **2026-12-08.** Two columns under one button; a question before an entry runs, with one line to copy; whole lines up
  to 300 characters; an entry's own picture. Contract version 2.
- **2026-11-16.** Families: rows of one group that fold one level further in. Fixtures for other apps that draw
  `menu.json`.
- **2026-11-13.** Built, with nothing installed: the menu-bar app in AppleScript, the core in Python's standard library,
  the build with `osacompile`, `plutil` and `codesign`, the doctor, the self-test. The same day: memory part by part, a
  record of each day, folding groups, rows that are not counted, and the state `unknown`.
- **2026-11-12.** Designed, not built.
