class_name BoutonSauter
extends Control
## Le gros bouton rond « Sauter », en bas à droite (retour de l'enfant : « on peut pas sauter »).
##
## - Dessiné par code (cercle, flèche vers le haut, petit sol, le mot « Sauter ») : aucune image.
## - Visible seulement quand la joueuse peut bouger : caché quand le monde est figé (carte, choix
##   de la porte, atelier, décoration, coffre, espace parents…) ou quand le joystick est caché.
## - Il lit lui-même les touchers (_input) et consomme ceux qui tombent dans son cercle : ce doigt
##   ne fait ni tourner la caméra (moitié droite), ni choisir un objet (principal._unhandled_input).
##   Un doigt posé ailleurs n'est jamais pris. Le contrôle laisse passer la souris (IGNORE).
## - Dans l'eau profonde (lot 5, la mare), il devient « Plouf » (un petit bond en nageant), le trait de
##   sol devient une vague.
## - Placé en bas à droite, loin du gros bouton d'action (en bas au centre) et de « Sortir »
##   (en haut à droite) ; la caméra se tourne en glissant n'importe où ailleurs à droite.

## Diamètre du bouton (unités d'interface, base 1180 × 820).
const DIAMETRE := 128.0
## Marge au bord droit et au bord bas de l'écran : au-dessus de la petite roue de l'espace
## parents (64 px dans le coin en bas à droite), sans la toucher.
const MARGE := Vector2(40.0, 100.0)
## Le doigt est pris un peu au-delà du cercle dessiné (doigts d'enfant).
const TOLERANCE := 1.12

const FOND := Color(1.0, 0.97, 0.92, 0.92)
const FOND_APPUYE := Color(1.0, 0.86, 0.9, 0.98)
const BORD := Color(0.95, 0.6, 0.72)
const ENCRE := Color(0.36, 0.22, 0.36)
const OMBRE := Color(0.4, 0.2, 0.3, 0.22)

## Branchés par la scène principale.
var joueuse: Joueuse
var joystick: Joystick
## Doigt posé sur le bouton (-1 : aucun).
var index_toucher := -1
## Nombre d'appuis (tests).
var appuis := 0
## Vrai quand elle nage : le bouton dit « Plouf ».
var dans_l_eau := false


func _ready() -> void:
	name = "BoutonSauter" if name.is_empty() else name
	# Il doit pouvoir se cacher (et se montrer) même quand le monde est figé.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -MARGE.x - DIAMETRE
	offset_right = -MARGE.x
	offset_top = -MARGE.y - DIAMETRE
	offset_bottom = -MARGE.y
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	_mettre_a_jour()


## Vrai si le bouton doit être montré : la joueuse est là et peut bouger.
func doit_etre_visible() -> bool:
	if joueuse == null or not is_inside_tree() or get_tree().paused:
		return false
	return joystick == null or joystick.visible


func centre() -> Vector2:
	return size * 0.5


## Centre du bouton dans l'écran (unités d'interface).
func centre_ecran() -> Vector2:
	return get_global_rect().get_center()


## Vrai si la position (écran) est sur le bouton.
func contient(position_ecran: Vector2) -> bool:
	return position_ecran.distance_to(centre_ecran()) <= DIAMETRE * 0.5 * TOLERANCE


func _process(_delta: float) -> void:
	_mettre_a_jour()


func _mettre_a_jour() -> void:
	var voulu := doit_etre_visible()
	if visible != voulu:
		visible = voulu
		if not voulu:
			index_toucher = -1
	# Un peu pâle en l'air : on ne peut pas resauter avant d'être retombée.
	var nage := joueuse != null and joueuse.etat_eau == "nage"
	if nage != dans_l_eau:
		dans_l_eau = nage
		queue_redraw()
	var pale := joueuse != null and joueuse.en_saut
	var transparence := 0.55 if pale else 1.0
	if not is_equal_approx(modulate.a, transparence):
		modulate.a = transparence


## Appui du doigt `index` à `position_ecran`. Vrai s'il est pris par le bouton.
func toucher_debut(index: int, position_ecran: Vector2) -> bool:
	# doit_etre_visible() en plus : le monde vient peut-être d'être figé dans cette image.
	if not is_visible_in_tree() or not doit_etre_visible() or index_toucher != -1 or not contient(position_ecran):
		return false
	index_toucher = index
	appuis += 1
	if joueuse:
		joueuse.sauter()
	queue_redraw()
	return true


## Le doigt se lève. Vrai si c'était celui du bouton.
func toucher_fin(index: int) -> bool:
	if index != index_toucher:
		return false
	index_toucher = -1
	queue_redraw()
	return true


func _input(evenement: InputEvent) -> void:
	var pris := false
	if evenement is InputEventScreenTouch:
		if evenement.pressed:
			pris = toucher_debut(evenement.index, evenement.position)
		else:
			pris = toucher_fin(evenement.index)
	elif evenement is InputEventScreenDrag:
		pris = evenement.index == index_toucher
	if pris:
		get_viewport().set_input_as_handled()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT or quoi == NOTIFICATION_APPLICATION_PAUSED:
		index_toucher = -1


func _draw() -> void:
	var c := centre()
	var r := DIAMETRE * 0.5
	var appuye := index_toucher != -1
	var decalage := Vector2(0, 3) if appuye else Vector2.ZERO
	draw_circle(c + Vector2(0, 6), r, OMBRE)
	draw_circle(c + decalage, r, FOND_APPUYE if appuye else FOND)
	draw_arc(c + decalage, r - 2.5, 0.0, TAU, 64, BORD, 5.0, true)
	# Flèche vers le haut (un chevron épais et une tige), au-dessus d'un petit trait de sol.
	var o := c + decalage + Vector2(0, -14)
	var pointe := o + Vector2(0, -30)
	draw_polyline(PackedVector2Array([o + Vector2(-22, -8), pointe, o + Vector2(22, -8)]), ENCRE, 9.0, true)
	draw_circle(o + Vector2(-22, -8), 4.5, ENCRE)
	draw_circle(o + Vector2(22, -8), 4.5, ENCRE)
	draw_circle(pointe, 4.5, ENCRE)
	draw_line(pointe + Vector2(0, 4), o + Vector2(0, 12), ENCRE, 9.0, true)
	draw_circle(o + Vector2(0, 12), 4.5, ENCRE)
	if dans_l_eau:
		# Une petite vague à la place du sol.
		var vague := PackedVector2Array()
		for k in 17:
			var x := -22.0 + k * 44.0 / 16.0
			vague.append(o + Vector2(x, 24.0 + sin(k * TAU / 8.0) * 3.0))
		draw_polyline(vague, Color(0.35, 0.62, 0.85), 5.0, true)
	else:
		draw_line(o + Vector2(-20, 24), o + Vector2(20, 24), Color(ENCRE, 0.5), 5.0, true)
	# Le mot, sous la flèche.
	var police := get_theme_default_font()
	var taille := 24
	var texte := "Plouf" if dans_l_eau else "Sauter"
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	draw_string(police, c + decalage + Vector2(-largeur * 0.5, 40), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, ENCRE)
