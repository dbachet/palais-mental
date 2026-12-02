class_name CameraSuivi
extends Node3D
## Caméra à la 3e personne.
##
## Structure construite par code :
##   CameraSuivi (lacet, suit la cible en douceur)
##   └── Inclinaison (tangage limité)
##       └── Bras (SpringArm3D : la caméra s'approche au lieu de traverser le sol ou un mur)
##           └── Camera3D
##
## Glisser un doigt sur la moitié droite de l'écran fait tourner la caméra. Pincer à deux doigts
## dans cette même zone rapproche ou éloigne la caméra (zoom seulement : pas de rotation tant que
## deux doigts sont posés ; le joystick, à gauche, n'est jamais concerné) ; la molette aussi.
## Les bornes (dehors, dedans) sont réglées par la scène principale, qui mémorise la distance
## (signal `distance_reglee`, à la fin du pincement). Monde figé : rien (nœud en pause).
## Après `delai_recentrage` secondes sans toucher la caméra, si la joueuse marche,
## la caméra revient doucement derrière elle.

@export var cible: Node3D
## Hauteur visée au-dessus des pieds de la cible.
@export var hauteur_visee := 0.6
@export var distance := 3.8
@export var tangage_min_deg := -55.0
@export var tangage_max_deg := -8.0
## Degrés de rotation par pixel glissé.
@export var sensibilite := 0.3
## Raideur du suivi (plus grand = plus collé à la cible).
@export var raideur_suivi := 10.0
## Raideur du suivi vertical (plus doux : un saut ne secoue pas l'image).
@export var raideur_verticale := 3.0
@export var delai_recentrage := 2.0
@export var vitesse_recentrage := 2.5
@export var recentrage_auto := true
## Fraction de la largeur de l'écran à partir de laquelle on tourne la caméra.
@export_range(0.0, 1.0) var debut_zone := 0.5

## Lacet (rotation autour de la verticale) en radians. 0 : la caméra regarde vers -Z.
## Bornes du zoom (mètres) ; la scène principale les change en entrant ou en sortant.
var distance_min := 2.5
var distance_max := 7.0
## Émis quand un pincement (ou la molette) a fini de changer la distance.
signal distance_reglee(distance: float)

var lacet := 0.0
## Tangage en radians (négatif : on regarde vers le bas).
var tangage := deg_to_rad(-22.0)
var camera: Camera3D
var bras: SpringArm3D
var _inclinaison: Node3D
var _index_toucher := -1
## Doigts posés dans la zone caméra : index -> position.
var _doigts_zone := {}
## Vrai pendant un pincement (et jusqu'à ce que tous les doigts soient levés).
var _pincement := false
var _temps_sans_toucher := 999.0


func _ready() -> void:
	top_level = true
	# La caméra bouge dans _process : pas d'interpolation physique pour elle.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_inclinaison = Node3D.new()
	_inclinaison.name = "Inclinaison"
	add_child(_inclinaison)
	bras = SpringArm3D.new()
	bras.name = "Bras"
	bras.spring_length = distance
	bras.margin = 0.2
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	bras.shape = sphere
	bras.collision_mask = 1  # sol, murs et décor
	_inclinaison.add_child(bras)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 60.0
	camera.near = 0.1
	camera.far = 150.0
	bras.add_child(camera)
	camera.make_current()
	if cible:
		placer_immediatement()


## Place la caméra sans lissage (au démarrage, après une téléportation).
func placer_immediatement() -> void:
	if cible:
		global_position = cible.global_position + Vector3.UP * hauteur_visee
		lacet = wrapf(cible.global_rotation.y + PI, -PI, PI)  # derrière elle
	_appliquer_angles()
	if is_instance_valid(cible) and cible is CollisionObject3D:
		bras.add_excluded_object(cible.get_rid())


func definir_cible(nouvelle: Node3D) -> void:
	cible = nouvelle
	if is_node_ready():
		placer_immediatement()


## Transforme une entrée de joystick (x : droite, y : bas) en direction horizontale dans le monde.
func direction_relative(entree: Vector2) -> Vector3:
	return direction_depuis_lacet(entree, lacet)


static func direction_depuis_lacet(entree: Vector2, angle: float) -> Vector3:
	return Basis(Vector3.UP, angle) * Vector3(entree.x, 0.0, entree.y)


func tourner(delta_pixels: Vector2) -> void:
	lacet = wrapf(lacet - deg_to_rad(delta_pixels.x * sensibilite), -PI, PI)
	tangage = clampf(tangage - deg_to_rad(delta_pixels.y * sensibilite),
			deg_to_rad(tangage_min_deg), deg_to_rad(tangage_max_deg))
	_temps_sans_toucher = 0.0
	_appliquer_angles()


## Change la distance, dans les bornes.
func regler_distance(d: float) -> void:
	distance = clampf(d, distance_min, distance_max)
	_appliquer_angles()


func _input(evenement: InputEvent) -> void:
	if evenement is InputEventScreenTouch:
		var dans_zone: bool = evenement.position.x >= get_viewport().get_visible_rect().size.x * debut_zone
		if evenement.pressed and dans_zone:
			_doigts_zone[evenement.index] = evenement.position
			if _doigts_zone.size() == 1 and not _pincement:
				_index_toucher = evenement.index
				_temps_sans_toucher = 0.0
			elif _doigts_zone.size() == 2:
				# Deux doigts : zoom seulement.
				_pincement = true
				_index_toucher = -1
		elif not evenement.pressed and _doigts_zone.has(evenement.index):
			_doigts_zone.erase(evenement.index)
			if evenement.index == _index_toucher:
				_index_toucher = -1
			if _pincement and _doigts_zone.size() < 2:
				distance_reglee.emit(distance)
			if _doigts_zone.is_empty():
				_pincement = false
		elif not evenement.pressed and evenement.index == _index_toucher:
			_index_toucher = -1
	elif evenement is InputEventScreenDrag:
		if _doigts_zone.has(evenement.index):
			var avant: Vector2 = _doigts_zone[evenement.index]
			_doigts_zone[evenement.index] = evenement.position
			if _doigts_zone.size() == 2:
				var autre: Vector2 = _doigts_zone[_doigts_zone.keys().filter(func(i: int) -> bool: return i != evenement.index)[0]]
				var ecart_avant := avant.distance_to(autre)
				var ecart_apres: float = evenement.position.distance_to(autre)
				if ecart_avant > 4.0 and ecart_apres > 4.0:
					# Écarter les doigts rapproche la caméra.
					regler_distance(distance * ecart_avant / ecart_apres)
				_temps_sans_toucher = 0.0
				return
		if evenement.index == _index_toucher and not _pincement:
			tourner(evenement.relative)
	elif evenement is InputEventMouseButton and evenement.pressed and evenement.device != InputEvent.DEVICE_ID_EMULATION:
		if evenement.button_index == MOUSE_BUTTON_WHEEL_UP:
			regler_distance(distance * 0.9)
			distance_reglee.emit(distance)
		elif evenement.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			regler_distance(distance / 0.9)
			distance_reglee.emit(distance)


func _process(delta: float) -> void:
	if not is_instance_valid(cible):
		return
	_temps_sans_toucher += delta
	# Position interpolée : mouvement fluide même si l'écran ne tourne pas à 60 images/s.
	var vise := cible.get_global_transform_interpolated().origin + Vector3.UP * hauteur_visee
	var suivi := global_position.lerp(vise, 1.0 - exp(-raideur_suivi * delta))
	# En hauteur, un suivi plus doux : pendant un saut, la caméra monte à peine (pas de secousse).
	suivi.y = lerpf(global_position.y, vise.y, 1.0 - exp(-raideur_verticale * delta))
	global_position = suivi
	if recentrage_auto and _index_toucher == -1 and _temps_sans_toucher > delai_recentrage:
		var vitesse_cible := Vector3.ZERO
		if cible is CharacterBody3D:
			vitesse_cible = cible.velocity
		if Vector2(vitesse_cible.x, vitesse_cible.z).length() > 0.5:
			# Derrière la joueuse : son avant est +Z local, la caméra regarde vers -Z.
			var lacet_derriere := cible.global_rotation.y + PI
			lacet = wrapf(lerp_angle(lacet, lacet_derriere, 1.0 - exp(-vitesse_recentrage * delta)), -PI, PI)
	_appliquer_angles()


func _appliquer_angles() -> void:
	if not is_node_ready():
		return
	rotation = Vector3(0.0, lacet, 0.0)
	_inclinaison.rotation = Vector3(tangage, 0.0, 0.0)
	bras.spring_length = distance
