#!/bin/sh
# Usage : tools/benchmark.sh <forward_plus|mobile|gl_compatibility> [actuel|details|graphismes] [options Godot]
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo "$HOME/Applications/Godot_v4.8-stable_linux.x86_64")}"
method="$1"; mode="${2:-actuel}"; shift; [ $# -gt 0 ] && shift
exec timeout 90 "$GODOT" --path . --rendering-method "$method" --disable-vsync "$@" --script res://tools/benchmark.gd -- "$mode"
