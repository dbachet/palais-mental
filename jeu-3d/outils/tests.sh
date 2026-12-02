#!/usr/bin/env bash
# Vérifie le jeu en ligne de commande, sans écran :
#   1. télécharge Godot si besoin (outils/godot.sh, sans le modèle iOS) ;
#   2. importe le projet ;
#   3. lance les tests (tests/lancer_tests.gd) ;
#   4. lance la scène principale pendant 600 images.
# Échoue si une étape échoue ou si un journal contient « ERROR » (dont « SCRIPT ERROR »).
# Finit par « TOUT EST VERT ».
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_SANS_IOS=1 source ./outils/godot.sh
JOURNAUX="build/journaux"
mkdir -p "$JOURNAUX"
# build/ ne doit jamais être scanné ni importé par Godot (sinon l'export iOS emballe ses propres sorties).
touch build/.gdignore

verifier_journal() { # fichier étape
	if grep -nE "ERROR" "$1" >/dev/null; then
		echo "ÉCHEC ($2) : le journal contient des erreurs :"
		grep -nE -A3 "ERROR" "$1" | head -40
		exit 1
	fi
}

echo "== 1/4 Import du projet"
"$GODOT" --headless --path . --import >"$JOURNAUX/import.log" 2>&1 || { tail -30 "$JOURNAUX/import.log"; exit 1; }
verifier_journal "$JOURNAUX/import.log" "import"

echo "== 2/4 Tests"
set +e
"$GODOT" --headless --path . -s res://tests/lancer_tests.gd 2>&1 | tee "$JOURNAUX/tests.log"
code=${PIPESTATUS[0]}
set -e
[ "$code" -eq 0 ] || { echo "ÉCHEC : des tests ont échoué (code $code)."; exit 1; }
verifier_journal "$JOURNAUX/tests.log" "tests"

echo "== 3/4 Lancement de la scène principale (600 images, sans écran)"
"$GODOT" --headless --path . --quit-after 600 >"$JOURNAUX/lancement.log" 2>&1 || { tail -30 "$JOURNAUX/lancement.log"; exit 1; }
verifier_journal "$JOURNAUX/lancement.log" "lancement"
tail -3 "$JOURNAUX/lancement.log"

# Le jeu exporté ne contient que ce que le préréglage iOS emballe : un fichier lu par le jeu
# mais oublié par l'export (ex. donnees/*.cfg) ne se voit que sur l'iPad. On exporte donc le
# même contenu en .pck et on lance le jeu depuis ce seul fichier, hors du dossier du projet.
echo "== 4/4 Lancement depuis le paquet exporté (préréglage iOS, 300 images)"
mkdir -p build/verif
"$GODOT" --headless --path . --export-pack "iOS" build/verif/jeu.pck >"$JOURNAUX/export_pck.log" 2>&1 || { tail -30 "$JOURNAUX/export_pck.log"; exit 1; }
DOSSIER_VIDE="$(mktemp -d)"
(cd "$DOSSIER_VIDE" && "$GODOT" --headless --main-pack "$OLDPWD/build/verif/jeu.pck" --quit-after 300) >"$JOURNAUX/lancement_pck.log" 2>&1 || { tail -30 "$JOURNAUX/lancement_pck.log"; exit 1; }
rmdir "$DOSSIER_VIDE" 2>/dev/null || true
verifier_journal "$JOURNAUX/lancement_pck.log" "lancement depuis le paquet exporté"

echo "TOUT EST VERT"
