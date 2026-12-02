class_name CasesLettres
extends Control
## Les cases de la dictée d'un mot (étape 5b), comme #user-input-display de js/app.js (branche
## `monde-virtuel`) :
## - saisie (updateInputDisplay()) : une case par caractère du motif de createWordPattern() ; les
##   lettres montrées sont écrites en gris doux, une espace montrée est un petit écart ; les cases à
##   remplir (et, au niveau Ninja, les 1 ou 2 cases pièges, identiques aux autres) reçoivent les
##   lettres tapées, en rose ; la première case vide est entourée (le curseur) ;
## - juste (animateWordSuccess()) : le mot entier, en vert ;
## - faux (animateWordError()) : le mot, avec dans le bloc à trouver la bonne lettre en vert si elle
##   était juste et en rouge si elle était fausse ; les lettres tapées en trop (cases pièges
##   remplies) sont en rouge à la fin.
## Dessiné à la main (_draw) ; la taille des cases s'adapte pour que le mot tienne en largeur.
## Une espace tapée ou attendue est dessinée en « ␣ » par des traits (la police du jeu n'a pas ce
## caractère sur l'iPad).

const COULEUR_CASE := Color(1.0, 1.0, 1.0)
const COULEUR_BORD := Color(0.86, 0.62, 0.74)
const COULEUR_LETTRE := Color(0.42, 0.34, 0.44)
const COULEUR_VIDE := Color(1.0, 0.95, 0.97)
## Lettres tapées : rose (comme les lettres actives de l'animation, #E8479A).
const COULEUR_TAPEE_FOND := Color(1.0, 0.86, 0.93)
const COULEUR_TAPEE := Color("#E8479A")
const COULEUR_OK_FOND := Color(0.86, 0.97, 0.87)
const COULEUR_OK := Color(0.16, 0.52, 0.3)
const COULEUR_FAUX_FOND := Color(1.0, 0.87, 0.86)
const COULEUR_FAUX := Color(0.82, 0.2, 0.2)

var mot := ""
## Le motif (ReglesRappel.motif_mot()) : visibles, debut, nombre, pieges, ninja.
var motif := {}
## Une valeur par caractère : vrai si la lettre est montrée.
var visibles: Array = []
## Ce qu'elle a tapé (AppState.userInput).
var saisie := ""
## « saisie », « juste » ou « faux ».
var etat := "saisie"
var cote_max := 84.0

var _police: Font


func _ready() -> void:
	_police = get_theme_default_font()
	custom_minimum_size.y = 108
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func preparer(nouveau_mot: String, nouveau_motif: Dictionary) -> void:
	mot = nouveau_mot
	motif = nouveau_motif
	visibles = nouveau_motif.get("visibles", [])
	saisie = ""
	etat = "saisie"
	queue_redraw()


## Le nombre de caractères qu'on peut taper : les lettres à trouver et les cases pièges.
func saisie_max() -> int:
	return ReglesRappel.saisie_max(motif)


## handleKeyPress() : ajoute un caractère s'il reste une case. Vrai s'il a été ajouté.
func taper(c: String) -> bool:
	if etat != "saisie" or saisie.length() >= saisie_max():
		return false
	saisie += c
	queue_redraw()
	return true


## « Effacer » : enlève le dernier caractère tapé.
func effacer() -> bool:
	if etat != "saisie" or saisie.is_empty():
		return false
	saisie = saisie.substr(0, saisie.length() - 1)
	queue_redraw()
	return true


## Cases encore vides (sans les lettres montrées).
func nombre_cases_vides() -> int:
	return saisie_max() - saisie.length()


func montrer_juste() -> void:
	etat = "juste"
	queue_redraw()


func montrer_faux() -> void:
	etat = "faux"
	queue_redraw()


## Les cases dans l'ordre : [{ texte, style }] ; style : « montree », « espace », « tapee »,
## « vide », « curseur », « ok », « faux ».
func cases() -> Array:
	var liste: Array = []
	var debut := int(motif.get("debut", 0))
	var nombre := int(motif.get("nombre", 0))
	match etat:
		"juste":
			for i in mot.length():
				liste.append({"texte": "", "style": "espace"} if mot[i] == " " else {"texte": mot[i], "style": "ok"})
		"faux":
			var attendu := ReglesRappel.lettres_attendues(mot, motif)
			var fausses := ReglesRappel.lettres_fausses(saisie, attendu)
			for i in mot.length():
				var dans_bloc := i >= debut and i < debut + nombre
				if mot[i] == " " and not dans_bloc:
					liste.append({"texte": "", "style": "espace"})
				elif dans_bloc:
					liste.append({"texte": mot[i], "style": "faux" if fausses[i - debut] else "ok"})
				else:
					liste.append({"texte": mot[i], "style": "montree"})
			for c in saisie.substr(nombre):
				liste.append({"texte": c, "style": "faux"})
		_:
			var k := 0
			var curseur_pose := false
			var total := mot.length() + int(motif.get("pieges", 0))
			for i in total:
				var a_remplir: bool = i >= mot.length() or not (i < visibles.size() and visibles[i])
				if not a_remplir:
					liste.append({"texte": "", "style": "espace"} if mot[i] == " " else {"texte": mot[i], "style": "montree"})
				elif k < saisie.length():
					liste.append({"texte": saisie[k], "style": "tapee"})
					k += 1
				else:
					liste.append({"texte": "", "style": "vide" if curseur_pose else "curseur"})
					curseur_pose = true
	return liste


## Le texte des cases, pour les tests : « b _ _ u c o u p » (une espace : « · », une case à
## remplir vide : « _ », une lettre tapée entre crochets : « [a] », juste : « +a », faux : « !a »).
func texte() -> String:
	var morceaux := PackedStringArray()
	for c: Dictionary in cases():
		match c["style"]:
			"espace":
				morceaux.append("·")
			"vide", "curseur":
				morceaux.append("_")
			"tapee":
				morceaux.append("[%s]" % c["texte"])
			"ok":
				morceaux.append("+" + c["texte"])
			"faux":
				morceaux.append("!" + c["texte"])
			_:
				morceaux.append(c["texte"])
	return " ".join(morceaux)


func _cote(n: int) -> float:
	var largeur := maxf(size.x - 20.0, 200.0)
	return clampf(largeur / (maxi(1, n) * 1.18), 30.0, cote_max)


func _draw() -> void:
	var liste := cases()
	if liste.is_empty() or _police == null:
		return
	var cote := _cote(liste.size())
	var ecart := cote * 0.18
	var largeur := liste.size() * cote + (liste.size() - 1) * ecart
	var x := (size.x - largeur) * 0.5
	var y := (size.y - cote) * 0.5
	var taille_police := int(cote * 0.62)
	for c: Dictionary in liste:
		var style: String = c["style"]
		if style == "espace":
			x += cote + ecart
			continue
		var fond := StyleBoxFlat.new()
		fond.set_corner_radius_all(int(cote * 0.18))
		fond.set_border_width_all(3)
		fond.border_color = COULEUR_BORD
		var couleur := COULEUR_LETTRE
		match style:
			"montree":
				fond.bg_color = COULEUR_CASE
			"vide":
				fond.bg_color = COULEUR_VIDE
			"curseur":
				fond.bg_color = COULEUR_VIDE
				fond.set_border_width_all(5)
				fond.border_color = COULEUR_TAPEE
			"tapee":
				fond.bg_color = COULEUR_TAPEE_FOND
				fond.border_color = COULEUR_TAPEE
				couleur = COULEUR_TAPEE
			"ok":
				fond.bg_color = COULEUR_OK_FOND
				fond.border_color = COULEUR_OK
				couleur = COULEUR_OK
			"faux":
				fond.bg_color = COULEUR_FAUX_FOND
				fond.border_color = COULEUR_FAUX
				fond.set_border_width_all(4)
				couleur = COULEUR_FAUX
		var rect := Rect2(x, y, cote, cote)
		draw_style_box(fond, rect)
		var lettre: String = c["texte"]
		if lettre == " ":
			_dessiner_espace(rect, couleur)
		elif lettre != "":
			var t := _police.get_string_size(lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police)
			var base := Vector2(x + (cote - t.x) * 0.5, y + (cote + _police.get_ascent(taille_police) - _police.get_descent(taille_police)) * 0.5)
			draw_string(_police, base, lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, couleur)
		x += cote + ecart


## « ␣ » en trois traits.
func _dessiner_espace(rect: Rect2, couleur: Color) -> void:
	var g := rect.position + Vector2(rect.size.x * 0.25, rect.size.y * 0.55)
	var d := rect.position + Vector2(rect.size.x * 0.75, rect.size.y * 0.55)
	var h := rect.size.y * 0.14
	var epaisseur := maxf(3.0, rect.size.x * 0.06)
	draw_line(g + Vector2(0, -h), g + Vector2(0, h), couleur, epaisseur)
	draw_line(g + Vector2(0, h), d + Vector2(0, h), couleur, epaisseur)
	draw_line(d + Vector2(0, h), d + Vector2(0, -h), couleur, epaisseur)
