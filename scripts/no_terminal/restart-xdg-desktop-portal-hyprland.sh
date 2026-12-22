#!/bin/sh
# Restarts screen sharing etc. for whichever compositor is running
if [ -n "$SWAYSOCK" ] ; then
    backend=xdg-desktop-portal-wlr
else
    backend=xdg-desktop-portal-hyprland
fi

sleep 1
killall -e $backend
killall xdg-desktop-portal
/usr/lib/$backend &
sleep 2
/usr/lib/xdg-desktop-portal &

