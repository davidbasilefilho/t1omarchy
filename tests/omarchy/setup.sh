#!/usr/bin/env bash
# Sets up an Omarchy as it is installed, for a person and for agents alone, and takes it away again.
# `boot.sh run` runs it here and gives it $VM.
set -euo pipefail

# On the machine, as a person would over SSH.
vm() { $VM "$@"; }
fail() { echo "FAILED: $*" >&2; exit 1; }

# expect <mode> <status> <id...>
expect() {
  local mode=$1 wanted=$2 report id found
  shift 2
  report=$(vm "./t1omarchy check $mode --json") || true
  for id in "$@"; do
    found=$(jq -r --arg id "$id" '.requirements[] | select(.id == $id) | .status' <<<"$report")
    [[ $found == "$wanted" ]] || fail "$mode: $id is '$found' and not '$wanted'"
  done
}

restart() {
  local before now=""
  before=$(vm cat /proc/sys/kernel/random/boot_id)
  vm sudo systemctl reboot || true
  for _ in {1..60}; do
    sleep 1
    now=$(vm -o ConnectTimeout=1 cat /proc/sys/kernel/random/boot_id 2>/dev/null) || continue
    [[ $now == "$before" ]] || return 0
  done
  fail "the machine did not come back"
}

# The password of the published image. It is typed once, and a person's terminal would ask for it.
vm 'echo omarchy | sudo -S sh -c "echo Defaults timestamp_type=global,timestamp_timeout=60 >/etc/sudoers.d/00-test" && echo omarchy | sudo -S -v' 2>/dev/null
vm omarchy version

added=(awake crash-restart linger sudo codex claude-code)
# The image is encrypted and has Passwordless Login on.
expect headless ready omarchy disk-unlock ssh file-watchers browser-sandbox
expect headless missing "${added[@]}" temporary-files

echo "== a dry run changes nothing"
vm ./t1omarchy setup headless --dry-run
expect headless missing "${added[@]}" temporary-files

echo "== a computer that a person uses gets only what was chosen"
# The keys that a person presses in the list, whose first line is linger here.
choose() { vm "(sleep 2; printf '$1'; sleep 1; printf '\\r'; sleep 1) | script -qec './t1omarchy setup interactive' /dev/null"; }
choose '\\033'
expect headless missing linger
choose ' '
expect headless ready linger
expect headless missing sudo awake temporary-files codex
vm ./t1omarchy undo
expect headless missing linger

echo "== a machine for agents"
# The screens for agents are not made yet, so it ends with 1.
vm ./t1omarchy setup headless && fail "the setup did not say that the screens are missing"
restart
expect headless ready "${added[@]}" temporary-files disk-unlock
[[ $(vm 'sudo snapper -c root --csvout list | wc -l') -gt 1 ]] || fail "there is no snapshot"

echo "== a second run has nothing to do"
second=$(vm ./t1omarchy setup headless) || true
[[ $second == *"Nothing to set up."* ]] || fail "the second run changed something: $second"

echo "== the way back"
vm ./t1omarchy undo
expect headless missing "${added[@]}"
expect headless ready omarchy disk-unlock ssh
# It counts after a restart, and one restart in this test is enough.
[[ $(vm systemctl is-enabled tmp.mount) == static ]] || fail "/tmp stays on the disk"
