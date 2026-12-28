#!/bin/sh
# Reconstruit les modèles sculptés (assets/karts/*.glb et textures) avec Blender, sans fenêtre.
# Usage : tools/blender/build.sh niko [k01…]. BLENDER=chemin pour un autre exécutable.
cd "$(dirname "$0")" || exit 1
BLENDER="${BLENDER:-$(ls -d "$HOME"/Applications/blender-*/blender 2>/dev/null | tail -1)}"
for model in "$@"; do
	"$BLENDER" --background --factory-startup --python-exit-code 1 --python "$model.py" 2>&1 | grep -vE "^(Blender|Fra:|Saved|Info|INFO|$)|^[0-9:]+ \| (INFO|WARNING)" || exit 1
done
