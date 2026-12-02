class_name Joueuse
extends CharacterBody3D
## La joueuse : déplacement relatif à la caméra, marche ou course, rotation douce.
##
## Interface avec le modèle visuel : un nœud enfant nommé « Modele », remplaçable.
## Le corps regarde vers +Z local (convention glTF et Vector3.MODEL_FRONT de Godot).
## Si ce nœud a une méthode `definir_vitesse(vitesse: float)`, elle est appelée à chaque pas
## de physique avec la vitesse horizontale en m/s : le modèle choisit repos, marche ou course.

## Vitesses accordées aux animations de la fille chibi (~1,1 m) pour que ses pieds ne glissent
## pas : la marche UAL1 jouée environ 1,8 fois plus vite (petits pas rapides d'enfant), le petit
## trot (Jog_Fwd) à son rythme. Voir PersonnageQuaternius.VITESSE_ANIMATION.
@export var vitesse_marche := 0.95
@export var vitesse_course := 3.0
## Au-delà de cette force du joystick (0 à 1), elle court.
@export_range(0.0, 1.0) var seuil_course := 0.92
## Vitesse de rotation vers la direction voulue (plus grand = plus vif).
@export var vivacite_rotation := 10.0
@export var acceleration := 14.0
@export var deceleration := 18.0
## Demi-côté du terrain accessible : filet de sécurité en plus des murs invisibles.
@export var limite_terrain := 29.5

## Sources d'entrée, branchées par la scène principale (toutes facultatives).
var joystick: Joystick
var camera: CameraSuivi
## Pour les tests : si `simulation` est vrai, `entree_simulee` remplace joystick et clavier.
var simulation := false
var entree_simulee := Vector2.ZERO

var _gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


func _ready() -> void:
	if get_node_or_null("Modele") == null:
		var modele := ModelePersonnage.new()
		modele.name = "Modele"
		add_child(modele)
	if get_node_or_null("Forme") == null:
		var forme := CollisionShape3D.new()
		forme.name = "Forme"
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.25
		capsule.height = 1.1
		forme.shape = capsule
		forme.position.y = 0.55
		add_child(forme)
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)


## Remplace le modèle visuel (par ex. le personnage Quaternius) en gardant le nom « Modele ».
func remplacer_modele(nouveau: Node3D) -> void:
	var ancien := get_node_or_null("Modele")
	if ancien:
		remove_child(ancien)
		ancien.queue_free()
	nouveau.name = "Modele"
	add_child(nouveau)


## Entrée courante : simulation, sinon joystick, sinon clavier.
func lire_entree() -> Vector2:
	if simulation:
		return entree_simulee.limit_length(1.0)
	if joystick and joystick.est_actif():
		return joystick.sortie
	return Entrees.direction_clavier()


func lacet_camera() -> float:
	return camera.lacet if camera else 0.0


func _physics_process(delta: float) -> void:
	pas_de_physique(delta)


## Un pas de déplacement (appelé par _physics_process, ou directement par les tests).
func pas_de_physique(delta: float) -> void:
	var entree := lire_entree()
	var force := entree.length()
	var direction := CameraSuivi.direction_depuis_lacet(entree, lacet_camera())
	direction.y = 0.0
	var vitesse_voulue := 0.0
	if force > 0.001:
		direction = direction.normalized()
		vitesse_voulue = vitesse_course if force >= seuil_course else vitesse_marche * clampf(force / 0.6, 0.35, 1.0)
	var horizontale := Vector3(velocity.x, 0.0, velocity.z)
	var cible_vitesse := direction * vitesse_voulue
	var taux := acceleration if vitesse_voulue > 0.0 else deceleration
	horizontale = horizontale.move_toward(cible_vitesse, taux * delta)
	velocity.x = horizontale.x
	velocity.z = horizontale.z
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= _gravite * delta
	move_and_slide()
	if vitesse_voulue > 0.0:
		var angle_voulu := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, angle_voulu, 1.0 - exp(-vivacite_rotation * delta))
	_garder_dans_le_terrain()
	var modele := get_node_or_null("Modele")
	if modele and modele.has_method("definir_vitesse"):
		modele.definir_vitesse(Vector2(velocity.x, velocity.z).length())


func _garder_dans_le_terrain() -> void:
	# Les murs invisibles suffisent normalement ; ceci évite toute sortie par un bug de collision.
	if absf(position.x) > limite_terrain or absf(position.z) > limite_terrain:
		position.x = clampf(position.x, -limite_terrain, limite_terrain)
		position.z = clampf(position.z, -limite_terrain, limite_terrain)
	if position.y < -5.0:
		position = Vector3(0.0, 0.5, 0.0)
		velocity = Vector3.ZERO
		reset_physics_interpolation()
