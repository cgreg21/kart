#!/bin/sh
# Captures sans écran. Usage : tools/capture.sh <dossier> <secondes> <section>...
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo "$HOME/Applications/Godot_v4.8-stable_linux.x86_64")}"
exec timeout 60 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-method gl_compatibility \
	--resolution 960x540 --fixed-fps 60 --script res://tools/capture.gd -- "$@"
