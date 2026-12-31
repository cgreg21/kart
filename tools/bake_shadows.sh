#!/bin/sh
# Calcule d'avance les ombres du décor d'un circuit (assets/ombres). Usage : tools/bake_shadows.sh <nom du circuit : circuit_one…>
# À relancer après tout changement du tracé, du décor ou du soleil ; tests/test_sun_shade.gd le rappelle. Ouvre une fenêtre quelques secondes.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo "$HOME/Applications/Godot_v4.8-stable_linux.x86_64")}"
exec timeout 120 "$GODOT" --path . --rendering-method forward_plus --audio-driver Dummy --resolution 320x180 --script res://tools/bake_shadows.gd -- "$@"
