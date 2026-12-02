#!/usr/bin/env bash
# Télécharge Godot 4.7.2 dans jeu-3d/.outils/ et installe le modèle d'export iOS.
# Idempotent : ne refait rien si tout est déjà là. Marche sur Linux (cloud) et sur macOS (Mac de Damien).
#
# Utilisation :
#   ./outils/godot.sh                     installe si besoin, puis affiche le chemin de l'exécutable
#   source ./outils/godot.sh              installe si besoin et définit la variable GODOT
#   GODOT_SANS_IOS=1 ./outils/godot.sh    n'installe pas le modèle iOS (plus rapide, pour les tests)
set -euo pipefail

VERSION="4.7.2"
VERSION_MODELE="4.7.2.stable"
RACINE_JEU="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOSSIER_OUTILS="$RACINE_JEU/.outils"
DOSSIER_TELECHARGEMENTS="$RACINE_JEU/_telechargements"
BASE_URL="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"

if [ "$(uname -s)" = "Darwin" ]; then
	ARCHIVE="Godot_v${VERSION}-stable_macos.universal.zip"
	GODOT="$DOSSIER_OUTILS/Godot.app/Contents/MacOS/Godot"
	DOSSIER_MODELES="$HOME/Library/Application Support/Godot/export_templates/${VERSION_MODELE}"
else
	ARCHIVE="Godot_v${VERSION}-stable_linux.x86_64.zip"
	GODOT="$DOSSIER_OUTILS/Godot_v${VERSION}-stable_linux.x86_64"
	DOSSIER_MODELES="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${VERSION_MODELE}"
fi

mkdir -p "$DOSSIER_OUTILS" "$DOSSIER_TELECHARGEMENTS"

telecharger() { # url destination
	echo "Téléchargement de $1" >&2
	curl -fL --retry 3 --progress-bar -o "$2.partiel" "$1"
	mv "$2.partiel" "$2"
}

# 1. L'exécutable Godot
if [ ! -x "$GODOT" ]; then
	ZIP="$DOSSIER_TELECHARGEMENTS/$ARCHIVE"
	[ -f "$ZIP" ] || telecharger "$BASE_URL/$ARCHIVE" "$ZIP"
	unzip -o -q "$ZIP" -d "$DOSSIER_OUTILS"
	chmod +x "$GODOT"
	rm -f "$ZIP"
fi

# 2. Le modèle d'export iOS (seulement ios.zip et version.txt ; le reste du .tpz est inutile)
if [ "${GODOT_SANS_IOS:-0}" != "1" ] && [ ! -f "$DOSSIER_MODELES/ios.zip" ]; then
	TPZ="$DOSSIER_TELECHARGEMENTS/Godot_v${VERSION}-stable_export_templates.tpz"
	[ -f "$TPZ" ] || telecharger "$BASE_URL/Godot_v${VERSION}-stable_export_templates.tpz" "$TPZ"
	mkdir -p "$DOSSIER_MODELES"
	unzip -o -q -j "$TPZ" "templates/ios.zip" "templates/version.txt" -d "$DOSSIER_MODELES"
	rm -f "$TPZ"
fi

export GODOT
# Exécuté directement : on affiche le chemin. Sourcé : la variable GODOT suffit.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
	echo "$GODOT"
fi
