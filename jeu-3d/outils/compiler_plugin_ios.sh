#!/usr/bin/env bash
# Compile le plugin iOS « SelecteurPhotos » (photothèque de l'iPad) sur le Mac, puis le dépose
# dans ios/plugins/selecteur_photos/ où l'export iOS de Godot le trouve tout seul.
#
#   ./outils/compiler_plugin_ios.sh
#
# Il faut Xcode (pas seulement les « Command Line Tools ») et python3 (fourni avec Xcode).
# Une seule fois, et à refaire seulement si Godot change de version ou si le code du plugin change.
# Ce qu'il fait :
#   1. télécharge les sources de Godot 4.7.2 dans .outils/ (pour les en-têtes) ;
#   2. génère les quelques en-têtes que Godot fabrique à la compilation (avec SCons, installé
#      au besoin dans .outils/venv-scons) ;
#   3. compile plugins_ios/selecteur_photos/ pour l'iPad (arm64) et pour le simulateur d'Xcode
#      (arm64, x86_64), en « debug » et « release » (la disposition des objets de Godot diffère
#      entre les deux modèles d'export), réunis en SelecteurPhotos.{debug,release}.xcframework ;
#   4. copie SelecteurPhotos.gdip et les deux .xcframework dans ios/plugins/selecteur_photos/.
# Ensuite : TEAM_ID=... REEXPORTER=1 ./outils/installer_ipad.sh
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="4.7.2-stable"
OUTILS="$PWD/.outils"
SOURCES="$OUTILS/godot-$VERSION-sources"
PLUGIN="$PWD/plugins_ios/selecteur_photos"
SORTIE="$PWD/ios/plugins/selecteur_photos"
TRAVAIL="$PWD/build/plugin_ios"
IOS_MIN="15.0" # comme le modèle d'export de Godot 4.7 (get_minimum_deployment_target)

echec() { echo; echo "ÉCHEC : $*"; exit 1; }

# --- 0. Vérifications --------------------------------------------------------------------
[ "$(uname -s)" = "Darwin" ] || echec "ce script se lance sur le Mac (il faut le SDK iOS d'Xcode)."
command -v xcrun >/dev/null || echec "xcrun introuvable : installer Xcode depuis l'App Store."
SDK="$(xcrun --sdk iphoneos --show-sdk-path 2>/dev/null)" || true
if [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
	echec "SDK iOS introuvable. Installer Xcode, l'ouvrir une fois, puis :
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
fi
command -v python3 >/dev/null || echec "python3 introuvable (il vient avec Xcode : xcode-select --install)."
echo "SDK iOS : $SDK"

# --- 1. Sources de Godot ----------------------------------------------------------------
mkdir -p "$OUTILS"
if [ ! -f "$SOURCES/core/object/object.h" ]; then
	echo "== 1/4 Téléchargement des sources de Godot $VERSION (≈ 50 Mo, une seule fois)"
	ARCHIVE="$OUTILS/godot-$VERSION.tar.xz"
	URL1="https://github.com/godotengine/godot-builds/releases/download/$VERSION/godot-$VERSION.tar.xz"
	URL2="https://github.com/godotengine/godot/archive/refs/tags/$VERSION.tar.gz"
	rm -rf "$SOURCES" "$OUTILS/godot-$VERSION" "$OUTILS/godot-src-tmp"
	mkdir -p "$OUTILS/godot-src-tmp"
	if curl -fL --retry 3 -o "$ARCHIVE" "$URL1"; then
		tar -xJf "$ARCHIVE" -C "$OUTILS/godot-src-tmp"
	else
		echo "Archive des versions indisponible, essai depuis le dépôt de Godot…"
		ARCHIVE="$OUTILS/godot-$VERSION.tar.gz"
		curl -fL --retry 3 -o "$ARCHIVE" "$URL2" || echec "téléchargement impossible ($URL1 puis $URL2)."
		tar -xzf "$ARCHIVE" -C "$OUTILS/godot-src-tmp"
	fi
	# L'archive contient un seul dossier (godot-4.7.2-stable) : on le renomme.
	mv "$OUTILS/godot-src-tmp"/*/ "$SOURCES"
	rmdir "$OUTILS/godot-src-tmp"
	rm -f "$ARCHIVE"
	[ -f "$SOURCES/core/object/object.h" ] || echec "archive inattendue : $SOURCES/core/object/object.h absent."
	grep -q 'major = 4' "$SOURCES/version.py" && grep -q 'minor = 7' "$SOURCES/version.py" \
		|| echec "les sources téléchargées ne sont pas celles de Godot 4.7 (voir $SOURCES/version.py)."
else
	echo "== 1/4 Sources de Godot $VERSION déjà là ($SOURCES)"
fi

# --- 2. En-têtes générés ----------------------------------------------------------------
GENERES=(core/disabled_classes.gen.h core/version_generated.gen.h core/extension/ext_wrappers.gen.h
	core/extension/gdextension_interface.gen.h core/object/gdvirtual.gen.h core/profiling/profiling.gen.h)
manque=0
for f in "${GENERES[@]}"; do [ -f "$SOURCES/$f" ] || manque=1; done
if [ "$manque" = "1" ]; then
	echo "== 2/4 Génération des en-têtes de Godot (SCons)"
	SCONS="$(command -v scons || true)"
	if [ -z "$SCONS" ]; then
		if [ ! -x "$OUTILS/venv-scons/bin/scons" ]; then
			echo "SCons absent : installation dans $OUTILS/venv-scons"
			python3 -m venv "$OUTILS/venv-scons" || echec "python3 -m venv a échoué."
			"$OUTILS/venv-scons/bin/python" -m pip install --quiet --upgrade pip || true
			"$OUTILS/venv-scons/bin/python" -m pip install --quiet "scons>=4.4" || echec "pip install scons a échoué (réseau ?)."
		fi
		SCONS="$OUTILS/venv-scons/bin/scons"
	fi
	# Ces en-têtes ne dépendent pas de la plateforme : seule leur génération est demandée (pas de compilation de Godot).
	( cd "$SOURCES" && "$SCONS" platform=ios target=template_release "${GENERES[@]}" ) >"$OUTILS/scons-plugin.log" 2>&1 \
		|| ( cd "$SOURCES" && "$SCONS" platform=macos target=template_release "${GENERES[@]}" ) >>"$OUTILS/scons-plugin.log" 2>&1 \
		|| { tail -30 "$OUTILS/scons-plugin.log"; echec "SCons n'a pas pu générer les en-têtes (journal : $OUTILS/scons-plugin.log)."; }
	for f in "${GENERES[@]}"; do [ -f "$SOURCES/$f" ] || echec "en-tête non généré : $f (journal : $OUTILS/scons-plugin.log)."; done
else
	echo "== 2/4 En-têtes générés déjà là"
fi

# --- 3. Compilation -----------------------------------------------------------------------
# Deux plateformes : l'iPad (iphoneos, arm64) et le simulateur d'Xcode (iphonesimulator, arm64 et
# x86_64), réunies dans un .xcframework par variante (debug, release) : Xcode choisit la bonne.
echo "== 3/4 Compilation pour l'iPad et le simulateur (iOS $IOS_MIN au moins)"
rm -rf "$TRAVAIL"
mkdir -p "$TRAVAIL"
SDK_SIM="$(xcrun --sdk iphonesimulator --show-sdk-path 2>/dev/null)" || true
[ -n "$SDK_SIM" ] && [ -d "$SDK_SIM" ] || echec "SDK du simulateur iOS introuvable (Xcode > Settings > Platforms : installer iOS)."
COMMUN=(-std=gnu++17 -O2 -fvisibility=hidden -fno-exceptions -Wall -Wno-ambiguous-macro -Wno-unused-parameter)
# Mêmes définitions que les modèles d'export iOS de Godot (SConstruct et platform/ios/detect.py).
GODOT=(-DNDEBUG -DTHREADS_ENABLED -DIOS_ENABLED -DAPPLE_EMBEDDED_ENABLED -DUNIX_ENABLED -DCOREAUDIO_ENABLED
	-I"$SOURCES" -I"$SOURCES/platform/ios")

# compiler <plateforme> <sdk> <cible clang>… : produit $TRAVAIL/<plateforme>/SelecteurPhotos.{debug,release}.a
compiler() {
	local plateforme=$1 sdk_nom=$2 sdk_chemin=$3; shift 3
	local cibles=("$@") dossier="$TRAVAIL/$plateforme"
	mkdir -p "$dossier"
	local variante cible
	for variante in release debug; do
		local EN_PLUS=() objets=()
		if [ "$variante" = "debug" ]; then EN_PLUS=(-DDEBUG_ENABLED); fi
		for cible in "${cibles[@]}"; do
			local o="$dossier/$cible"
			mkdir -p "$o"
			xcrun --sdk "$sdk_nom" clang++ -target "$cible" -isysroot "$sdk_chemin" "${COMMUN[@]}" -fobjc-arc \
				-c "$PLUGIN/selecteur_photos_ios.mm" -o "$o/ios.o" || echec "selecteur_photos_ios.mm ($cible)"
			xcrun --sdk "$sdk_nom" clang++ -target "$cible" -isysroot "$sdk_chemin" "${COMMUN[@]}" "${GODOT[@]}" \
				${EN_PLUS[@]+"${EN_PLUS[@]}"} -c "$PLUGIN/selecteur_photos.cpp" -o "$o/godot.$variante.o" \
				|| echec "selecteur_photos.cpp ($cible, $variante)"
			xcrun --sdk "$sdk_nom" libtool -static -o "$o/SelecteurPhotos.$variante.a" "$o/godot.$variante.o" "$o/ios.o" \
				|| echec "libtool ($cible, $variante)"
			objets+=("$o/SelecteurPhotos.$variante.a")
		done
		xcrun lipo -create "${objets[@]}" -output "$dossier/SelecteurPhotos.$variante.a" || echec "lipo ($plateforme, $variante)"
		local SYMBOLES
		SYMBOLES="$(xcrun nm "$dossier/SelecteurPhotos.$variante.a" 2>/dev/null || true)"
		for symbole in selecteur_photos_init selecteur_photos_deinit; do
			case "$SYMBOLES" in
				*"$symbole"*) ;;
				*) echec "symbole $symbole absent de SelecteurPhotos.$variante.a ($plateforme)" ;;
			esac
		done
		echo "   $plateforme $variante"
	done
}
compiler appareil iphoneos "$SDK" "arm64-apple-ios$IOS_MIN"
compiler simulateur iphonesimulator "$SDK_SIM" "arm64-apple-ios$IOS_MIN-simulator" "x86_64-apple-ios$IOS_MIN-simulator"
for variante in release debug; do
	xcodebuild -create-xcframework \
		-library "$TRAVAIL/appareil/SelecteurPhotos.$variante.a" \
		-library "$TRAVAIL/simulateur/SelecteurPhotos.$variante.a" \
		-output "$TRAVAIL/SelecteurPhotos.$variante.xcframework" >/dev/null || echec "xcframework ($variante)"
done

# --- 4. Installation dans le projet -------------------------------------------------------
echo "== 4/4 Installation dans ios/plugins/selecteur_photos/"
rm -rf "$SORTIE"
mkdir -p "$SORTIE"
cp -R "$TRAVAIL/SelecteurPhotos.release.xcframework" "$TRAVAIL/SelecteurPhotos.debug.xcframework" "$SORTIE/"
cp "$PLUGIN/SelecteurPhotos.gdip" "$SORTIE/"
ls "$SORTIE" "$SORTIE/SelecteurPhotos.release.xcframework"
echo
echo "PLUGIN PRÊT (iPad et simulateur). Il est activé dans export_presets.cfg (plugins/SelecteurPhotos=true)."
echo "Réexporter et installer : TEAM_ID=<équipe> REEXPORTER=1 ./outils/installer_ipad.sh"
