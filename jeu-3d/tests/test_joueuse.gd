extends "res://tests/cas_de_test.gd"
## Joueuse : déplacement relatif à la caméra, marche et course, bords du terrain.

const DEPART := Vector3(5.0, 0.05, 5.0)

var _joueuse: Joueuse
var _camera: CameraSuivi


func _preparer() -> void:
	var principal: Node = await charger_principal()
	_joueuse = principal.get_node("Joueuse")
	_camera = principal.get_node("CameraSuivi")
	_camera.recentrage_auto = false
	_joueuse.simulation = true


func _replacer() -> void:
	_joueuse.global_position = DEPART
	_joueuse.velocity = Vector3.ZERO
	_joueuse.reset_physics_interpolation()


func test_direction_relative_a_la_camera() -> void:
	await _preparer()
	for lacet_deg in [0.0, 90.0, -135.0, 200.0]:
		for entree: Vector2 in [Vector2(0, -0.7), Vector2(0.7, 0), Vector2(-0.5, 0.5)]:
			_replacer()
			_camera.lacet = deg_to_rad(lacet_deg)
			_joueuse.entree_simulee = entree
			await simuler(_joueuse, 1.0)
			var deplacement := _joueuse.global_position - DEPART
			deplacement.y = 0.0
			# Avant de la caméra : -Z tourné du lacet ; droite : +X tourné du lacet.
			var avant := Basis(Vector3.UP, deg_to_rad(lacet_deg)) * Vector3.FORWARD
			var droite := Basis(Vector3.UP, deg_to_rad(lacet_deg)) * Vector3.RIGHT
			var attendu := (droite * entree.x - avant * entree.y).normalized()
			var nom := "lacet %d°, entrée %s" % [lacet_deg, entree]
			verifier(deplacement.length() > 0.5, "%s : elle avance (%.2f m)" % [nom, deplacement.length()])
			verifier(deplacement.normalized().dot(attendu) > 0.99, "%s : bonne direction" % nom)
			var regard := _joueuse.global_basis.z  # avant du modèle : +Z local
			verifier(regard.dot(attendu) > 0.95, "%s : elle regarde où elle va" % nom)


func test_marche_et_course() -> void:
	await _preparer()
	_replacer()
	_joueuse.entree_simulee = Vector2(0, -0.6)
	await simuler(_joueuse, 2.0)
	var marche := Vector2(_joueuse.velocity.x, _joueuse.velocity.z).length()
	verifier_proche(marche, _joueuse.vitesse_marche, 0.05, "joystick à 60 % : elle marche")
	verifier(_joueuse.get_node("Modele").etat() == "marche", "le modèle est en marche")
	_replacer()
	_joueuse.entree_simulee = Vector2(0, -1)
	await simuler(_joueuse, 2.0)
	var course := Vector2(_joueuse.velocity.x, _joueuse.velocity.z).length()
	verifier_proche(course, _joueuse.vitesse_course, 0.05, "joystick à fond : elle court")
	verifier(_joueuse.get_node("Modele").etat() == "course", "le modèle est en course")
	_joueuse.entree_simulee = Vector2.ZERO
	await simuler(_joueuse, 1.0)
	verifier(_joueuse.velocity.length() < 0.6, "joystick lâché : elle s'arrête")
	verifier(_joueuse.get_node("Modele").etat() == "repos", "le modèle est au repos")


func test_ne_sort_pas_des_bords() -> void:
	await _preparer()
	_camera.lacet = 0.0
	var limite := 29.6
	var village: Village = _joueuse.get_parent().get_node("Village")
	# Entrée, nom, et départ près du bord, dans un couloir sans maison, arbre ni rocher (étape 2).
	var cas := [
		[Vector2(1, 0), "x+", Vector2(24, 4)], [Vector2(-1, 0), "x-", Vector2(-24, 6)],
		[Vector2(0, 1), "z+", Vector2(-14, 24)], [Vector2(0, -1), "z-", Vector2(-14, -24)],
		[Vector2(1, -1).normalized(), "coin x+ z-", Vector2(27.5, -27.5)],
	]
	for c in cas:
		var depart: Vector2 = c[2]
		var entree: Vector2 = c[0]
		for o in village.obstacles:
			for k in 12:
				var p := depart + entree * (k * 0.5)
				verifier(not GrilleNavigation.dans_obstacle(o, p, 0.35), "%s : couloir libre jusqu'au bord (%s)" % [c[1], p])
		_joueuse.global_position = Vector3(depart.x, 0.05, depart.y)
		_joueuse.velocity = Vector3.ZERO
		_joueuse.reset_physics_interpolation()
		_joueuse.entree_simulee = entree
		await simuler(_joueuse, 20.0)
		var p := _joueuse.global_position
		var nom: String = c[1]
		verifier(absf(p.x) <= limite and absf(p.z) <= limite, "%s : reste dans le terrain (%s)" % [nom, p])
		verifier(p.y > -0.5 and p.y < 1.0, "%s : reste sur le sol (y = %.2f)" % [nom, p.y])
		if entree.x != 0.0:
			verifier(absf(p.x) > 28.5, "%s : arrive bien contre le bord en x (%s)" % [nom, p])
		if entree.y != 0.0:
			verifier(absf(p.z) > 28.5, "%s : arrive bien contre le bord en z (%s)" % [nom, p])


func test_animation_suit_la_vitesse() -> void:
	# Par la scène complète : la vitesse de la joueuse choisit l'animation du personnage.
	await _preparer()
	var modele: ModelePersonnage = _joueuse.get_node("Modele")
	if not verifier(modele.personnage != null, "le personnage Quaternius est chargé dans la scène"):
		return
	_replacer()
	_joueuse.entree_simulee = Vector2(0, -0.6)
	await simuler(_joueuse, 1.0)
	verifier(modele.personnage.animation_jouee() == "Walk", "marche : animation Walk (%s)" % modele.personnage.animation_jouee())
	_joueuse.entree_simulee = Vector2(0, -1)
	await simuler(_joueuse, 1.0)
	verifier(modele.personnage.animation_jouee() == "Jog_Fwd", "course : animation Jog_Fwd (%s)" % modele.personnage.animation_jouee())
	_joueuse.entree_simulee = Vector2.ZERO
	await simuler(_joueuse, 1.0)
	verifier(modele.personnage.animation_jouee() == "Idle", "arrêt : animation Idle (%s)" % modele.personnage.animation_jouee())
