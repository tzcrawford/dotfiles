#!/bin/sh
# Opens my usual programs on their workspaces. This is hyprland_startup.sh for sway.
# sway remembers which workspace each program was started from, so slow ones still open there.
HOST="$(uname -n)"

swaymsg 'workspace number 11; exec pavucontrol'
sleep 2
swaymsg 'workspace number 11; exec alacritty -e bluetoothctl'
sleep 2

if [ "$HOST" = "dirac" ] || [ "$HOST" = "curie" ]; then
    swaymsg 'workspace number 12; exec alacritty -e ~/scripts/in_terminal/email.sh'
    sleep 2

    swaymsg 'workspace number 10; exec ~/scripts/no_terminal/musicplayer.sh'
    sleep 2
fi

swaymsg 'workspace number 1; exec qutebrowser'
sleep 3

if [ "$HOST" = "dirac" ] ; then
    swaymsg 'workspace number 9; exec discord'
    sleep 5
fi

swaymsg 'workspace number 1'
