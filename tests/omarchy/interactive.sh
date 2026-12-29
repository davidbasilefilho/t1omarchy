#!/usr/bin/env bash
# A computer that a person uses: set up when it is new, and again when the person already lives in it.
set -euo pipefail
source "$(dirname "$0")/machine.sh"

# The keys that a person presses in the list. x marks a line.
choose() { vm "(sleep 2; printf '$1'; sleep 1; printf '\\r'; sleep 1) | script -qec './t1omarchy setup interactive' /dev/null"; }
protections=(awake crash-restart t3-code)

echo "== a new computer gets only what was chosen"
choose '\033'
expect interactive missing linger temporary-files agent-sudo claude-code codex
# The first line is linger.
choose x
expect interactive ready linger
expect interactive missing temporary-files agent-sudo claude-code codex
expect headless missing "${protections[@]}"
vm ./t1omarchy undo
expect interactive missing linger

echo "== a computer in use keeps what the person has"
vm "script -qec 'omarchy-install-ai-cli codex' /dev/null" >/dev/null
vm 'sudo loginctl enable-linger omarchy
  echo "vm.swappiness = 42" | sudo tee /etc/sysctl.d/99-mine.conf
  mkdir -p ~/project && echo work >~/project/notes
  echo "# mine" >>~/.bashrc
  echo "# mine" >>~/.config/hypr/hyprland.conf' >/dev/null
# Everything of the person and every setting of the machine, without what programs write as they run.
state() {
  vm 'sudo find /etc ~/project ~/.bashrc ~/.config/hypr -type f -exec sha256sum {} + | grep -vE " /etc/(sudoers.d/00-test|\.updated|ld.so.cache)$" | sort -k2
    find /etc/systemd/system -type l -printf "%p %l\n" | sort
    pacman -Qq
    ls /var/lib/systemd/linger'
}
before=$(state)
vm ./t1omarchy setup interactive --add temporary-files,claude-code,agent-sudo
expect_agent_sudo yes
expect interactive ready agent-sudo claude-code codex linger
expect headless missing "${protections[@]}"
[[ $(vm systemctl is-enabled tmp.mount || true) == masked ]] || fail "/tmp stays in memory"
vm ./t1omarchy undo
diff <(echo "$before") <(state) || fail "the way back is not where the person was"
expect interactive ready codex linger
