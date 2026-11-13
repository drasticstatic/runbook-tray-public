# Runbook Tray 0.1.0 · 2026-11-13

Notes only: the source of this version was never published in this repository. These notes were written on
Dec 14, 2026 from the changelog (CHANGELOG.md on main), when every earlier pass was given a version.

**Built, with nothing installed.** The first working tray: an AppleScript app in the menu bar that draws what a Python
helper (standard library only) decides. A mark for each scheduled job, your own checks, the Mac's meters, the last
hour of memory, and entries that run a script or open a page. Built with `osacompile`, `plutil` and `codesign`; it starts
nothing and adds nothing to Login Items. The doctor checks a config and runs nothing. Self-test: 182 checks.
