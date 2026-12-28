#!/usr/bin/env bash
# Runs inside the agents' screen: accessibility before any app, then says where the screen is.
dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP
setsid /usr/lib/at-spi-bus-launcher --launch-immediately &
sleep 1
setsid /usr/lib/at-spi2-registryd &
sleep 0.5
for p in IsEnabled ScreenReaderEnabled; do
  busctl --user set-property org.a11y.Bus /org/a11y/bus org.a11y.Status $p b true
done
jq -n '{HYPRLAND_INSTANCE_SIGNATURE: env.HYPRLAND_INSTANCE_SIGNATURE, WAYLAND_DISPLAY: env.WAYLAND_DISPLAY, DBUS_SESSION_BUS_ADDRESS: env.DBUS_SESSION_BUS_ADDRESS}' >/tmp/screens/env.part
mv /tmp/screens/env.part /tmp/screens/env.json
