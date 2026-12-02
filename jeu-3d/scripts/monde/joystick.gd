class_name Joystick
extends Control
## Joystick virtuel : il apparaît sous le pouce, n'importe où dans la moitié gauche de l'écran.
##
## - Multitouch : seul le doigt qui l'a fait apparaître le pilote (index de toucher mémorisé).
## - `sortie` : Vector2 de longueur 0 à 1 (x : droite, y : bas de l'écran ; donc y = -1 pour avancer).
## - Zone morte au centre, puis la force remonte progressivement de 0 à 1.
## Le contrôle couvre tout l'écran mais laisse passer les événements (mouse_filter = IGNORE) :
## il lit les touchers dans _input.
##
## Toucher court ou joystick (retour de Damien : les objets à gauche n'étaient pas sélectionnables) :
## un doigt posé dans la moitié gauche n'est d'abord qu'un « candidat ». Il devient le joystick dès
## qu'il glisse de plus de SEUIL_GLISSER pixels ou reste posé plus de DELAI_APPUI secondes ; le
## joystick part alors du point de contact d'origine, sans rien perdre du geste. S'il se lève avant,
## c'est un toucher de sélection : le joystick ne consomme ni l'appui ni le relâcher, qui vont à
## l'interface puis à la sélection d'objets en espace écran (principal._unhandled_input).

## Rayon du cercle de base, en pixels de l'interface (base 1180 x 820).
@export var rayon := 110.0
## Part du rayon où rien ne se passe (0,15 = 15 %).
@export_range(0.0, 0.9) var zone_morte := 0.15
## Fraction de la largeur de l'écran réservée au joystick.
@export_range(0.1, 1.0) var part_ecran := 0.5

## Glissement (pixels de l'interface, base 1180 x 820) au-delà duquel le doigt devient le joystick.
const SEUIL_GLISSER := 14.0
## Durée d'appui immobile (secondes) au-delà de laquelle le doigt devient le joystick.
const DELAI_APPUI := 0.25

const COULEUR_BASE := Color(1.0, 0.86, 0.92, 0.45)
const COULEUR_BORD := Color(1.0, 1.0, 1.0, 0.85)
const COULEUR_BOUTON := Color(0.78, 0.68, 0.95, 0.92)
const COULEUR_INDICE := Color(1.0, 1.0, 1.0, 0.22)

## Sortie courante, lue par la joueuse.
var sortie := Vector2.ZERO
## Index du doigt qui pilote le joystick (-1 : aucun).
var index_toucher := -1
## Doigt posé à gauche qui n'est pas encore le joystick (-1 : aucun).
var index_candidat := -1
var _origine_candidat := Vector2.ZERO
var _debut_candidat := 0
var _position_candidat := Vector2.ZERO
var _centre := Vector2.ZERO
var _bouton := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Calcul pur de la sortie pour un décalage du doigt par rapport au centre.
static func calculer_sortie(decalage: Vector2, rayon_max: float, zone: float) -> Vector2:
	if rayon_max <= 0.0:
		return Vector2.ZERO
	var force := minf(decalage.length() / rayon_max, 1.0)
	if force <= zone:
		return Vector2.ZERO
	return decalage.normalized() * ((force - zone) / (1.0 - zone))


func est_actif() -> bool:
	return index_toucher != -1


## Vrai si la position (coordonnées de l'écran) est dans la zone du joystick.
func dans_zone(position_ecran: Vector2) -> bool:
	return position_ecran.x < _largeur_ecran() * part_ecran


## Un doigt se pose. Renvoie vrai si le joystick le surveille (candidat). Il ne devient le joystick
## qu'en glissant ou en restant posé (voir activer_si_besoin()).
func toucher_debut(index: int, position_ecran: Vector2) -> bool:
	if est_actif() or index_candidat != -1 or not dans_zone(position_ecran):
		return false
	index_candidat = index
	_origine_candidat = position_ecran
	_position_candidat = position_ecran
	_debut_candidat = Time.get_ticks_msec()
	return true


## Le doigt candidat devient le joystick s'il a glissé de plus de SEUIL_GLISSER ou s'il est posé
## depuis plus de DELAI_APPUI. Le joystick part du point de contact d'origine. Renvoie vrai si actif.
func activer_si_besoin(maintenant_ms: int = -1) -> bool:
	if index_candidat == -1:
		return est_actif()
	if maintenant_ms < 0:
		maintenant_ms = Time.get_ticks_msec()
	var glisse := _position_candidat.distance_to(_origine_candidat) > SEUIL_GLISSER
	var long := (maintenant_ms - _debut_candidat) >= int(DELAI_APPUI * 1000.0)
	if not (glisse or long):
		return false
	index_toucher = index_candidat
	index_candidat = -1
	_centre = _origine_candidat
	var decalage := _position_candidat - _centre
	sortie = calculer_sortie(decalage, rayon, zone_morte)
	_bouton = _centre + decalage.limit_length(rayon)
	queue_redraw()
	return true


## Un doigt glisse. Renvoie vrai si c'est celui du joystick (ou le candidat qui vient de le devenir).
func toucher_deplace(index: int, position_ecran: Vector2) -> bool:
	if index == index_candidat:
		_position_candidat = position_ecran
		return activer_si_besoin()
	if index != index_toucher:
		return false
	var decalage := position_ecran - _centre
	sortie = calculer_sortie(decalage, rayon, zone_morte)
	_bouton = _centre + decalage.limit_length(rayon)
	queue_redraw()
	return true


## Un doigt se lève. Renvoie vrai si c'était celui du joystick (le relâcher est alors consommé).
## Le candidat qui se lève tôt et sans glisser n'est pas consommé : c'est un toucher de sélection.
func toucher_fin(index: int, position_ecran = null) -> bool:
	if index == index_candidat:
		if position_ecran != null:
			_position_candidat = position_ecran
		if activer_si_besoin():
			relacher()
			return true
		index_candidat = -1
		return false
	if index != index_toucher:
		return false
	relacher()
	return true


func relacher() -> void:
	index_toucher = -1
	index_candidat = -1
	sortie = Vector2.ZERO
	queue_redraw()


func _process(_delta: float) -> void:
	# Appui long immobile : le candidat devient le joystick (la joueuse se met à marcher dès qu'il glisse).
	if index_candidat != -1:
		activer_si_besoin()


func _input(evenement: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var pris := false
	if evenement is InputEventScreenTouch:
		if evenement.pressed:
			# Le candidat n'est pas consommé : l'appui va aussi à l'interface et à la sélection.
			toucher_debut(evenement.index, evenement.position)
		else:
			pris = toucher_fin(evenement.index, evenement.position)
	elif evenement is InputEventScreenDrag:
		pris = toucher_deplace(evenement.index, evenement.position)
	if pris:
		get_viewport().set_input_as_handled()


func _notification(quoi: int) -> void:
	# L'app passe en arrière-plan ou perd le focus : on relâche, sinon elle marcherait seule.
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT or quoi == NOTIFICATION_APPLICATION_PAUSED:
		relacher()


func _draw() -> void:
	if not est_actif():
		# Petit rappel discret de l'endroit où poser le pouce.
		var repere := Vector2(170.0, size.y - 170.0)
		draw_circle(repere, rayon * 0.8, COULEUR_INDICE)
		draw_arc(repere, rayon * 0.8, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
		return
	draw_circle(_centre, rayon, COULEUR_BASE)
	draw_arc(_centre, rayon, 0.0, TAU, 64, COULEUR_BORD, 4.0, true)
	draw_circle(_bouton, rayon * 0.42, COULEUR_BOUTON)
	draw_arc(_bouton, rayon * 0.42, 0.0, TAU, 48, COULEUR_BORD, 3.0, true)


func _largeur_ecran() -> float:
	# Le contrôle couvre tout l'écran : sa largeur est celle de l'écran (en unités d'interface).
	if size.x > 0.0 or not is_inside_tree():
		return size.x
	return get_viewport_rect().size.x
