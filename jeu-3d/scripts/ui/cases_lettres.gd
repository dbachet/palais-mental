class_name CasesLettres
extends Control
## Les cases de lettres d'un mot à se rappeler (étape 5), comme le motif de createWordPattern() de
## js/app.js : une case par caractère ; les lettres « visibles » y sont écrites en gris doux, les
## autres sont des cases vides à remplir de tête (ou sur une feuille). Une espace est un petit
## écart. Rien à taper : c'est seulement un indice (décision de Damien : pas de clavier).
## Dessiné à la main (_draw) ; la taille des cases s'adapte pour que le mot tienne en largeur.

const COULEUR_CASE := Color(1.0, 1.0, 1.0)
const COULEUR_BORD := Color(0.86, 0.62, 0.74)
const COULEUR_LETTRE := Color(0.42, 0.34, 0.44)
const COULEUR_VIDE := Color(1.0, 0.95, 0.97)

var mot := ""
## Une valeur par caractère : vrai si la lettre est montrée.
var visibles: Array = []
var cote_max := 78.0

var _police: Font


func _ready() -> void:
	_police = get_theme_default_font()
	custom_minimum_size.y = 110
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func preparer(nouveau_mot: String, lettres_visibles: Array) -> void:
	mot = nouveau_mot
	visibles = lettres_visibles
	queue_redraw()


## Le texte de l'indice, pour les tests : « b _ _ u c o u p » (une espace : « · »).
func texte() -> String:
	var morceaux := PackedStringArray()
	for i in mot.length():
		if mot[i] == " ":
			morceaux.append("·")
		elif i < visibles.size() and visibles[i]:
			morceaux.append(mot[i])
		else:
			morceaux.append("_")
	return " ".join(morceaux)


func nombre_cases_vides() -> int:
	var n := 0
	for i in mot.length():
		if mot[i] != " " and not (i < visibles.size() and visibles[i]):
			n += 1
	return n


func _cote() -> float:
	var n := maxi(1, mot.length())
	var largeur := maxf(size.x - 20.0, 200.0)
	return clampf(largeur / (n * 1.18), 34.0, cote_max)


func _draw() -> void:
	if mot.is_empty() or _police == null:
		return
	var cote := _cote()
	var ecart := cote * 0.18
	var largeur := mot.length() * cote + (mot.length() - 1) * ecart
	var x := (size.x - largeur) * 0.5
	var y := (size.y - cote) * 0.5
	var taille_police := int(cote * 0.62)
	for i in mot.length():
		var c := mot[i]
		if c == " ":
			x += cote + ecart
			continue
		var montree: bool = i < visibles.size() and visibles[i]
		var rect := Rect2(x, y, cote, cote)
		var fond := StyleBoxFlat.new()
		fond.bg_color = COULEUR_CASE if montree else COULEUR_VIDE
		fond.set_corner_radius_all(int(cote * 0.18))
		fond.set_border_width_all(3)
		fond.border_color = COULEUR_BORD
		draw_style_box(fond, rect)
		if montree:
			var t := _police.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police)
			var base := Vector2(x + (cote - t.x) * 0.5, y + (cote + _police.get_ascent(taille_police) - _police.get_descent(taille_police)) * 0.5)
			draw_string(_police, base, c, HORIZONTAL_ALIGNMENT_LEFT, -1, taille_police, COULEUR_LETTRE)
		x += cote + ecart
