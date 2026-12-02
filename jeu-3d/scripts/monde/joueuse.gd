class_name Joueuse
extends CharacterBody3D
## La joueuse : déplacement relatif à la caméra, marche ou course, rotation douce.
##
## Interface avec le modèle visuel : un nœud enfant nommé « Modele », remplaçable.
## Le corps regarde vers +Z local (convention glTF et Vector3.MODEL_FRONT de Godot).
## Si ce nœud a une méthode `definir_vitesse(vitesse: float)`, elle est appelée à chaque pas
## de physique avec la vitesse horizontale en m/s : le modèle choisit repos, marche ou course.
## S'il a `sauter()` et `atterrir(vitesse: float)`, elles sont appelées au décollage et à l'atterrissage.
##
## Saut (retour de l'enfant : « on peut pas sauter ») : `sauter()` (bouton « Sauter », barre
## d'espace). Un seul saut, seulement posée au sol et quand le monde n'est pas figé ; environ
## `hauteur_saut` mètres ; en l'air, la direction se change peu (`controle_air`).

## Vitesses accordées aux animations de la fille chibi pour que ses pieds ne glissent pas
## (PersonnageQuaternius.rythme_pour(), VITESSE_ANIMATION). Course : 3,0 m/s à l'étape 1, 3,7 m/s
## (+23 %) depuis la demande de l'enfant (« courir un peu plus vite », 2 déc. 2026). Depuis la
## « vraie chibi » (lot 2 : environ 0,9 m, jambes deux fois plus courtes que l'adulte du pack), la
## foulée est plus courte : Jog_Fwd joué environ 1,9 fois plus vite (petits pas rapides), et la
## marche ralentie de 0,95 à 0,8 m/s (Walk environ 2,3 fois plus vite ; à 0,95 m/s, 2,7 fois
## faisait trottiner).
@export var vitesse_marche := 0.8
@export var vitesse_course := 3.7
## Au-delà de cette force du joystick (0 à 1), elle court.
@export_range(0.0, 1.0) var seuil_course := 0.92
## Vitesse de rotation vers la direction voulue (plus grand = plus vif).
@export var vivacite_rotation := 10.0
@export var acceleration := 14.0
@export var deceleration := 18.0
## Hauteur du saut (m) : assez pour monter sur un banc, jamais par-dessus une clôture ou un mur.
@export var hauteur_saut := 0.9
## Part de l'accélération (et de la rotation) gardée en l'air : on change peu de direction.
@export_range(0.0, 1.0) var controle_air := 0.3
## Demi-côté du terrain accessible : filet de sécurité en plus des murs invisibles.
@export var limite_terrain := 29.5

## Sources d'entrée, branchées par la scène principale (toutes facultatives).
var joystick: Joystick
var camera: CameraSuivi
## Pour les tests : si `simulation` est vrai, `entree_simulee` remplace joystick et clavier.
var simulation := false
var entree_simulee := Vector2.ZERO

## Couche des collisions « pour sauter seulement » (clôtures rehaussées, fontaine, plafond des
## pièces) : la joueuse les heurte, la caméra et les rayons des touchers les ignorent.
const COUCHE_SAUT := 2

## Émis au décollage et à l'atterrissage d'un saut.
signal a_saute
signal a_atterri
## Occupée (assise, allongée, en train de manger : ActionsMaison), elle a poussé le joystick ou
## touché « Sauter » : elle veut se lever ou s'arrêter.
signal veut_bouger

## Vrai pendant une action du jeu libre (ActionsMaison) : elle ne bouge plus, ne tombe pas, ne
## saute pas ; le joystick (ou « Sauter ») émet veut_bouger.
var occupee := false

## Vrai entre le décollage d'un saut et l'atterrissage.
var en_saut := false
## Plus haute position (y) atteinte pendant le dernier saut (tests).
var sommet_saut := 0.0

var _gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
## Temps passé immobile sans sol (calée sur un coin de meuble) : au-delà, on la considère posée.
var _temps_calee := 0.0


func _ready() -> void:
	if get_node_or_null("Modele") == null:
		var modele := ModelePersonnage.new()
		modele.name = "Modele"
		add_child(modele)
	if get_node_or_null("Forme") == null:
		var forme := CollisionShape3D.new()
		forme.name = "Forme"
		var capsule := CapsuleShape3D.new()
		# Corps chibi (feuille de route 2, lot 2) : environ 0,93 m, couettes comprises.
		capsule.radius = 0.25
		capsule.height = 1.0
		forme.shape = capsule
		forme.position.y = 0.5
		add_child(forme)
	collision_mask |= COUCHE_SAUT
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
	if not simulation and InputMap.has_action("sauter") and Input.is_action_just_pressed("sauter"):
		sauter()
	pas_de_physique(delta)


## Vrai si elle peut sauter maintenant : posée (au sol, ou calée sans bouger), pas déjà en saut,
## monde pas figé.
func peut_sauter() -> bool:
	if en_saut or occupee or not is_inside_tree() or not can_process():
		return false
	return is_on_floor() or _temps_calee >= 0.25


## Saute (si peut_sauter()) : vitesse verticale pour atteindre `hauteur_saut`, animation, petit son.
func sauter() -> bool:
	if occupee:
		veut_bouger.emit()
		return false
	if not peut_sauter():
		return false
	velocity.y = sqrt(2.0 * _gravite * hauteur_saut)
	en_saut = true
	sommet_saut = global_position.y
	_temps_calee = 0.0
	var modele := get_node_or_null("Modele")
	if modele and modele.has_method("sauter"):
		modele.sauter()
	# Par le chemin : ce script est aussi compilé par des outils qui n'ont pas les autoloads.
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer("saut")
	a_saute.emit()
	return true


## Un pas de déplacement (appelé par _physics_process, ou directement par les tests).
func pas_de_physique(delta: float) -> void:
	if occupee:
		_pas_occupee()
		return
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
	var au_sol := is_on_floor() and not (en_saut and velocity.y > 0.0)
	if not au_sol:
		taux *= controle_air
	horizontale = horizontale.move_toward(cible_vitesse, taux * delta)
	velocity.x = horizontale.x
	velocity.z = horizontale.z
	if au_sol:
		velocity.y = -0.5
	else:
		velocity.y -= _gravite * delta
	move_and_slide()
	if is_on_ceiling() and velocity.y > 0.0:
		velocity.y = 0.0  # la tête touche le plafond : elle redescend tout de suite
	if vitesse_voulue > 0.0:
		var angle_voulu := atan2(direction.x, direction.z)
		var vivacite := vivacite_rotation * (1.0 if au_sol else controle_air)
		rotation.y = lerp_angle(rotation.y, angle_voulu, 1.0 - exp(-vivacite * delta))
	_suivre_saut(delta)
	_garder_dans_le_terrain()
	var modele := get_node_or_null("Modele")
	if modele and modele.has_method("definir_vitesse"):
		modele.definir_vitesse(Vector2(velocity.x, velocity.z).length())


## Occupée : immobile (sa place est réglée par ActionsMaison), le modèle suit son action.
func _pas_occupee() -> void:
	velocity = Vector3.ZERO
	if lire_entree().length() > 0.35:
		veut_bouger.emit()
	var modele := get_node_or_null("Modele")
	if modele and modele.has_method("definir_vitesse"):
		modele.definir_vitesse(0.0)


## Sommet, atterrissage, et le cas rare où elle reste calée en l'air sur un coin de meuble.
func _suivre_saut(delta: float) -> void:
	if is_on_floor():
		_temps_calee = 0.0
	elif get_real_velocity().length() < 0.05:
		_temps_calee += delta
	else:
		_temps_calee = 0.0
	if not en_saut:
		return
	sommet_saut = maxf(sommet_saut, global_position.y)
	if velocity.y <= 0.0 and (is_on_floor() or _temps_calee >= 0.25):
		en_saut = false
		var modele := get_node_or_null("Modele")
		if modele and modele.has_method("atterrir"):
			modele.atterrir(Vector2(velocity.x, velocity.z).length())
		a_atterri.emit()


func _garder_dans_le_terrain() -> void:
	# Les murs invisibles suffisent normalement ; ceci évite toute sortie par un bug de collision.
	if absf(position.x) > limite_terrain or absf(position.z) > limite_terrain:
		position.x = clampf(position.x, -limite_terrain, limite_terrain)
		position.z = clampf(position.z, -limite_terrain, limite_terrain)
	if position.y < -5.0:
		position = Vector3(0.0, 0.5, 0.0)
		velocity = Vector3.ZERO
		en_saut = false
		reset_physics_interpolation()
