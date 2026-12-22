#!/bin/bash
# Sets the wallpaper on every monitor, in sway, hyprland or X11.
# usage: set_wallpaper.sh <image>
file="$1"

# Remember which one it is. The sway config reads this, since reloading sway resets the wallpaper.
mkdir -p "$HOME/.cache"
echo "$file" > "$HOME/.cache/wallpaper"

if [ -n "$SWAYSOCK" ] ; then
    swaymsg "output * bg $(printf %q "$file") fill #000000"
elif [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] ; then
    hyprctl hyprpaper wallpaper ,"$file"
else
    DISPLAY=:0.0 feh -B white --bg-fill "$file"
fi
