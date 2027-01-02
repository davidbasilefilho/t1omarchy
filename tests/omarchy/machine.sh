# What the tests share. `boot.sh run` gives them $VM, the command that runs another one on the machine.
# shellcheck shell=bash

vm() { $VM "$@"; }
fail() { echo "FAILED: $*" >&2; exit 1; }
# A command that fails on its own stops the test, and nobody would know which one.
set -E
trap 'echo "FAILED with $?: $BASH_COMMAND (${BASH_SOURCE[0]}:$LINENO)" >&2' ERR

# How the machine came: newer versions of Omarchy keep /tmp on the disk by themselves, and then there is nothing to set up.
own_tmp=$(vm systemctl is-enabled tmp.mount) || true

# expect <mode> <status> <id...>
expect() {
  local mode=$1 status=$2 report id found wanted
  shift 2
  report=$(vm "./t1omarchy check $mode --json") || true
  for id in "$@"; do
    wanted=$status
    [[ $id != temporary-files || $own_tmp == static ]] || wanted=ready
    found=$(jq -r --arg id "$id" '.requirements[] | select(.id == $id) | .status' <<<"$report")
    [[ $found == "$wanted" ]] || fail "$mode: $id is '$found' and not '$wanted'"
  done
}

# The machine lets people in before its desktop runs, which is one of the things that a check looks for.
desktop_runs() {
  vm 'for _ in {1..60}; do hyprctl instances -j | jq -e "length > 0" >/dev/null && exit; sleep 0.5; done; exit 1' ||
    fail "the desktop does not start by itself"
}

# The password of the published image. A person's terminal would ask for it.
sign_in() { vm "echo omarchy | sudo -S sh -c '$1'" 2>/dev/null; }

restart() {
  local before now
  before=$(vm cat /proc/sys/kernel/random/boot_id)
  vm sudo systemctl reboot || true
  for _ in {1..60}; do
    sleep 1
    now=$(vm -o ConnectTimeout=1 cat /proc/sys/kernel/random/boot_id 2>/dev/null) || continue
    # It lets people in before all of it has started.
    [[ $now == "$before" ]] || ! sign_in true || return 0
  done
  fail "the machine did not come back, or takes no password"
}

# expect_agent_sudo <yes|no>: whether an agent passes without a password. Everyone else never does, and
# the password works as before.
expect_agent_sudo() {
  local answer=no said
  # The agent is a shell with its name, and the shell inside is the tool that it runs.
  vm 'mkdir -p ~/agent && ln -sf /bin/bash ~/agent/claude'
  vm "~/agent/claude -c 'bash -c \"sudo -k -n true; exit \\\$?\"; exit \$?'" && answer=yes
  [[ $answer == "$1" ]] || fail "an agent may use sudo: $answer and not $1"
  # More often than the wrong passwords that lock an account.
  vm 'for _ in {1..12}; do sudo -k -n true && exit 1; sudo -k --user root -n true && exit 1; done; true' 2>/dev/null ||
    fail "sudo asks for no password"
  said=$(vm 'sudo -k -n true' 2>&1) || true
  [[ $said != *"try again"* ]] || fail "sudo -n tries more than once: $said"
  echo "sudo -n says: $said"
  vm 'echo wrong | sudo -k -S true' 2>/dev/null && fail "sudo takes a wrong password"
  vm 'echo omarchy | sudo -k -S true' 2>/dev/null || fail "sudo does not take the password"
}

sign_in "echo Defaults timestamp_type=global,timestamp_timeout=60 >/etc/sudoers.d/00-test"
sign_in true
vm omarchy version
