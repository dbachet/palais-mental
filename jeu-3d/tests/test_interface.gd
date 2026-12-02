extends "res://tests/cas_de_test.gd"
## Interface tactile dans la vraie scène : événements de toucher envoyés à l'écran.
## push_input attend des coordonnées de fenêtre : on y convertit les positions de l'interface
## (sans écran, la fenêtre n'a pas la taille de base et l'étirement « canvas_items » s'applique).


func _vers_fenetre(position_interface: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * position_interface


func _toucher(index: int, position_ecran: Vector2, appuye: bool) -> void:
	var evenement := InputEventScreenTouch.new()
	evenement.index = index
	evenement.position = _vers_fenetre(position_ecran)
	evenement.pressed = appuye
	get_viewport().push_input(evenement)


func _glisser(index: int, position_ecran: Vector2, relatif: Vector2) -> void:
	var evenement := InputEventScreenDrag.new()
	evenement.index = index
	evenement.position = _vers_fenetre(position_ecran)
	evenement.relative = get_viewport().get_final_transform().basis_xform(relatif)
	get_viewport().push_input(evenement)


func test_joystick_et_camera_en_meme_temps() -> void:
	var principal: Node = await charger_principal()
	var joystick: Joystick = principal.get_node("Interface/Joystick")
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	var largeur := get_viewport().get_visible_rect().size.x
	var lacet_avant := camera.lacet
	_toucher(0, Vector2(largeur * 0.15, 600), true)
	_glisser(0, Vector2(largeur * 0.15, 600 - joystick.rayon), Vector2(0, -joystick.rayon))
	verifier(joystick.est_actif(), "pouce gauche : joystick actif")
	verifier_proche(joystick.sortie.y, -1.0, 0.001, "pouce gauche poussé vers le haut")
	_toucher(1, Vector2(largeur * 0.8, 400), true)
	_glisser(1, Vector2(largeur * 0.8 + 100, 400), Vector2(100, 0))
	verifier(absf(angle_difference(lacet_avant, camera.lacet)) > deg_to_rad(10.0), "doigt droit : la caméra tourne")
	verifier_proche(joystick.sortie.y, -1.0, 0.001, "le joystick n'est pas perturbé par l'autre doigt")
	_toucher(1, Vector2(largeur * 0.8 + 100, 400), false)
	_toucher(0, Vector2(largeur * 0.15, 600 - joystick.rayon), false)
	verifier(not joystick.est_actif(), "pouce levé : joystick relâché")


func test_tangage_limite() -> void:
	var principal: Node = await charger_principal()
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	camera.tourner(Vector2(0, -5000))
	verifier_proche(camera.tangage, deg_to_rad(camera.tangage_max_deg), 0.001, "tangage limité en haut")
	camera.tourner(Vector2(0, 5000))
	verifier_proche(camera.tangage, deg_to_rad(camera.tangage_min_deg), 0.001, "tangage limité en bas")


func test_compteur_trois_doigts() -> void:
	var principal: Node = await charger_principal()
	var compteur: CompteurPerfs = principal.get_node("Interface/CompteurPerfs")
	var largeur := get_viewport().get_visible_rect().size.x
	verifier(not compteur.visible, "caché au départ")
	# Deux doigts à gauche (dont celui du joystick), un à droite.
	_toucher(0, Vector2(largeur * 0.1, 500), true)
	_toucher(1, Vector2(largeur * 0.3, 500), true)
	_toucher(2, Vector2(largeur * 0.7, 500), true)
	verifier(compteur.visible, "3 doigts : le compteur s'affiche")
	for i in 3:
		_toucher(i, Vector2.ZERO, false)
	for i in 3:
		_toucher(i, Vector2(largeur * (0.2 + i * 0.3), 500), true)
	verifier(not compteur.visible, "3 doigts de nouveau : il se cache")
	for i in 3:
		_toucher(i, Vector2.ZERO, false)


func test_recentrage_derriere_la_joueuse() -> void:
	var principal: Node = await charger_principal()
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	var joueuse: Joueuse = principal.get_node("Joueuse")
	joueuse.rotation.y = deg_to_rad(90.0)
	joueuse.velocity = Vector3(3, 0, 0)
	camera.lacet = 0.0
	camera.set("_temps_sans_toucher", 2.5)
	for i in 120:
		joueuse.velocity = Vector3(3, 0, 0)  # elle marche (sans bouger : physique non simulée ici)
		camera._process(1.0 / 60.0)
	var derriere := wrapf(joueuse.rotation.y + PI, -PI, PI)
	verifier(absf(angle_difference(camera.lacet, derriere)) < deg_to_rad(5.0),
			"la caméra revient derrière elle (lacet %.1f°)" % rad_to_deg(camera.lacet))
