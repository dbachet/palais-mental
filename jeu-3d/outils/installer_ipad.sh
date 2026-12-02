#!/usr/bin/env bash
# Sur le Mac : prépare, compile, signe et installe le jeu sur l'iPad branché. Une seule commande,
# à relancer chaque semaine : avec un compte Apple gratuit, l'app installée expire au bout de
# 7 jours (elle ne s'ouvre plus) ; la réinstaller par-dessus la remet en route pour 7 jours.
# (Non testable dans le cloud : il faut macOS, Xcode et l'iPad.)
#
# Utilisation, depuis le dossier jeu-3d :
#   TEAM_ID=ABCDE12345 ./outils/installer_ipad.sh
#
# TEAM_ID : identifiant d'équipe Apple à 10 caractères (Xcode > Settings > Accounts > l'équipe
# « Personal Team », ou dans un projet déjà signé : grep DEVELOPMENT_TEAM *.pbxproj). Il n'est
# jamais écrit dans le dépôt. Toujours le même : avec une autre équipe, iOS verrait une autre app.
#
# Ce que fait le script :
#   1. vérifie le Mac (macOS, Xcode 15 ou plus, python3) et TEAM_ID ;
#   2. télécharge Godot 4.7.2 pour macOS et le modèle d'export iOS dans .outils/ s'ils manquent
#      (outils/godot.sh) ;
#   3. compile le plugin de la photothèque (outils/compiler_plugin_ios.sh) s'il manque dans
#      ios/plugins/selecteur_photos/ ;
#   4. exporte le projet Xcode (outils/exporter_ios.sh) si le jeu a changé depuis le dernier
#      export (autre commit, fichiers modifiés, plugin recompilé), sinon réutilise build/ios/ ;
#   5. trouve l'iPad branché (xcrun devicectl, Xcode 15+) ;
#   6. compile et signe (xcodebuild, -allowProvisioningUpdates : Xcode renouvelle tout seul le
#      profil de 7 jours) ;
#   7. installe par-dessus l'ancienne version (xcrun devicectl device install app), puis lance.
#
# Variables facultatives :
#   IPAD_ID=<UDID>    choisit l'iPad si plusieurs appareils sont branchés
#   EXPORTER=1        refait toujours l'export Godot ; EXPORTER=0 réutilise build/ios/ tel quel
#                     (REEXPORTER=1, l'ancien nom, marche aussi)
#   LANCER=0          ne lance pas le jeu après l'installation
#
# La sauvegarde de l'enfant (étoiles, listes, Ma maison…) est GARDÉE : iOS conserve les données
# d'une app réinstallée par-dessus avec le même identifiant (fr.palaismental.jeu3d) et la même
# équipe. Seul « Supprimer l'app » sur l'iPad l'efface : ne jamais supprimer l'app avant.
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID="fr.palaismental.jeu3d"
PROJET="build/ios/PalaisMental.xcodeproj"
DERIVE="build/ios-compilation"
APP="$DERIVE/Build/Products/Release-iphoneos/PalaisMental.app"
PLUGIN="ios/plugins/selecteur_photos"
EMPREINTE_EXPORT="build/ios/.empreinte_export"

etape() { echo; echo "== $*"; }
echec() { echo; echo "ÉCHEC : $*"; exit 1; }

# --- 1. Vérifications ------------------------------------------------------------------------
etape "1/7 Vérifications"
[ "$(uname -s)" = "Darwin" ] || echec "ce script se lance sur le Mac (il faut Xcode)."
[ -n "${TEAM_ID:-}" ] || echec "il manque TEAM_ID. Exemple : TEAM_ID=ABCDE12345 ./outils/installer_ipad.sh
  (Xcode > Settings > Accounts : l'identifiant de l'équipe « Personal Team »)."
[[ "$TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || echec "TEAM_ID doit faire 10 caractères (lettres majuscules et chiffres), reçu « $TEAM_ID »."
command -v xcodebuild >/dev/null || echec "xcodebuild introuvable : installer Xcode depuis l'App Store, l'ouvrir une fois."
VERSION_XCODE="$(xcodebuild -version 2>/dev/null | awk '/^Xcode/ {print $2}')" \
	|| echec "Xcode ne répond pas. Si seuls les « Command Line Tools » sont installés :
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
[ -n "$VERSION_XCODE" ] || echec "version d'Xcode illisible (xcodebuild -version)."
[ "${VERSION_XCODE%%.*}" -ge 15 ] || echec "Xcode $VERSION_XCODE est trop ancien : il faut Xcode 15 ou plus (xcrun devicectl)."
xcrun devicectl --version >/dev/null 2>&1 || echec "xcrun devicectl introuvable (Xcode 15 ou plus)."
[ -x /usr/bin/python3 ] || echec "python3 introuvable : xcode-select --install"
echo "Xcode $VERSION_XCODE, équipe $TEAM_ID."

# --- 2. Godot pour macOS et le modèle d'export iOS -----------------------------------------
etape "2/7 Godot 4.7.2 pour macOS (téléchargé dans .outils/ la première fois)"
# shellcheck source=outils/godot.sh
source ./outils/godot.sh
echo "Godot : $GODOT"

# --- 3. Le plugin de la photothèque ------------------------------------------------------
etape "3/7 Plugin de la photothèque (SelecteurPhotos)"
if [ -f "$PLUGIN/SelecteurPhotos.gdip" ] && [ -d "$PLUGIN/SelecteurPhotos.release.xcframework" ] && [ -d "$PLUGIN/SelecteurPhotos.debug.xcframework" ]; then
	echo "Déjà compilé dans $PLUGIN/."
else
	echo "Absent : compilation (quelques minutes la première fois)."
	./outils/compiler_plugin_ios.sh
fi

# --- 4. Le projet Xcode ------------------------------------------------------------------
etape "4/7 Projet Xcode"
# L'empreinte du jeu : le commit, les fichiers modifiés et le plugin compilé. Si elle n'a pas
# changé depuis le dernier export, le projet Xcode est déjà à jour.
empreinte() {
	{
		git rev-parse HEAD 2>/dev/null || echo "hors git"
		git status --porcelain -- . 2>/dev/null || true
		git diff -- . 2>/dev/null || true
		ls -l "$PLUGIN" 2>/dev/null || true
	} | shasum | cut -d" " -f1
}
EMPREINTE="$(empreinte)"
EXPORTER="${EXPORTER:-${REEXPORTER:-auto}}"
if [ "$EXPORTER" = "auto" ]; then
	if [ -d "$PROJET" ] && [ -f "$EMPREINTE_EXPORT" ] && [ "$(cat "$EMPREINTE_EXPORT")" = "$EMPREINTE" ]; then
		EXPORTER=0
	else
		EXPORTER=1
	fi
fi
if [ "$EXPORTER" = "1" ] || [ ! -d "$PROJET" ]; then
	echo "Export Godot (le jeu a changé, ou premier export)."
	TEAM_ID="$TEAM_ID" ./outils/exporter_ios.sh
	echo "$EMPREINTE" > "$EMPREINTE_EXPORT"
else
	echo "Le jeu n'a pas changé depuis le dernier export : build/ios/ est réutilisé."
fi

# --- 5. L'iPad ---------------------------------------------------------------------------
etape "5/7 Recherche de l'iPad"
if [ -z "${IPAD_ID:-}" ]; then
	LISTE="$(mktemp)"
	trap 'rm -f "$LISTE"' EXIT
	xcrun devicectl list devices --json-output "$LISTE" >/dev/null 2>&1 \
		|| echec "xcrun devicectl list devices a échoué. Ouvrir Xcode une fois (composants à installer), puis réessayer."
	# Une ligne « udid<TAB>nom<TAB>état<TAB>mode développeur » par iPad, le mieux placé d'abord.
	IPADS="$(/usr/bin/python3 - "$LISTE" <<'PYTHON'
import json, sys
appareils = json.load(open(sys.argv[1])).get("result", {}).get("devices", [])
lignes = []
for a in appareils:
    materiel = a.get("hardwareProperties", {})
    if materiel.get("deviceType") != "iPad" or not materiel.get("udid"):
        continue
    connexion = a.get("connectionProperties", {})
    proprietes = a.get("deviceProperties", {})
    # 0 : joignable maintenant ; 1 : branché au câble ; 2 : appairé mais peut-être absent ; 3 : autre.
    if connexion.get("tunnelState") == "connected":
        rang = 0
    elif connexion.get("transportType") == "wired":
        rang = 1
    elif connexion.get("pairingState") == "paired":
        rang = 2
    else:
        rang = 3
    lignes.append((rang, materiel["udid"], proprietes.get("name", "iPad"),
                   {0: "oui", 1: "câble", 2: "appairé, pas joignable ?", 3: "non"}[rang],
                   proprietes.get("developerModeStatus", "inconnu")))
lignes.sort()
for _, udid, nom, etat, mode in lignes:
    print("\t".join([udid, nom, etat, mode]))
PYTHON
)"
	[ -n "$IPADS" ] || echec "aucun iPad trouvé.
  - Brancher l'iPad au Mac avec le câble USB-C, le déverrouiller.
  - Si l'iPad demande « Faire confiance à cet ordinateur ? » : Se fier, puis taper le code.
  - Vérifier ensuite avec : xcrun devicectl list devices"
	NOMBRE="$(printf '%s\n' "$IPADS" | wc -l | tr -d ' ')"
	IFS=$'\t' read -r IPAD_ID NOM_IPAD CONNECTE MODE_DEV <<<"$(printf '%s\n' "$IPADS" | head -1)"
	[ "$NOMBRE" -gt 1 ] && echo "Remarque : $NOMBRE iPad trouvés, « $NOM_IPAD » est choisi (IPAD_ID=<UDID> pour en choisir un autre)."
	echo "iPad : $NOM_IPAD ($IPAD_ID), connexion : $CONNECTE, mode développeur : $MODE_DEV"
	if [ "$MODE_DEV" = "disabled" ]; then
		echec "le mode développeur est désactivé sur l'iPad : Réglages > Confidentialité et sécurité >
  Mode développeur > activer, redémarrer l'iPad, puis confirmer « Activer »."
	fi
else
	echo "iPad choisi : $IPAD_ID"
fi

# --- 6. Compiler et signer ---------------------------------------------------------------
etape "6/7 Compilation et signature (xcodebuild, quelques minutes)"
# -allowProvisioningUpdates laisse Xcode créer ou renouveler le certificat et le profil de
# développement (7 jours avec un compte gratuit), et enregistrer l'iPad dans l'équipe.
JOURNAL="build/journaux/xcodebuild.log"
mkdir -p "$(dirname "$JOURNAL")"
if ! xcodebuild \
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
	build >"$JOURNAL" 2>&1; then
	grep -E "error:|ERROR" "$JOURNAL" | head -20 || true
	echec "la compilation a échoué (journal complet : $JOURNAL).
  - « No Accounts » ou « No profiles » : Xcode > Settings > Accounts, ajouter le compte Apple, puis
    vérifier que TEAM_ID est celui de la « Personal Team ».
  - « device is locked » : déverrouiller l'iPad et relancer.
  - « maximum number of apps » (compte gratuit : 3 apps à la fois) : supprimer une AUTRE app de
    développement de l'iPad, jamais Palais mental."
fi
[ -d "$APP" ] || echec "application compilée introuvable : $APP"
echo "Compilé : $APP"

# --- 7. Installer par-dessus, puis lancer ------------------------------------------------
etape "7/7 Installation sur l'iPad (par-dessus : la sauvegarde est gardée)"
xcrun devicectl device install app --device "$IPAD_ID" "$APP" \
	|| echec "l'installation a échoué. Déverrouiller l'iPad, vérifier « Installation d'apps » si le
  contrôle parental (Temps d'écran) est actif, puis relancer la même commande."

if [ "${LANCER:-1}" = "1" ]; then
	# La toute première fois, iOS refuse de lancer une app d'un développeur pas encore approuvé.
	xcrun devicectl device process launch --device "$IPAD_ID" "$BUNDLE_ID" >/dev/null 2>&1 \
		|| echo "Lancement refusé par l'iPad : Réglages > Général > VPN et gestion de l'appareil >
  le compte développeur > « Faire confiance », puis toucher l'icône Palais mental."
fi

PROCHAINE="$(date -v+6d "+%A %d %B" 2>/dev/null || echo "dans 6 jours")"
echo
echo "Installé sur l'iPad. La sauvegarde de l'enfant est gardée (réinstallation par-dessus)."
echo "L'app expire dans 7 jours : relancer cette même commande au plus tard $PROCHAINE."
