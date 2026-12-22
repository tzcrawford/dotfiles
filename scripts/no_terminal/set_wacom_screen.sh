#!/bin/sh 
# Sets wacom tablet device to use a screen you select from dmenu

if [ "$XDG_CURRENT_DESKTOP" = "Hyprland" ] ; then
    DEVICEID="$(hyprctl devices | awk '
    /^.*Tablet at/ {id=$3}
    /^\t\t[^\t]/   {name=$1}
    /^\t\t\tsize:/ {size=$2; print id " " name " (" size ")"}' | ~/scripts/dmenu.sh -p "Select tablet:" | awk '{print $1}' | sed 's/://g' )"
    DEVICENAME=$(hyprctl -j devices | jq -r --arg id "$DEVICEID" '.tablets[] | select((.address | sub("^0x"; "")) == $id) | .name')
    
    #See https://wiki.hypr.land/Configuring/Variables/#tablet
    MONITORNAME="$(hyprctl monitors all | grep "^Monitor " | sed 's/Monitor //g' | sed -E 's/ \(ID [0-9]+\)\://g' | ~/scripts/dmenu.sh -p "Select Screen")"
   
    ### This doesn't work???
    #TRANSFORM="$(echo "
    #0 -> normal (no transforms)
    #1 -> 90 degrees
    #2 -> 180 degrees
    #3 -> 270 degrees
    #4 -> flipped
    #5 -> flipped + 90 degrees
    #6 -> flipped + 180 degrees
    #7 -> flipped + 270 degrees
    #" | grep -v "^$" | ~/scripts/dmenu.sh | awk '{print $1}' )"
    #echo $TRANSFORM
    #hyprctl -r -- keyword input:tablet[$DEVICEID]:transform $TRANSFORM
    
    LEFTHAND="$(echo -e "false\ntrue" | ~/scripts/dmenu.sh -p "Left handed?")"
    hyprctl -r -- eval "hl.device({ name = '$DEVICENAME', output = '$MONITORNAME', left_handed = $LEFTHAND })"
    printf 'Device ID: <%s>\nDevice Name: <%s>\nMonitor: <%s>\nLeft-handed: <%s>\n' "$DEVICEID" "$DEVICENAME" "$MONITORNAME" "$LEFTHAND"

elif [ -n "$SWAYSOCK" ] ; then
    #See man 5 sway-input
    DEVICEID="$(swaymsg -t get_inputs -r | jq -r '.[] | select(.type == "tablet_tool") | .identifier' | ~/scripts/dmenu.sh -p "Select tablet:")"
    MONITORNAME="$(swaymsg -t get_outputs -r | jq -r '.[] | .name' | ~/scripts/dmenu.sh -p "Select Screen")"
    LEFTHAND="$(printf 'disabled\nenabled\n' | ~/scripts/dmenu.sh -p "Left handed?")"
    swaymsg "input \"$DEVICEID\" map_to_output $MONITORNAME"
    swaymsg "input \"$DEVICEID\" left_handed $LEFTHAND"
    printf 'Device ID: <%s>\nMonitor: <%s>\nLeft-handed: <%s>\n' "$DEVICEID" "$MONITORNAME" "$LEFTHAND"

else


    DEVNUM="$(xsetwacom --list devices | grep "stylus"  | sed 's/^.*id: //' | awk '{ print $1}')"
    MONITORNAME="$(xrandr --listmonitors | awk -F " " '{ if (NR!=1) {print $4 }}' | ~/scripts/dmenu.sh )"
    if not xsetwacom set $DEVNUM MapToOutput $MONITORNAME ; then
        echo "Failed to map device to screen" >&2
        exit 1
    fi
    
    ROTATIONANGLE="$(echo -e "None\n180\nClockwise\nCounterclockwise" | ~/scripts/dmenu.sh )"
    case "$ROTATIONANGLE" in 
    "None")
        xsetwacom set $DEVNUM Rotate none ;;
    "180")
        xsetwacom set $DEVNUM Rotate half ;;
    "Clockwise")
        xsetwacom set $DEVNUM Rotate cw   ;;
    "Counterclockwise")
        xsetwacom set $DEVNUM Rotate ccw  ;;
    *)
        echo "Invalid input for rotation angle" >&2
        exit 1
    esac
fi
