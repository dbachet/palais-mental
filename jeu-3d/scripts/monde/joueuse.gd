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
##
## Eau (lot 5 de la feuille de route 2, demande de l'enfant : « pouvoir aller dans la mare ») : à chaque
## pas, elle cherche la zone d'eau où elle est (ZoneEau.zone_en()). `etat_eau` : « » au sec, « patauge »
## (elle marche dans l'eau, plus lentement quand c'est plus profond), « nage » (là où l'eau est plus
## profonde que PROFONDEUR_NAGE : elle flotte, la surface à IMMERSION_NAGE au-dessus de son origine, le
## visage toujours hors de l'eau ; plus de gravité ; elle reprend pied sous PROFONDEUR_PIED). Dans
## l'eau, « Sauter » fait un petit bond (« plouf »). Rien ne la retient : elle sort en marchant ou en
## nageant vers le bord. Le modèle reçoit `nager(oui)` ; le signal `plouf(force)` (entrée dans l'eau,
## bond, retombée) sert aux éclaboussures et au son (EffetsEau).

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
## Eau : vitesse de nage (m/s, joystick à fond) ; dans l'eau jusqu'à la taille, vitesses réduites
## jusqu'à `freinage_patauge` (part gardée) ; on court au plus à `course_patauge` m/s.
@export var vitesse_nage := 1.0
@export_range(0.0, 1.0) var freinage_patauge := 0.6
@export var course_patauge := 1.7
## Hauteur du petit bond dans l'eau (m).
@export var hauteur_plouf := 0.32
## Demi-côté du terrain accessible : filet de sécurité en plus des murs invisibles.
@export var limite_terrain := 29.5
## Où elle revient si elle passait sous le sol (filet de sécurité) ; la montagne du lot 11 (plus grande
## que le village, et en pente) règle ces deux valeurs le temps qu'elle y est.
var point_secours := Vector3(0.0, 0.5, 0.0)

## Sources d'entrée, branchées par la scène principale (toutes facultatives).
var joystick: Joystick
var camera: CameraSuivi
## Pour les tests : si `simulation` est vrai, `entree_simulee` remplace joystick et clavier.
var simulation := false
var entree_simulee := Vector2.ZERO

## Couche des collisions « pour sauter seulement » (clôtures rehaussées, fontaine, plafond des
## pièces) : la joueuse les heurte, la caméra et les rayons des touchers les ignorent.
const COUCHE_SAUT := 2

## Eau (lot 5) : elle nage quand l'eau sous elle est plus profonde (m) que PROFONDEUR_NAGE, et reprend
## pied sous PROFONDEUR_PIED. En nageant, la surface est à IMMERSION_NAGE (m) au-dessus de son origine
## (ses pieds au repos) : les animations de nage du pack la placent ainsi, le menton juste au-dessus
## de l'eau (PersonnageQuaternius.visage_monde()). Elle patauge dès que ses pieds sont à
## IMMERSION_PATAUGE sous la surface. Dans l'eau, elle ne tombe pas plus vite que CHUTE_EAU (m/s).
const PROFONDEUR_NAGE := 0.5
const PROFONDEUR_PIED := 0.42
const IMMERSION_NAGE := 0.075
const IMMERSION_PATAUGE := 0.03
const CHUTE_EAU := 1.6

## Émis au décollage et à l'atterrissage d'un saut.
signal a_saute
signal a_atterri
## Occupée (assise, allongée, en train de manger : ActionsMaison), elle a poussé le joystick ou
## touché « Sauter » : elle veut se lever ou s'arrêter.
signal veut_bouger
## Eau : son état a changé (« », « patauge », « nage »).
signal eau_changee(etat: String)
## Eau : éclaboussure (entrée dans l'eau, bond, retombée), de force 0 à 1, au point `ou` de la surface.
signal plouf(force: float, ou: Vector3)

## Vrai pendant une action du jeu libre (ActionsMaison) : elle ne bouge plus, ne tombe pas, ne
## saute pas ; le joystick (ou « Sauter ») émet veut_bouger.
var occupee := false
## Vrai quand un geste mène aussi l'allure du modèle pendant qu'elle est occupée (le plongeon de la
## piscine, lot 10 : elle marche sur la planche) : _pas_occupee() ne remet plus sa vitesse à 0.
var allure_menee := false

## Vrai entre le décollage d'un saut et l'atterrissage.
var en_saut := false
## Plus haute position (y) atteinte pendant le dernier saut (tests).
var sommet_saut := 0.0

## Eau : « » (au sec), « patauge » ou « nage » ; la zone d'eau où elle est ; la profondeur de l'eau
## sous elle (m) et l'enfoncement de son origine sous la surface (m).
var etat_eau := ""
var zone_eau: ZoneEau
var profondeur_eau := 0.0
var immersion := 0.0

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
	if get_node_or_null("EffetsEau") == null:
		var effets := EffetsEau.new()
		effets.name = "EffetsEau"
		add_child(effets)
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
	if etat_eau == "nage":
		return true
	return is_on_floor() or _temps_calee >= 0.25


## Saute (si peut_sauter()) : vitesse verticale pour atteindre `hauteur_saut`, animation, petit son.
func sauter() -> bool:
	if occupee:
		veut_bouger.emit()
		return false
	if not peut_sauter():
		return false
	en_saut = true
	sommet_saut = global_position.y
	_temps_calee = 0.0
	if etat_eau == "nage":
		# Dans l'eau profonde : un petit bond de dauphin, toujours en nageant, et une éclaboussure.
		velocity.y = sqrt(2.0 * _gravite * hauteur_plouf)
		plouf.emit(0.7, _point_surface())
		a_saute.emit()
		return true
	velocity.y = sqrt(2.0 * _gravite * hauteur_saut)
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
	_suivre_eau()
	if occupee:
		_pas_occupee()
		return
	var entree := lire_entree()
	var force := entree.length()
	var direction := CameraSuivi.direction_depuis_lacet(entree, lacet_camera())
	direction.y = 0.0
	var vitesse_voulue := 0.0
	var nage := etat_eau == "nage"
	if force > 0.001:
		direction = direction.normalized()
		if nage:
			vitesse_voulue = vitesse_nage * clampf(force / 0.9, 0.35, 1.0)
		else:
			vitesse_voulue = vitesse_course if force >= seuil_course else vitesse_marche * clampf(force / 0.6, 0.35, 1.0)
			if etat_eau == "patauge":
				# Plus l'eau monte (jusqu'à la taille, PROFONDEUR_PIED), plus elle avance lentement.
				var frein := lerpf(1.0, freinage_patauge, clampf(immersion / PROFONDEUR_PIED, 0.0, 1.0))
				vitesse_voulue = minf(vitesse_voulue * frein, course_patauge)
	var horizontale := Vector3(velocity.x, 0.0, velocity.z)
	var cible_vitesse := direction * vitesse_voulue
	var taux := acceleration if vitesse_voulue > 0.0 else deceleration
	if nage:
		taux *= 0.35  # dans l'eau, on glisse : élan et arrêt plus doux
	var au_sol := is_on_floor() and not (en_saut and velocity.y > 0.0)
	if not au_sol and not nage:
		taux *= controle_air
	horizontale = horizontale.move_toward(cible_vitesse, taux * delta)
	velocity.x = horizontale.x
	velocity.z = horizontale.z
	if nage and not en_saut:
		# Elle flotte : ramenée doucement à sa hauteur de nage (sans gravité).
		var cible := zone_eau.niveau() - IMMERSION_NAGE
		velocity.y = clampf((cible - global_position.y) * 5.0, -CHUTE_EAU, 1.2)
	elif au_sol:
		velocity.y = -0.5
	else:
		velocity.y -= _gravite * delta
		if etat_eau != "" and global_position.y < zone_eau.niveau():
			velocity.y = maxf(velocity.y, -CHUTE_EAU)  # l'eau freine la chute
	move_and_slide()
	if is_on_ceiling() and velocity.y > 0.0:
		velocity.y = 0.0  # la tête touche le plafond : elle redescend tout de suite
	if vitesse_voulue > 0.0:
		var angle_voulu := atan2(direction.x, direction.z)
		var vivacite := vivacite_rotation * (1.0 if au_sol else controle_air)
		if nage:
			vivacite = vivacite_rotation * 0.5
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
	if modele and modele.has_method("definir_vitesse") and not allure_menee:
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
	if etat_eau == "nage":
		# Bond dans l'eau (ou saut depuis la rive) : fini quand elle retombe à sa hauteur de nage.
		if velocity.y <= 0.0 and global_position.y <= zone_eau.niveau() - IMMERSION_NAGE + 0.02:
			en_saut = false
			plouf.emit(0.8, _point_surface())
			a_atterri.emit()
		return
	if velocity.y <= 0.0 and (is_on_floor() or _temps_calee >= 0.25):
		en_saut = false
		var modele := get_node_or_null("Modele")
		if modele and modele.has_method("atterrir"):
			modele.atterrir(Vector2(velocity.x, velocity.z).length())
		a_atterri.emit()


## Eau : cherche la zone où elle est et choisit « », « patauge » ou « nage » (avec un écart entre
## PROFONDEUR_NAGE et PROFONDEUR_PIED : pas d'aller-retour au bord du replat).
func _suivre_eau() -> void:
	var zone := ZoneEau.zone_en(get_tree(), global_position) if is_inside_tree() else null
	if zone == null:
		zone_eau = null
		profondeur_eau = 0.0
		immersion = 0.0
		_changer_eau("")
		return
	zone_eau = zone
	profondeur_eau = zone.profondeur_en(global_position, [get_rid()])
	immersion = zone.niveau() - global_position.y
	var voulu := etat_eau
	if etat_eau == "nage":
		if profondeur_eau < PROFONDEUR_PIED and not en_saut:
			voulu = "patauge"
	elif profondeur_eau > PROFONDEUR_NAGE and immersion > PROFONDEUR_PIED:
		voulu = "nage"  # elle a marché (ou elle est tombée) là où elle n'a plus pied
	elif immersion > IMMERSION_PATAUGE:
		voulu = "patauge"
	else:
		voulu = ""
	_changer_eau(voulu)


func _changer_eau(voulu: String) -> void:
	if voulu == etat_eau:
		return
	var avant := etat_eau
	etat_eau = voulu
	if voulu == "nage" and en_saut:
		# Tombée dans l'eau profonde pendant un saut : elle se met à nager tout de suite.
		en_saut = false
		a_atterri.emit()
	var vitesse := Vector3(velocity.x, 0.0, velocity.z).length() + maxf(0.0, -velocity.y) * 0.5
	if occupee:
		pass  # un geste la mène (le plongeon de la piscine) : il fait lui-même son éclaboussure
	elif avant == "" and zone_eau:
		# Elle entre dans l'eau : une éclaboussure, plus forte si elle arrive vite (ou en sautant).
		plouf.emit(clampf(0.35 + vitesse * 0.25, 0.35, 1.0), _point_surface())
	elif voulu == "nage" and avant == "patauge":
		plouf.emit(0.45, _point_surface())
	var modele := get_node_or_null("Modele")
	if modele and modele.has_method("nager"):
		modele.nager(voulu == "nage")
	eau_changee.emit(voulu)


## Le point de la surface de l'eau juste à sa place (ou à ses pieds au sec).
func _point_surface() -> Vector3:
	var p := global_position
	if zone_eau:
		p.y = zone_eau.niveau()
	return p


## Hauteur de la surface de l'eau où elle est (NAN au sec) : les compagnons volent au-dessus.
func niveau_eau() -> float:
	return zone_eau.niveau() if zone_eau and etat_eau != "" else NAN


func _garder_dans_le_terrain() -> void:
	# Les murs invisibles suffisent normalement ; ceci évite toute sortie par un bug de collision.
	if absf(position.x) > limite_terrain or absf(position.z) > limite_terrain:
		position.x = clampf(position.x, -limite_terrain, limite_terrain)
		position.z = clampf(position.z, -limite_terrain, limite_terrain)
	if position.y < -5.0:
		position = point_secours
		velocity = Vector3.ZERO
		en_saut = false
		_changer_eau("")
		reset_physics_interpolation()
