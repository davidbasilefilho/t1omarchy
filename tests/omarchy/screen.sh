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

# The window or the workspace that an answer names first.
vm 'mkdir -p ~/agent && cat >~/agent/the && chmod +x ~/agent/the' <<'END'
#!/bin/bash
sed -En 's/^(window|workspace): //p' | head -n1
END

# Each agent is a shell with the name of one, which stays while its commands come and go.
vm 'mkdir -p ~/agent && ln -sf /bin/bash ~/agent/claude && cat >~/agent/work' <<'END'
name=$1
screen() { ~/t1omarchy screen "$@"; }
new() { screen open "$@" foot sh -c "exec cat >>~/agent/$name.txt" | ~/agent/the; }
set -e
echo $$ >~/agent/$name.pid
window=$(new)
echo "$window" >~/agent/$name.window
other=$(screen claim | ~/agent/the)
for n in {1..20}; do
  screen type "$window" "$name Line $n: a+B=c?
" >/dev/null || {
    # On a busy machine the window may show the text later than typing waits for it, and then nothing is lost.
    sleep 3
    [[ $(tail -n 1 ~/agent/$name.txt) == "$name Line $n: a+B=c?" ]] || { echo "three seconds later $name has:"; cat ~/agent/$name.txt; exit 1; }
  }
  echo "$name Line $n: a+B=c?" >>~/agent/$name.expected
  if ((n % 5 == 0)); then
    screen move "$window" "$other"
    # The windows of the others are out of reach.
    for theirs in ~/agent/*.window; do
      [[ $theirs == ~/agent/$name.window ]] || ! screen type "$(<"$theirs")" "wrong" 2>/dev/null || exit 1
    done
    other=$(screen windows | sed -n 's/^workspaces.*: //p' | tr , '\n' | grep -vx "$other")
  fi
done
touch ~/agent/$name.done
[[ $name != stays ]] || sleep 600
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
said=$(vm "~/agent/claude -c 'for echo in echo -echo; do ~/t1omarchy screen type \$(~/t1omarchy screen open foot sh -c \"stty \$echo; cat\" | ~/agent/the) Hello; done; true'" 2>&1) || true
[[ $said == *"The text is in the window."*"does not show all of the text"* ]] || fail "typing said: $said"

echo "== an agent hears why there is no window, and that one is closed"
vm "cat >~/agent/fails" <<'END'
screen() { ~/t1omarchy screen "$@"; }
set -ex
screen open no-such-program 2>&1 | grep "There is no program"
screen open sh -c "echo no such file; exit 3" 2>&1 | grep "no such file"
window=$(screen open foot | ~/agent/the)
# The person has not chosen that agents may use their browser.
screen browser example.org 2>&1 | grep "has not chosen"
screen close "$window" | grep "note: Closed"
END
vm 'cd ~/agent && ./claude fails' || fail "an agent does not hear what happened"

echo "== an app that names no buttons is worked by the words that it shows"
vm "cat >~/agent/words" <<'END'
screen() { ~/t1omarchy screen "$@"; }
set -ex
screen usage --on
# A terminal that answers a click, as an app that draws its own buttons.
window=$(screen open foot sh -c "stty -echo -icanon; printf '\033[?1000h  Cancel      Save file\n'; head -c 6 >~/agent/clicked; echo; echo Finished; exec cat >/dev/null" | ~/agent/the)
# The stable Omarchy 4.6 has no pointer for agents.
if screen use "$window" screenshot --out ~/agent/words.png; then
  screen use "$window" controls | grep "word,Save file"
  screen use "$window" press "Save file" | grep "Finished"
  [[ $(stat -c %s ~/agent/clicked) == 6 ]]
fi
screen close "$window"
screen usage | grep "Open,"
grep "wait" ~/.local/state/t1omarchy/usage
screen usage --off
END
vm 'cd ~/agent && ./claude words' || fail "an app without names was not worked by its words"

echo "== a link that an app opens reaches the agent and not the person"
vm "cat >~/agent/links" <<'END'
set -ex
# What the desktop starts for an app, as its portal, takes the same way.
~/t1omarchy screen open foot sh -c 'xdg-open "https://example.org/one?a=1&b=]])"; gio open https://example.org/two
  busctl --user call org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop org.freedesktop.portal.OpenURI OpenURI "ssa{sv}" "" https://example.org/three 0; $(command -v chromium || echo google-chrome-stable) https://example.org/five; sleep 60' >~/agent/heard
for _ in {1..50}; do
  ~/t1omarchy screen windows >>~/agent/heard
  grep -q /two ~/agent/heard && grep -q /three ~/agent/heard && grep -q /five ~/agent/heard && break
  sleep 0.2
done
cat ~/agent/heard
for address in "one?a=1&b=]])" two three five; do grep -F "https://example.org/$address" ~/agent/heard; done
! pgrep -a chrom | grep "example.org" || exit 1
~/t1omarchy screen close "$(~/agent/the <~/agent/heard)"
END
vm 'cd ~/agent && ./claude links' || fail "a link of an app did not reach the agent"

echo "== an agent points at what has no name, and saves with a shortcut, while the person's pointer stays"
vm "cat >~/agent/spot.html" <<'END'
<!doctype html><title>Spot</title><input aria-label=Field oninput="document.title = 'Typed ' + value.length"><script>onmousedown = e => document.title = e.button ? 'Right' : 'Left'</script><button onclick="document.title = 'Bought'">Buy now</button><input type=number aria-label=Size onchange="document.title = 'Size ' + value"><select aria-label=Place onchange="document.title = value"><option>Inside<option>Outside</select><button onclick="document.title = 'Counted'">1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30</button>
END
vm "cat >~/agent/points" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
screen() { ~/t1omarchy screen "$@"; }
becomes() { for _ in {1..50}; do screen windows | grep -q "$1" && return; sleep 0.1; done; screen windows; false; }
set -ex
# Omarchy's editor takes ctrl+s only in the window with the focus, and only one of them can have it.
other=$(screen open omawrite ~/agent/other.md | ~/agent/the)
editor=$(screen open omawrite ~/agent/saved.md | ~/agent/the)
program=$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "/usr/share/applications/$(omarchy-cmd-default-browser)" | head -n1)
browser=$(screen open "$program" --user-data-dir="$HOME/agent/own" --no-first-run --force-renderer-accessibility "file://$HOME/agent/spot.html" | ~/agent/the)
for n in {1..5}; do
  screen type "$editor" "José$n " &
  screen type "$other" "Ana$n " &
  wait
done
screen key "$editor" ctrl+s &
screen key "$other" ctrl+s &
wait
for _ in {1..50}; do grep -qs José ~/agent/saved.md && grep -qs Ana ~/agent/other.md && break; sleep 0.1; done
grep "José1 José2 José3 José4 José5" ~/agent/saved.md
grep "Ana1 Ana2 Ana3 Ana4 Ana5" ~/agent/other.md
becomes Spot
# The stable Omarchy 4.6 has no pointer for agents.
if screen use "$browser" controls >/dev/null 2>&1; then
  pointer=$(hyprctl cursorpos)
  screen use "$browser" click 200 300
  becomes Left
  # A browser tells what is on its page a moment after it shows it.
  for _ in {1..50}; do screen use "$browser" controls | grep -q ',Field' && break; sleep 0.1; done
  screen use "$browser" controls
  # Omarchy fills this field with a keyboard that writes wherever the focus is.
  long=$(printf 'field%.0s' {1..60})
  screen use "$browser" press Field --text "$long" --no-changes &
  for n in {1..6}; do screen type "$other" "x"; done
  wait $!
  becomes "Typed 300"
  screen use "$browser" click 200 300 --button right
  becomes Right
  # Omarchy's command would ask on the desktop before this one.
  screen use "$browser" press "Buy now"
  becomes Bought
  # The right button left the menu of the browser open, which takes the keys.
  screen key "$browser" Escape
  # The page takes a number only when the cursor leaves the field, and a name may have the number of a control in it.
  size=$(screen use "$browser" controls | grep -oP '^  \K\d+(?=,spin button,Size)')
  screen use "$browser" press "$size" --text 42 --no-changes
  becomes "Size 42"
  screen use "$browser" press Place --text Outside --no-changes
  becomes Outside
  ! screen use "$browser" click 200 30000 || false
  ! screen key "$other" Retrun || false
  [[ $(hyprctl cursorpos) == "$pointer" ]]
  # LibreOffice takes Tabs that come too fast for one, and a dialog of it comes a while after its shortcut.
  sheet=$(screen open libreoffice --calc --norestore | ~/agent/the)
  # The first time it welcomes with a dialog, which would take the keys and press its own buttons with them.
  if welcome=$(screen windows | grep -oP '^  \K\w+(?=.*Welcome to)'); then
    screen type "$sheet" $'x\n' 2>&1 | grep "in front of this window"
    screen close "$welcome"
  fi
  screen type "$sheet" $'one\t\t\ttwo\n'
  screen use "$sheet" read | grep 'A1: one | D1: two'
  # Also after a text that keeps it busy, and with letters that the keyboard does not have.
  screen key "$sheet" ctrl+Home
  screen type "$sheet" "$(for n in {1..20}; do printf 'Diária %s\t2\t780\t=B%s*C%s\n' "$n" "$n" "$n"; done; printf 'Total\t\t\t=SUM(D1:D20)')"$'\n' || { screen use "$sheet" read; false; }
  screen use "$sheet" read | grep 'A21: Total | D21: 31200'
  screen key "$sheet" ctrl+a Delete ctrl+Home
  # A key that opens nothing is told as soon as the program rests.
  ! screen do "$sheet" >~/agent/none 2>&1 <<<$'key ctrl+Home\nnew' || false
  grep "nothing left to do" ~/agent/none
  screen type "$sheet" $'one\t\t\ttwo\n'
  # It lists each menu twice, and a way through one is a single command.
  screen use "$sheet" press Format Columns "Width..." >~/agent/dialog
  for _ in {1..20}; do screen windows | grep -q 'soffice,Column Width' && break; sleep 0.3; done
  screen use "$(screen windows | grep -oP '^  \K\w+(?=.*soffice,Column Width)')" press Cancel --no-changes
  # A slow machine needs seconds for the first dialog, and then a later command names it.
  screen key "$sheet" ctrl+1 >~/agent/dialog
  for _ in {1..20}; do grep -q 'soffice,Format Cells' ~/agent/dialog && break; sleep 0.3; screen use "$sheet" screenshot >>~/agent/dialog; done
  grep -A1 '^opened' ~/agent/dialog | grep 'soffice,Format Cells'
  screen close "$(screen windows | grep -oP '^  \K\w+(?=.*soffice,Format Cells)')"
  # A whole task is one program in bash, and what waits after a step that failed is not written again.
  ! screen do "$sheet" >~/agent/stopped <<'STEPS' || false
name=trip
press Nowhere
press Format Columns "Width..."
new
press "column width" --text "4 cm" OK
key ctrl+s
new
press --text "$HOME/agent/$name.ods" Save
STEPS
  grep "stopped at line 2: press Nowhere" ~/agent/stopped
  screen do --go-on "$(grep -oP '(?<=--go-on )\w+' ~/agent/stopped)" <<<'text >/dev/null'
  for _ in {1..50}; do [[ -s ~/agent/trip.ods ]] && break; sleep 0.2; done
  unzip -p ~/agent/trip.ods content.xml | grep -qE 'column-width="(4cm|1\.57[0-9]*in)"'
  screen do "$sheet" <<<'if press; do' 2>&1 | grep "nothing was done"
  # What the program asks stops the steps with its words, and the next program answers it.
  for _ in {1..50}; do screen windows | grep -q ",soffice," || break; sleep 0.2; done
  ! screen do "$sheet" >~/agent/asked 2>&1 <<'STEPS' || { cat ~/agent/asked; false; }
type $'x\n'
key ctrl+w
press Bold
STEPS
  cat ~/agent/asked
  grep "brought up a message" ~/agent/asked
  screen do "$sheet" <<<'press Cancel'
  pkill soffice
  for _ in {1..50}; do screen windows | grep -q "^  $sheet" || break; sleep 0.2; done
  # The next agent hears which dialogs the program has.
  screen open libreoffice --calc --norestore >~/agent/known
  grep 'Column Width,"press Format Columns' ~/agent/known
  pkill soffice
fi
screen close "$editor"
screen close "$other"
screen close "$browser"
END
vm 'cd ~/agent && ./claude points' || fail "an agent could not point or save, or moved the person's pointer"

echo "== the person watches an agent that works, and can type when it asks"
vm "cat >~/agent/watched" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
screen() { ~/t1omarchy screen "$@"; }
# Keys of the person, who has the window of the screen in front, held down together.
press() {
  local screen key state=down
  screen=$(hyprctl -j clients | jq -r '.[] | select(.workspace.name == "special:t1omarchy") | .address')
  for key in "$@" up $(printf '%s\n' "$@" | tac); do
    [[ $key == up ]] && state=up && continue
    hyprctl dispatch "hl.dsp.send_key_state({ mods = '', key = '$key', state = '$state', window = 'address:$screen' })" >/dev/null
  done
  sleep 0.3
}
set -e
window=$(screen open foot sh -c "exec cat >~/agent/watched.txt" | ~/agent/the)
elsewhere=$(screen claim | ~/agent/the)
hidden=$(screen open --workspace "$elsewhere" foot sh -c "exec cat >~/agent/hidden.txt" | ~/agent/the)
screen type "$window" "agent" >/dev/null
screen show
press x
press Shift_L x
screen ask "Type a letter" >/dev/null
# The person starts to type while Omarchy fills a field for the agent, with a keyboard that follows the focus.
program=$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "/usr/share/applications/$(omarchy-cmd-default-browser)" | head -n1)
browser=$(screen open --workspace "$elsewhere" "$program" --user-data-dir="$HOME/agent/own" --no-first-run --force-renderer-accessibility "file://$HOME/agent/spot.html" | ~/agent/the)
if screen use "$browser" controls >/dev/null 2>&1; then
  for _ in {1..50}; do screen use "$browser" controls | grep -q ',Field' && break; sleep 0.1; done
  # Long enough to come in between. Chrome takes 2 GB for three times as much, and the screen has 1.4 GB on this machine.
  screen use "$browser" press Field --text "$(printf 'field%.0s' {1..1500})" --no-changes >~/agent/stopped 2>&1 &
  # The page tells of the text only when nearly all of it is there, so this looks for the command that writes.
  for _ in {1..500}; do pgrep -f "computer press Field" >/dev/null && break; sleep 0.02; done
  sleep 0.2
  press y
  wait $! && { echo "the agent went on:"; cat ~/agent/stopped; exit 1; }
  grep "The person began" ~/agent/stopped || { cat ~/agent/stopped; exit 1; }
else
  press y
fi
# What the agent does elsewhere takes no key of the person, not even the first one.
for n in {1..8}; do screen type "$hidden" "$n" >/dev/null; done &
sleep 0.2
press Shift_L y
wait $!
! timeout 3 ~/t1omarchy screen type "$window" "too early" || false
screen hide
screen type "$hidden" "
" >/dev/null
# It waits until the person has stopped.
screen type "$window" " again
" >/dev/null
typed="agentyY again"
if screen use "$browser" controls >/dev/null 2>&1; then
  # An agent points on another workspace, and the person still types where they are.
  screen show
  screen ask "Type another letter" >/dev/null
  screen use "$browser" click 200 300 >/dev/null
  press z
  press Return
  typed+=$'\nz'
fi
sleep 0.5
[[ $(<~/agent/watched.txt) == "$typed" && $(<~/agent/hidden.txt) == 12345678 ]] || { cat ~/agent/watched.txt ~/agent/hidden.txt; exit 1; }
# The bar draws what the agent does from a file that is there only while the person watches. It has no text that a window
# keeps to itself, as a password.
acts=$XDG_RUNTIME_DIR/t1omarchy-acts.json
quiet=$(screen open --workspace "$elsewhere" foot sh -c "stty -echo; exec cat >/dev/null" | ~/agent/the)
screen show "$elsewhere"
screen type "$quiet" "hunter22" >/dev/null 2>&1 || true
cat "$acts"
jq -e '.kind == "type" and .text == "…" and .window[2] > 0.1 and .screen[2] > 0.5' "$acts"
screen key "$quiet" ctrl+l
jq -e '.kind == "key" and .text == "ctrl+l"' "$acts"
jq -e '[.recent[-2:][].text] == ["…", "ctrl+l"]' "$acts"
if screen use "$browser" controls >/dev/null 2>&1; then
  screen use "$browser" click 200 300 >/dev/null
  jq -e '.kind == "click" and .at[0] > .window[0]' "$acts"
  screen use "$browser" drag 200 300 300 350 >/dev/null
  jq -e '.kind == "drag" and .to[0] > .at[0] and .to[1] > .at[1]' "$acts"
  screen use "$browser" press Field --text "short" --no-changes
  cat "$acts"
  jq -e '.kind == "press" and .text == "Field" and .at[1] > .window[1]' "$acts"
fi
screen hide
[[ ! -e $acts ]]
screen close "$quiet"
screen close "$browser" >/dev/null
END
vm 'cd ~/agent && ./claude watched' || fail "the person disturbed the agent, or could not help it"

echo "== an agent works in the person's own browser, which stays where it is"
vm 'mkdir -p ~/.t3/userdata && echo "{\"kept\": 1}" >~/.t3/userdata/settings.json'
vm './t1omarchy setup interactive --add own-browser --no-snapshot >/dev/null'
[[ $(vm 'cat ~/.config/environment.d/t1omarchy-browser.conf') == ACCESSIBILITY_ENABLED=1 ]] || fail "a browser that starts while the switch is off shows no pages"
[[ $(vm 'jq -c . ~/.t3/userdata/settings.json') == '{"kept":1,"enableAgentBrowserAccess":false}' ]] || fail "T3 Code still gives agents its own browser"
vm "cat >~/agent/plays.html" <<'END'
<!doctype html><title>Plays</title><script>onkeydown = () => { const c = new AudioContext(), o = c.createOscillator(); o.connect(c.destination); o.start() }</script>
END
vm "cat >~/agent/shop.html" <<'END'
<!doctype html><title>Shop</title><label>Name <input></label> <button onclick="document.title = 'Ordered by ' + document.querySelector('input').value">Place order</button>
END
vm "cat >~/agent/sends.html" <<'END'
<!doctype html><title>Sends</title><input type=file id=file hidden onchange="document.title = 'Sends ' + files[0].name"> <button onclick="file.click()">Choose</button>
END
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
window=$(screen browser "file://$HOME/agent/page.html" | ~/agent/the)
[[ $(where) == special:t1omarchy-apart ]]
# The stable Omarchy 4.6 cannot work a window by name.
if screen use "$window" press City --text "São José"; then
  becomes "Form for São José"
  screen use "$window" press City
  screen type "$window" " II" | grep "is in the window"
  ! screen use "$window" press Code --text secret || false
else
  screen use "$window" controls 2>&1 | grep "This version of Omarchy"
  screen type "$window" "São José II"
fi
becomes "Form for São José II"
[[ $(hyprctl -j activewindow | jq -r .class) == person ]]
screen show
[[ $(where) == special:t1omarchy ]]
# It has the whole space, because the window of the screen is empty and stays away.
[[ $(hyprctl -j clients | jq '[.[] | select(.workspace.name == "special:t1omarchy")] | length') == 1 ]]
screen hide
# Every keyboard that takes over goes to all the programs of the person, so an address does not change it with each letter.
hyprctl dispatch 'hl.dsp.exec_cmd("WAYLAND_DEBUG=1 foot --app-id counts tail -f /dev/null 2>$HOME/agent/keyboards", { workspace = "9 silent", no_initial_focus = true })'
keyboards() { grep -c 'keyboard.*keymap(' ~/agent/keyboards 2>/dev/null || true; }
for _ in {1..50}; do (($(keyboards))) && break; sleep 0.2; done
(($(keyboards))) || { head -c 3000 ~/agent/keyboards; false; }
before=$(keyboards)
window=$(screen browser --window "$window" "file://$HOME/agent/page.html?q=this%20is%20Long_enough&to=(count)+every~letter#é" | ~/agent/the)
echo "keyboards: $before, then $(keyboards), input methods: $(pgrep -c fcitx5)"
(($(keyboards) - before < 30))
hyprctl dispatch 'hl.dsp.window.close({ window = "class:counts" })'
sleep 1
screen type "$window" "São José II"
becomes "Form for São José II"
# The person comes to help, with the browser in front, and the agent waits meanwhile.
screen ask "Write the city" >/dev/null
screen show
[[ $(hyprctl -j activewindow | jq -r .title) == Form* ]]
! timeout 3 ~/t1omarchy screen type "$window" wrong || false
screen hide
# The window belongs to the workspace, so another agent cannot use it.
~/agent/codex -c "~/t1omarchy screen type $window wrong; true" 2>&1 | grep "not on a workspace of yours"
# When it closes in front of the person, they go on to the next workspace with a window of an agent, as with any window.
bar() { jq -r "$1" "$XDG_RUNTIME_DIR/t1omarchy-bar.json"; }
screen show
at=$(bar .shown)
other=$((at % 10 + 1))
screen claim "$other"
next=$(screen open --workspace "$other" foot | ~/agent/the)
screen show "$at"
[[ $(where) == special:t1omarchy ]]
hyprctl dispatch "hl.dsp.window.close({ window = 'address:$(hyprctl -j clients | jq -r '.[] | select(.title | startswith("Form")) | .address')' })"
sleep 1.5
bar .
[[ -z $(where) && $(bar .inside) == true && $(bar .shown) == "$other" ]]
[[ $(hyprctl -j monitors | jq -r '.[0].specialWorkspace.name') == special:t1omarchy ]]
# After the last one it goes back to one before it, where agents of the tests above left windows.
screen close "$next"
sleep 1
[[ $(bar .inside) == true && $(bar .shown) != "$other" ]]
screen hide
[[ $(bar .inside) == false ]]
# What a page plays does not reach the person, and the agent hears it.
window=$(screen browser "file://$HOME/agent/plays.html" | ~/agent/the)
screen key "$window" a
sleep 2
screen listen 2 | grep "sound-"
pw-dump | jq -e '. as $all | [.[] | select(.info.props?["media.class"] == "Stream/Output/Audio").id] as $streams |
  [.[] | select(.type == "PipeWire:Interface:Link" and (.info["output-node-id"] | IN($streams[]))).info["input-node-id"] as $sink |
    $all[] | select(.id == $sink).info.props["node.name"]] | unique == ["t1omarchy"]'
screen close "$window"
sleep 1
window=$(screen browser "file://$HOME/agent/shop.html" | ~/agent/the)
if screen use "$window" controls >/dev/null 2>&1; then
  # One command fills the form and sends it, and a list has no button of the browser itself.
  screen use "$window" press Name --text "Ana" "Place order"
  becomes "Ordered by Ana"
  screen use "$window" controls | grep "controls\[2\]"
fi
# The dialog for a file, which the portal of the desktop opens, is one more window of the agent and not in front of the person.
sends=$(screen browser "file://$HOME/agent/sends.html" | ~/agent/the)
if screen use "$sends" controls >/dev/null 2>&1; then
  screen use "$sends" press Choose
  for _ in {1..50}; do [[ $(screen windows | grep -c '^  p') == 3 ]] && break; sleep 0.2; done
  hyprctl -j clients | jq -c '.[] | [.class, .title, .workspace.name, .tags]'
  screen windows
  [[ $(screen windows | grep -c '^  p') == 3 ]]
  [[ $(hyprctl -j clients | jq '[.[] | select(.workspace.name == "special:t1omarchy-apart")] | length') == 3 ]]
  [[ $(hyprctl -j activewindow | jq -r .class) == person ]]
  dialog=$(screen windows | grep '^  p' | grep -v 'Sends\|Ordered' | grep -oP '^  \Kp[0-9a-f]+')
  screen use "$dialog" press Agent --no-changes
  sleep 1
  screen type "$dialog" sends.html
  # The search takes its time on a slow computer, and Return without a result does nothing.
  for _ in {1..5}; do
    sleep 3
    screen key "$dialog" Return || true
    becomes "Sends sends.html" && break
  done
  screen windows
  becomes "Sends sends.html"
  [[ $(screen windows | grep -c '^  p') == 2 ]]
fi
screen close "$sends"
sleep 1
# A page that comes late is there in the answer.
cd ~/agent; python3 -c 'import http.server, time
class Slow(http.server.SimpleHTTPRequestHandler):
    def do_GET(self): time.sleep(2); super().do_GET()
http.server.HTTPServer(("127.0.0.1", 8123), Slow).serve_forever()' >/dev/null 2>&1 &
server=$!
late=$(screen browser --window "$window" "http://127.0.0.1:8123/shop.html")
kill $server
window=$(~/agent/the <<<"$late")
if screen use "$window" controls >/dev/null 2>&1; then grep "controls\[2\]" <<<"$late"; fi
window=$(screen browser --window "$window" "file://$HOME/agent/page.html" | ~/agent/the)
[[ $(screen windows | grep -c '^  p') == 1 ]]
screen close "$window"
sleep 1
# The browser was closed before, and nothing of it stays with the person.
persons() { hyprctl -j clients | jq -r '.[] | select(.class | test("chrom")) | .workspace.name'; }
[[ -z $(persons) ]]
# All the windows that the browser brings back stay out of the way of the person.
program=$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "/usr/share/applications/$(omarchy-cmd-default-browser)" | head -n1)
for n in 1 2; do
  hyprctl dispatch 'hl.dsp.exec_cmd("'"$program"' --new-window about:blank", { workspace = "9 silent", no_initial_focus = true })'
  for _ in {1..50}; do [[ $(persons | wc -l) == "$n" ]] && break; sleep 0.2; done
done
# It writes down which windows are open only every few seconds.
sleep 3
process=$(hyprctl -j clients | jq '[.[] | select(.class | test("chrom"))][0].pid')
kill "$process"
while kill -0 "$process" 2>/dev/null; do sleep 0.2; done
# A browser does not trust a change of this setting in its files, but takes it from the machine.
echo omarchy | sudo -S sh -c 'for folder in chromium opt/chrome; do
  mkdir -p /etc/$folder/policies/managed && echo "{\"RestoreOnStartup\": 1}" >/etc/$folder/policies/managed/test.json; done' 2>/dev/null
here=$(hyprctl -j activeworkspace | jq -r .name)
window=$(screen browser "file://$HOME/agent/page.html" | ~/agent/the)
screen close "$window"
sleep 1
[[ $(persons | wc -l) == 2 && $(persons | sort -u | wc -l) == 1 && $(persons | sort -u) != "$here" ]]
[[ $(hyprctl -j activewindow | jq -r .class) == person ]]
END
vm 'cd ~/agent && ln -sf /bin/bash codex && ./claude browses' || fail "an agent could not use the person's browser, or disturbed the person"

echo "== the person moves in the screen with their own shortcuts, and the bar follows"
on_bar() { vm 'jq -c ".bar.layout | [.[][].id]" ~/.config/omarchy/shell.json'; }
vm './t1omarchy setup interactive --add bar-button --no-snapshot >/dev/null' ||
  fail "the bar did not take the button: $(vm 'pgrep -af "quickshell|qs "; systemctl --user show-environment | grep WAYLAND; ls -t $XDG_RUNTIME_DIR/wayland-*' 2>&1)"
expect interactive ready bar-button
[[ $(on_bar) == *'"t1omarchy.workspaces"'* && $(on_bar) != *'"omarchy.workspaces"'* ]] || fail "the bar has not changed: $(on_bar)"
# Omarchy's own numbers answer this, and they are inside the button's widget now.
vm 'sleep 1; export $(systemctl --user show-environment | grep -E "^(WAYLAND_DISPLAY|OMARCHY_PATH)="); omarchy-shell omarchy.workspaces refresh' || fail "the widget of the bar did not load"
vm "cat >~/agent/walks" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
screen() { ~/t1omarchy screen "$@"; }
under() { hyprctl -j monitors | jq -r '.[0].activeWorkspace.name'; }
bar() { sleep 0.5; jq -r "$1" "$XDG_RUNTIME_DIR/t1omarchy-bar.json"; }
# A key goes through the shortcuts here, not to a window. This keyboard has its keys in other places.
export WAYLAND_DISPLAY=$(hyprctl instances -j | jq -r --arg it "$HYPRLAND_INSTANCE_SIGNATURE" '.[] | select(.instance == $it) | .wl_socket')
# Takes over what the agents before left, and walks on two in a row with an empty one after them.
free=" "
for n in {1..10}; do screen claim "$n" >/dev/null 2>&1 && free+="$n "; done
for window in $(screen windows | sed -n 's/^  \([^,]*\),.*/\1/p'); do screen close "$window"; done
for n in {1..8}; do [[ $free == *" $n $((n + 1)) $((n + 2)) "* ]] && break; done
hyprctl eval 'hl.config({ input = { resolve_binds_by_sym = true }, general = { layout = "scrolling" } })
  hl.bind("ALT + 3", hl.dsp.focus({ workspace = "'$n'" })) hl.bind("ALT + n", hl.dsp.focus({ workspace = "+1" }))'
set -ex
home=$(under)
screen open --workspace "$n" foot >/dev/null
last=$(screen open --workspace $((n + 1)) foot cat -v | ~/agent/the)
dark() { hyprctl -j clients | jq -r '.[] | select(.class == "aquamarine") | .workspace.name'; }
[[ $(dark) == special:t1omarchy-rest ]]
screen show
[[ $(dark) == special:t1omarchy ]]
[[ $(bar .inside) == true ]]
wtype -M alt -k 3 -m alt
[[ $(bar .shown) == "$n" ]]
wtype -M alt -k n -m alt
[[ $(bar .shown) == $((n + 1)) ]]
# Windows are laid out as on the desktop of the person.
[[ $(hyprctl --instance "$(bar .screen)" -j getoption general:layout | jq -r .str) == scrolling ]]
# What the agent does is drawn over the screen.
for _ in {1..20}; do hyprctl -j layers | grep t1omarchy-acts && break; sleep 0.1; done
hyprctl -j layers | grep t1omarchy-acts
# A picture of the screen leaves the person where they are, also with a window of theirs under it.
if screen claim "$home" >/dev/null 2>&1; then
  under_me=$(screen open --workspace "$home" foot | ~/agent/the)
  screen show "$home"
  timeout 20 omarchy-capture-screenshot smart >/dev/null 2>&1 &
  sleep 2
  wtype -k Return
  sleep 2
  hyprctl -j activewindow | jq -c '{class, workspace}'
  hyprctl -j workspaces | jq -c '.[] | {name, windows}'
  [[ $(bar .inside) == true && $(bar .shown) == "$home" ]]
  screen show $((n + 1))
  screen close "$under_me"
fi
for way in fullscreen smart; do
  timeout 20 omarchy-capture-screenshot "$way" >~/agent/picture.log 2>&1 &
  sleep 2
  hyprctl -j layers | jq -r '.[].levels[][].namespace' | xargs
  [[ $way == fullscreen ]] || wtype -k Return
  sleep 2
  hyprctl -j activewindow | jq -c '{class, workspace}'
  cat ~/agent/picture.log
  [[ $(bar .inside) == true && $(bar .shown) == $((n + 1)) ]]
done
# On some desktops the focus goes to a window beneath, or on another workspace, when the picture is taken, and Hyprland
# puts the screen away for it.
hyprctl eval 'puts_away = hl.on("layer.closed", function() hl.dispatch(hl.dsp.workspace.toggle_special("t1omarchy")) hl.dispatch(hl.dsp.focus({ workspace = "'$home'" })) end)'
timeout 20 omarchy-capture-screenshot smart >/dev/null 2>&1 &
sleep 2
wtype -k Return
sleep 2
hyprctl eval 'puts_away:remove()'
[[ $(bar .inside) == true && $(bar .shown) == $((n + 1)) && $(under) == $((n + 1)) && $(dark) == special:t1omarchy ]]
# What is drawn over the screen goes with the person at once, also while the screen is too busy to say so.
busy=$(hyprctl -j clients | jq -r '.[] | select(.class == "aquamarine") | .pid')
kill -STOP "$busy"
hyprctl dispatch 'hl.dsp.workspace.toggle_special("t1omarchy")'
sleep 0.5
drawn=$(hyprctl -j layers | grep -c t1omarchy-acts || true)
kill -CONT "$busy"
[[ $drawn == 0 ]]
sleep 1
screen show $((n + 1))
# Nobody is on the next one, so it is the person's own.
wtype -M alt -k n -m alt
[[ $(bar .inside) == false && $(under) == $((n + 2)) && $(dark) == special:t1omarchy-rest ]]
# They left with Alt still down, and the keys of the agent come without it.
screen key "$last" x y z Return
sleep 0.5
screen use "$last" read | tee /dev/stderr | grep xyz
hyprctl dispatch "hl.dsp.focus({ workspace = '$home' })"
# The last window of a workspace closes in front of the person, and they go on to another one, or home when it was the last of all.
screen show $((n + 1))
screen close "$last"
sleep 0.5
[[ $(bar .inside) == true && $(bar .shown) != $((n + 1)) && $(dark) == special:t1omarchy ]]
screen hide
[[ $(bar .inside) == false && $(under) == "$home" && $(dark) == special:t1omarchy-rest ]]
screen show "$n"
[[ $(bar .shown) == "$n" ]]
# What the person opens there comes up on their own workspace, and they are there too.
hyprctl dispatch 'hl.dsp.exec_cmd([[foot --app-id opened]])'
sleep 2
hyprctl -j clients | jq -c '.[] | {class, workspace: .workspace.name}'
[[ $(hyprctl -j activewindow | jq -r '"\(.class) \(.workspace.name)"') == "opened $home" ]]
[[ $(bar .inside) == false && $(under) == "$home" ]]
# Their own windows are not seen behind the screen, and are there again when they leave.
seen() { hyprctl getprop class:opened opacity; }
[[ $(seen) == 1 ]]
screen show "$n"
hyprctl dispatch "hl.dsp.window.move({ workspace = '$(under)', follow = false, window = 'class:opened' })"
sleep 0.3
[[ $(seen) == 0 ]]
hyprctl dispatch "hl.dsp.window.move({ workspace = '$home', follow = false, window = 'class:opened' })"
screen hide
sleep 0.3
[[ $(seen) == 1 ]]
pkill -f 'app-id opened'
screen show "$n"
# What the button does.
hyprctl --instance "$(bar .screen)" eval 'screen.hide()'
[[ $(bar .inside) == false && $(under) == "$home" ]]
# The bar says where the person is, also when a click comes before the last one is done or the desktop reads
# its settings again.
up() { hyprctl -j monitors | jq -r '.[0].specialWorkspace.name == "special:t1omarchy"'; }
screen show & screen hide & wait %1 %2
[[ $(bar .inside) == "$(up)" ]]
screen show
hyprctl reload
sleep 1.5
wtype -M alt -k 3 -m alt || true
screen hide
[[ $(bar .inside) == false && $(up) == false && $(under) == "$home" ]]
END
vm 'cd ~/agent && ./claude walks' || fail "the shortcuts of the person did not move them in the screen"
vm ./t1omarchy undo
[[ $(on_bar) == *'"omarchy.workspaces"'* && $(on_bar) != *t1omarchy* ]] || fail "undo left the bar changed: $(on_bar)"
[[ $(vm 'jq -c . ~/.t3/userdata/settings.json') == '{"kept":1}' ]] || fail "undo left the setting of T3 Code changed"
vm '[[ ! -e ~/.config/environment.d/t1omarchy-browser.conf ]]' || fail "undo left the setting for the browser"

echo "== the workspace of an agent is free when the agent ends"
vm './t1omarchy screen stop' || fail "an agent that is done could not say so"
vm './t1omarchy screen windows' >/dev/null || fail "one agent ended the screen of another"
vm 'systemctl --user stop t1omarchy-screen.scope' 2>/dev/null && fail "systemd ended the screen of an agent"
held=$(vm "~/agent/claude -c 'for n in {1..10}; do ~/t1omarchy screen claim \$n; done; true' 2>&1") || true
[[ $(grep -c "Another agent has" <<<"$held") == 2 ]] || fail "the agent that is still there does not keep its two workspaces: $held"
vm 'kill $(<~/agent/stays.pid); sleep 0.5'
held=$(vm "~/agent/claude -c 'for n in {1..10}; do ~/t1omarchy screen claim \$n; done; true' 2>&1") || true
[[ $held != *"Another agent has"* ]] || fail "a workspace stays taken: $held"

echo "== what an agent left open closes by itself, and one that is done closes only its own"
vm "cat >~/agent/leaves" <<'END'
screen() { ~/t1omarchy screen "$@"; }
rules() { hyprctl --instance "$(jq -r .screen "$XDG_RUNTIME_DIR/t1omarchy-bar.json")" eval "$1"; }
set -ex
idle=$(screen open foot | ~/agent/the)
busy=$(screen open foot sh -c 'while :; do :; done' | ~/agent/the)
rules 'screen.tidy()'
sleep 5
rules 'screen.tidy(nil, 600)'
screen windows | grep "$idle"
sleep 5
rules 'screen.tidy(nil, 4)'
for _ in {1..50}; do screen windows | grep -q "$idle" || break; sleep 0.1; done
screen windows | tee ~/agent/left
! grep "$idle" ~/agent/left
grep "$busy" ~/agent/left
screen key "$idle" Return 2>&1 | grep "no agent used it"
screen stop
! ~/t1omarchy screen windows | grep "$busy"
END
vm 'cd ~/agent && ./claude leaves' || fail "windows that nobody uses stay, or one that works was closed"

echo "== the person hears nothing of the screen, and an agent can listen to it"
vm "cat >~/agent/plays" <<'END'
~/t1omarchy screen open foot sh -c "for player in paplay pw-play; do ffmpeg -v error -y -f lavfi -i sine -t 20 /tmp/\$player.wav; \$player /tmp/\$player.wav & done; wait" >/dev/null
sink=$(pactl list short sinks | awk '$2 == "t1omarchy" { print $1 }')
for _ in {1..50}; do [[ $(pactl list short sink-inputs | cut -f2 | grep -cx "$sink") == 2 ]] && break; sleep 0.2; done
[[ $(pactl list short sink-inputs | cut -f2 | grep -cx "$sink") == 2 ]] || { pactl list short sinks; pactl list short sink-inputs; pactl get-default-sink; exit 1; }
heard=$(~/t1omarchy screen listen 3 | sed -n 's/^recording: //p')
ffmpeg -i "$heard" -af volumedetect -f null - 2>&1 | grep "max_volume: -[1-4]" || { echo "recorded: $heard"; pactl list sink-inputs; pactl list sinks; pw-link -l; exit 1; }
# Another agent does not hear it, and nothing of the recording stays.
~/agent/codex -c '~/t1omarchy screen claim >/dev/null; ~/t1omarchy screen listen 2; true' | grep "No window of yours" || exit 1
! pactl list short sinks | grep t1omarchy-listen || exit 1
pkill paplay; pkill pw-play
~/t1omarchy screen listen 1 | grep "No window of yours"
END
vm 'cd ~/agent && ./claude plays' || fail "the person hears an agent, or an agent cannot"

echo "== the button opens the screen only when an agent is there"
vm "cat >~/agent/opens" <<'END'
export HYPRLAND_INSTANCE_SIGNATURE=${HYPRLAND_INSTANCE_SIGNATURE:-$(hyprctl instances -j | jq -r '.[0].instance')}
up() { hyprctl -j monitors | jq -r '.[0].specialWorkspace.name == "special:t1omarchy"'; }
becomes() { for _ in {1..50}; do [[ $(up) == "$1" ]] && return; sleep 0.2; done; false; }
set -ex
~/t1omarchy screen stop
for _ in {1..50}; do systemctl --user is-active --quiet t1omarchy-screen.scope || break; sleep 0.2; done
# On its own, without the program that started it.
(setsid --fork bash -c '~/t1omarchy screen toggle &')
sleep 2
[[ $(up) == false ]]
! systemctl --user is-active --quiet t1omarchy-screen.scope
~/t1omarchy screen open foot
(setsid --fork bash -c '~/t1omarchy screen toggle &')
becomes true
(setsid --fork bash -c '~/t1omarchy screen toggle &')
becomes false
# The screen ends, or is killed, in front of the person, also right after something closed: they are back where they came
# from, and see their window.
under() { hyprctl -j monitors | jq -r '.[0].activeWorkspace.name'; }
home=$(under)
other=$((home % 10 + 1))
hyprctl dispatch 'hl.dsp.exec_cmd([[foot --app-id returns]])'
for _ in {1..50}; do hyprctl -j clients | grep -q returns && break; sleep 0.1; done
for way in stop kill; do
  ~/t1omarchy screen claim "$other"
  ~/t1omarchy screen open --workspace "$other" foot
  ~/t1omarchy screen show "$other"
  becomes true
  [[ $(under) != "$home" && $(hyprctl getprop class:returns opacity) == 0 ]]
  hyprctl eval 't1omarchy.closes = 1'
  if [[ $way == stop ]]; then ~/t1omarchy screen stop; else kill -KILL "$(hyprctl -j clients | jq -r '.[] | select(.class == "aquamarine") | .pid')"; fi
  becomes false
  for _ in {1..50}; do systemctl --user is-active --quiet t1omarchy-screen.scope || break; sleep 0.2; done
  sleep 0.5
  hyprctl -j activewindow | jq -c '{class, workspace}'
  [[ $(up) == false && $(under) == "$home" && $(hyprctl getprop class:returns opacity) == 1 ]]
  hyprctl eval 't1omarchy.closes = nil'
done
pkill -f 'app-id returns'
~/t1omarchy screen open foot
END
vm 'cd ~/agent && ./claude opens' || fail "the button opened an empty screen, or none"

echo "== an app that uses up the memory ends alone"
vm "cat >~/agent/leaks" <<'END'
desktop() { systemctl --user show omarchy-hyprland.service -p ActiveState -p MainPID -p ActiveEnterTimestampMonotonic; pgrep -xo Hyprland; }
set -ex
stays=$(~/t1omarchy screen open foot cat | ~/agent/the)
before=$(desktop)
~/t1omarchy screen open foot sh -c 'tail /dev/zero; echo "ended with $?"; sleep 60' >/dev/null
for _ in {1..120}; do journalctl -k --no-pager | grep "Killed process .*(tail)" && break; sleep 0.5; done
journalctl -k --no-pager | grep "oom-kill:.*t1omarchy-screen.scope.*task=tail"
[[ $(desktop) == "$before" ]]
~/t1omarchy screen type "$stays" "still here"
END
vm 'cd ~/agent && ./claude leaks' || fail "an app of an agent used up the memory of the person, or ended the screen"

echo "== the screen ends without a crash notice"
vm './t1omarchy screen stop; for _ in {1..50}; do systemctl --user is-active --quiet t1omarchy-screen.scope || break; sleep 0.2; done
  ! systemctl --user is-active --quiet t1omarchy-screen.scope' || fail "the screen is still there"
vm '! pactl list short sinks | grep t1omarchy' || fail "the silent output stays"
crashes=$(vm 'coredumpctl list --no-pager 2>/dev/null' || true)
[[ $crashes != *portal* ]] || fail "a part of the screen crashed: $crashes"

echo "== the screen works on a machine without a monitor"
vm 'hyprctl --instance 0 eval "for _, monitor in ipairs(hl.get_monitors()) do hl.monitor({ output = monitor.name, disabled = true }) end"
  sleep 1; hyprctl --instance 0 -j monitors | jq -c "[.[].name]"'
works() { vm "~/agent/claude -c 'set -x; window=\$(~/t1omarchy screen open foot cat | ~/agent/the); ~/t1omarchy screen type \$window Hello; ~/t1omarchy screen use \$window screenshot'" 2>&1 || true; }
said=$(works)
[[ $said == *"The text is in the window."* ]] || fail "an agent cannot use the screen without a monitor: $said"

echo "== the screen works while the computer is locked"
vm 'export $(systemctl --user show-environment | grep -E "^(WAYLAND_DISPLAY|OMARCHY_PATH)="); omarchy-shell lock lock; sleep 2; omarchy-shell lock status'
said=$(works)
echo "$said"
[[ $said == *"The text is in the window."* ]] || fail "an agent cannot use the screen while the computer is locked: $said"
