#!/bin/bash
# Takes a screenshot, copies it to the clipboard and saves it in the home folder.
# Uses hyprshot in hyprland. hyprshot does not work in sway, so there it is done here.
#
# usage: screenshot.sh [region|window|output] [--clipboard-only]
#   region  select an area with the mouse (default)
#   window  the focused window
#   output  the focused monitor
#
# Requires grim, slurp, jq and wl-clipboard in sway, or hyprshot in hyprland.
# If hyprpicker is installed, the screen is frozen while selecting a region.

mode="${1:-region}"
file="$HOME/$(date +'%Y-%m-%d-%H%M%S')_screenshot.png"

if [ -z "$SWAYSOCK" ] ; then
    [ "$mode" = "region" ] && args=(-m region) || args=(-m active -m "$mode")
    [ "$2" = "--clipboard-only" ] && args+=(--clipboard-only) || args+=(-o "$HOME")
    exec hyprshot --freeze "${args[@]}"
fi

case "$mode" in
    region)
        if command -v hyprpicker > /dev/null 2>&1 ; then
            hyprpicker -r -z &
            trap 'kill %1 2> /dev/null' EXIT
            sleep 0.2
        fi
        geometry="$(slurp -d)" || exit 1 # Cancelled
        target=(-g "$geometry")
        ;;
    window)
        # rect includes the border and window_rect is the part inside of it.
        # window_rect is empty when a whole group of windows is focused.
        geometry="$(swaymsg -t get_tree -r | jq -r '
            .. | objects | select(.focused == true and (.type == "con" or .type == "floating_con"))
            | if .window_rect.width > 0
              then "\(.rect.x + .window_rect.x),\(.rect.y + .window_rect.y) \(.window_rect.width)x\(.window_rect.height)"
              else "\(.rect.x),\(.rect.y) \(.rect.width)x\(.rect.height)" end')"
        if [ -z "$geometry" ] ; then
            notify-send "Screenshot failed" "No window is focused."
            exit 1
        fi
        target=(-g "$geometry")
        ;;
    output)
        target=(-o "$(swaymsg -t get_outputs -r | jq -r '.[] | select(.focused) | .name')")
        ;;
    *)
        echo "usage: $(basename "$0") [region|window|output] [--clipboard-only]" >&2
        exit 2
        ;;
esac

if [ "$2" = "--clipboard-only" ] ; then
    file="$(mktemp --suffix=.png)"
    message="Image copied to the clipboard."
else
    message="Image saved in <i>$file</i> and copied to the clipboard."
fi

if grim "${target[@]}" "$file" && wl-copy --type image/png < "$file" ; then
    notify-send "Screenshot saved" "$message" -t 5000 -i "$file"
else
    notify-send "Screenshot failed" "grim or wl-copy did not work."
fi

if [ "$2" = "--clipboard-only" ] ; then
    rm "$file"
fi
