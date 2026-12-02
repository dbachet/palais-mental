#!/usr/bin/env bash
# Mesure le budget de rendu (PLAN §7) sur des captures, depuis plusieurs points de vue :
#   dehors : 250 appels de dessin et 300 000 primitives au plus ;
#   dedans : 150 appels de dessin au plus.
# Chaque mesure est une capture (outils/capture.sh, rendu Compatibility sous xvfb) avec le
# compteur affiché ; les images vont dans build/captures/budget/. Le tableau est écrit dans
# build/journaux/budget.txt. Échoue si un point de vue dépasse le budget.
#
# Utilisation : ./outils/budget.sh
set -euo pipefail
cd "$(dirname "$0")/.."
DOSSIER="build/captures/budget"
TABLEAU="build/journaux/budget.txt"
mkdir -p "$DOSSIER" "$(dirname "$TABLEAU")"
: >"$TABLEAU"
echecs=0

mesurer() { # nom limite_appels limite_primitives options...
	local nom="$1" appels_max="$2" prims_max="$3"
	shift 3
	local ligne
	ligne=$(./outils/capture.sh sortie="$DOSSIER/$nom.png" perfs=1 "$@" 2>&1 | grep "^Mesure" || true)
	local appels prims
	appels=$(echo "$ligne" | sed -E 's/^Mesure : ([0-9]+) appels.*/\1/')
	prims=$(echo "$ligne" | sed -E 's/.* ([0-9]+) primitives.*/\1/')
	if [ -z "$ligne" ]; then
		echo "ÉCHEC : pas de mesure pour $nom" | tee -a "$TABLEAU"
		echecs=$((echecs + 1))
		return
	fi
	local etat="ok"
	if [ "$appels" -gt "$appels_max" ] || [ "$prims" -gt "$prims_max" ]; then
		etat="TROP"
		echecs=$((echecs + 1))
	fi
	printf "%-28s %5s appels (≤ %s)  %7s primitives (≤ %s)  %s\n" "$nom" "$appels" "$appels_max" "$prims" "$prims_max" "$etat" | tee -a "$TABLEAU"
}

# Dehors : depuis la place (quatre directions), de haut, depuis les coins et devant une maison.
mesurer place_nord 250 300000
mesurer place_est 250 300000 lacet=-90
mesurer place_sud 250 300000 lacet=180
mesurer place_ouest 250 300000 lacet=90
mesurer place_de_haut 250 300000 distance=16 tangage=-40
mesurer coin_nord_ouest 250 300000 pos=-26,-26 rot=45
mesurer coin_sud_est 250 300000 pos=26,26 rot=225
mesurer coin_nord_est 250 300000 pos=27.5,-27.5 rot=-45
mesurer coin_sud_ouest 250 300000 pos=-27,27 rot=135
mesurer devant_maison_3 250 300000 pos=0,-11.8 rot=180
# Dedans : chaque maison, vue d'entrée.
for n in 1 2 3 4 5 6; do
	mesurer "dedans_maison_$n" 150 300000 entrer=$n
done
# Dedans en mode « Découvrir » (étape 4) : 12 objets, le scintillement, 11 coches et 6 tableaux
# (toutes les places reçoivent une image), vue d'entrée et vue de haut.
for n in 1 2 3; do
	mesurer "decouvrir_maison_$n" 150 300000 decouvrir=$n demo_tableaux=1 vus=11
done
mesurer decouvrir_maison_1_de_haut 150 300000 decouvrir=1 demo_tableaux=1 vus=11 distance=4.6 tangage=-32

if [ "$echecs" -gt 0 ]; then
	echo "ÉCHEC : $echecs point(s) de vue hors budget (voir $TABLEAU)."
	exit 1
fi
echo "BUDGET RESPECTÉ"
