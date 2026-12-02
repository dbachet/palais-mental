extends "res://tests/cas_de_test.gd"
## Saut (retour de l'enfant : « on peut pas sauter ») : le bouton « Sauter » fait sauter la
## joueuse (hauteur, retour au sol, animations, petit son), sans double saut, jamais quand le monde
## est figé (bouton caché) ; ni clôture, ni fontaine, ni bord du village, ni plafond ne se franchissent,
## et elle ne reste coincée sur aucun meuble.

const DEPART := Vector3(5.0, 0.05, 5.0)

var _principal: Node
var _joueuse: Joueuse
var _camera: CameraSuivi
var _bouton: BoutonSauter
var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_saut/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _preparer() -> void:
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	_principal = await charger_principal()
	_principal.duree_fondu = 0.0
	_joueuse = _principal.get_node("Joueuse")
	_camera = _principal.get_node("CameraSuivi")
	_bouton = _principal.get_node("Interface/BoutonSauter")
	_camera.recentrage_auto = false
	_joueuse.simulation = true


func _remettre() -> void:
	get_tree().paused = false
	Sons.arreter()
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


## Pose la joueuse en `p` et la laisse se poser au sol.
func _poser(p: Vector3) -> void:
	_joueuse.global_position = p
	_joueuse.velocity = Vector3.ZERO
	_joueuse.entree_simulee = Vector2.ZERO
	_joueuse.reset_physics_interpolation()
	await simuler(_joueuse, 0.5)


func _images(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Comme simuler(), mais l'animation du personnage avance aussi à chaque pas (sinon, tous les pas
## tenant dans une seule image, l'AnimationPlayer ne verrait pas le temps passer).
func _simuler_anime(perso: PersonnageQuaternius, secondes: float) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		perso.lecteur.advance(pas)
	_joueuse.set_physics_process(true)


func _toucher(index: int, position_ecran: Vector2, appuye: bool) -> void:
	var evenement := InputEventScreenTouch.new()
	evenement.index = index
	evenement.position = get_viewport().get_final_transform() * position_ecran
	evenement.pressed = appuye
	get_viewport().push_input(evenement)


func test_bouton_rond_en_bas_a_droite() -> void:
	await _preparer()
	await get_tree().process_frame
	var ecran := get_viewport().get_visible_rect().size
	var r := _bouton.get_global_rect()
	verifier(_bouton.visible, "le bouton « Sauter » est visible dans le village")
	verifier(r.size.x >= 96.0 and r.size.y >= 96.0, "gros bouton : %s (96 px au moins)" % r.size)
	verifier(r.end.x <= ecran.x - 16.0 and r.end.y <= ecran.y - 16.0 and r.position.x > ecran.x * 0.75
			and r.position.y > ecran.y * 0.7, "en bas à droite (%s dans %s)" % [r, ecran])
	var action: Button = _principal.bouton_action
	var sortir: Button = _principal.bouton_sortir
	verifier(not r.intersects(action.get_global_rect()), "loin du gros bouton d'action")
	verifier(not r.intersects(sortir.get_global_rect()), "loin de « Sortir »")
	var roue := _principal.find_child("BoutonParents", true, false) as Control
	verifier(roue != null and not r.grow(8.0).intersects(roue.get_global_rect()),
			"ne cache pas la roue de l'espace parents (%s)" % (roue.get_global_rect() if roue else "?"))
	_remettre()


func test_saut_par_le_bouton() -> void:
	await _preparer()
	await _poser(DEPART)
	var y0 := _joueuse.global_position.y
	verifier(_joueuse.is_on_floor() and _joueuse.peut_sauter(), "posée au sol, elle peut sauter")
	var lacet := _camera.lacet
	var sons_avant := int(Sons.joues.get("saut", 0))
	# Le doigt se pose sur le bouton, glisse un peu, puis se lève.
	_toucher(3, _bouton.centre_ecran(), true)
	var glisse := InputEventScreenDrag.new()
	glisse.index = 3
	glisse.position = get_viewport().get_final_transform() * (_bouton.centre_ecran() + Vector2(-30, 0))
	glisse.relative = Vector2(-30, 0)
	get_viewport().push_input(glisse)
	_toucher(3, _bouton.centre_ecran() + Vector2(-30, 0), false)
	verifier(_bouton.appuis == 1, "le bouton a reçu l'appui")
	verifier(_joueuse.en_saut and _joueuse.velocity.y > 3.0, "elle décolle (vy = %.2f)" % _joueuse.velocity.y)
	verifier(int(Sons.joues.get("saut", 0)) == sons_avant + 1, "le petit « hop » est joué")
	verifier(is_equal_approx(_camera.lacet, lacet), "le doigt sur le bouton ne tourne pas la caméra")
	verifier(not _principal._touchers.has(3), "le doigt sur le bouton ne va pas à la sélection d'objet")
	await simuler(_joueuse, 1.4)
	var hauteur := _joueuse.sommet_saut - y0
	verifier(hauteur >= 0.8 and hauteur <= 1.0, "hauteur du saut entre 0,8 et 1 m (%.2f m)" % hauteur)
	verifier(not _joueuse.en_saut and _joueuse.is_on_floor(), "elle est retombée au sol")
	verifier_proche(_joueuse.global_position.y, y0, 0.05, "au même niveau qu'avant")
	verifier(Vector2(_joueuse.global_position.x - DEPART.x, _joueuse.global_position.z - DEPART.z).length() < 0.05,
			"saut sur place : elle ne glisse pas")
	_remettre()


func test_pas_de_double_saut() -> void:
	await _preparer()
	await _poser(DEPART)
	var y0 := _joueuse.global_position.y
	verifier(_joueuse.sauter(), "premier saut")
	verifier(not _joueuse.sauter(), "pas de deuxième saut tout de suite")
	await simuler(_joueuse, 0.25)
	verifier(not _joueuse.is_on_floor(), "en l'air")
	verifier(not _joueuse.sauter(), "pas de saut en l'air")
	_toucher(4, _bouton.centre_ecran(), true)
	_toucher(4, _bouton.centre_ecran(), false)
	verifier(_bouton.appuis == 1 and _joueuse.velocity.y < 3.0, "le bouton, en l'air, ne relance pas le saut")
	await simuler(_joueuse, 1.2)
	verifier(_joueuse.sommet_saut - y0 <= 1.0, "toujours un seul saut de hauteur (%.2f m)" % (_joueuse.sommet_saut - y0))
	verifier(_joueuse.is_on_floor() and _joueuse.sauter(), "de retour au sol, elle peut ressauter")
	_remettre()


func test_pas_de_saut_quand_le_monde_est_fige() -> void:
	await _preparer()
	await _poser(DEPART)
	_principal.figer(true)
	await _images(2)
	verifier(not _bouton.visible, "monde figé : bouton caché")
	verifier(not _joueuse.sauter(), "monde figé : pas de saut")
	_toucher(5, _bouton.centre_ecran(), true)
	_toucher(5, _bouton.centre_ecran(), false)
	verifier(_bouton.appuis == 0 and not _joueuse.en_saut, "le toucher là où était le bouton ne fait rien")
	# Le choix de la porte fige aussi le monde.
	_principal.figer(false)
	await _images(2)
	verifier(_bouton.visible, "monde relancé : bouton de nouveau visible")
	_principal.demander_entree(2)
	await _images(2)
	verifier(not _bouton.visible, "choix de la porte ou entrée : bouton caché (%s)" % get_tree().paused)
	_principal.figer(false)
	_remettre()


func test_animations_du_saut() -> void:
	await _preparer()
	var modele: ModelePersonnage = _joueuse.get_node("Modele")
	if not verifier(modele.personnage != null, "le personnage Quaternius est chargé"):
		_remettre()
		return
	var perso := modele.personnage
	await _poser(DEPART)
	_joueuse.sauter()
	await _simuler_anime(perso, 0.05)
	verifier(perso.animation_jouee() == "Jump_Start", "décollage : Jump_Start (%s)" % perso.animation_jouee())
	await _simuler_anime(perso, 0.55)
	verifier(perso.animation_jouee() == "Jump", "en l'air : Jump (%s)" % perso.animation_jouee())
	await _simuler_anime(perso, 0.5)
	verifier(not _joueuse.en_saut, "posée")
	verifier(perso.animation_jouee() == "Jump_Land", "atterrissage sur place : Jump_Land (%s)" % perso.animation_jouee())
	await _simuler_anime(perso, 1.0)
	verifier(perso.animation_jouee() == "Idle" and perso.etat() == "repos", "puis Idle (%s)" % perso.animation_jouee())
	# En courant : on retombe directement dans la course.
	_joueuse.entree_simulee = Vector2(0, -1)
	await _simuler_anime(perso, 1.0)
	_joueuse.sauter()
	await _simuler_anime(perso, 1.0)
	verifier(not _joueuse.en_saut and perso.animation_jouee() == "Jog_Fwd",
			"saut en courant : retour à Jog_Fwd (%s)" % perso.animation_jouee())
	_joueuse.entree_simulee = Vector2.ZERO
	await _simuler_anime(perso, 1.0)
	verifier(perso.animation_jouee() == "Idle", "arrêt : Idle (%s)" % perso.animation_jouee())
	_remettre()


## Court vers `direction` en sautant dès que possible pendant `secondes`.
func _courir_en_sautant(direction: Vector2, secondes: float) -> void:
	_joueuse.entree_simulee = direction
	var pas := 0.1
	for i in int(secondes / pas):
		_joueuse.sauter()
		await simuler(_joueuse, pas)
	_joueuse.entree_simulee = Vector2.ZERO
	await simuler(_joueuse, 1.0)


func test_clotures_fontaine_et_bords() -> void:
	await _preparer()
	_camera.lacet = 0.0
	var village: Village = _principal.get_node("Village")
	# Clôture du jardin de Ma maison (x = -9,5, de z = 12,6 à 19,4) : on arrive de l'ouest.
	await _poser(Vector3(-11.5, 0.05, 16.0))
	await _courir_en_sautant(Vector2(1, 0), 4.0)
	verifier(_joueuse.global_position.x < -9.5, "la clôture ne se franchit pas en sautant (%s)" % _joueuse.global_position)
	# Bord du village (murs invisibles et clôture de bordure).
	await _poser(Vector3(24.0, 0.05, 4.0))
	await _courir_en_sautant(Vector2(1, 0), 4.0)
	verifier(_joueuse.global_position.x <= 29.6, "on ne sort pas du village en sautant (%s)" % _joueuse.global_position)
	# Fontaine : même en partant d'un banc (0,6 m), on n'y grimpe pas.
	await _poser(Vector3(-4.6, 0.7, 0.0))
	var sur_banc := _joueuse.global_position.y
	verifier(sur_banc > 0.4, "debout sur le banc (y = %.2f)" % sur_banc)
	await _courir_en_sautant(Vector2(1, 0), 3.0)
	var p := _joueuse.global_position
	verifier(Vector2(p.x, p.z).length() > 1.5 and p.y < 0.2,
			"pas dans la fontaine : au sol à côté (%s)" % p)
	verifier(village != null, "village présent")
	_remettre()


func test_plafond_et_meubles_dans_une_maison() -> void:
	await _preparer()
	await _principal.entrer(2)
	var interieur: Interieur = _principal.interieur
	if not verifier(interieur != null, "dans la maison 2"):
		_remettre()
		return
	var t := interieur.taille
	# Un saut au milieu de la pièce : la même hauteur que dehors.
	await _poser(interieur.global_transform * Vector3(0, 0.05, 0.5))
	var y0 := _joueuse.global_position.y
	_joueuse.sauter()
	await simuler(_joueuse, 1.4)
	verifier(_joueuse.sommet_saut - y0 >= 0.8, "dans la maison aussi, elle saute (%.2f m)" % (_joueuse.sommet_saut - y0))
	# Sur chaque meuble qui a une collision : elle saute, court, et ne reste jamais coincée.
	var directions := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	var k := 0
	for m: Dictionary in interieur.meubles:
		if not m["collision"]:
			continue
		var boite: AABB = m["boite"]
		var dessus := boite.get_center() + Vector3(0, boite.size.y * 0.5 + 0.05, 0)
		dessus.y = minf(dessus.y, t.y - 1.2)
		await _poser(interieur.global_transform * dessus)
		await _courir_en_sautant(directions[k % 4], 2.0)
		k += 1
		var local: Vector3 = interieur.global_transform.affine_inverse() * _joueuse.global_position
		var nom: String = m["id"]
		verifier(absf(local.x) < t.x * 0.5 and absf(local.z) < t.z * 0.5, "%s : reste dans la pièce (%s)" % [nom, local])
		verifier(_joueuse.sommet_saut + ((_joueuse.get_node("Forme") as CollisionShape3D).shape as CapsuleShape3D).height <= t.y + 0.05, "%s : la tête ne passe pas le plafond (%.2f)" % [nom, _joueuse.sommet_saut])
		verifier(not _joueuse.en_saut and _joueuse.peut_sauter(), "%s : posée, pas coincée en l'air (%s)" % [nom, local])
		# Et elle repart : quelques pas suffisent à bouger.
		var avant := _joueuse.global_position
		var plus_loin := 0.0
		for d: Vector2 in directions:
			_joueuse.entree_simulee = d
			await simuler(_joueuse, 0.5)
			plus_loin = maxf(plus_loin, _joueuse.global_position.distance_to(avant))
		_joueuse.entree_simulee = Vector2.ZERO
		verifier(plus_loin > 0.3, "%s : elle peut repartir (%.2f m)" % [nom, plus_loin])
	verifier(k >= 3, "des meubles essayés (%d)" % k)
	await _principal.sortir()
	_remettre()
