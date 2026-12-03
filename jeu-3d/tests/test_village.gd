extends "res://tests/cas_de_test.gd"
## Le village (étape 2) : chargement depuis village.cfg, portes atteignables depuis la place,
## maisons infranchissables, entrer et sortir des maisons sans fuite, boutons, toucher, pas.

var _principal: Node
var _village: Village
var _joueuse: Joueuse


func _preparer() -> void:
	_principal = await charger_principal()
	_principal.duree_fondu = 0.0
	_village = _principal.village
	_joueuse = _principal.joueuse
	(_principal.camera as CameraSuivi).recentrage_auto = false


func test_village_charge_depuis_le_fichier() -> void:
	await _preparer()
	verifier(_village.maisons.size() == 9, "9 maisons, dont les 2 magasins et l'école (%d)" % _village.maisons.size())
	var noms := {}
	for i in _village.maisons.size():
		var m := _village.maisons[i]
		# Lot 12 : l'école est la maison 11 (9 et 10 sont la piscine et la montagne).
		verifier(m.numero == (i + 1 if i < 8 else 11), "maisons numérotées de 1 à 8, puis l'école (11) (%d)" % m.numero)
		verifier(m.nom != "" and not noms.has(m.nom), "nom unique pour la maison %d" % m.numero)
		noms[m.nom] = true
		verifier(m.etiquette_nom.text == m.texte_affiche(), "maison %d : son nom (ou celui de sa liste) est affiché" % m.numero)
		verifier(m.etiquette_numero.text == str(m.numero), "maison %d : son numéro est affiché" % m.numero)
		verifier(m.position.length() < 28.0, "maison %d dans le village" % m.numero)
		# La porte regarde la place.
		var vers_place := -Vector3(m.position.x, 0, m.position.z).normalized()
		verifier(m.direction_facade().dot(vers_place) > 0.99, "maison %d : la porte regarde la place" % m.numero)
	var ma_maison := _village.maison(6)
	verifier(ma_maison.nom == "Ma maison" and ma_maison.perso, "la maison 6 est « Ma maison »")
	verifier(not ma_maison.est_bientot(), "Ma maison n'est jamais « bientôt »")
	for n in range(1, 6):
		var liste = Listes.liste_de_maison(n)
		verifier(_village.maison(n).est_bientot() == (liste == null),
				"maison %d : « bientôt » si et seulement si elle n'a pas de liste" % n)
		if liste != null:
			verifier(_village.maison(n).etiquette_nom.text == liste["nom"], "maison %d : le nom de sa liste est affiché" % n)
	# L'état visuel suit le booléen.
	var m1 := _village.maison(1)
	var fermeture := m1.get_node("Fermeture") as Node3D
	m1.definir_liste(false)
	verifier(fermeture.visible, "volets fermés et panneau visibles sans liste")
	m1.definir_liste(true)
	verifier(not fermeture.visible, "volets ouverts quand une liste arrive")
	m1.definir_liste(false)
	verifier(fermeture.visible, "volets refermés si la liste repart")


func test_chaque_porte_atteignable_depuis_la_place() -> void:
	await _preparer()
	var demi := _village.cote * 0.5
	var grille := GrilleNavigation.new(Rect2(-demi, -demi, _village.cote, _village.cote), _village.obstacles, 0.3)
	var depart := Vector2(_village.depart.x, _village.depart.z)
	verifier(grille.est_libre(depart), "le départ sur la place est libre")
	for m in _village.maisons:
		var devant := m.point_devant(0.8)
		var chemin := grille.chemin(depart, Vector2(devant.x, devant.z))
		verifier(not chemin.is_empty(), "maison %d : sa porte est atteignable depuis la place" % m.numero)
		var porte := m.point_porte()
		verifier(Vector2(devant.x, devant.z).distance_to(Vector2(porte.x, porte.z)) < principal_distance_porte(),
				"maison %d : le point d'arrivée est assez près de la porte pour le bouton" % m.numero)


func principal_distance_porte() -> float:
	return load("res://scripts/principal.gd").DISTANCE_PORTE


func test_la_joueuse_ne_traverse_pas_une_maison() -> void:
	await _preparer()
	_joueuse.simulation = true
	var camera: CameraSuivi = _principal.camera
	for n in [3, 5]:
		var m := _village.maison(n)
		# Elle part devant la porte et fonce droit sur la maison pendant 4 s (12 m à la course).
		var devant := m.point_devant(2.0)
		_joueuse.global_position = devant + Vector3(0, 0.05, 0)
		_joueuse.velocity = Vector3.ZERO
		_joueuse.reset_physics_interpolation()
		var vers_maison := -m.direction_facade()
		camera.lacet = atan2(-vers_maison.x, -vers_maison.z)
		_joueuse.entree_simulee = Vector2(0, -1)
		await simuler(_joueuse, 4.0)
		var local := m.transform.affine_inverse() * _joueuse.global_position
		var demi := MaisonExterieure.demi_emprise()
		verifier(not (absf(local.x) < demi.x and absf(local.z) < demi.y),
				"maison %d : elle reste dehors (repère de la maison : %s)" % [n, local])
		verifier(local.z > demi.y, "maison %d : elle est bloquée devant la façade (z local %.2f)" % [n, local.z])
	_joueuse.entree_simulee = Vector2.ZERO


func test_entrer_et_sortir_des_six_maisons_sans_fuite() -> void:
	await _preparer()
	# Un premier aller-retour charge les modèles en cache.
	await _principal.entrer(1)
	await _principal.sortir()
	await _attendre(3)
	var noeuds_avant := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var objets_avant := Performance.get_monitor(Performance.OBJECT_COUNT)
	for tour in 2:
		for n in range(1, 7):
			var debut := Time.get_ticks_msec()
			await _principal.entrer(n)
			var duree := Time.get_ticks_msec() - debut
			verifier(duree < 1500, "maison %d : entrée en moins de 1,5 s (%d ms)" % [n, duree])
			verifier(_principal.maison_actuelle == n, "dans la maison %d" % n)
			verifier(not _village.is_inside_tree(), "maison %d : le village est retiré de l'arbre" % n)
			var interieur: Interieur = _principal.interieur
			verifier(interieur != null and interieur.is_inside_tree(), "maison %d : l'intérieur est chargé" % n)
			verifier(interieur.dans_la_piece(_joueuse.global_position, 0.2), "maison %d : la joueuse est dans la pièce" % n)
			verifier(_principal.find_children("*", "DirectionalLight3D", true, false).is_empty(),
					"maison %d : pas de soleil dedans" % n)
			var lampes := _principal.find_children("*", "OmniLight3D", true, false)
			verifier(lampes.size() >= 1 and lampes.size() <= 4, "maison %d : 1 à 4 lumières (%d)" % [n, lampes.size()])
			for lampe: OmniLight3D in lampes:
				verifier(not lampe.shadow_enabled, "maison %d : lumière sans ombre" % n)
			verifier(_principal.bouton_sortir.visible, "maison %d : le bouton Sortir est là" % n)
			await _attendre(2)
			await _principal.sortir()
			verifier(_principal.maison_actuelle == 0, "sortie de la maison %d" % n)
			verifier(_village.is_inside_tree(), "le village est revenu")
			verifier(_principal.interieur == null, "l'intérieur est libéré")
			var m := _village.maison(n)
			var p := _joueuse.global_position
			verifier(Vector2(p.x, p.z).distance_to(Vector2(m.point_devant().x, m.point_devant().z)) < 0.2,
					"maison %d : elle ressort devant sa porte" % n)
			verifier(_joueuse.global_basis.z.dot(m.direction_facade()) > 0.99, "maison %d : elle tourne le dos à la porte" % n)
			var camera: CameraSuivi = _principal.camera
			verifier(absf(angle_difference(camera.lacet, _joueuse.rotation.y + PI)) < 0.01,
					"maison %d : la caméra est derrière elle" % n)
			await _attendre(2)
	await _attendre(3)
	var noeuds_apres := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var objets_apres := Performance.get_monitor(Performance.OBJECT_COUNT)
	verifier(noeuds_apres == noeuds_avant, "même nombre de nœuds après 12 allers-retours (%d puis %d)" % [noeuds_avant, noeuds_apres])
	verifier(objets_apres <= objets_avant + 5, "pas de fuite d'objets (%d puis %d)" % [objets_avant, objets_apres])


func test_bouton_entrer_pres_de_la_porte() -> void:
	await _preparer()
	var m := _village.maison(2)
	_joueuse.global_position = _village.depart
	await _attendre(2)
	verifier(not _principal.bouton_action.visible, "loin des portes : pas de bouton")
	_joueuse.global_position = m.point_devant(1.0) + Vector3(0, 0.05, 0)
	await _attendre(2)
	verifier(_principal.bouton_action.visible, "près de la porte : le bouton apparaît")
	verifier(_principal.bouton_action.text == "Entrer", "le bouton dit « Entrer » (%s)" % _principal.bouton_action.text)
	_principal.bouton_action.pressed.emit()
	# La maison 2 a une liste : on choisit d'abord la façon de jouer (étape 4).
	verifier(_principal.choix_porte.est_ouvert() and get_tree().paused, "maison avec liste : le choix s'ouvre, le monde est figé")
	_principal.choix_porte.bouton_decouvrir.pressed.emit()
	await _attendre(3)
	verifier(_principal.maison_actuelle == 2, "le bouton fait entrer dans la maison 2")
	verifier(not get_tree().paused, "le monde repart une fois entrée")
	# Dedans, près de la porte : « Sortir ».
	_joueuse.global_position = _principal.interieur.point_porte + Vector3(0, 0.05, -0.8)
	await _attendre(2)
	verifier(_principal.bouton_action.visible and _principal.bouton_action.text == "Sortir",
			"près de la porte intérieure : « Sortir »")
	_principal.bouton_action.pressed.emit()
	await _attendre(3)
	verifier(_principal.maison_actuelle == 0, "le bouton fait sortir")


func test_toucher_la_porte() -> void:
	await _preparer()
	var m := _village.maison(4)
	var devant := m.point_devant(3.0)
	_joueuse.global_position = devant + Vector3(0, 0.05, 0)
	var vers_porte := -m.direction_facade()
	_joueuse.rotation.y = atan2(vers_porte.x, vers_porte.z)
	_joueuse.reset_physics_interpolation()
	_principal.camera.placer_immediatement()
	await _attendre(3)
	var cam: Camera3D = _principal.camera.camera
	var ecran := cam.unproject_position(m.point_porte() + Vector3(0, 1.0, 0.3))
	verifier(_principal.toucher_ecran(ecran), "toucher la porte la vise")
	await _attendre(3)
	verifier(_principal.maison_actuelle == 4, "toucher la porte fait entrer (maison %d)" % _principal.maison_actuelle)
	# Toucher le sol ne fait rien.
	await _principal.sortir()
	await _attendre(2)
	verifier(not _principal.toucher_ecran(Vector2(20, get_viewport().get_visible_rect().size.y - 20)),
			"toucher ailleurs ne fait rien")


func test_bruits_de_pas() -> void:
	await _preparer()
	var sons: SonsPas = _principal.sons_pas
	verifier(sons.surface == "herbe", "dehors : pas dans l'herbe")
	_joueuse.simulation = true
	_joueuse.entree_simulee = Vector2(0, -0.6)
	_joueuse.global_position = Vector3(5, 0.05, 5)
	var avant := sons.pas_joues
	for i in 150:
		await get_tree().physics_frame
	verifier(sons.pas_joues - avant >= 3, "en marchant 2,5 s, des pas sonnent (%d)" % (sons.pas_joues - avant))
	verifier(sons.pas_joues - avant <= 12, "pas trop de pas (%d en 2,5 s)" % (sons.pas_joues - avant))
	_joueuse.entree_simulee = Vector2.ZERO
	for i in 40:
		await get_tree().physics_frame
	avant = sons.pas_joues
	for i in 60:
		await get_tree().physics_frame
	verifier(sons.pas_joues == avant, "à l'arrêt, aucun pas")
	await _principal.entrer(1)
	verifier(sons.surface == "bois", "dans une maison : pas sur le bois")
	await _principal.sortir()
	verifier(sons.surface == "herbe", "dehors de nouveau : l'herbe")


func _attendre(images: int) -> void:
	for i in images:
		await get_tree().process_frame
