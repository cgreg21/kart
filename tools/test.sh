#!/bin/sh
# Lance les tests en headless, un processus par fichier. Usage : tools/test.sh [filtre]
# FPS=30 simule un autre taux d'affichage (la physique reste à 120 Hz).
# Le filtre porte sur « fichier.méthode », par exemple test_lab ou test_driving.test_ice.
# Les fichiers qui parcourent tous les circuits sont lancés une fois par circuit ; CIRCUIT=3 n'en essaie qu'un.
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-$(command -v godot || echo "$HOME/Applications/Godot_v4.8-stable_linux.x86_64")}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 # Une seule fois, avant de paralléliser.
export logs=$(mktemp -d)
circuits=${CIRCUIT:-$(seq 0 $(($(grep -o 'preload(' tracks/track_catalog.gd | wc -l) - 1)))}
for file in tests/test_*.gd; do
	name=$(basename "$file" .gd)
	[ "$name" = test_case ] && continue
	case "$1" in ""|"$name"*) ;; *) continue ;; esac
	case "$name" in
		test_circuits|test_shortcuts|test_forks|test_hazards|test_pilotage) for circuit in $circuits; do echo "$name $circuit ${1:-$name.}"; done ;;
		*) echo "$name - ${1:-$name.}" ;;
	esac
done | xargs -P "${JOBS:-$(nproc)}" -L 1 sh -c '
	log="$logs/$0.$1"
	[ "$1" = - ] || export CIRCUIT="$1"
	"$GODOT" --headless --path . --fixed-fps "${FPS:-120}" --script res://tests/run_tests.gd -- "$2" >"$log" 2>&1
	echo $? >"$log.code"'
status=0
for code in "$logs"/*.code; do
	grep -v '^Godot Engine\|^$' "${code%.code}"
	[ "$(cat "$code")" = 0 ] || status=1
	# Une erreur de script ne fait pas échouer Godot : on la traite comme un échec.
	grep -q 'SCRIPT ERROR\|SHADER ERROR\|^ERROR' "${code%.code}" && status=1
done
rm -r "$logs"
exit $status
