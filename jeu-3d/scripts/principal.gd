extends Node3D
## Scène principale : le village, la joueuse, la caméra et l'interface.
## Les nœuds de base sont déclarés dans scenes/principal.tscn ; ici on les relie entre eux,
## et on gère l'entrée et la sortie des maisons (étape 2) :
## - près d'une porte (moins de 1,8 m), un gros bouton « 🚪 Entrer » apparaît ; toucher la porte
##   (rayon depuis la caméra) marche aussi ;
## - entrer : fondu au noir (0,4 s), le village est retiré de l'arbre de scène (gardé en mémoire),
##   l'intérieur est construit depuis donnees/maisons/maison_N.cfg ;
## - sortir : bouton « Sortir » ou porte intérieure ; l'intérieur est libéré, le village revient,
##   la joueuse est devant la porte de la maison, la caméra derrière elle.
##
## Pourquoi garder le village en mémoire plutôt que le reconstruire : son assemblage (fusion des
## maillages, collisions) prend du temps à chaque fois, alors qu'il ne pèse que quelques Mo.
## Retiré de l'arbre, il ne coûte plus rien à l'image (ni dessin, ni physique, ni soleil).
## Un intérieur, lui, est petit : on le reconstruit à chaque entrée et on le libère en sortant.

signal lieu_change(numero: int)

const DUREE_FONDU := 0.4
## Distance (m) à la porte en dessous de laquelle le bouton apparaît.
const DISTANCE_PORTE := 1.8
## Distance (m) au-delà de laquelle toucher une porte ne fait rien.
const PORTEE_TOUCHER := 8.0
## Caméra dehors et dedans (dedans : plus proche, et sans collision grâce aux murs « maison de poupée »).
const CAMERA_DEHORS := {"distance": 3.8, "masque": 1}
const CAMERA_DEDANS := {"distance": 3.4, "masque": 0}

@onready var joueuse: Joueuse = $Joueuse
@onready var camera: CameraSuivi = $CameraSuivi
@onready var joystick: Joystick = $Interface/Joystick
@onready var village: Village = $Village

## Maison où se trouve la joueuse (0 : dehors).
var maison_actuelle := 0
var interieur: Interieur
var en_transition := false
## Durée de chaque moitié du fondu (les tests la mettent à 0).
var duree_fondu := DUREE_FONDU
var sons_pas: SonsPas
var bouton_action: Button
var bouton_sortir: Button
## Espace parents (bouton discret en bas à droite, appui long 2 s).
var espace_parents: EspaceParents

## Porte proche : numéro de maison dehors, -1 pour la porte de sortie, 0 si aucune.
var _porte_proche := 0
var _fondu: ColorRect
var _touchers := {}


func _init() -> void:
	Entrees.installer()


func _ready() -> void:
	joueuse.joystick = joystick
	joueuse.camera = camera
	_placer(village.depart, deg_to_rad(village.regard_depart))
	camera.definir_cible(joueuse)
	sons_pas = SonsPas.new()
	sons_pas.name = "SonsPas"
	joueuse.add_child(sons_pas)
	_creer_interface()


func _notification(quoi: int) -> void:
	# Le village mis de côté (hors de l'arbre) n'est pas libéré avec la scène : on s'en charge.
	if quoi == NOTIFICATION_PREDELETE and is_instance_valid(village) and not village.is_inside_tree():
		village.free()


# --- Entrer et sortir ------------------------------------------------------------

## Entre dans la maison `numero` (avec un fondu). Sans effet pendant une transition.
func entrer(numero: int) -> void:
	if en_transition or maison_actuelle != 0:
		return
	var nouvel_interieur := Interieur.creer(numero)
	if nouvel_interieur == null:
		return
	en_transition = true
	await _fondre(1.0)
	remove_child(village)
	interieur = nouvel_interieur
	add_child(interieur)
	move_child(interieur, 0)
	maison_actuelle = numero
	_placer(interieur.point_entree, interieur.regard_entree)
	_regler_camera(CAMERA_DEDANS)
	sons_pas.surface = "bois"
	_mettre_a_jour_boutons(true)
	lieu_change.emit(numero)
	await _fondre(0.0)
	en_transition = false


## Ressort de la maison : retour devant sa porte, caméra derrière la joueuse.
func sortir() -> void:
	if en_transition or maison_actuelle == 0:
		return
	en_transition = true
	await _fondre(1.0)
	var numero := maison_actuelle
	remove_child(interieur)
	interieur.queue_free()
	interieur = null
	add_child(village)
	move_child(village, 0)
	maison_actuelle = 0
	var maison := village.maison(numero)
	if maison:
		var dehors := maison.direction_facade()
		_placer(maison.point_devant() + Vector3(0, 0.05, 0), atan2(dehors.x, dehors.z))
	_regler_camera(CAMERA_DEHORS)
	sons_pas.surface = "herbe"
	_mettre_a_jour_boutons(true)
	lieu_change.emit(0)
	await _fondre(0.0)
	en_transition = false


func _placer(point: Vector3, angle: float) -> void:
	joueuse.global_position = point
	joueuse.rotation = Vector3(0.0, angle, 0.0)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	if camera.is_node_ready():
		camera.placer_immediatement()


func _regler_camera(reglage: Dictionary) -> void:
	camera.distance = reglage["distance"]
	camera.bras.collision_mask = reglage["masque"]
	camera.placer_immediatement()


func _fondre(opacite: float) -> void:
	_fondu.mouse_filter = Control.MOUSE_FILTER_STOP
	if duree_fondu <= 0.0:
		_fondu.color.a = opacite
	else:
		var tween := create_tween()
		tween.tween_property(_fondu, "color:a", opacite, duree_fondu)
		await tween.finished
	if opacite <= 0.0:
		_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- Portes proches et toucher -----------------------------------------------------

func _process(_delta: float) -> void:
	if en_transition:
		return
	_mettre_a_jour_boutons(false)


## Numéro de la porte la plus proche à moins de DISTANCE_PORTE (voir `_porte_proche`).
func porte_proche() -> int:
	var p := joueuse.global_position
	if maison_actuelle != 0:
		return -1 if _distance_sol(p, interieur.point_porte) < DISTANCE_PORTE else 0
	for maison in village.maisons:
		if _distance_sol(p, maison.point_porte()) < DISTANCE_PORTE:
			return maison.numero
	return 0


func _distance_sol(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _mettre_a_jour_boutons(force: bool) -> void:
	var proche := porte_proche()
	if proche == _porte_proche and not force:
		return
	_porte_proche = proche
	bouton_action.visible = proche != 0
	bouton_action.text = "🚪 Sortir" if proche == -1 else "🚪 Entrer"
	bouton_sortir.visible = maison_actuelle != 0


func _action() -> void:
	if _porte_proche == -1:
		sortir()
	elif _porte_proche > 0:
		entrer(_porte_proche)


func _unhandled_input(evenement: InputEvent) -> void:
	if not evenement is InputEventScreenTouch:
		return
	if evenement.pressed:
		_touchers[evenement.index] = [evenement.position, Time.get_ticks_msec()]
		return
	if not _touchers.has(evenement.index):
		return
	var debut: Array = _touchers[evenement.index]
	_touchers.erase(evenement.index)
	# Un toucher bref et immobile : on regarde ce qu'il vise.
	if evenement.position.distance_to(debut[0]) < 24.0 and Time.get_ticks_msec() - int(debut[1]) < 500:
		toucher_ecran(evenement.position)


## Lance un rayon depuis la caméra : toucher une porte fait entrer ou sortir.
func toucher_ecran(position_ecran: Vector2) -> bool:
	if en_transition:
		return false
	var cam := camera.camera
	var origine := cam.project_ray_origin(position_ecran)
	var fin := origine + cam.project_ray_normal(position_ecran) * 60.0
	var requete := PhysicsRayQueryParameters3D.create(origine, fin, MaisonExterieure.COUCHE_INTERACTIFS)
	requete.collide_with_areas = true
	requete.collide_with_bodies = false
	var resultat := get_world_3d().direct_space_state.intersect_ray(requete)
	if resultat.is_empty():
		return false
	var zone := resultat["collider"] as Node3D
	if _distance_sol(joueuse.global_position, zone.global_position) > PORTEE_TOUCHER:
		return false
	if maison_actuelle != 0:
		sortir()
		return true
	if zone.has_meta("maison"):
		entrer(int(zone.get_meta("maison")))
		return true
	return false


# --- Interface ----------------------------------------------------------------

func _creer_interface() -> void:
	var interface := $Interface
	bouton_action = _gros_bouton("🚪 Entrer", 44)
	bouton_action.name = "BoutonAction"
	bouton_action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bouton_action.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bouton_action.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_action.offset_bottom = -40
	bouton_action.offset_left = 120
	bouton_action.offset_right = 420
	bouton_action.offset_top = -40 - 120
	bouton_action.pressed.connect(_action)
	bouton_action.visible = false
	interface.add_child(bouton_action)
	bouton_sortir = _gros_bouton("Sortir", 34)
	bouton_sortir.name = "BoutonSortir"
	bouton_sortir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bouton_sortir.offset_left = -220
	bouton_sortir.offset_right = -24
	bouton_sortir.offset_top = 24
	bouton_sortir.offset_bottom = 24 + 90
	bouton_sortir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bouton_sortir.pressed.connect(sortir)
	bouton_sortir.visible = false
	interface.add_child(bouton_sortir)
	espace_parents = EspaceParents.new()
	espace_parents.name = "EspaceParents"
	add_child(espace_parents)
	# Le fondu, au-dessus de tout.
	var couche := CanvasLayer.new()
	couche.name = "Fondu"
	couche.layer = 10
	add_child(couche)
	_fondu = ColorRect.new()
	_fondu.name = "Noir"
	_fondu.color = Color(0, 0, 0, 0)
	_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	couche.add_child(_fondu)


func _gros_bouton(texte: String, taille_police: int) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.add_theme_font_size_override("font_size", taille_police)
	for etat in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.97, 0.92, 0.95) if etat != "pressed" else Color(1.0, 0.86, 0.9, 0.98)
		style.set_corner_radius_all(32)
		style.set_border_width_all(5)
		style.border_color = Color(0.95, 0.6, 0.72)
		style.set_content_margin_all(18)
		style.shadow_color = Color(0.4, 0.2, 0.3, 0.25)
		style.shadow_size = 6
		bouton.add_theme_stylebox_override(etat, style)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		bouton.add_theme_color_override(etat, Color(0.36, 0.22, 0.36))
	return bouton
