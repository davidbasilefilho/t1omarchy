#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/machine.sh"
vm 'for _ in {1..60}; do hyprctl --instance 0 version >/dev/null 2>&1 && break; sleep 1; done; mkdir -p ~/agent && ln -sf /bin/bash ~/agent/claude; hyprctl --instance 0 version | head -1; nproc'
vm "cat >~/agent/round" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
screen() { $BIN screen "$@"; }
a=$(screen open omawrite ~/agent/a.md | cut -d' ' -f2)
b=$(screen open omawrite ~/agent/b.md | cut -d' ' -f2)
ok=0; bad=0; keys=0; start=$(date +%s%N)
for r in {1..12}; do
  screen key $a ctrl+a BackSpace >/dev/null; screen key $b ctrl+a BackSpace >/dev/null
  for n in 1 2 3; do
    screen type $a "José$n " >/dev/null 2>~/agent/err & screen type $b "Ana$n " >/dev/null 2>>~/agent/err & wait
  done
  screen key $a ctrl+s & screen key $b ctrl+s & wait
  sleep 1.2
  A=$(cat ~/agent/a.md 2>/dev/null) B=$(cat ~/agent/b.md 2>/dev/null)
  if [[ $A == "José1 José2 José3"* && $B == "Ana1 Ana2 Ana3"* ]]; then ok=$((ok+1)); else
    screen key $a ctrl+s; sleep .5; screen key $b ctrl+s; sleep 1
    echo "round $r: a=[$A] b=[$B] after another save a=[$(cat ~/agent/a.md)] b=[$(cat ~/agent/b.md)] $(cat ~/agent/err)"; bad=$((bad+1)); fi
done
echo "RESULT $BIN ok=$ok bad=$bad ms=$((($(date +%s%N)-start)/1000000))"
screen close $a; screen close $b; rm -f ~/agent/[ab].md; screen stop; sleep 2
END
for run in 1 2 3; do
  vm "cp t1omarchy new; cd ~/agent; BIN=~/new timeout 200 ./claude round" || true
done
# While other programs want the processor.
vm 'for _ in 1 2 3 4; do (timeout 150 sh -c "while :; do :; done" &) ; done; cp t1omarchy busy; cd ~/agent; BIN=~/busy timeout 200 ./claude round' || true
