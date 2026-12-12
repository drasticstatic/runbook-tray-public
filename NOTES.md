# Runbook Tray 0.4.0 · 2026-12-12

Notes only: the source of this version was never published in this repository. These notes were written on
Dec 14, 2026 from the changelog (CHANGELOG.md on main), when every earlier pass was given a version.

**The panel.** Contract version 4.

- **The board in a panel of its own** (`"board": "panel"`): it stays open until a click outside, Escape or a second
  click on the button; a row that can be chosen is lit in its kind's colour under the pointer and the keys; a group's
  rows, a question, a notice and an offer are cards in the middle of the screen.
- **An entry on each row of a group** (`each`): every row gets its own buttons, which ask first, naming the row and
  the day, then call `act ID --row NAME --date DAY`.
- **What is known of each row** (`facts`): a few words beside a row, and no buttons on a row the entry is not for.
- **Two orders** for a card of rows with days left: as the check printed them, or soonest first, remembered.
- **Quiet rows:** in the one-column menu a row that only tells is no longer lit as if it could be chosen.
