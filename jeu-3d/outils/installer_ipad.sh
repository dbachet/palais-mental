#!/usr/bin/env bash
# Sur le Mac : compile le projet Xcode de build/ios/, le signe et l'installe sur l'iPad branché.
# (Non testable dans le cloud : il faut macOS, Xcode et l'iPad.)
#
# Avant la première fois :
#   - Xcode installé, et ouvert une fois pour accepter la licence et installer les composants ;
#   - Xcode > Settings > Accounts : le compte Apple ajouté (un compte gratuit suffit) ;
#   - l'iPad branché en USB, déverrouillé, « Faire confiance à cet ordinateur », et le mode
#     développeur activé (Réglages > Confidentialité et sécurité > Mode développeur).
#
# Utilisation :
#   TEAM_ID=ABCDE12345 ./outils/installer_ipad.sh
# TEAM_ID : identifiant d'équipe à 10 caractères (Xcode > Settings > Accounts > l'équipe,
# ou developer.apple.com > Membership). Toujours le même : sinon iOS verrait une autre app
# et la sauvegarde ne serait pas gardée.
# Variables facultatives :
#   IPAD_ID=<UDID>    choisit l'iPad si plusieurs appareils sont branchés
#   REEXPORTER=1      refait l'export Godot (outils/exporter_ios.sh) avant de compiler
#   LANCER=0          ne lance pas le jeu après l'installation
#
# Réinstaller par-dessus (même identifiant fr.palaismental.jeu3d, même équipe) garde la
# sauvegarde. Seul « Supprimer l'app » sur l'iPad l'efface.
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID="fr.palaismental.jeu3d"
PROJET="build/ios/PalaisMental.xcodeproj"
DERIVE="build/ios-compilation"
APP="$DERIVE/Build/Products/Release-iphoneos/PalaisMental.app"

if [ "$(uname -s)" != "Darwin" ]; then
	echo "Ce script se lance sur le Mac (il faut Xcode)."
	exit 1
fi
if [ -z "${TEAM_ID:-}" ]; then
	echo "Il manque TEAM_ID. Exemple : TEAM_ID=ABCDE12345 ./outils/installer_ipad.sh"
	exit 1
fi
command -v xcodebuild >/dev/null || { echo "xcodebuild introuvable : installer Xcode."; exit 1; }

# 1. Le projet Xcode (export Godot) s'il manque ou si on le demande.
if [ "${REEXPORTER:-0}" = "1" ] || [ ! -d "$PROJET" ]; then
	TEAM_ID="$TEAM_ID" ./outils/exporter_ios.sh
fi

# 2. Trouver l'iPad branché (liste des appareils au format JSON, lue avec python3 de macOS).
if [ -z "${IPAD_ID:-}" ]; then
	LISTE="$(mktemp)"
	xcrun devicectl list devices --json-output "$LISTE" >/dev/null
	IPAD_ID="$(/usr/bin/python3 - "$LISTE" <<'PYTHON'
import json, sys
appareils = json.load(open(sys.argv[1]))["result"]["devices"]
ipads = [a for a in appareils
         if a.get("hardwareProperties", {}).get("deviceType") == "iPad"
         and a.get("hardwareProperties", {}).get("udid")]
# On préfère un iPad déjà connecté (câble ou réseau local).
ipads.sort(key=lambda a: a.get("connectionProperties", {}).get("tunnelState") != "connected")
print(ipads[0]["hardwareProperties"]["udid"] if ipads else "")
PYTHON
)"
	rm -f "$LISTE"
fi
if [ -z "$IPAD_ID" ]; then
	echo "Aucun iPad trouvé. Brancher l'iPad, le déverrouiller, puis vérifier avec : xcrun devicectl list devices"
	exit 1
fi
echo "iPad : $IPAD_ID"

# 3. Compiler et signer. -allowProvisioningUpdates laisse Xcode créer le certificat et le profil
#    de développement, et enregistrer l'iPad dans l'équipe, sans passer par l'interface.
xcodebuild \
	-project "$PROJET" \
	-scheme PalaisMental \
	-configuration Release \
	-destination "id=$IPAD_ID" \
	-derivedDataPath "$DERIVE" \
	-allowProvisioningUpdates \
	DEVELOPMENT_TEAM="$TEAM_ID" \
	CODE_SIGN_STYLE=Automatic \
	CODE_SIGN_IDENTITY="Apple Development" \
	PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
	build

[ -d "$APP" ] || { echo "Application compilée introuvable : $APP"; exit 1; }

# 4. Installer par-dessus l'ancienne version (la sauvegarde est gardée).
xcrun devicectl device install app --device "$IPAD_ID" "$APP"

# 5. Lancer le jeu. La toute première fois, iOS refuse : sur l'iPad, Réglages > Général >
#    VPN et gestion de l'appareil > le compte développeur > « Faire confiance », puis relancer.
if [ "${LANCER:-1}" = "1" ]; then
	xcrun devicectl device process launch --device "$IPAD_ID" "$BUNDLE_ID" \
		|| echo "Lancement refusé : faire confiance au développeur sur l'iPad (voir ci-dessus), puis toucher l'icône."
fi
echo "Installé sur l'iPad."
