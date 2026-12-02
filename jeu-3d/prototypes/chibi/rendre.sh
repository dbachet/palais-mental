#!/usr/bin/env bash
# Rendu d'une image du prototype : ./prototypes/chibi/rendre.sh nom arguments…  (RENDU=mobile possible)
# SCRIPT=outils/portrait.gd pour la fille actuelle.
set -euo pipefail
cd "$(dirname "$0")/../.."
G=.outils/Godot_v4.7.2-stable_linux.x86_64
nom=$1; shift
timeout 300 xvfb-run -a -s "-screen 0 1280x900x24" "$G" --path . --rendering-method "${RENDU:-gl_compatibility}" \
	--resolution 1180x820 --audio-driver Dummy -s "res://${SCRIPT:-prototypes/chibi/portrait_chibi.gd}" -- \
	sortie=prototypes/chibi/captures/$nom.png "$@" 2>&1 | grep -E "ERROR|SCRIPT|Capture|Centre|ÉCHEC|at: " | head -20
