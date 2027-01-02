#!/usr/bin/env bash
# A computer that a person uses: set up when it is new, and again when the person already lives in it.
set -euo pipefail
source "$(dirname "$0")/machine.sh"

# The keys that a person presses in the list. x marks a line.
choose() { vm "(sleep 2; printf '$1'; sleep 1; printf '\\r'; sleep 1) | script -qec './t1omarchy setup interactive' /dev/null"; }
protections=(awake crash-restart)

echo "== a new computer gets only what was chosen"
choose '\033'
expect interactive missing linger temporary-files agent-sudo claude-code codex t3-code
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
    find ~/.agents ~/.claude/skills ~/.codex/skills -name .system -prune -o -printf "%p %l\n" | sort; cat ~/.agents/AGENTS.md
    pacman -Qq
    ls /var/lib/systemd/linger'
}
before=$(state)
# The window of T3 Code is open, and nothing closes it.
vm 'mkdir -p ~/.t3/userdata && echo "{\"pid\":$$}" >~/.t3/userdata/server-runtime.json; ./t1omarchy setup interactive --add t3-code --no-snapshot' &&
  fail "the service was set up beside the window of T3 Code"
expect interactive missing t3-code
vm ./t1omarchy setup interactive --add temporary-files,disk-room,claude-code,agent-sudo,t3-code,screen-skill
vm curl -fsS --retry 60 --retry-delay 1 --retry-connrefused -o /dev/null http://127.0.0.1:3773/ || fail "T3 Code does not answer"
expect_agent_sudo yes
expect interactive ready agent-sudo claude-code codex disk-room linger t3-code screen-skill
vm 'grep -q "^## Sudo" ~/.agents/AGENTS.md && grep -q "^name: omarchydive-computer-use" ~/.claude/skills/omarchydive-computer-use/SKILL.md' || fail "the agents have no instructions"
# As with an update of Omarchy.
vm '! command -v omarchy-agent-skills-link >/dev/null || omarchy-agent-skills-link /usr/share/omarchy'
expect interactive ready screen-skill
expect headless missing "${protections[@]}"
[[ $own_tmp != static || $(vm systemctl is-enabled tmp.mount || true) == masked ]] || fail "/tmp stays in memory"
vm ./t1omarchy undo
diff <(echo "$before") <(state) || fail "the way back is not where the person was"
expect interactive ready codex linger
