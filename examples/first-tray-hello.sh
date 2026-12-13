#!/bin/sh
# first-tray-hello.sh: a harmless script for the "first tray" example. It prints two lines and changes nothing.
# The tray shows the last line (or the first, if the entry says "summary": "first-line") under the entry.
# Given a word (the walkthrough's "each" example passes a row's name), it says it back.
if [ $# -gt 0 ]; then echo "Hello from your tray, about: $1"; else echo "Hello from your tray."; fi
echo "It ran at $(date '+%H:%M:%S') and changed nothing."
