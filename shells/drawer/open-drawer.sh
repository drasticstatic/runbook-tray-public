#!/bin/sh
# open-drawer.sh: refresh sample/menu.js from the tray's newest menu.json, then open the drawer in the browser.
# The menu's "Open the drawer" entry runs this. Read only: the one file it writes (sample/menu.js) is git-ignored.
set -eu
here="$(cd "$(dirname "$0")" && pwd -P)"
sh "$here/make-sample.sh" "$@"
open "$here/index.html"
echo "the drawer is open, from the menu as checked just now"
