# The inactivity clock

*For a futures trader with more than one prop-firm account. No need to know the tray, or to write code, for the first
half. Written Dec 21, 2026, for version 0.5.2 of the tray; the whole line and the
second copy added Dec 22, 2026, for 0.5.3; days with no session and days that close early, Dec 23, 2026.*

**In three lines:** many prop firms close an account that goes too long without a trade. The author keeps one list of every
account and its last trade, and a small Mac menu-bar app shows how many days each one has left. The last part of this
page lets you make the same thing.

The clock only counts. It places no order, and it connects to no firm and no broker.

## The problem

Everyone is away from the desk sometimes. The accounts keep counting, and firms do not count alike:

- **Some count calendar days**, weekends and holidays included.
- **Some count hours from the last trade.** TopOne Futures does: 14 days, which is 336 hours from the last trade, to
  the minute. The trade must stay open for more than 10 seconds.
- **Some count only days that made money.** Apex's funded accounts need two separate days, each closing at least $50
  up, in every rolling 30 days. A busy month of small losses does not count.

One missed clock can end an account for good. And the count belongs to **each account**. Two accounts in one copy group
can have different clocks: if the copy was off, or an order was not filled on one of them, that account has no trade
that day.

## How the author's clock works

### 1. The ledger

One file, one entry for each account. Each entry holds:

| In the entry | Example |
|---|---|
| The account and its firm | TopOne Elite ACCESS TOF197288 |
| The rule, in words, with the account's stage where the stage matters | funded: one trade in every 14 days |
| How to count it | 14 calendar days. The clock can also count by the calendar week or the calendar month |
| The last trade that counts | a date |
| Where the rule was read | the firm's own page, and the day it was read |

### 2. The deadline

- **Day 0 is the day of the last trade that counts.** For a rule of 14 days the clock's last safe day is **day 13**.
- **It counts whole days, not hours.** TopOne's 336 hours end on day 14, at the time of day of the last trade. Stopping
  at day 13 stays inside that without keeping the time of every trade.
- **It never names a day you cannot trade on.** Weekends and the exchange's closed days are in the count, but if the
  last safe day falls on one, the clock names the last full session before it. Sunday evening is left out too, because
  that session carries Monday's date.
- **Some holidays look open and are not.** On some of them the market trades for part of the day and those trades carry
  the next session's date. The clock treats such a day as closed.
- **It never plans on a day that closes early.** A trade on a short day counts, but there is less time to find a good
  one, and less time to put a problem right. So the clock names the full session before it, and says why. Once that
  session has passed, the short day is shown as the last chance.
- **The list of days is the exchange's own, and it runs out.** CME Group publishes its closed days and early closes on
  its [holiday and trading hours page](https://www.cmegroup.com/trading-hours.html). The clock cannot work them out: they
  are typed into a list, for the products traded, and **the list has to be renewed every year.** The author's clock
  shows a row asking for the next year's days 60 days before its list ends.
- **One date cannot show two good days.** For a rule like Apex's, the author enters the older of the two latest good
  days by hand, and the count runs 30 days from it. An entry still marked as that kind of rule gets no deadline: its
  row shows the last trade and says why. A comforting date would be worse than none.

### 3. What the menu bar shows

The tray reads the ledger once a minute and gives each account a row:

| Mark | When | The row says |
|---|---|---|
| green tick | more than 3 days left | trade by Mon May 4, 11 days left |
| amber triangle | 3 days left or fewer | trade by Fri Apr 24, 1 day left |
| red octagon | the last safe day, or after it | trade TODAY, or missed |
| grey question mark | no trade date yet | listed, and not counted |

The clocks have their own alarm picture on the menu-bar button, with the number of accounts that are amber or red. The
one-column menu lists them soonest first. The larger panel can switch between soonest first and the ledger's own order.

A row's words can be long: the rule, what is not known yet, where the count starts. The row shows what fits. **Rest the
pointer on it and the tooltip shows all of it,** one part a line.

That is all the warning there is: a colour and a number. The tray makes no sound and sends no message, so it helps only
if you look at it.

### 4. "I traded today"

Each row has two buttons, *Traded today* and *Another date*. There is also one entry, *I traded today*, that lets you
tick several accounts at once. The tray asks first, naming the accounts and the day. On yes it writes that date in the
ledger, after keeping a copy of the ledger as it was.

**To read an account's whole line,** click its row. The card to tick opens with that account's full text beneath the
list, to select or copy, and nothing ticked. Up and Down move to the next account. The question for one account shows
its whole line too.

**After every stamp a second copy leaves the Mac:** the ledger as it now is, dated, in a folder of the author's cloud
drive. If that copy cannot be made, the stamp still counts and the tray says why. The first time, macOS may ask once
whether the tray may use that folder.

It writes what you tell it. It does not check that a trade was filled, so look at each account's own fills first.

## A worked example

The account names are the author's own. **Every date below is made up.** Say today is Thursday, April 23, 2026.

| Account | Days that count | Last safe day | The clock says |
|---|---|---|---|
| TopOne Elite ACCESS TOF197288 | Tue Apr 21 | Mon May 4 (day 13) | green, 11 days left |
| TopOne Elite ACCESS TOF197292 | Mon Apr 13 | Fri Apr 24 | amber, 1 day left |
| TopOne Ignite 150K | Fri Apr 10 | Thu Apr 23 (day 13) | red, trade TODAY |
| Apex, a funded account | Thu Apr 2 and Wed Apr 15, each $50 or more up | Fri May 1 (day 29) | green, 8 days left |

- **The first two are in the same copy group.** The second missed the copy on April 21, so its clock still runs from
  April 13. Each account needs its own trade.
- **Why Friday for the second one.** By the hour, a trade at 10:15 on Monday, April 13 runs out at 10:15 on Monday,
  April 27. Day 13 is Sunday, April 26. The clock steps back to Friday, April 24. Had that Friday been a closed day or
  a short one, it would say Thursday.
- **Apex counts from the older of its two good days.** April 2 leaves the 30 days first, so a new $50 day is needed by
  May 1. After that the count runs from April 15. A losing day on April 21 changes nothing.
- **An account with no trade yet** can already be counting. TopOne starts its 14 days when the account is created. Put
  that day in the ledger.

## The buffer: trade every 10 days on a 14-day limit

TopOne's support suggested this in December 2026: a small trade on each account every 10 days. It is a good habit,
because the last days of a limit are where things go wrong: a weekend, a holiday, a platform that will not log in, an
order that does not fill.

The clock fits it. On a 14-day rule a row turns amber with 3 days left, which is **day 10**. When a weekend, a closed
day or a short one pulls the last safe day back, amber comes earlier, on day 8 or 9 for a plain weekend. So the habit
is one line: **when a row turns amber, trade that account, and stamp it once the trade shows in its fills.** If day 10
is a weekend, a closed day or a day that closes early, trade on the last full session before it.

For another limit, take about 4 days off it. A trade can lose money, and a small one can too. Size it by your own plan
and the firm's rules.

## Make your own

The ledger, the check that reads it and the stamp are the author's own scripts. **They are not in this package.** The
tray is, and it can show any check you give it. There are two ways in.

**To see it first,** run the demo tray. It has made-up practice accounts with 7, 14 and 30 day rules, and the stamp:
`sh examples/demo/start-demo.sh` ([what it makes, and how to remove it](../examples/demo/README.md)).

**To make one,** save the three files below in a new folder, `~/Inactivity-Clock`. They are a smaller version, written
for this page, with two differences: each account keeps a list of the days that count, so a rule like Apex's can be
counted, and `aim` is the day a row turns amber. You need the tray's folder and a Python 3
([Getting started](GETTING-STARTED.md) covers both).

**`ledger.json`**, one line of facts for each account. `days` is the firm's limit, `need` is how many counted days the
rule asks for (1 when left out). `closed` lists the exchange's closed days, and `short` the days it closes early, each
written like the one in `closed`. Weekends need no entry.

```json
{
  "closed": ["2026-04-03"],
  "short": [],
  "accounts": [
    {"account": "TopOne Elite ACCESS TOF197288", "days": 14, "aim": 10,
     "rule": "one trade in every 14 days", "counted_days": ["2026-04-21"]},
    {"account": "TopOne Elite ACCESS TOF197292", "days": 14, "aim": 10,
     "rule": "one trade in every 14 days", "counted_days": ["2026-04-13"]},
    {"account": "TopOne Ignite 150K", "days": 14, "aim": 10,
     "rule": "one trade in every 14 days", "counted_days": ["2026-04-10"]},
    {"account": "Apex funded", "days": 30, "aim": 26, "need": 2,
     "rule": "two days of $50 or more in every 30", "counted_days": ["2026-04-02", "2026-04-15"]}
  ]
}
```

**`clocks.py`**, the check and the stamp.

```python
"""clocks.py: one row for each account in ledger.json, with the last safe day to trade.

    clocks.py                      print the rows, for the tray
    clocks.py on 2026-04-23        the same, as if it were that day
    clocks.py stamp NAME DAY ...   add DAY to the days that count for NAME (any number of pairs)
"""
import datetime, json, os, shutil, sys, time

LEDGER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ledger.json")


def row(account, closed, short, today):
    limit, need, rule = account["days"], account.get("need", 1), account["rule"]
    out = {"name": account["account"], "group": "Inactivity clocks"}
    days = sorted(set(account["counted_days"]))
    if len(days) < need:
        return {**out, "state": "unknown", "counted": False, "detail": f"{len(days)} of {need} days so far · {rule}"}
    start = datetime.date.fromisoformat(days[-need])      # day 0: the oldest of the days the rule needs

    def session(n, skip):                                 # day n, or the last weekday before it that is not in skip
        day = start + datetime.timedelta(days=n)
        while day.weekday() > 4 or day.isoformat() in skip:
            day -= datetime.timedelta(days=1)
        return day

    full = closed + short                                 # never plan on a day that closes early
    by, aim = session(limit - 1, full), session(account.get("aim", limit - 4), full)
    last = session(limit - 1, closed)                     # the last day of all: later than by only when it is short
    left, when = (by - today).days, f"{by:%a %b} {by.day}"
    if left > 0:
        says = f"trade by {when}, {left} day{'' if left == 1 else 's'} left"
    elif left < 0 and today <= last:
        n = (last - today).days
        chance = f"trade by {last:%a %b} {last.day}, {n} day{'' if n == 1 else 's'} left" if n else "trade TODAY"
        says = f"{chance}: that day closes early, and the last full session was {when}"
    else:
        says = f"trade TODAY, {when}" if left == 0 else f"missed: the last safe day was {when}"
    state = "bad" if left <= 0 else "look" if today >= aim else "good"
    return {**out, "state": state, "detail": f"{says} · {rule}"}


def stamp(ledger, pairs):
    accounts = {a["account"]: a for a in ledger["accounts"]}
    for name, day in zip(pairs[::2], pairs[1::2]):
        datetime.date.fromisoformat(day)
        accounts[name]["counted_days"] = sorted({*accounts[name]["counted_days"], day})
    shutil.copy2(LEDGER, LEDGER + ".before")              # the ledger as it was
    with open(LEDGER + ".new", "w", encoding="utf-8") as fh:
        json.dump(ledger, fh, indent=1, ensure_ascii=False)
    os.replace(LEDGER + ".new", LEDGER)
    print(f"Stamped {len(pairs) // 2}: " + ", ".join(pairs[::2]))


with open(LEDGER, encoding="utf-8") as fh:
    ledger = json.load(fh)
if sys.argv[1:2] == ["stamp"]:
    stamp(ledger, sys.argv[2:])
else:
    today = datetime.date.fromisoformat(sys.argv[2]) if sys.argv[1:2] == ["on"] else datetime.date.today()
    rows = [row(a, ledger.get("closed", []), ledger.get("short", []), today) for a in ledger["accounts"]]
    print(json.dumps({"when": time.strftime("%Y-%m-%d %H:%M:%S"), "rows": rows}, ensure_ascii=False))
```

**`tray.config.json`**, what the tray runs. The words `"on", "2026-04-23"` hold it on the example's day.

```json
{
  "name": "Clocks",
  "status": {"command": ["/usr/bin/env", "python3", "-I", "~/Inactivity-Clock/clocks.py", "on", "2026-04-23"]},
  "layout": "wide",
  "board": "panel",
  "left": {"title": "Accounts", "symbol": "alarm", "groups": ["Inactivity clocks"]},
  "groups": {"Inactivity clocks": {"symbol": "alarm", "bar": true}},
  "entries": [
    {"id": "traded-today", "title": "I traded today", "side": "left", "symbol": "calendar.badge.checkmark",
     "command": ["/usr/bin/env", "python3", "-I", "~/Inactivity-Clock/clocks.py", "stamp"], "summary": "last-line",
     "each": {"group": "Inactivity clocks", "title": "Traded today", "args": ["{row}", "{date}"],
              "confirm": {"title": "Stamp {row}?", "lines": ["{date} becomes a day that counts.", "It places no order."], "button": "Stamp"},
              "pick": {"title": "I traded today", "lines": ["Tick each account with a trade that counts."],
                       "confirm": {"title": "Stamp these accounts?", "lines": ["{date} becomes a day that counts."], "button": "Stamp"}}}}
  ]
}
```

**Try it as text.** From the tray's folder:

```sh
python3 -I core/runbook-tray.py doctor --config ~/Inactivity-Clock/tray.config.json
python3 -I core/runbook-tray.py render --config ~/Inactivity-Clock/tray.config.json --state ~/Inactivity-Clock/state --print
```

The doctor ends with `the config is usable`. The second command prints the menu. This is the button and the left column:

```text
the button, in parts:  [alarm red] 2  [checklist]
  ◀ LEFT COLUMN: Accounts
    ▾ ✕ Inactivity clocks  (on each row: Traded today)  ·  2 good · 1 to look at · 1 failing
        ✓ TopOne Elite ACCESS TOF197288  ·  trade by Mon May 4, 11 days left · one trade in every 14 days
        ! TopOne Elite ACCESS TOF197292  ·  trade by Fri Apr 24, 1 day left · one trade in every 14 days
        ✕ TopOne Ignite 150K  ·  trade TODAY, Thu Apr 23 · one trade in every 14 days
        ✓ Apex funded  ·  trade by Fri May 1, 8 days left · two days of $50 or more in every 30
    ▸ I traded today  (shows the rows of Inactivity clocks to tick)
```

**Stamp one account**, as its button would, then run `render` again. The account's row has moved:

```sh
python3 -I core/runbook-tray.py act traded-today --row "TopOne Ignite 150K" --date 2026-04-23 --config ~/Inactivity-Clock/tray.config.json --state ~/Inactivity-Clock/state
```

```text
traded-today: exit 0 · Stamped 1: TopOne Ignite 150K
        ✓ TopOne Ignite 150K  ·  trade by Wed May 6, 13 days left · one trade in every 14 days
```

**Then make it yours.** Put your own accounts, rules and dates in the ledger, take `"on", "2026-04-23"` out of the
config, run the doctor again, and build the app as [Getting started](GETTING-STARTED.md#building-the-app-and-starting-it)
shows. Fill `closed` and `short` from
[CME Group's page](https://www.cmegroup.com/trading-hours.html), or your own exchange's, for what you trade. This
small clock does not know when its list has run out, so put a reminder in your calendar each December to add the next
year. Stamp an Apex-style account only on a day that closed $50 or more up. Keep `trade by`, `trade TODAY` and
`missed` at the start of each row's words, and the group's name as it is: the app sorts soonest first by them.

*What was run for this page, on Dec 21, 2026: the three files, the doctor, `render` and `act`, as text, on one Mac. The
app was not built with these three files. Run again as text on Dec 23, 2026, after `short` was added.*

## Where the rules are written down

- [Each firm's inactivity rule, with its source](https://github.com/drasticstatic/trading-assistant-public-preview/blob/main/setup/accounts/PropFirms/INACTIVITY-CLOCK.md),
  as the author reads it.
- [Each firm's payout terms](https://github.com/drasticstatic/trading-assistant-public-preview/blob/main/setup/accounts/PropFirms/PAYOUT-TERMS.md),
  beside it.
- [The tray](https://github.com/drasticstatic/runbook-tray-public): free, MIT licence, built on your own Mac.

**Rules change, and they differ by account type and by when you bought.** This page is one trader's notes, not any
firm's word. Check the firm's own page, or ask its support, before you rely on a number here.
