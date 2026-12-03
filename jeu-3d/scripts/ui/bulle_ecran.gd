class_name BulleEcran
extends CanvasLayer
## Une bulle de paroles dessinée à l'écran (et non dans le monde) au-dessus d'un personnage : le texte
## passe à la ligne (au plus LARGEUR_MAX px de large) et la bulle reste toujours entière à l'écran, à
## MARGE px des bords (et sous le bouton « Sortir »), même quand le personnage est au bord de l'image
## ou derrière la caméra (elle se met alors en haut, au milieu). Taille de texte lisible sur l'iPad.
## Faite pour resservir (vendeuse ; les autres personnages qui parlent).
##
## Utilisation : `var b := BulleEcran.creer(noeud, 1.1)`, `add_child(b)`, puis `b.text = "…"` et
## `b.visible = true`.

## Taille du texte (px, dans l'image de référence 1180 × 820), largeur maximale de la bulle (px) et
## marge aux bords de l'écran (px).
const TAILLE_TEXTE := 30
const LARGEUR_MAX := 460.0
const MARGE := 16.0
## Le coin en haut à droite (px) où est le bouton « Sortir » : la bulle passe en dessous.
const COIN_SORTIR := Vector2(250, 120)
## Écart (px) entre le point visé au-dessus de la tête et le bas de la bulle.
const ECART := 10.0

## Le personnage qui parle, et la hauteur (m) au-dessus de lui où la bulle se pose.
var cible: Node3D
var hauteur := 1.4
## Le texte de la bulle.
var text := "":
	set(valeur):
		text = valeur
		if _etiquette:
			_etiquette.text = valeur
			_placer()

var _etiquette: Label


static func creer(qui: Node3D, au_dessus: float) -> BulleEcran:
	var b := BulleEcran.new()
	b.name = "Bulle"
	b.layer = 2
	b.cible = qui
	b.hauteur = au_dessus
	b.visible = false
	var e := Label.new()
	e.name = "Texte"
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.add_theme_font_size_override("font_size", TAILLE_TEXTE)
	e.add_theme_color_override("font_color", StyleJeu.TEXTE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.98, 0.95, 0.94)
	style.set_corner_radius_all(24)
	style.set_border_width_all(3)
	style.border_color = StyleJeu.ROSE
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	style.shadow_color = Color(0.36, 0.22, 0.36, 0.18)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	e.add_theme_stylebox_override("normal", style)
	b._etiquette = e
	b.add_child(e)
	return b


func _process(_delta: float) -> void:
	if visible:
		_placer()


## Le rectangle de la bulle à l'écran (px, repère de l'image visible).
func rect() -> Rect2:
	return _etiquette.get_rect() if _etiquette else Rect2()


## Taille d'abord (le texte sur une ligne s'il tient, sinon à la ligne), puis place : centrée au-dessus
## du point visé, ramenée dans l'écran.
func _placer() -> void:
	if _etiquette == null or not is_inside_tree():
		return
	var ecran := get_viewport().get_visible_rect().size
	var style := _etiquette.get_theme_stylebox("normal")
	var bords := style.get_minimum_size() if style else Vector2.ZERO
	var police := _etiquette.get_theme_font("font")
	var ligne := police.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE_TEXTE).x if police else 0.0
	var largeur := minf(ceilf(ligne) + bords.x + 2.0, minf(LARGEUR_MAX, ecran.x - 2.0 * MARGE))
	_etiquette.size = Vector2(largeur, 0)
	_etiquette.size = Vector2(largeur, _etiquette.get_minimum_size().y)
	var taille := _etiquette.size
	var pos := Vector2(ecran.x * 0.5 - taille.x * 0.5, MARGE + 90.0)
	var camera := get_viewport().get_camera_3d()
	if camera and cible and is_instance_valid(cible):
		var point := cible.global_position + Vector3(0, hauteur, 0)
		if not camera.is_position_behind(point):
			var p := camera.unproject_position(point)
			pos = Vector2(p.x - taille.x * 0.5, p.y - taille.y - ECART)
	pos.x = clampf(pos.x, MARGE, maxf(MARGE, ecran.x - MARGE - taille.x))
	pos.y = clampf(pos.y, MARGE, maxf(MARGE, ecran.y - MARGE - taille.y))
	if pos.x + taille.x > ecran.x - COIN_SORTIR.x and pos.y < COIN_SORTIR.y:
		pos.y = minf(COIN_SORTIR.y, maxf(MARGE, ecran.y - MARGE - taille.y))
	_etiquette.position = pos
