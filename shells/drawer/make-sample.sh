#!/bin/sh
# make-sample.sh: copy the live menu.json into sample/menu.js as `window.MENU = <menu.json>`, because a page opened
# from a file:// address cannot fetch a local JSON. Read only: it never touches the tray's own files.
#
#   sh make-sample.sh [PATH-TO-menu.json]      (default: the tray's own copy)
#
# sample/menu.js holds this Mac's real names and paths: it is ignored by git (see .gitignore). Demo-safe mode in the
# drawer blurs them for screenshots.
set -eu
here="$(cd "$(dirname "$0")" && pwd -P)"
src="${1:-$HOME/Library/Application Support/Runbook Tray/menu.json}"
[ -f "$src" ] || { echo "make-sample: no menu.json at $src" >&2; exit 1; }
python3 -I -c 'import json,sys; json.load(open(sys.argv[1]))' "$src" || { echo "make-sample: $src is not valid JSON" >&2; exit 1; }
mkdir -p "$here/sample"
{ printf 'window.MENU = '; cat "$src"; printf ';\n'; } > "$here/sample/menu.js"
echo "wrote $here/sample/menu.js ($(wc -c < "$here/sample/menu.js" | tr -d ' ') bytes); open $here/index.html"
