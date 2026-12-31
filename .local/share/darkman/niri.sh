#!/bin/sh

active="$HOME/.config/niri/active.kdl"

# darkman's env may lack NIRI_SOCKET (see wallpaper.sh)
[ -n "$NIRI_SOCKET" ] || NIRI_SOCKET=$(ls "$XDG_RUNTIME_DIR"/niri.*.sock | head -n 1)
export NIRI_SOCKET

case "$1" in
dark) printf 'include "swamp-dark.kdl"\n' >"$active" ;;
light) printf 'include "swamp-light.kdl"\n' >"$active" ;;
default) exit 1 ;;
esac

# redraw offscreen windows so they don't flash the old theme
sleep 1
niri msg action force-send-frame-callbacks
