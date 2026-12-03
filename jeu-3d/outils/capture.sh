#!/usr/bin/env bash
# Capture d'écran de la scène principale sans vrai écran (xvfb) ni GPU.
# Le rendu passe par « Compatibility » (OpenGL logiciel) : les couleurs et la mise en page
# sont fidèles, mais pas les ombres ni la lumière exactes du rendu Mobile de l'iPad.
#
# RENDU=mobile ./outils/capture.sh … : le rendu Mobile de l'iPad (Vulkan logiciel « lavapipe »,
# paquet mesa-vulkan-drivers ; plus lent, mais mêmes shaders et mêmes couleurs que l'iPad).
#
# CAPTURE=capture_piscine.gd ./outils/capture.sh … : un autre script de capture (qui étend capture.gd), ici
# les gestes de la piscine ajoutés après les retours iPad (toboggan, chaise, échelles).
#
# IMAGES_FIXES=1 ./outils/capture.sh … : le temps du jeu avance de 1/60 s par image, quelle que soit la
# lenteur du rendu logiciel (les « apres= » et « images= » deviennent alors des secondes de jeu exactes).
#
# Utilisation :
#   ./outils/capture.sh                                    -> build/captures/village.png
#   ./outils/capture.sh sortie=build/captures/marche.png marche=1 perfs=1 lacet=40 images=120
set -euo pipefail
cd "$(dirname "$0")/.."
source ./outils/godot.sh
# build/ ne doit jamais être scanné ni importé par Godot.
mkdir -p build && touch build/.gdignore

if [ ! -d .godot ]; then
	"$GODOT" --headless --import >/dev/null 2>&1 || true
fi

xvfb-run -a -s "-screen 0 1280x900x24" \
	"$GODOT" --path . --rendering-method "${RENDU:-gl_compatibility}" --resolution 1180x820 ${IMAGES_FIXES:+--fixed-fps 60} \
	--audio-driver Dummy -s "res://outils/${CAPTURE:-capture.gd}" -- "$@"
