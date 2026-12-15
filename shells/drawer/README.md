# The drawer

A web page drawn from `menu.json` ([`../../CONTRACT.md`](../../CONTRACT.md)): the first screen of a desktop app that is
not built yet. It only reads. A button shows the entry it would call and never runs anything. No outside code: HTML,
CSS, JavaScript and inline SVG, and it asks nothing of any other address.

## Try it first

Open [`demo/index.html`](demo/index.html): the drawer with the first tray's menu (`examples/first-tray.config.json`),
rendered once on Dec 14, 2026 and kept as it was. It works from a web address and from the unzipped folder alike. Its
buttons say what the tray would run, and run nothing. `python3 -I -B shells/drawer/make-demo.py` makes `demo/menu.js`
again; it reads only the example and the core, never your Mac.

## With your own tray

```sh
sh shells/drawer/open-drawer.sh      # make-sample.sh, then opens the page
sh shells/drawer/make-sample.sh      # copies your tray's menu.json to sample/menu.js (a page opened as a file cannot fetch JSON)
open shells/drawer/index.html
```

`sample/menu.js` holds your own names and paths, so it is git-ignored. Run `make-sample.sh` again to refresh it. With no
sample yet, the page says how to make one, and points at the demo.

## What is in it

- **Tabs** (keys 1 to 6): Now (the mark, the gauge, what needs a look), Machine (meters, the hour of memory, parts),
  Jobs, Accounts (rows with deadlines, drawn as a timeline), Connections, Actions. A tab that has nothing says what
  would put something there.
- **Click a row** and its detail opens in the side pane, never over the row. Esc clears it.
- **Demo-safe** (key `d`) blurs account names, file paths, addresses and links for screenshots; it is remembered.
- Light and dark follow the system. Item kinds it does not know yet are drawn as a plain card, never dropped.

## Next

A host that loads the page behind the menu-bar icon, refreshes `menu.js` from the core and passes a button press to
`act ID`. Until then there is no host, and the drawer runs nothing.
