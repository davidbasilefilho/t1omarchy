#!/usr/bin/env bash
# How fast the screen of the agents answers, for comparing one version with another on the same machine.
# It starts a screen of its own on the desktop that it runs in, hidden, and refuses while one is in use.
#
#   tests/speed.sh [program] [rounds]     prints one line for each number: name, median, unit
#   ADDRESS=https://... tests/speed.sh    also measures a window of the person's browser
set -euo pipefail

program=$(realpath "${1:-dist/t1omarchy}") rounds=${2:-20}
unit=t1omarchy-screen.scope
if systemctl --user is-active --quiet "$unit"; then
  echo "The screen is in use. Measure when no agent needs it." >&2
  exit 1
fi
# The commands of one agent have to come from one process with the name of an agent.
if [[ $(<"/proc/$$/comm") != claude ]]; then
  folder=$(mktemp -d)
  ln -s /bin/bash "$folder/claude"
  "$folder/claude" "$0" "$@" && code=0 || code=$?
  rm -r "$folder"
  exit "$code"
fi
trap '"$program" screen stop' EXIT

now() { echo "${EPOCHREALTIME/[.,]/}"; }
# measure <name> <command...>: the median of all rounds in milliseconds.
measure() {
  local name=$1 before
  shift
  for ((round = 0; round < rounds; round++)); do
    before=$(now)
    "$@" >/dev/null
    echo $(($(now) - before))
  done | sort -n | sed -n "$((rounds / 2 + 1))p" | awk -v name="$name" '{ printf "%-28s %8.1f ms\n", name, $1 / 1000 }'
}

before=$(now)
window=$("$program" screen open foot sh -c cat | cut -d' ' -f2)
awk -v spent="$(($(now) - before))" 'BEGIN { printf "%-28s %8.1f ms\n", "start and first window", spent / 1000 }'
measure "list windows" "$program" screen windows
measure "press a key" "$program" screen key "$window" a
measure "type a line and confirm" "$program" screen type "$window" "The quick brown fox jumps over it"
measure "type accents and confirm" "$program" screen type "$window" "ação à noite, não é?"
if [[ -n ${ADDRESS:-} ]]; then
  page=$("$program" screen browser "$ADDRESS" | cut -d' ' -f2)
  measure "list the names of a page" "$program" screen use "$page" controls
  measure "press a key in the browser" "$program" screen key "$page" Shift_L
fi
group=/sys/fs/cgroup$(systemctl --user show "$unit" --property=ControlGroup --value)
used() { awk '$1 == "usage_usec" { print $2 }' "$group/cpu.stat"; }
before=$(used)
sleep 10
awk -v spent="$(($(used) - before))" 'BEGIN { printf "%-28s %8.2f %% of a core\n", "at rest", spent / 100000 }'
awk '{ printf "%-28s %8.0f MiB\n", "memory with the windows", $1 / 1048576 }' "$group/memory.current"
stat -c %s "$program" | awk '{ printf "%-28s %8.0f KiB\n", "size of the program", $1 / 1024 }'
