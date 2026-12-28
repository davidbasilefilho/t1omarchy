#!/usr/bin/env bash
set -uo pipefail
vm() { $VM "$@"; }
sleep 8
vm 'loginctl list-sessions; ls /dev/dri; lsmod | grep -iE "vkms|virtio_gpu"; pgrep -af "Hyprland|greetd|quickshell" | cut -c1-150
export XDG_RUNTIME_DIR=/run/user/$(id -u); ls $XDG_RUNTIME_DIR/hypr $XDG_RUNTIME_DIR
export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1); hyprctl version | head -3; hyprctl monitors | head -20; hyprctl clients | head -20
omarchy agent computer --help 2>&1 | head -60; pacman -Qq | grep -iE "chromium|chrome|foot|alacritty|ghostty|gtk4-demo|zenity|gnome-calc|omacalc|nautilus|wlrctl|ydotool|wtype"; free -m'
