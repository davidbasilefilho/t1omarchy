#!/usr/bin/env bash
# The check on an Omarchy as it is installed, before t1omarchy changes anything.
set -euo pipefail

expect() {
  local mode=$1 id=$2 wanted=$3 found
  found=$(jq -r --arg id "$id" '.requirements[] | select(.id == $id) | .status' "$mode.json")
  if [[ $found != "$wanted" ]]; then
    echo "$mode: $id is '$found' and not '$wanted'" >&2
    exit 1
  fi
}

omarchy version
./t1omarchy check headless || true
./t1omarchy check headless --json >headless.json && { echo "an untouched Omarchy passed the headless check" >&2; exit 1; }

expect headless omarchy ready
# The image is encrypted and has Passwordless Login on.
expect headless disk-unlock ready
expect headless ssh ready
expect headless browser-sandbox ready
expect headless awake missing
expect headless linger missing
expect headless sudo missing
expect headless temporary-files missing

# On a person's computer an untouched Omarchy lacks nothing that is needed.
./t1omarchy check interactive --json >interactive.json
expect interactive file-watchers ready
