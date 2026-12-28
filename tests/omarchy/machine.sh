# What the tests share. `boot.sh run` gives them $VM, the command that runs another one on the machine.
# shellcheck shell=bash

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
  local before now
  before=$(vm cat /proc/sys/kernel/random/boot_id)
  vm sudo systemctl reboot || true
  for _ in {1..60}; do
    sleep 1
    now=$(vm -o ConnectTimeout=1 cat /proc/sys/kernel/random/boot_id 2>/dev/null) || continue
    [[ $now == "$before" ]] || return 0
  done
  fail "the machine did not come back"
}

# The password of the published image. A person's terminal would ask for it.
vm 'echo omarchy | sudo -S sh -c "echo Defaults timestamp_type=global,timestamp_timeout=60 >/etc/sudoers.d/00-test" && echo omarchy | sudo -S -v' 2>/dev/null
vm omarchy version
