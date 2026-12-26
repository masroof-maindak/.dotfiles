#!/bin/sh

active="$HOME/.config/swayimg/active.lua"

case "$1" in
dark) printf 'dofile(os.getenv("HOME") .. "/.config/swayimg/swamp-dark.lua")\n' >"$active" ;;
light) printf 'dofile(os.getenv("HOME") .. "/.config/swayimg/swamp-light.lua")\n' >"$active" ;;
*) exit 1 ;;
esac
