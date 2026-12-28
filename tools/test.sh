#!/bin/sh
# Lance les tests en headless, un processus par fichier. Usage : tools/test.sh [filtre]
# FPS=30 simule un autre taux d'affichage (la physique reste à 120 Hz).
# Le filtre porte sur « fichier.méthode », par exemple test_lab ou test_driving.test_ice.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$(command -v godot || echo "$HOME/Applications/Godot_v4.8-stable_linux.x86_64")}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 # Une seule fois, avant de paralléliser.
logs=$(mktemp -d)
for file in tests/test_*.gd; do
	name=$(basename "$file" .gd)
	[ "$name" = test_case ] && continue
	case "$1" in ""|"$name"*) ;; *) continue ;; esac
	( "$GODOT" --headless --path . --fixed-fps "${FPS:-120}" --script res://tests/run_tests.gd -- "${1:-$name.}" >"$logs/$name" 2>&1
	  echo $? >"$logs/$name.code" ) &
done
wait
status=0
for code in "$logs"/*.code; do
	grep -v '^Godot Engine\|^$' "${code%.code}"
	[ "$(cat "$code")" = 0 ] || status=1
	# Une erreur de script ne fait pas échouer Godot : on la traite comme un échec.
	grep -q 'SCRIPT ERROR\|SHADER ERROR\|^ERROR' "${code%.code}" && status=1
done
rm -r "$logs"
exit $status
