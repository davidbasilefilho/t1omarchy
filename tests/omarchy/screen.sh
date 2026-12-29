#!/usr/bin/env bash
# The screen of the agents, beside the desktop of a person: several agents at once, each only in its own
# windows. Omarchy needs a graphics card with 3D here, because this is a screen inside another.
set -euo pipefail
source "$(dirname "$0")/machine.sh"

# The person sits in front of this window the whole time.
vm 'for _ in {1..60}; do hyprctl --instance 0 version >/dev/null 2>&1 && break; sleep 1; done
  hyprctl --instance 0 dispatch "hl.dsp.exec_cmd([[foot --app-id person]])"
  for _ in {1..60}; do [[ $(hyprctl --instance 0 -j activewindow | jq -r .class) == person ]] && exit 0; sleep 1; done; exit 1' ||
  fail "the desktop has no window in front"

# Each agent is a shell with the name of one, which stays while its commands come and go.
vm 'mkdir -p ~/agent && ln -sf /bin/bash ~/agent/claude && cat >~/agent/work' <<'END'
name=$1
screen() { ~/t1omarchy screen "$@"; }
new() { screen open "$@" foot sh -c "exec cat >>~/agent/$name.txt" | cut -d' ' -f2; }
set -e
echo $$ >~/agent/$name.pid
window=$(new)
echo "$window" >~/agent/$name.window
other=$(screen claim | cut -d' ' -f2)
for n in {1..20}; do
  screen type "$window" "$name Line $n: a+B=c?
" >/dev/null
  echo "$name Line $n: a+B=c?" >>~/agent/$name.expected
  if ((n % 5 == 0)); then
    screen move "$window" "$other"
    # The windows of the others are out of reach.
    for theirs in ~/agent/*.window; do
      [[ $theirs == ~/agent/$name.window ]] || ! screen type "$(<"$theirs")" "wrong" 2>/dev/null || exit 1
    done
    other=$(screen windows | sed -n '1s/.*: //p' | tr -d ' ' | tr , '\n' | grep -vx "$other")
  fi
done
touch ~/agent/$name.done
[[ $name != stays ]] || sleep 60
END

echo "== agents that start at once share one screen and never a window"
vm 'cd ~/agent
  for name in one two three stays; do ./claude work $name >$name.log 2>&1 & done
  for name in one two three stays; do
    for _ in {1..300}; do [[ -e $name.done ]] && break; sleep 0.2; done
    cat $name.log; diff $name.expected $name.txt || exit 1
  done' || fail "an agent lost text or reached another one"
[[ $(vm 'hyprctl --instance 0 -j activewindow | jq -r .class') == person ]] || fail "the person's window is not in front any more"

echo "== typing tells whether the text arrived"
# The second terminal hides what is typed, as for a password.
said=$(vm "~/agent/claude -c 'for echo in echo -echo; do ~/t1omarchy screen type \$(~/t1omarchy screen open foot sh -c \"stty \$echo; cat\" | cut -d\" \" -f2) Hello; done; true'" 2>&1) || true
[[ $said == "The text is in the window."*"does not tell whether"* ]] || fail "typing said: $said"

echo "== the person watches an agent that works, and can type when it asks"
vm "cat >~/agent/watched" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
screen() { ~/t1omarchy screen "$@"; }
# A key of the person, who has the window of the screen in front.
press() {
  local state screen
  screen=$(hyprctl -j clients | jq -r '.[] | select(.workspace.name == "special:t1omarchy") | .address')
  for state in down up; do
    hyprctl dispatch "hl.dsp.send_key_state({ mods = '', key = '$1', state = '$state', window = 'address:$screen' })" >/dev/null
  done
  sleep 0.3
}
set -e
window=$(screen open foot sh -c "exec cat >~/agent/watched.txt" | cut -d' ' -f2)
screen type "$window" "agent" >/dev/null
screen show
press x
screen ask "Type a letter" >/dev/null
press y
! screen type "$window" "too early" 2>/dev/null
screen hide
sleep 11
screen type "$window" " again
" >/dev/null
sleep 0.5
[[ $(<~/agent/watched.txt) == "agenty again" ]] || { cat ~/agent/watched.txt; exit 1; }
END
vm 'cd ~/agent && ./claude watched' || fail "the person disturbed the agent, or could not help it"

echo "== an agent works in the person's own browser, which stays where it is"
vm './t1omarchy setup interactive --add own-browser --no-snapshot >/dev/null'
vm "cat >~/agent/page.html" <<'END'
<!doctype html><meta charset=utf-8><title>Form</title>
<label>City <input autofocus oninput="document.title = 'Form for ' + value"></label> <label>Code <input type=password></label>
END
vm "cat >~/agent/browses" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
screen() { ~/t1omarchy screen "$@"; }
where() { hyprctl -j clients | jq -r '.[] | select(.title | startswith("Form")) | .workspace.name'; }
becomes() { for _ in {1..30}; do hyprctl -j clients | grep -q "\"title\": \"$1" && return; sleep 0.1; done; false; }
set -ex
window=$(screen browser "file://$HOME/agent/page.html" | cut -d' ' -f2)
[[ $(where) == special:t1omarchy-apart ]]
# The stable Omarchy 4.6 cannot work a window by name.
if screen use "$window" press City --text "São José"; then
  becomes "Form for São José"
  screen use "$window" press City
  screen type "$window" " II" | grep "is in the window"
  ! screen use "$window" press Code --text secret
else
  [[ $(screen use "$window" controls 2>&1) == "This version of Omarchy"* ]]
  screen type "$window" "São José II"
fi
becomes "Form for São José II"
[[ $(hyprctl -j activewindow | jq -r .class) == person ]]
screen show
[[ $(where) == special:t1omarchy ]]
screen hide
# The person comes to help, with the browser in front, and the agent waits meanwhile.
screen ask "Write the city" >/dev/null
screen show
[[ $(hyprctl -j activewindow | jq -r .title) == Form* ]]
! screen type "$window" wrong
screen hide
# The window belongs to the workspace, so another agent cannot use it.
other=$(~/agent/codex -c "~/t1omarchy screen type $window wrong; true" 2>&1)
[[ $other == *"not on a workspace of yours"* ]]
screen close "$window"
sleep 1
[[ -z $(where) ]]
[[ $(hyprctl -j clients | jq '[.[] | select(.class | test("chrom"))] | length') == 1 ]]
END
vm 'cd ~/agent && ln -sf /bin/bash codex && ./claude browses' || fail "an agent could not use the person's browser, or disturbed the person"

echo "== the workspace of an agent is free when the agent ends"
vm './t1omarchy screen stop' 2>/dev/null && fail "one agent ended the screen of another"
held=$(vm "~/agent/claude -c 'for n in {1..10}; do ~/t1omarchy screen claim \$n; done; true' 2>&1") || true
[[ $(grep -c "Another agent has" <<<"$held") == 2 ]] || fail "the agent that is still there does not keep its two workspaces: $held"
vm 'kill $(<~/agent/stays.pid); sleep 0.5'
held=$(vm "~/agent/claude -c 'for n in {1..10}; do ~/t1omarchy screen claim \$n; done; true' 2>&1") || true
[[ $held != *"Another agent has"* ]] || fail "a workspace stays taken: $held"

echo "== the screen ends without a crash notice"
vm './t1omarchy screen stop; for _ in {1..50}; do systemctl --user is-active --quiet t1omarchy-screen.scope || break; sleep 0.2; done
  ! systemctl --user is-active --quiet t1omarchy-screen.scope' || fail "the screen is still there"
crashes=$(vm 'coredumpctl list --no-pager 2>/dev/null' || true)
[[ $crashes != *portal* ]] || fail "a part of the screen crashed: $crashes"
