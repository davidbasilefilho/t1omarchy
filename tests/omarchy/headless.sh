#!/usr/bin/env bash
# A new machine that only agents use: set up, restarted, set up again and taken back.
set -euo pipefail
source "$(dirname "$0")/machine.sh"

added=(awake crash-restart linger agent-sudo codex claude-code t3-code screen-skill)
# The image is encrypted and has Passwordless Login on.
expect headless ready omarchy disk-unlock ssh file-watchers browser-sandbox
expect headless missing "${added[@]}" temporary-files

echo "== a dry run changes nothing"
vm ./t1omarchy setup headless --dry-run
expect headless missing "${added[@]}" temporary-files

echo "== the setup survives a restart"
vm ./t1omarchy setup headless
restart
vm 'for _ in {1..60}; do hyprctl instances -j | jq -e "length > 0" >/dev/null && exit; sleep 0.5; done; exit 1' || fail "the desktop does not start by itself"
expect headless ready "${added[@]}" temporary-files disk-unlock agent-screens
[[ $(vm 'sudo snapper -c root --csvout list | wc -l') -gt 1 ]] || fail "there is no snapshot"

vm curl -fsS --retry 60 --retry-delay 1 --retry-connrefused -o /dev/null http://127.0.0.1:3773/ || fail "T3 Code does not answer after the restart"
expect_agent_sudo yes
# As after a setup that was cut short.
vm 'sudo mv /usr/local/lib/t1omarchy/agent-sudo /usr/local/lib/t1omarchy/away'
vm 'echo omarchy | sudo -k -S true' 2>/dev/null || fail "sudo locks everyone out when a file is missing"
vm 'sudo mv /usr/local/lib/t1omarchy/away /usr/local/lib/t1omarchy/agent-sudo'

echo "== a second run has nothing to do"
second=$(vm ./t1omarchy setup headless)
[[ $second == *"Nothing to set up."* ]] || fail "the second run changed something: $second"

echo "== the way back"
vm ./t1omarchy undo
expect headless missing "${added[@]}"
expect headless ready omarchy disk-unlock ssh
expect_agent_sudo no
# It counts after a restart, and one restart in this test is enough.
[[ $(vm systemctl is-enabled tmp.mount) == static ]] || fail "/tmp stays on the disk"
