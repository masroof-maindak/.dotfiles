#!/bin/sh

link="$HOME/Pictures/Wallpapers/$1"

# darkman's service env lacks the session's WAYLAND_DISPLAY (awww then assumes
# wayland-0); take it from the running awww-daemon's socket instead
for sock in "$XDG_RUNTIME_DIR"/wayland-*-awww-daemon.sock; do
    [ -S "$sock" ] || continue
    sock=${sock##*/}
    export WAYLAND_DISPLAY="${sock%-awww-daemon.sock}"
    break
done

case "$1" in
dark | light) [ -e "$link" ] && awww img "$link" ;;
*) exit 1 ;;
esac
