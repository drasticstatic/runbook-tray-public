#!/bin/sh
# demo-facts.sh: what is known of each practice account, for its row: a close time beside it, and no button on the one
# that is not opened yet. Made up.
printf '{"rows": {"Practice A": {"aside": "closes 16:00"}, "Practice B": {"aside": "closes 17:00"},\n'
printf '          "Practice D": {"offer": false, "detail": "Not opened yet: there is nothing to mark."}}}\n'
