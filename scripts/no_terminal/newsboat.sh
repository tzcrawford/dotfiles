#!/bin/bash
# Opens a workspace full of windows to download videos from newsboat

REMOTE_USER="michael"
REMOTE_HOST="192.168.0.166"
REMOTE_PORT="39903"
REMOTE_DIR="/home/$REMOTE_USER/towatch"
WINDOWS_TO_SPAWN=8

# Construct the ssh command to run in the terminal
ssh_command="ssh -t -p $REMOTE_PORT ${REMOTE_USER}@${REMOTE_HOST} 'cd ${REMOTE_DIR} && exec bash -i'"


# Split the focused window (h or v), and move focus (u, d, l or r)
if [ -n "$SWAYSOCK" ]; then
    make_group() { swaymsg split "$1"; }
    move_focus() {
        case "$1" in
            u) swaymsg focus up ;;
            d) swaymsg focus down ;;
            l) swaymsg focus left ;;
            r) swaymsg focus right ;;
        esac
    }
else
    make_group() { hyprctl dispatch "hl.plugin.hy3.make_group(\"$1\")"; }
    move_focus() { hyprctl dispatch "hl.plugin.hy3.move_focus(\"$1\")"; }
fi

# Spawn newsboat window
alacritty --hold --title "newsboat" -e bash -c "newsboat" & disown
sleep 0.2
# Ensure not currently in tab mode.
#hyprctl dispatch 'hl.dsp.custom("hy3:changegroup", "untab")'

# Start spawning terminals on remote machine where yt-dlp commands can be ran
for i in $(seq 1 $WINDOWS_TO_SPAWN); do

    case "$i" in
        1)
            make_group h
            ;;
        2|3)
            make_group v
            ;;
        4)
            move_focus u
            move_focus u
            make_group v
            ;;
        5)
            move_focus u
            make_group h
            ;;
        6|7|8)
            move_focus d
            make_group h
            ;;
    esac

    # Launch the Alacritty window with the SSH command.
    alacritty --hold --title "${REMOTE_USER}@${REMOTE_HOST} SSH Window $((i+1))" -e bash -c "$ssh_command" & disown
    sleep 0.2
    
done

# Move focus back to the newsboat window.
move_focus l
move_focus l

