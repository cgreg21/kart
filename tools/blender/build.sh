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
	case "$model" in objet_petard|objet_aimant|objet_nuage|objet_revenant|objet_boomerang|objet_ressort|objet_poulpe|objet_piege_*|objet_potion|objet_tornade_*|objet_echange|objet_requin|objet_requin_machoire|objet_enclume|objet_poussins|objet_piment|objet_boule_neige|objet_sablier) script=objets.py;; pilote_*_assis) script=pilotes.py;; pico_anime) script=pico.py;; kart_*|pilote_*|pico|objet_*) script=retopo.py;; roue_*) [ -f "$model.py" ] || script=retopo.py;; esac # Modèles déposés dans sources/, à retopologiser.
	$CAP "$BLENDER" --background --factory-startup --python-exit-code 1 --python "$script" -- "$model" 2>&1 | grep -vE "^(Blender|Fra:|Saved|Info|INFO|$)|^[0-9:]+ \| (INFO|WARNING)" || exit 1
done
