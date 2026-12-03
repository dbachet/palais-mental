extends "res://tests/cas_de_test.gd"
## Nager dans la mare (lot 5 de la feuille de route 2, demande de l'enfant : « pouvoir aller dans la
## mare ») : la mare est creusée (rive, replat, fond) et une ZoneEau la décrit ; en y entrant, la joueuse
## patauge (plus lentement) puis nage (plus lentement encore, sans gravité), le visage toujours hors de
## l'eau ; « Sauter » devient un petit « plouf » ; elle sort de tous les côtés, sans jamais passer sous
## le sol ; les compagnons volent au-dessus de l'eau sans à-coup ; la sauvegarde n'est pas touchée.

const JOUR := "2026-12-03"

var _dossier := ""
var _principal: Node
var _joueuse: Joueuse
var _camera: CameraSuivi
var _mare: ZoneEau


func _init() -> void:
	_dossier = "user://tests_nage/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _preparer(compagnons: Array = []) -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())
	if not compagnons.is_empty():
		Sauvegarde.garder_compagnons({"debloques": compagnons, "choisis": compagnons, "couleurs": {}, "noms": {}})
	_principal = await charger_principal()
	_principal.duree_fondu = 0.0
	_joueuse = _principal.get_node("Joueuse")
	_camera = _principal.get_node("CameraSuivi")
	_camera.recentrage_auto = false
	_camera.lacet = 0.0  # le joystick (x, y) pousse alors vers (x, 0, y) dans le monde
	_joueuse.simulation = true
	_mare = (_principal.village as Village).mare


func _remettre() -> void:
	get_tree().paused = false
	Sons.arreter()
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _centre() -> Vector3:
	return _mare.global_position


## Pose la joueuse en `p` (x, z ; au-dessus du sol ou de l'eau) et la laisse se poser ou flotter.
func _poser(x: float, z: float, secondes := 1.5) -> void:
	_joueuse.global_position = Vector3(x, 0.1, z)
	_joueuse.velocity = Vector3.ZERO
	_joueuse.entree_simulee = Vector2.ZERO
	_joueuse.reset_physics_interpolation()
	await simuler(_joueuse, secondes)


## `secondes` de pas de physique avec l'entrée `entree` ; appelle `chaque(pas)` après chaque pas.
func _pas(entree: Vector2, secondes: float, chaque: Callable = Callable()) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	_joueuse.entree_simulee = entree
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		if chaque.is_valid():
			chaque.call(pas)
	_joueuse.entree_simulee = Vector2.ZERO


## Hauteur du sol (décor, couche 1) sous (x, z).
func _sol(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 3.0, z), Vector3(x, -4.0, z), 1, [_joueuse.get_rid()])
	var r := _joueuse.get_world_3d().direct_space_state.intersect_ray(q)
	return (r["position"] as Vector3).y if not r.is_empty() else -INF


func test_la_mare_est_creusee() -> void:
	await _preparer()
	verifier(_mare != null and _mare.is_in_group(ZoneEau.GROUPE), "le village a une mare (ZoneEau)")
	if _mare == null:
		_remettre()
		return
	var c := _centre()
	var r := _mare.rayon
	var niveau := _mare.niveau()
	verifier_proche(niveau, Village.MARE["niveau"], 0.001, "la surface est un peu sous le pré")
	verifier(ZoneEau.zone_en(get_tree(), c) == _mare, "le milieu de la mare est dans l'eau")
	verifier(ZoneEau.zone_en(get_tree(), c + Vector3(r + 0.2, 0.0, 0.0)) == null, "à côté de la mare, pas d'eau")
	verifier(niveau - _sol(c.x, c.z) > 0.85, "au milieu, assez profond pour nager (%.2f m)" % (niveau - _sol(c.x, c.z)))
	verifier_proche(_mare.profondeur_en(c), niveau - _sol(c.x, c.z), 0.01, "ZoneEau.fond() lit le vrai fond")
	# Le sol suit le profil de la mare (Village.sol_mare) du pré jusqu'au milieu, tous les 10 cm, dans
	# 8 directions : jamais de trou ; ce profil descend sans marche. Un rocher, une clôture ou un transat
	# au bord sont plus hauts : on les saute.
	var trous := 0
	var mesures := 0
	for k in 8:
		var d := Vector3(cos(k * TAU / 8.0), 0.0, sin(k * TAU / 8.0))
		for i in int((r + 1.0) / 0.1) + 1:
			var distance := r + 1.0 - i * 0.1
			var p := c + d * distance
			var y := _sol(p.x, p.z)
			var attendu := Village.sol_mare(distance, r)
			if y < attendu - 0.02:
				trous += 1
			elif y < attendu + 0.03:
				mesures += 1
	verifier(trous == 0, "aucun trou dans le sol de la mare (%d points)" % trous)
	verifier(mesures > 8 * 40, "le sol suit le profil de la mare (%d points sur %d)" % [mesures, 8 * (int((r + 1.0) / 0.1) + 1)])
	var pire_marche := 0.0
	var avant := Village.sol_mare(r + 1.0, r)
	for i in 451:
		var y := Village.sol_mare(r + 1.0 - i * 0.01, r)
		verifier(y <= avant + 0.0001, "le profil descend vers le milieu (%.2f m)" % (r + 1.0 - i * 0.01))
		pire_marche = maxf(pire_marche, (avant - y) / 0.01)
		avant = y
	verifier(pire_marche < 1.0, "pente douce partout (%.2f au plus, moins de 45°)" % pire_marche)
	verifier_proche(Village.sol_mare(r + 0.6, r), 0.0, 0.001, "au-delà de la rive, le pré")
	# L'eau ne gêne ni les rayons, ni la caméra, ni les compagnons.
	verifier(_mare.collision_layer == 0 and _mare.collision_mask == 0, "la zone d'eau n'est sur aucune couche")
	verifier(_mare.surface != null and _mare.surface.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"une surface d'eau, sans ombre portée")
	_remettre()


func test_entrer_patauger_puis_nager() -> void:
	await _preparer()
	var c := _centre()
	var r := _mare.rayon
	# Sur la rive ouest, au sec, puis tout droit vers l'est (le joystick à fond : elle court).
	await _poser(c.x - r - 1.6, c.z)
	verifier(_joueuse.etat_eau == "", "au départ, au sec")
	var etats: Array = []
	# Vitesse à la fin de chaque phase (le temps de freiner en entrant dans l'eau).
	var vitesses := {"": 0.0, "patauge": 0.0, "nage": 0.0}
	var plus_vite := [0.0]
	var sous_le_sol := [0]
	var fond_mini := [INF]
	var suivre := func(_pas: float) -> void:
		var e := _joueuse.etat_eau
		if etats.is_empty() or etats[etats.size() - 1] != e:
			etats.append(e)
		var v := Vector2(_joueuse.velocity.x, _joueuse.velocity.z).length()
		vitesses[e] = v
		plus_vite[0] = maxf(plus_vite[0], v) if e == "" else plus_vite[0]
		var p := _joueuse.global_position
		if p.y < _sol(p.x, p.z) - 0.03:
			sous_le_sol[0] += 1
		fond_mini[0] = minf(fond_mini[0], p.y)
	await _pas(Vector2(1.0, 0.0), 3.2, suivre)
	verifier(etats == ["", "patauge", "nage"], "au sec, puis elle patauge, puis elle nage (%s)" % [etats])
	verifier(plus_vite[0] > 3.0, "au sec, elle court (%.2f m/s)" % plus_vite[0])
	verifier(vitesses["patauge"] < plus_vite[0] * 0.6 and vitesses["patauge"] <= _joueuse.course_patauge + 0.01,
			"dans l'eau, elle avance moins vite (%.2f m/s)" % vitesses["patauge"])
	verifier(vitesses["nage"] <= _joueuse.vitesse_nage + 0.01 and vitesses["nage"] > 0.5,
			"elle nage plus lentement encore (%.2f m/s)" % vitesses["nage"])
	verifier(sous_le_sol[0] == 0, "jamais sous le sol (%d pas)" % sous_le_sol[0])
	# Elle nage : elle flotte à sa hauteur de nage, sans tomber au fond ni monter.
	await _pas(Vector2.ZERO, 1.5)
	verifier(_joueuse.etat_eau == "nage", "arrêtée au milieu, elle nage toujours")
	verifier_proche(_joueuse.global_position.y, _mare.niveau() - Joueuse.IMMERSION_NAGE, 0.02, "elle flotte (la surface à hauteur du menton)")
	verifier(_joueuse.global_position.y > _sol(_joueuse.global_position.x, _joueuse.global_position.z) + 0.2, "loin du fond")
	var modele: ModelePersonnage = _joueuse.get_node("Modele")
	verifier(modele.personnage != null and modele.personnage.en_train_de_nager(), "le personnage nage (animation de nage)")
	verifier(modele.personnage.animation_jouee() == "Swim_Idle", "sur place : Swim_Idle (%s)" % modele.personnage.animation_jouee())
	await _pas(Vector2(0.0, 1.0), 0.6)
	verifier(modele.personnage.animation_jouee() == "Swim_Fwd", "en avançant : Swim_Fwd (%s)" % modele.personnage.animation_jouee())
	var bouton: BoutonSauter = _principal.get_node("Interface/BoutonSauter")
	await _poser(c.x, c.z)
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(_joueuse.etat_eau == "nage", "au milieu, elle nage")
	verifier(bouton.dans_l_eau, "le bouton « Sauter » devient « Plouf »")
	verifier(bouton.visible, "le bouton reste visible dans l'eau")
	_remettre()


## Le visage (menton et joues compris) reste au-dessus de la surface : en nageant sur place, en avançant,
## pendant tout un cycle d'animation, avec le balancement ; et en pataugeant là où c'est le plus profond.
func test_le_visage_reste_hors_de_l_eau() -> void:
	await _preparer()
	var c := _centre()
	var perso: PersonnageQuaternius = (_joueuse.get_node("Modele") as ModelePersonnage).personnage
	await _poser(c.x, c.z, 2.0)
	verifier(_joueuse.etat_eau == "nage", "au milieu, elle nage")
	var niveau := _mare.niveau()
	for entree: Vector2 in [Vector2.ZERO, Vector2(0.0, -1.0)]:
		await _pas(entree, 1.5)
		var plus_bas := INF
		var yeux := INF
		for k in 10:
			_joueuse.entree_simulee = entree
			await _pas(entree, 0.13, func(pas: float) -> void: perso.lecteur.advance(pas))
			_joueuse.entree_simulee = entree
			var poses := await perso.poses_finales()
			var v := perso.visage_monde(poses)
			plus_bas = minf(plus_bas, v["bas"])
			yeux = minf(yeux, v["yeux"])
		var nom := "sur place" if entree == Vector2.ZERO else "en avançant"
		verifier(plus_bas > niveau + 0.02, "%s : le bas du visage au-dessus de l'eau (%.3f m au-dessus)" % [nom, plus_bas - niveau])
		verifier(yeux > niveau + 0.08, "%s : les yeux bien au-dessus de l'eau (%.3f m)" % [nom, yeux - niveau])
	# Debout, là où elle a encore pied le plus profond (juste avant de nager).
	var r := _mare.rayon
	var ou := -1.0
	for i in 40:
		var d := r - 0.05 * i
		var prof := niveau - _sol(c.x - d, c.z)
		if prof > Joueuse.PROFONDEUR_NAGE - 0.03:
			ou = d + 0.05
			break
	await _poser(c.x - ou, c.z)
	verifier(_joueuse.etat_eau == "patauge", "au bout du replat, elle patauge (%s, %.2f m d'eau)" % [_joueuse.etat_eau, _joueuse.profondeur_eau])
	await _pas(Vector2.ZERO, 0.5, func(pas: float) -> void: perso.lecteur.advance(pas))
	var v := perso.visage_monde(await perso.poses_finales())
	verifier(v["bas"] > niveau + 0.02, "en pataugeant au plus profond, le visage hors de l'eau (%.3f m)" % (v["bas"] - niveau))
	_remettre()


func test_plouf_en_nageant() -> void:
	await _preparer()
	var c := _centre()
	await _poser(c.x, c.z, 2.0)
	var effets: EffetsEau = _joueuse.get_node("EffetsEau")
	var ploufs := effets.ploufs
	var sons := int(Sons.joues.get("plouf", 0))
	var y0 := _joueuse.global_position.y
	verifier(_joueuse.peut_sauter() and _joueuse.sauter(), "en nageant, « Plouf » fait un petit bond")
	verifier(effets.ploufs == ploufs + 1 and effets.gouttes.visible, "une éclaboussure")
	verifier(int(Sons.joues.get("plouf", 0)) == sons + 1, "le petit « plouf » est joué")
	verifier(not _joueuse.sauter(), "pas de deuxième bond en l'air")
	await simuler(_joueuse, 1.2)
	verifier(_joueuse.sommet_saut - y0 > 0.2 and _joueuse.sommet_saut - y0 < 0.45, "un petit bond (%.2f m)" % (_joueuse.sommet_saut - y0))
	verifier(not _joueuse.en_saut and _joueuse.etat_eau == "nage", "elle retombe dans l'eau et nage")
	verifier(effets.ploufs == ploufs + 2, "une éclaboussure en retombant")
	verifier_proche(_joueuse.global_position.y, y0, 0.03, "à sa hauteur de nage")
	_remettre()


## De tous les côtés (8 directions), elle sort de l'eau en nageant puis en marchant vers le bord.
func test_sortir_de_tous_les_cotes() -> void:
	await _preparer()
	var c := _centre()
	var r := _mare.rayon
	for k in 8:
		await _poser(c.x, c.z, 1.0)
		var d := Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0))
		var sous_le_sol := [0]
		var controle := func(_p: float) -> void:
			var q := _joueuse.global_position
			if q.y < _sol(q.x, q.z) - 0.03:
				sous_le_sol[0] += 1
		await _pas(d, 7.0, controle)
		var p := _joueuse.global_position
		var dist := Vector2(p.x - c.x, p.z - c.z).length()
		verifier(_joueuse.etat_eau == "" and dist > r, "direction %d : sortie de l'eau (%s, à %.2f m du centre)" % [k, _joueuse.etat_eau, dist])
		verifier(_joueuse.is_on_floor() and p.y > -0.15, "direction %d : debout sur la rive (y = %.2f)" % [k, p.y])
		verifier(sous_le_sol[0] == 0, "direction %d : jamais sous le sol" % k)
		var modele: ModelePersonnage = _joueuse.get_node("Modele")
		verifier(not modele.personnage.en_train_de_nager(), "direction %d : elle ne nage plus" % k)
	_remettre()


## Les compagnons la suivent dans l'eau : au-dessus de la surface, sans à-coup, et ils reviennent près d'elle.
func test_compagnons_au_dessus_de_l_eau() -> void:
	await _preparer(["fee", "lapin", "mouton"])
	var suite: SuiteCompagnons = _principal.compagnons
	verifier(suite.nombre() == 3, "trois compagnons")
	var c := _centre()
	await _poser(c.x - _mare.rayon - 1.0, c.z, 0.5)
	suite.set_process(false)
	suite.interpolation = false
	suite.replacer()
	var niveau := _mare.niveau()
	var avant: Array = []
	for e in suite.etats:
		avant.append(e["pos"])
	var bas := [INF]
	var sauts := [0]
	var sur_l_eau := [0]
	var chaque := func(pas: float) -> void:
		suite.avancer(pas)
		for k in suite.nombre():
			var p: Vector3 = suite.etats[k]["pos"]
			if suite.compagnons[k].apparition > 0.5 and p.distance_to(avant[k]) > SuiteCompagnons.VITESSE_MAX * pas + 0.12:
				sauts[0] += 1
			avant[k] = p
			if ZoneEau.zone_en(get_tree(), p) != null:
				bas[0] = minf(bas[0], p.y)
				if suite.compagnons[k].sur_l_eau:
					sur_l_eau[0] += 1
	# Elle entre dans l'eau, nage en rond, puis s'arrête au milieu.
	await _pas(Vector2(1.0, 0.0), 3.5, chaque)
	for i in 8:
		await _pas(Vector2(cos(i * TAU / 8.0), sin(i * TAU / 8.0)), 0.6, chaque)
	await _pas(Vector2.ZERO, 2.5, chaque)
	verifier(_joueuse.etat_eau == "nage", "elle nage")
	verifier(bas[0] > niveau + 0.3, "au-dessus de l'eau, toujours au-dessus de la surface (%.2f m au plus bas)" % (bas[0] - niveau))
	verifier(sauts[0] == 0, "sans à-coup (%d sauts)" % sauts[0])
	verifier(sur_l_eau[0] > 0, "au-dessus de l'eau, ils flottent (Compagnon.sur_l_eau)")
	var base := _joueuse.global_position
	for k in suite.nombre():
		var p: Vector3 = suite.etats[k]["pos"]
		verifier(Vector2(p.x - base.x, p.z - base.z).length() < 1.6, "compagnon %d près d'elle" % k)
		verifier(p.y > niveau + 0.3, "compagnon %d au-dessus de l'eau (%.2f m)" % [k, p.y - niveau])
	suite.set_process(true)
	suite.interpolation = true
	_remettre()


## Nager ne change rien à la sauvegarde (aucune nouvelle clé, même schéma).
func test_la_sauvegarde_n_est_pas_touchee() -> void:
	await _preparer()
	Sauvegarde.enregistrer()
	var avant := JSON.stringify(Sauvegarde.donnees, "", true)
	var c := _centre()
	await _poser(c.x - _mare.rayon - 1.0, c.z, 0.5)
	await _pas(Vector2(1.0, 0.0), 3.0)
	verifier(_joueuse.etat_eau == "nage", "elle nage")
	await _pas(Vector2(-1.0, 0.0), 4.0)
	verifier(_joueuse.etat_eau == "", "puis elle sort")
	verifier(JSON.stringify(Sauvegarde.donnees, "", true) == avant, "la sauvegarde est la même")
	verifier(Sauvegarde.SCHEMA >= 8, "pas de nouveau schéma pour ce lot (8, puis 9 avec les magasins)")
	_remettre()


## En courant depuis la rive, un saut vers le milieu : elle retombe dans l'eau profonde et nage tout de
## suite (éclaboussure), sans rester « en l'air » ni toucher le fond.
func test_sauter_de_la_rive_dans_l_eau() -> void:
	await _preparer()
	var c := _centre()
	await _poser(c.x - _mare.rayon - 1.2, c.z)
	var effets: EffetsEau = _joueuse.get_node("EffetsEau")
	var ploufs := effets.ploufs
	await _pas(Vector2(1.0, 0.0), 0.45)
	verifier(_joueuse.etat_eau == "" and _joueuse.sauter(), "elle saute depuis la rive en courant")
	var sous_le_sol := [0]
	var controle := func(_p: float) -> void:
		var q := _joueuse.global_position
		if q.y < _sol(q.x, q.z) - 0.03:
			sous_le_sol[0] += 1
	await _pas(Vector2(1.0, 0.0), 1.2, controle)
	verifier(_joueuse.etat_eau == "nage", "elle retombe dans l'eau et nage (%s)" % _joueuse.etat_eau)
	verifier(not _joueuse.en_saut, "le saut est fini")
	verifier(effets.ploufs > ploufs, "une éclaboussure en entrant dans l'eau")
	verifier(sous_le_sol[0] == 0, "jamais sous le sol")
	await _pas(Vector2.ZERO, 1.5)
	verifier_proche(_joueuse.global_position.y, _mare.niveau() - Joueuse.IMMERSION_NAGE, 0.02, "puis elle flotte")
	var modele: ModelePersonnage = _joueuse.get_node("Modele")
	verifier(modele.personnage.en_train_de_nager() and modele.personnage.animation_jouee() == "Swim_Idle",
			"le personnage nage (%s)" % modele.personnage.animation_jouee())
	_remettre()
