#!/usr/bin/env bash
# Exporte le projet Xcode du jeu dans build/ios/ (préréglage « iOS » de export_presets.cfg).
# Marche sur Linux comme sur macOS : Godot écrit le projet Xcode, la compilation et la
# signature se font ensuite sur le Mac avec outils/installer_ipad.sh.
#
# Godot refuse d'exporter si l'identifiant d'équipe Apple (Team ID) est vide.
#   TEAM_ID=ABCDE12345 ./outils/exporter_ios.sh   identifiant réel (Xcode > Settings > Accounts)
#   ./outils/exporter_ios.sh                      identifiant fictif 0000000000 : suffit pour
#                                                 vérifier l'export ; installer_ipad.sh remplace
#                                                 de toute façon l'équipe au moment de compiler.
# Le Team ID n'est jamais écrit dans le dépôt : export_presets.cfg est rétabli après l'export.
set -euo pipefail
cd "$(dirname "$0")/.."
source ./outils/godot.sh

TEAM_ID="${TEAM_ID:-}"
if [ -z "$TEAM_ID" ]; then
	echo "Remarque : TEAM_ID non fourni, identifiant fictif 0000000000 utilisé pour l'export."
	TEAM_ID="0000000000"
fi
if ! [[ "$TEAM_ID" =~ ^[A-Z0-9]{10}$ ]]; then
	echo "ÉCHEC : TEAM_ID doit faire 10 caractères (lettres majuscules et chiffres), reçu « $TEAM_ID »."
	exit 1
fi

SORTIE="build/ios"
JOURNAL="build/journaux/export_ios.log"
mkdir -p "$SORTIE" "$(dirname "$JOURNAL")"
# build/ ne doit jamais être scanné ni importé par Godot (sinon l'export iOS emballe ses propres sorties).
touch build/.gdignore
# Copie neuve du dépôt (Mac de Damien) : importer d'abord les assets, sinon l'export peut manquer des ressources.
if [ ! -d .godot/imported ]; then
	echo "Premier import des assets (une seule fois, environ une minute)."
	"$GODOT" --headless --path . --import >"build/journaux/import_export.log" 2>&1 || true
fi

# Injecte le Team ID le temps de l'export, puis remet le fichier d'origine quoi qu'il arrive.
SAUVEGARDE="$(mktemp)"
cp export_presets.cfg "$SAUVEGARDE"
trap 'cp "$SAUVEGARDE" export_presets.cfg; rm -f "$SAUVEGARDE"' EXIT
sed -i.bak "s|^application/app_store_team_id=.*|application/app_store_team_id=\"$TEAM_ID\"|" export_presets.cfg
rm -f export_presets.cfg.bak

echo "Export iOS vers $SORTIE/ (journal : $JOURNAL)"
set +e
"$GODOT" --headless --path . --export-release "iOS" "$SORTIE/PalaisMental.ipa" >"$JOURNAL" 2>&1
code=$?
set -e

if [ $code -ne 0 ] || grep -q "ERROR" "$JOURNAL" || [ ! -d "$SORTIE/PalaisMental.xcodeproj" ]; then
	grep -n -A3 -E "ERROR|WARNING" "$JOURNAL" | head -40 || true
	echo "ÉCHEC de l'export iOS (code $code)."
	exit 1
fi
# Nom affiché sous l'icône : « Palais mental » (le nom du projet Godot, « Palais mental 3D »,
# est repris tel quel par l'export ; aucune option iOS de Godot 4.7 ne le change).
PBXPROJ="$SORTIE/PalaisMental.xcodeproj/project.pbxproj"
sed -i.bak 's|INFOPLIST_KEY_CFBundleDisplayName = .*;|INFOPLIST_KEY_CFBundleDisplayName = "Palais mental";|' "$PBXPROJ"
rm -f "$PBXPROJ.bak"
grep -q 'INFOPLIST_KEY_CFBundleDisplayName = "Palais mental";' "$PBXPROJ" || { echo "ÉCHEC : nom affiché non trouvé dans $PBXPROJ."; exit 1; }

# Avertissements attendus sur Linux : « .ipa can only be built on macOS » et, venant de Godot lui-même,
# « Property not found: application/boot_splash/fullsize ».
grep -E "^WARNING" "$JOURNAL" | grep -v "only be built on macOS\|completed with warnings\|boot_splash/fullsize" || true
echo "Projet Xcode prêt : $SORTIE/PalaisMental.xcodeproj"
