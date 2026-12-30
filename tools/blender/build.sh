#!/bin/sh
# Reconstruit les modèles sculptés (assets/karts/*.glb et textures) avec Blender, sans fenêtre.
# Usage : tools/blender/build.sh niko [k01…]. BLENDER=chemin pour un autre exécutable.
cd "$(dirname "$0")" || exit 1
[ -f /.flatpak-info ] && exec flatpak-spawn --host "$PWD/build.sh" "$@"
BLENDER="${BLENDER:-$(ls -d "$HOME"/Applications/blender-*/blender 2>/dev/null | tail -1)}"
CAP="" # Mémoire plafonnée : une erreur de calcul ne doit pas étouffer la machine.
systemd-run --user --scope -q -p MemoryMax=4G true 2>/dev/null && CAP="systemd-run --user --scope -q -p MemoryMax=4G -p MemorySwapMax=512M"
if [ "$1" = "--essai" ]; then
	shift
	$CAP "$BLENDER" --background --factory-startup --python-exit-code 1 --python essai.py -- "$@" 2>&1 | grep -A20 "^ESSAI"
	exit
fi
for model in "$@"; do
	script="$model.py"; [ -f "$script" ] || script=riviera.py # Un modèle sans fichier à lui est une fonction de riviera.py.
	case "$model" in pilote_*_assis) script=pilotes.py;; pico_anime) script=pico.py;; kart_*|pilote_*|pico|roue_fusee|roue_vague|roue_eclair) script=retopo.py;; esac # Modèles déposés dans sources/, à retopologiser.
	$CAP "$BLENDER" --background --factory-startup --python-exit-code 1 --python "$script" -- "$model" 2>&1 | grep -vE "^(Blender|Fra:|Saved|Info|INFO|$)|^[0-9:]+ \| (INFO|WARNING)" || exit 1
done
