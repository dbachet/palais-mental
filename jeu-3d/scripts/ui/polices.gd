class_name Polices
extends RefCounted
## Repli pour les emoji qui restent dans des textes (le marqueur [📷 1] des listes, un emoji collé
## dans une liste, les pictogrammes des maisons) : la police par défaut de Godot (Open Sans) n'en a
## aucun.
##
## Sans rien faire, Godot cherche déjà une police du système caractère par caractère (repli système
## du serveur de texte) ; sur Linux il trouve Noto Color Emoji, mais sur l'iPad le ⚙ ne s'affichait
## pas. On ajoute donc à la police par défaut (ThemeDB.fallback_font, la police de toutes les
## Control et des Label3D sans police propre) un repli explicite : une SystemFont qui demande
## « Apple Color Emoji » (iPad), puis « Noto Color Emoji » (Linux). SystemFont fonctionne sur iOS
## dans Godot 4.7.2 : OS_AppleEmbedded::get_system_font_path() (drivers/apple_embedded/
## os_apple_embedded.mm) cherche la famille avec CoreText et rend le chemin du fichier.
##
## Ce repli n'est qu'un filet : les boutons importants n'utilisent plus d'emoji (Icones).

const NOMS_EMOJI := ["Apple Color Emoji", "Noto Color Emoji"]

static var _installe := false
## Les familles trouvées sur cet appareil (vide : aucun repli ajouté).
static var familles: PackedStringArray = []


static func installer_repli_emoji() -> void:
	if _installe:
		return
	_installe = true
	var police := ThemeDB.fallback_font
	if police == null:
		return
	# Seulement les familles présentes : une SystemFont qui ne trouve rien prendrait la police
	# du thème comme base, c'est-à-dire la police même à laquelle on l'ajoute.
	for nom: String in NOMS_EMOJI:
		if OS.get_system_font_path(nom) != "":
			familles.append(nom)
	if familles.is_empty():
		return
	var emoji := SystemFont.new()
	emoji.font_names = familles
	var replis := police.fallbacks
	replis.append(emoji)
	police.fallbacks = replis
