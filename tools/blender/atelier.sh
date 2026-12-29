#!/bin/sh
# Ouvre Blender à l'écran (GameMode si présent) et y construit les modèles demandés : tools/blender/atelier.sh arche pile…
# Si l'atelier est déjà ouvert, lui passe simplement la commande. Un modèle dont la recette n'a pas changé est sauté ; --tout refait tout.
cd "$(dirname "$0")" || exit 1
[ -f /.flatpak-info ] && exec flatpak-spawn --host "$PWD/atelier.sh" "$@" # Depuis un éditeur en bac à sable : l'écran et la mémoire de l'hôte.
BLENDER="${BLENDER:-$(ls -d "$HOME"/Applications/blender-*/blender 2>/dev/null | tail -1)}"
mkdir -p ../../build/maillage
echo "$@" > ../../build/maillage/ordre.txt
pgrep -f "blender.*--python.*live.py" > /dev/null && exit 0
: > ../../build/maillage/journal.txt
# Priorité du système pour le processeur et le disque, mémoire plafonnée, si systemd le permet.
FIRST=""
systemd-run --user --scope -q -p CPUWeight=1000 -p IOWeight=1000 true 2>/dev/null && FIRST="systemd-run --user --scope -q -p CPUWeight=1000 -p IOWeight=1000 -p MemoryMax=5G -p MemorySwapMax=1G"
exec $FIRST $(command -v gamemoderun) "$BLENDER" --factory-startup --window-maximized --python live.py > ../../build/maillage/blender.log 2>&1
