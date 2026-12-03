extends "res://tests/cas_de_test.gd"
## La montagne et le feu de camp (lot 11 de la feuille de route 2, demande de l'enfant : « montagne + feu
## de camp ») : on y va par le portail de l'ouest du village (toujours ouvert) et on en ressort devant lui ;
## le sentier monte doucement de l'entrée au camp puis au belvédère, sans jamais tomber ni passer sous le
## terrain ; les compagnons suivent la pente ; « Allumer le feu », « Faire griller une guimauve » (toujours
## réussie), « Dormir près du feu » (la nuit vient, puis le matin) ; on s'assoit sur la bûche et sur le banc
## du belvédère.

const JOUR := "2026-12-03"

var _dossier := ""
var _principal: Node
var _joueuse: Joueuse
var _village: Village
var _montagne: Montagne


func _init() -> void:
	_dossier = "user://tests_montagne/%d_%d/" % [Time.get_ticks_usec(), randi()]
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
	var camera: CameraSuivi = _principal.get_node("CameraSuivi")
	camera.recentrage_auto = false
	camera.lacet = 0.0
	_joueuse.simulation = true
	_village = _principal.village
	_village.cycle.set_process(false)


func _remettre() -> void:
	get_tree().paused = false
	Sons.arreter()
	Compagnon.regler_lueur(0.0)
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


## Entre dans la montagne (sans fondu) ; tout n'avance ensuite que quand le test le demande.
func _entrer() -> void:
	_principal.entrer(Montagne.NUMERO)
	await get_tree().process_frame
	await get_tree().physics_frame
	_montagne = _principal.montagne
	if _montagne:
		_montagne.set_process(false)
		_montagne.enfants.set_process(false)
		_montagne.cycle.set_process(false)
		_montagne.animaux.set_process(false)
		_montagne.feu.set_process(false)


## Pose la joueuse en `p` (x, z, repère de la montagne), sur le sol, tournée vers `regard`.
func _poser(p: Vector2, regard := Vector2.INF) -> void:
	_joueuse.global_position = _montagne.to_global(Vector3(p.x, _montagne.hauteur_sol(p) + 0.05, p.y))
	if regard != Vector2.INF:
		_joueuse.rotation.y = atan2(regard.x - p.x, regard.y - p.y)
	_joueuse.velocity = Vector3.ZERO
	_joueuse.entree_simulee = Vector2.ZERO
	_joueuse.reset_physics_interpolation()
	await _vivre(0.3)


## `secondes` de vie (pas de 1/60 s) : la joueuse, la montagne, son cycle et ses enfants avancent.
func _vivre(secondes: float, entree := Vector2.ZERO, chaque: Callable = Callable()) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	_joueuse.entree_simulee = entree
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		_avancer_lieu(pas)
		if chaque.is_valid():
			chaque.call()
	_joueuse.entree_simulee = Vector2.ZERO


func _avancer_lieu(pas: float) -> void:
	if _montagne and is_instance_valid(_montagne) and _montagne.is_inside_tree():
		_montagne.avancer(pas)
		_montagne.cycle.avancer(pas)
		_montagne.enfants.avancer(pas)
		_montagne.feu.avancer(pas)


## `secondes` de vie en vraies images (les déplacements doux d'ActionsMaison sont des Tween) : la montagne
## avance d'un pas par image de physique.
func _vivre_images(secondes: float) -> void:
	_joueuse.set_physics_process(true)
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		await get_tree().physics_frame
		_avancer_lieu(pas)


func _bouton() -> String:
	_principal._mettre_a_jour_boutons(true)
	return _principal.bouton_action.text if _principal.bouton_action.visible else ""


func _appuyer() -> void:
	_principal._mettre_a_jour_boutons(true)
	_principal.bouton_action.pressed.emit()


func _local() -> Vector3:
	return _montagne.to_local(_joueuse.global_position)


# ---------------------------------------------------------------------------------------

## Le portail de l'ouest est au bout d'un chemin libre ; « Entrer » mène à la montagne (l'entrée à y = 0
## dans le monde, la caméra du dehors, le terrain élargi, les compagnons sur la pente) ; « Sortir » ramène
## devant le portail ; on peut y aller la nuit, et la nuit de la montagne revient au village.
func test_entrer_et_sortir_par_le_portail() -> void:
	await _preparer(["fee", "lapin", "dragon"])
	verifier(_village.portail_montagne != Vector2.INF and _village.montagne_ouverte(), "le village a un portail de montagne")
	var carte := CartePassage.depuis_village(_village)
	verifier(carte.ligne_libre(Vector2(-13.0, -16.0), Vector2(-27.8, -16.0)), "le chemin du portail est libre")
	var devant := _village.point_devant_portail_montagne()
	_joueuse.global_position = devant
	_joueuse.rotation.y = -PI * 0.5
	await simuler(_joueuse, 0.3)
	verifier(_bouton() == "Entrer", "devant le portail : « Entrer » (%s)" % _bouton())
	_appuyer()
	await get_tree().process_frame
	await get_tree().physics_frame
	_montagne = _principal.montagne
	verifier(_principal.maison_actuelle == Montagne.NUMERO and _montagne != null, "elle est dans la montagne")
	if _montagne == null:
		_remettre()
		return
	_montagne.set_process(false)
	_montagne.enfants.set_process(false)
	verifier(not _village.is_inside_tree(), "le village est mis de côté")
	verifier_proche(_joueuse.global_position.y, 0.05, 0.1, "l'entrée est à hauteur du village")
	verifier(_joueuse.limite_terrain >= Montagne.LIMITE, "le terrain de la joueuse est élargi")
	verifier(_principal.compagnons.sol.is_valid(), "les compagnons suivent le sol de la montagne")
	verifier(_principal.camera.bras.collision_mask == 1, "la caméra du dehors (en plein air)")
	verifier(_montagne.enfants.enfants.size() == 2, "deux enfants au camp (%d)" % _montagne.enfants.enfants.size())
	verifier(_montagne.animaux.animaux.size() == 10, "dix animaux de montagne (%d)" % _montagne.animaux.animaux.size())
	verifier(_montagne.sieges.size() == 5, "la bûche libre, le banc, le sac de couchage, le coussin et le sac de la tente (%d)"
			% _montagne.sieges.size())
	verifier(_principal.bouton_nuit.visible, "le bouton « Nuit » est là")
	await _vivre(0.5)
	verifier(_joueuse.is_on_floor(), "elle est debout sur le sol")
	# Le relief : l'entrée en bas, le camp à plat, le sommet en haut.
	verifier_proche(_montagne.hauteur_sol(Vector2(0.0, 34.0)), Montagne.BAS, 0.01, "l'entrée")
	verifier_proche(_montagne.hauteur_sol(Vector2(Montagne.FEU.x, Montagne.FEU.z)), 0.0, 0.01, "le camp à plat")
	verifier_proche(_montagne.hauteur_sol(Vector2(0.0, -36.0)), Montagne.SOMMET, 0.01, "le sommet")
	# La nuit dans la montagne : le feu s'allume tout seul ; en sortant, le village a la nuit aussi.
	_principal.basculer_nuit()
	verifier(_montagne.cycle.est_nuit(), "« Nuit » : la nuit vient dans la montagne")
	_montagne.cycle.regler(true, true)
	verifier(_montagne.feu.allume, "la nuit, le feu s'allume tout seul")
	verifier(_principal.bouton_nuit.text == "Jour", "le bouton dit « Jour » (%s)" % _principal.bouton_nuit.text)
	# La sortie : le portail du bas.
	await _poser(Vector2(Montagne.PORTE.x, Montagne.PORTE.z - 1.0))
	verifier(_bouton() == "Sortir", "devant le portail du bas : « Sortir » (%s)" % _bouton())
	_appuyer()
	await get_tree().process_frame
	verifier(_principal.maison_actuelle == 0 and _principal.montagne == null, "elle est ressortie")
	verifier(_village.is_inside_tree(), "le village est revenu")
	verifier(Vector2(_joueuse.global_position.x, _joueuse.global_position.z).distance_to(
			Vector2(devant.x, devant.z)) < 0.2, "devant le portail")
	verifier(_village.cycle.est_nuit(), "le village a la nuit de la montagne")
	verifier(_joueuse.limite_terrain < Montagne.LIMITE and not _principal.compagnons.sol.is_valid(), "le terrain du village revient")
	# La nuit, on y va quand même.
	await simuler(_joueuse, 0.2)
	verifier(_principal.porte_proche() == Montagne.NUMERO, "la nuit, le portail propose « Entrer »")
	_village.cycle.regler(false, true)
	_principal.free()
	_remettre()


## Elle monte à pied de l'entrée au belvédère par le sentier (et la clairière du camp) : jamais sous le
## terrain, jamais en l'air longtemps, jamais hors du rectangle où l'on marche ; au bout, au sommet. Contre
## la barrière du bord ou les murs invisibles des côtés, elle reste dedans. Ses trois compagnons la suivent
## sur la pente, au-dessus du sol.
func test_monter_jusqu_au_sommet() -> void:
	await _preparer(["fee", "lapin", "dragon"])
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var suite: SuiteCompagnons = _principal.compagnons
	suite.set_process(false)
	suite.interpolation = false
	var points: Array[Vector2] = []
	points.append_array(_montagne.sentier[0])
	points.append(Vector2(-1.5, 1.5))
	points.append_array(_montagne.sentier[1])
	await _poser(points[0], points[1])
	var m := {"sous": 0, "pire": 0.0, "en_l_air": 0, "dehors": 0, "compagnons_sous": 0, "compagnons_loin": 0, "pas": 0}
	var pas := 1.0 / Engine.physics_ticks_per_second
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	var bloque := 0
	for cible in points:
		var essais := 0
		while essais < 600:
			var l := _local()
			var vers := cible - Vector2(l.x, l.z)
			if vers.length() < 0.45:
				break
			_joueuse.entree_simulee = vers.normalized()
			_joueuse.pas_de_physique(pas)
			suite.avancer(pas)
			_avancer_lieu(pas)
			essais += 1
			m["pas"] += 1
			l = _local()
			var sol := _montagne.hauteur_sol(Vector2(l.x, l.z))
			if l.y < sol - 0.08:
				m["sous"] += 1
				m["pire"] = minf(m["pire"], l.y - sol)
			if l.y > sol + 0.6:
				m["en_l_air"] += 1
			if not Montagne.MARCHE.has_point(Vector2(l.x, l.z)):
				m["dehors"] += 1
			for k in suite.nombre():
				var p: Vector3 = suite.etats[k]["pos"]
				if p == Vector3.INF or suite.compagnons[k].apparition < 0.5:
					continue
				var s := _montagne.sol_monde(Vector2(p.x, p.z))
				if p.y < s + 0.02:
					m["compagnons_sous"] += 1
				if p.y > s + 3.5:
					m["compagnons_loin"] += 1
		if essais >= 600:
			bloque += 1
	_joueuse.entree_simulee = Vector2.ZERO
	print("    montée : %d pas" % m["pas"])
	verifier(bloque == 0, "elle passe partout sur le sentier (%d points manqués)" % bloque)
	verifier(m["sous"] == 0, "jamais sous le terrain (%d pas, pire %.2f m)" % [m["sous"], m["pire"]])
	verifier(m["en_l_air"] < 30, "jamais en l'air longtemps (%d pas)" % m["en_l_air"])
	verifier(m["dehors"] == 0, "jamais hors du rectangle où l'on marche (%d pas)" % m["dehors"])
	verifier(m["compagnons_sous"] == 0, "les compagnons restent au-dessus du sol (%d pas)" % m["compagnons_sous"])
	verifier(m["compagnons_loin"] == 0, "les compagnons ne flottent pas haut au-dessus de la pente (%d pas)" % m["compagnons_loin"])
	var l := _local()
	verifier(l.z < Montagne.Z_SOMMET and l.y > Montagne.SOMMET - 0.2, "elle est au sommet (%s)" % l)
	# Vers la falaise : la barrière et le mur invisible la retiennent.
	await _vivre(4.0, Vector2(0, -1))
	l = _local()
	verifier(l.z > Montagne.MARCHE.position.y - 0.3 and l.y > Montagne.SOMMET - 0.2, "elle ne tombe pas de la falaise (%s)" % l)
	# Vers les côtés : les murs invisibles.
	await _vivre(10.0, Vector2(1, 0))
	l = _local()
	verifier(l.x < Montagne.MARCHE.end.x + 0.3 and l.y > _montagne.hauteur_sol(Vector2(l.x, l.z)) - 0.1, "elle reste dedans à l'est (%s)" % l)
	# Les compagnons, à l'arrêt : près d'elle, au-dessus du sol.
	for i in int(2.0 / pas):
		_joueuse.pas_de_physique(pas)
		suite.avancer(pas)
	for k in suite.nombre():
		var p: Vector3 = suite.etats[k]["pos"]
		var s := _montagne.sol_monde(Vector2(p.x, p.z))
		verifier(p.y > s and p.y < s + 3.0, "compagnon %d au-dessus du sol (%.2f m)" % [k, p.y - s])
	suite.set_process(true)
	suite.interpolation = true
	_joueuse.set_physics_process(true)
	_principal.free()
	_remettre()


## « Allumer le feu » près du foyer : elle fait le geste, le feu prend (flammes, lumière, crépitement), les
## enfants s'en réjouissent ; puis « Faire griller une guimauve » : elle s'assoit sur la bûche libre, tend son
## bâton, la guimauve dore et elle la croque (toujours réussi) ; assise, le bouton au-dessus en propose une
## autre ; « Se lever » la relève.
func test_feu_et_guimauve() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var feu := _montagne.feu
	verifier(not feu.allume and not feu.get_node("Flammes").visible, "le feu est éteint en arrivant (le jour)")
	await _poser(Vector2(2.0, 1.3), Vector2(Montagne.FEU.x, Montagne.FEU.z))
	verifier(_bouton() == "Allumer le feu", "près du feu : « Allumer le feu » (%s)" % _bouton())
	_appuyer()
	verifier(_montagne.geste == "allumer" and _joueuse.occupee, "elle allume le feu")
	verifier(_bouton() == "", "pendant le geste, pas de bouton (%s)" % _bouton())
	await _vivre(2.0)
	verifier(feu.allume and feu.force > 0.5, "le feu a pris (force %.2f)" % feu.force)
	verifier(feu.get_node("Flammes").visible and feu.get_node("Lumiere").visible, "les flammes et la lumière")
	verifier(not _joueuse.occupee and _montagne.geste == "", "elle est libre")
	feu.oreille = _joueuse
	feu.avancer(0.1)
	verifier(Sons.boucle == "crepite" and Sons.boucle_joue(), "le crépitement, près du feu")
	verifier(_montagne.enfants.enfants.any(func(e: Enfant) -> bool: return e.derniere_phrase == _montagne.enfants.phrases["feu"]),
			"un enfant s'en réjouit")
	# Loin du feu : plus de crépitement.
	await _poser(Vector2(0.0, 30.0))
	feu.avancer(0.1)
	verifier(Sons.boucle != "crepite", "loin du feu, plus de crépitement")
	# La guimauve.
	await _poser(Vector2(2.0, -4.6), Vector2(Montagne.FEU.x, Montagne.FEU.z))
	verifier(_bouton() == "Faire griller une guimauve", "feu allumé : « Faire griller une guimauve » (%s)" % _bouton())
	_appuyer()
	verifier(_montagne.geste == "guimauve", "elle va griller une guimauve")
	await _vivre_images(0.6)
	verifier(_montagne.assise_au_camp(), "elle est assise sur la bûche")
	var modele := _joueuse.get_node("Modele") as ModelePersonnage
	verifier(modele.personnage.pose_assise.active, "pose assise")
	verifier(_montagne._baton != null and _montagne.phase == "griller", "elle tend son bâton au-dessus du feu")
	var bout := _montagne._baton.get_node("Guimauve") as Node3D
	var f := _montagne.to_global(Montagne.FEU)
	verifier(Vector2(bout.global_position.x - f.x, bout.global_position.z - f.z).length() < 0.6
			and bout.global_position.y > f.y + 0.2, "la guimauve est au-dessus des flammes")
	var avant := Montagne.GUIMAUVE_CRUE
	await _vivre(1.5)
	var couleur := (bout as MeshInstance3D).material_override.albedo_color as Color
	verifier(couleur.b < avant.b - 0.1, "elle dore (%s)" % couleur)
	var croques := int(Sons.joues.get("croquer", 0))
	await _vivre(4.0)
	verifier(_montagne.guimauves == 1 and _montagne.geste == "", "elle l'a croquée (%d)" % _montagne.guimauves)
	verifier(int(Sons.joues.get("croquer", 0)) >= croques + 3, "trois bouchées")
	verifier(_montagne._bulle.visible and _montagne._bulle.text == "Miam !", "« Miam ! »")
	verifier(_montagne.assise_au_camp(), "elle reste assise")
	_principal._mettre_a_jour_boutons(true)
	verifier(_principal.bouton_feu.visible and _principal.bouton_feu.text == "Faire griller une guimauve",
			"assise : une autre guimauve, au-dessus du gros bouton")
	verifier(_bouton() == "Se lever", "le gros bouton : « Se lever » (%s)" % _bouton())
	_principal.bouton_feu.pressed.emit()
	verifier(_montagne.geste == "guimauve", "une deuxième guimauve")
	await _vivre(9.0)
	verifier(_montagne.guimauves == 2, "deux guimauves (%d)" % _montagne.guimauves)
	# Se relever pendant une guimauve : le bâton est rangé.
	_principal.bouton_feu.pressed.emit()
	await _vivre(0.6)
	_appuyer()
	await _vivre_images(0.6)
	_montagne.avancer(0.02)
	verifier(not _montagne.assise_au_camp() and _montagne.geste == "" and _montagne._baton == null, "debout, le bâton rangé")
	verifier(not _joueuse.occupee, "elle est libre")
	# Les enfants grillent les leurs.
	await _vivre(12.0)
	verifier(_montagne.enfants.guimauves >= 2, "les enfants croquent leurs guimauves (%d)" % _montagne.enfants.guimauves)
	_principal.free()
	_remettre()


## « Dormir près du feu » : elle s'allonge dans le sac de couchage, s'endort, la nuit vient (étoiles), puis le
## matin, et elle se relève toute seule ; les enfants lui souhaitent bonne nuit et bonjour. Si elle se relève
## avant, le matin revient.
func test_dormir_jusqu_au_matin() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var c: Vector2 = Montagne.SAC["centre"]
	await _poser(c + Vector2(1.2, -0.4), c)
	verifier(_bouton() == "Dormir près du feu", "près du sac : « Dormir près du feu » (%s)" % _bouton())
	_appuyer()
	await _vivre_images(0.5)
	verifier(_principal.actions_maison.action == "s_allonger", "elle s'allonge dans le sac")
	_montagne.avancer(0.0)
	verifier(_montagne.geste == "dormir", "elle s'endort")
	var m := {"nuit": false, "zzz": false, "etoiles": false}
	await _vivre(14.0, Vector2.ZERO, func() -> void:
		if _montagne.cycle.nuit > 0.99:
			m["nuit"] = true
			if _montagne.decor_nuit.visible:
				m["etoiles"] = true
		if _montagne._zzz.visible:
			m["zzz"] = true)
	verifier(m["nuit"], "la nuit est venue")
	verifier(m["etoiles"], "les étoiles brillent")
	verifier(m["zzz"], "de petits « z » au-dessus d'elle")
	verifier(not _montagne.cycle.est_nuit() and not _montagne.cycle.en_transition(), "le matin est revenu")
	verifier(_montagne.nuits == 1, "une nuit dormie (%d)" % _montagne.nuits)
	verifier(_montagne.feu.allume, "le feu s'est allumé pour la nuit")
	await _vivre_images(0.6)
	_montagne.avancer(0.02)
	verifier(_principal.actions_maison.action == "" and not _joueuse.occupee and _montagne.geste == "", "elle s'est relevée")
	verifier(_montagne.enfants.enfants.any(func(e: Enfant) -> bool: return e.derniere_phrase == _montagne.enfants.phrases["matin"]),
			"« Bonjour ! Bien dormi ? »")
	# Se relever pendant la nuit : le matin revient.
	await _poser(c + Vector2(1.2, -0.4), c)
	_appuyer()
	await _vivre_images(0.5)
	await _vivre(3.0)
	verifier(_montagne.cycle.est_nuit(), "elle dort, la nuit vient")
	_appuyer()
	await _vivre_images(0.6)
	await _vivre(0.1)
	verifier(not _montagne.cycle.est_nuit() and _montagne.geste == "", "levée avant le matin : le matin revient")
	_principal.free()
	_remettre()


## Les bûches et le banc : des poses assises sans rien dans le siège, comme au village (les enfants aussi) ;
## le terrain suit la grille (hauteur_sol égale au maillage).
func test_poses_et_terrain() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	for e: Dictionary in _montagne.sieges + _montagne.buches_enfants:
		if e["action"] == "s_asseoir":
			var pose := ActionsMaison.pose_assise(e)
			verifier(float(pose["ecart"]) <= 0.0, "%s : une pose sans rien dans le siège (écart %.3f m)" % [e["id"], pose["ecart"]])
	for e: Dictionary in _montagne.sieges:
		if e["action"] == "s_allonger":
			var allongee := ActionsMaison.pose_allongee(e)
			verifier(float(allongee["soulever"]) < 0.05, "%s : elle s'y allonge à plat" % e["id"])
	# hauteur_sol suit les triangles du maillage (et des collisions) : un rayon vertical le confirme.
	var espace := _montagne.get_world_3d().direct_space_state
	var ecart := 0.0
	for p: Vector2 in [Vector2(0.3, 20.7), Vector2(-7.6, 22.2), Vector2(5.5, -18.3), Vector2(-14.0, 3.0), Vector2(1.2, -36.6)]:
		var haut := _montagne.to_global(Vector3(p.x, 40.0, p.y))
		var bas := _montagne.to_global(Vector3(p.x, -40.0, p.y))
		var r := espace.intersect_ray(PhysicsRayQueryParameters3D.create(haut, bas, 1))
		if verifier(not r.is_empty(), "le sol en %s" % p):
			ecart = maxf(ecart, absf(_montagne.to_local(r["position"]).y - _montagne.hauteur_sol(p)))
	verifier(ecart < 0.01, "hauteur_sol = le maillage (%.3f m)" % ecart)
	# L'étang : on y patauge, on n'y nage pas.
	verifier(Montagne.NIVEAU_ETANG - _montagne.hauteur_sol(Montagne.ETANG) < Joueuse.PROFONDEUR_NAGE, "l'étang : on a pied")
	await _poser(Montagne.ETANG)
	await _vivre(0.5)
	verifier(_joueuse.etat_eau != "nage", "dans l'étang, elle patauge (%s)" % _joueuse.etat_eau)
	_principal.free()
	_remettre()



## Retours iPad (« on passe à travers la bûche ») : en marchant droit dessus comme en sautant, elle ne
## traverse ni ne monte sur les bûches, le feu, le tas de bois, le banc, la longue-vue, les pancartes et
## les arbres du camp et du belvédère ; « S'asseoir » reste proposé près de la bûche libre, et la guimauve
## marche toujours (test_feu_et_guimauve). Les rochers, eux, on y monte (test_monter_sur_un_rocher) ; la
## tente, on y entre (test_tente).
func test_on_ne_traverse_pas_le_decor() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var pas := 1.0 / Engine.physics_ticks_per_second
	var noms := {}
	var mesures := 0
	for b: Dictionary in _montagne.bloquants:
		var o: Dictionary = b["obstacle"]
		var c: Vector2 = o["centre"]
		if b["nom"] == "un arbre" and c.distance_to(Montagne.CLAIRIERE) > 13.0 \
				and c.distance_to(Montagne.BANC) > 10.0:
			continue
		noms[b["nom"]] = true
		var pire := INF
		for j in 8:
			var dir := Vector2(1, 0).rotated(j * TAU / 8.0 + 0.2)
			var depart := c
			while GrilleNavigation.dans_obstacle(o, depart, 0.7):
				depart += dir * 0.05
			if not Montagne.MARCHE.grow(-0.4).has_point(depart) or _montagne.obstacles.any(func(q: Dictionary) -> bool:
					return GrilleNavigation.dans_obstacle(q, depart, 0.3)):
				continue
			await _poser(depart)
			_joueuse.set_physics_process(false)
			for saut: bool in [false, true]:
				for i in 100:
					var l := _local()
					_joueuse.entree_simulee = (c - Vector2(l.x, l.z)).normalized()
					if saut and i % 30 == 3:
						_joueuse.sauter()
					_joueuse.pas_de_physique(pas)
					l = _local()
					pire = minf(pire, _distance_bord(o, Vector2(l.x, l.z)))
					mesures += 1
		if pire != INF:
			verifier(pire > 0.12, "%s en %s : elle n'y entre pas, même en sautant (au plus près %.2f m du bord)" % [b["nom"], c, pire])
	_joueuse.entree_simulee = Vector2.ZERO
	for nom: String in ["le feu", "la bûche 0", "la bûche 1", "la bûche 2", "le tas de bois", "le banc", "la longue-vue",
			"un arbre"]:
		verifier(noms.has(nom), "%s est essayé" % nom)
	print("    décor : %d objets, %d pas" % [noms.size(), mesures])
	# La bûche libre : « S'asseoir » toujours proposé, et assise sans rien dans la bûche.
	await _poser(Vector2(2.0, -3.75), Vector2(2.0, -1.0))
	verifier(_bouton() == "S'asseoir", "près de la bûche libre : « S'asseoir » (%s)" % _bouton())
	_principal.free()
	_remettre()


## Distance (m, à plat) du point `p` au bord de l'obstacle `o` (négative dedans).
func _distance_bord(o: Dictionary, p: Vector2) -> float:
	var c: Vector2 = o["centre"]
	if o["type"] == "cercle":
		return p.distance_to(c) - float(o["rayon"])
	var d := p - c
	var local := Basis(Vector3.UP, -float(o["angle"])) * Vector3(d.x, 0.0, d.y)
	var demi: Vector2 = o["demi"]
	var q := Vector2(absf(local.x) - demi.x, absf(local.z) - demi.y)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


# ---------------------------------------------------------------------------------------
# Montagne agrandie : les pierres, la forêt, le sommet, la longue-vue, la tente
# ---------------------------------------------------------------------------------------

## Distance (m) du bord d'une pierre où elle saute (un enfant saute un peu avant le bord).
const ELAN := 0.45


## Un bond d'enfant vers une pierre ou un rocher (`c`, rayon du dessus `rayon`, dessus à `dessus`) : elle
## marche vers son milieu (joystick à `force`), saute quand son bord est à ELAN m (ou quand elle bute
## contre), lâche le joystick une fois au-dessus ; vrai si elle s'y tient debout (au sol, à `ecart` m près
## du dessus, sur le dessus).
func _bondir(c: Vector2, rayon: float, dessus: float, force := 0.75, ecart := 0.1) -> bool:
	var pas := 1.0 / Engine.physics_ticks_per_second
	var saute := false
	var en_l_air := 0
	for i in 600:
		var l := _local()
		var vers := c - Vector2(l.x, l.z)
		var entree := vers.normalized() * force
		if not saute and (vers.length() < rayon + ELAN or (i > 5 and _joueuse.is_on_wall() and _joueuse.is_on_floor())):
			saute = _joueuse.sauter()
		if vers.length() < maxf(rayon * 0.4, 0.1):
			entree = Vector2.ZERO
		_joueuse.entree_simulee = entree
		_joueuse.pas_de_physique(pas)
		_avancer_lieu(pas)
		if saute:
			en_l_air += 1
			if en_l_air > 10 and _joueuse.is_on_floor() and not _joueuse.en_saut and vers.length() < rayon * 0.5:
				break
	_joueuse.entree_simulee = Vector2.ZERO
	for i in 20:
		_joueuse.pas_de_physique(pas)
		_avancer_lieu(pas)
	var l := _local()
	return _joueuse.is_on_floor() and l.y > dessus - ecart and l.y < dessus + 0.1 and Vector2(l.x, l.z).distance_to(c) < rayon + 0.1


## Retours iPad (« c'est important de pouvoir monter sur les pierres surtout dans la montagne ») : les grands
## rochers plats ont leur vraie forme ; elle y saute, s'y tient debout, marche dessus jusqu'à l'autre bord et
## en redescend ; la caméra ne rentre pas dans le rocher. Le feu, les bûches et le tas de bois restent
## infranchissables (test_on_ne_traverse_pas_le_decor).
func test_monter_sur_un_rocher() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var pas := 1.0 / Engine.physics_ticks_per_second
	verifier(_montagne.rochers.size() >= 30, "des rochers solides près de là où l'on marche (%d)" % _montagne.rochers.size())
	var essayes := 0
	for r: Array in Montagne.ROCHERS_PLATS:
		var c: Vector2 = r[0]
		var rocher := {}
		for q: Dictionary in _montagne.rochers:
			if q["chemin"].contains(r[3]) and (q["centre"] as Vector2).distance_to(c) < 1.5:
				rocher = q
		if not verifier(not rocher.is_empty(), "le rocher plat %s est solide" % c):
			continue
		var dessus: float = rocher["dessus"]
		verifier(float(rocher["dessus_sol"]) > 0.3 and float(rocher["dessus_sol"]) < 0.8,
				"le rocher %s : on y monte d'un saut (%.2f m)" % [c, rocher["dessus_sol"]])
		# Le côté d'où elle arrive : une place libre, là où l'on marche.
		var depart := Vector2.INF
		var demi: Vector2 = rocher["obstacle"]["demi"]
		for j in 12:
			var p := c + Vector2.from_angle(j * TAU / 12.0) * (maxf(demi.x, demi.y) + 1.6)
			if _montagne.distance_marche(p) <= 0.0 and not _montagne.obstacles.any(func(o: Dictionary) -> bool:
					return GrilleNavigation.dans_obstacle(o, p, 0.35)):
				depart = p
				break
		if not verifier(depart != Vector2.INF, "le rocher %s : on peut s'en approcher" % c):
			continue
		await _poser(depart, c)
		_joueuse.set_physics_process(false)
		essayes += 1
		var haut := _bondir(c, minf(demi.x, demi.y) * 0.6, dessus, 0.75, 0.3)
		var l := _local()
		verifier(haut, "le rocher %s : elle y monte et s'y tient debout (%.2f m au-dessus du sol, dessus %.2f)"
				% [c, l.y - _montagne.hauteur_sol(Vector2(l.x, l.z)), dessus - _montagne.hauteur_sol(Vector2(l.x, l.z))])
		# Debout une seconde : elle ne glisse pas.
		for i in int(1.0 / pas):
			_joueuse.pas_de_physique(pas)
		var l2 := _local()
		verifier(Vector2(l2.x - l.x, l2.z - l.z).length() < 0.05 and absf(l2.y - l.y) < 0.03, "le rocher %s : elle ne glisse pas" % c)
		# La caméra (vraies images) : jamais dans le rocher.
		if c == Montagne.ROCHERS_PLATS[1][0]:
			var camera: CameraSuivi = _principal.get_node("CameraSuivi")
			camera.placer_immediatement()
			for k in 12:
				camera.lacet = k * TAU / 12.0
				await get_tree().process_frame
				await get_tree().process_frame
				var requete := PhysicsPointQueryParameters3D.new()
				requete.position = camera.camera.global_position
				requete.collision_mask = 1
				verifier(_montagne.get_world_3d().direct_space_state.intersect_point(requete, 1).is_empty(),
						"la caméra n'est pas dans le rocher (lacet %d)" % k)
			camera.lacet = 0.0
		# Elle marche jusqu'à l'autre bord et redescend.
		var loin := c + (c - depart).normalized() * (maxf(demi.x, demi.y) + 1.8)
		var bas := false
		for i in int(5.0 / pas):
			var m := _local()
			var vers := loin - Vector2(m.x, m.z)
			if vers.length() < 0.3:
				break
			_joueuse.entree_simulee = vers.normalized() * 0.75
			_joueuse.pas_de_physique(pas)
			m = _local()
			if _joueuse.is_on_floor() and absf(m.y - _montagne.hauteur_sol(Vector2(m.x, m.z))) < 0.1:
				bas = true
		_joueuse.entree_simulee = Vector2.ZERO
		verifier(bas, "le rocher %s : elle en redescend de l'autre côté" % c)
	verifier(essayes >= 6, "les rochers plats essayés (%d)" % essayes)
	verifier(_montagne.secours == 0, "jamais rattrapée par le filet (%d)" % _montagne.secours)
	_joueuse.set_physics_process(true)
	_principal.free()
	_remettre()


## Les chemins de pierres : sur l'étang (d'une pierre à l'autre sans se mouiller les pieds) et, dans la
## forêt, des pierres qui montent jusqu'au rocher aux fleurs (un petit pré caché). Chaque saut se fait en
## marchant (pas besoin de courir), et aussi en courant.
func test_chemins_de_pierres() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	for nom: String in ["etang", "fleurs"]:
		verifier(_montagne.chemins_pierres.has(nom), "le chemin de pierres « %s »" % nom)
		if not _montagne.chemins_pierres.has(nom):
			continue
		var chemin: Dictionary = _montagne.chemins_pierres[nom]
		for force: float in [0.75, 1.0]:
			await _poser(chemin["depart"], _montagne.pierres_plates[chemin["pierres"][0]]["centre"])
			_joueuse.set_physics_process(false)
			var mouillee := false
			var arrivee := 0
			for k: int in chemin["pierres"]:
				var p: Dictionary = _montagne.pierres_plates[k]
				var ok := await _bondir(p["centre"], p["rayon"], p["dessus"], force)
				if _joueuse.etat_eau != "":
					mouillee = true
				if not ok:
					var l := _local()
					verifier(false, "« %s » (joystick %.2f) : pierre %d manquée (elle est en %s, la pierre en %s à %.2f m)"
							% [nom, force, arrivee, l, p["centre"], p["dessus"]])
					break
				arrivee += 1
			verifier(arrivee == chemin["pierres"].size(), "« %s » (joystick %.2f) : toutes les pierres (%d sur %d)"
					% [nom, force, arrivee, chemin["pierres"].size()])
			if nom == "etang":
				verifier(not mouillee, "« etang » (joystick %.2f) : les pieds au sec" % force)
	var fleurs: Dictionary = _montagne.pierres_plates[_montagne.chemins_pierres["fleurs"]["pierres"][-1]]
	var l := _local()
	verifier(float(fleurs["dessus"]) - _montagne.hauteur_sol(fleurs["centre"]) > _joueuse.hauteur_saut + 0.1
			and absf(l.y - float(fleurs["dessus"])) < 0.1,
			"elle est en haut du rocher aux fleurs (%.2f m)" % l.y)
	verifier(_montagne.secours == 0, "jamais rattrapée par le filet (%d)" % _montagne.secours)
	_joueuse.set_physics_process(true)
	_principal.free()
	_remettre()


## Montagne agrandie : du camp, le sentier de la forêt (jusqu'à sa clairière) et celui du sommet (ses
## lacets, jusqu'au cairn et au drapeau), sans jamais tomber, ni passer sous le terrain, ni sortir de là où
## l'on marche ; les compagnons suivent sur la pente ; au bord du sommet et de la forêt, les murs invisibles
## la retiennent (le filet de secours ne sert pas).
func test_foret_et_sommet() -> void:
	await _preparer(["fee", "lapin", "dragon"])
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var suite: SuiteCompagnons = _principal.compagnons
	suite.set_process(false)
	suite.interpolation = false
	var pas := 1.0 / Engine.physics_ticks_per_second
	for trajet: Array in [["la forêt", 2, Montagne.CLAIRIERE_FORET], ["le sommet", 3, Montagne.CIME]]:
		var points: Array[Vector2] = [Vector2(2.0, 1.6)]
		points.append_array(_montagne.sentier[trajet[1]])
		points.append(trajet[2] + Vector2(1.2, 0.6))
		await _poser(points[0], points[1])
		_joueuse.set_physics_process(false)
		var m := {"sous": 0, "pire": 0.0, "dehors": 0, "compagnons_sous": 0, "compagnons_loin": 0, "pas": 0}
		var bloque := 0
		for cible in points:
			var essais := 0
			while essais < 900:
				var l := _local()
				var vers := cible - Vector2(l.x, l.z)
				if vers.length() < 0.6:
					break
				_joueuse.entree_simulee = vers.normalized()
				_joueuse.pas_de_physique(pas)
				suite.avancer(pas)
				_avancer_lieu(pas)
				essais += 1
				m["pas"] += 1
				l = _local()
				var sol := _montagne.hauteur_sol(Vector2(l.x, l.z))
				if l.y < sol - 0.08:
					m["sous"] += 1
					m["pire"] = minf(m["pire"], l.y - sol)
				if _montagne.distance_marche(Vector2(l.x, l.z)) > 0.0:
					m["dehors"] += 1
				for k in suite.nombre():
					var p: Vector3 = suite.etats[k]["pos"]
					if p == Vector3.INF or suite.compagnons[k].apparition < 0.5:
						continue
					var s := _montagne.sol_monde(Vector2(p.x, p.z))
					if p.y < s + 0.02:
						m["compagnons_sous"] += 1
					if p.y > s + 3.5:
						m["compagnons_loin"] += 1
			if essais >= 900:
				bloque += 1
		_joueuse.entree_simulee = Vector2.ZERO
		print("    %s : %d pas" % [trajet[0], m["pas"]])
		verifier(bloque == 0, "%s : elle passe partout sur le sentier (%d points manqués, elle est en %s)" % [trajet[0], bloque, _local()])
		verifier(m["sous"] == 0, "%s : jamais sous le terrain (%d pas, pire %.2f m)" % [trajet[0], m["sous"], m["pire"]])
		verifier(m["dehors"] == 0, "%s : toujours là où l'on marche (%d pas)" % [trajet[0], m["dehors"]])
		verifier(m["compagnons_sous"] == 0, "%s : les compagnons au-dessus du sol (%d pas)" % [trajet[0], m["compagnons_sous"]])
		verifier(m["compagnons_loin"] == 0, "%s : les compagnons près de la pente (%d pas)" % [trajet[0], m["compagnons_loin"]])
		var l := _local()
		verifier(Vector2(l.x, l.z).distance_to(trajet[2]) < 3.0, "%s : elle y est (%s)" % [trajet[0], l])
		if trajet[1] == 3:
			verifier(l.y > Montagne.HAUTEUR_CIME - 3.0, "tout en haut de la montagne blanche (%.1f m)" % l.y)
		# Tout droit vers le dehors, dans chaque direction : les murs la retiennent.
		for j in 8:
			var depart := _local()
			for i in int(6.0 / pas):
				_joueuse.entree_simulee = Vector2.from_angle(j * TAU / 8.0)
				if i % 40 == 5:
					_joueuse.sauter()
				_joueuse.pas_de_physique(pas)
				_avancer_lieu(pas)
				var q := _local()
				if _montagne.distance_marche(Vector2(q.x, q.z)) > 1.0 or q.y < _montagne.hauteur_sol(Vector2(q.x, q.z)) - 0.1:
					m["dehors"] += 1
			_joueuse.entree_simulee = Vector2.ZERO
			await _poser(Vector2(depart.x, depart.z))
			_joueuse.set_physics_process(false)
		verifier(m["dehors"] == 0, "%s : les murs la retiennent dans toutes les directions (%d pas)" % [trajet[0], m["dehors"]])
	verifier(_montagne.secours == 0, "jamais rattrapée par le filet (%d)" % _montagne.secours)
	# Le filet : si pourtant elle passait sous le terrain, elle revient au dernier endroit sûr.
	_joueuse.global_position = _montagne.to_global(Vector3(Montagne.CIME.x, -20.0, Montagne.CIME.y))
	_montagne.avancer(pas)
	var l := _local()
	verifier(_montagne.secours == 1 and l.y > _montagne.hauteur_sol(Vector2(l.x, l.z)) - 0.1, "le filet la ramène (%s)" % l)
	suite.set_process(true)
	suite.interpolation = true
	_joueuse.set_physics_process(true)
	_principal.free()
	_remettre()


## Les animaux vont dans toute la montagne (la forêt, la montagne blanche), toujours là où l'on marche et
## posés sur le sol ; la marmotte (pas un chat : brune, petites oreilles, queue courte) se dresse et siffle.
func test_animaux_de_la_montagne_agrandie() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var troupe := _montagne.animaux
	var m := {"foret": false, "cime": false, "dehors": 0, "sol": 0, "pas": 0}
	for i in 2400:
		troupe.avancer(0.1)
		for a: Animal in troupe.animaux:
			var p := Vector2(a.position.x, a.position.z)
			m["pas"] += 1
			if Montagne.FORET.has_point(p):
				m["foret"] = true
			if p.x < -40.0:
				m["cime"] = true
			if _montagne.distance_marche(p) > 0.0:
				m["dehors"] += 1
			if absf(a.sol - _montagne.hauteur_sol(p)) > 0.05 and a.espece != "canard":
				m["sol"] += 1
	verifier(m["foret"], "des animaux dans la forêt")
	verifier(m["cime"], "des animaux sur la montagne blanche")
	verifier(m["dehors"] == 0, "toujours là où l'on marche (%d sur %d)" % [m["dehors"], m["pas"]])
	verifier(m["sol"] == 0, "posés sur le sol (%d sur %d)" % [m["sol"], m["pas"]])
	var marmottes := troupe.animaux.filter(func(a: Animal) -> bool: return a.espece == "marmotte")
	verifier(marmottes.size() >= 2, "des marmottes (%d)" % marmottes.size())
	if not marmottes.is_empty():
		var marmotte: Animal = marmottes[0]
		verifier(marmotte.robe == "brune", "la marmotte est brune (%s)" % marmotte.robe)
		marmotte.promeneur.geste = "debout"
		marmotte.promeneur.vitesse = 0.0
		var avant := marmotte.sifflements
		for i in 20:
			marmotte.poser(0.05)
		verifier(marmotte.sifflements == avant + 1, "dressée, elle siffle une fois (%d)" % (marmotte.sifflements - avant))
	_principal.free()
	_remettre()


## « Regarder dans la longue-vue » : elle va derrière l'oculaire, se penche, l'image glisse dans la lunette
## (le champ se resserre vers le village au fond de la vallée), puis revient d'elle-même ; « Arrêter » (ou
## le joystick) la fait revenir plus tôt.
func test_longue_vue() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var lv := _montagne.longue_vue
	var camera_jeu: Camera3D = (_principal.get_node("CameraSuivi") as CameraSuivi).camera
	await _poser(Montagne.LONGUE_VUE + Vector2(0.6, 1.3), Montagne.LONGUE_VUE)
	verifier(_bouton() == "Regarder dans la longue-vue", "près de la longue-vue : « Regarder dans la longue-vue » (%s)" % _bouton())
	_appuyer()
	verifier(lv.phase == "approche" and _joueuse.occupee, "elle va regarder")
	verifier(_bouton() == "Arrêter", "pendant le geste : « Arrêter » (%s)" % _bouton())
	await _vivre(lv._duree_approche + LongueVue.DUREE_PENCHER * 0.5)
	var l := _local()
	verifier(Vector2(l.x, l.z).distance_to(Vector2(lv.place().x, lv.place().z)) < 0.05, "elle est derrière l'oculaire")
	var modele := _joueuse.get_node("Modele") as Node3D
	verifier(modele.rotation.x > 0.05, "elle se penche (%.2f)" % modele.rotation.x)
	await _vivre(LongueVue.DUREE_PENCHER * 0.5 + LongueVue.DUREE_ZOOM + 0.2)
	verifier(lv.phase == "regarde" and lv.camera.current, "l'image est dans la lunette")
	verifier(lv.camera.fov < 30.0, "le champ s'est resserré (%.1f°)" % lv.camera.fov)
	var vers_village := (_montagne.to_global(lv.cible) - lv.camera.global_position).normalized()
	verifier(-lv.camera.global_basis.z.dot(vers_village) > 0.95, "elle regarde vers le village")
	verifier(lv._voile.visible, "le rond noir de la lunette")
	verifier(_bouton() == "Arrêter", "« Arrêter » (%s)" % _bouton())
	await _vivre(LongueVue.DUREE_REGARD - LongueVue.DUREE_ZOOM + LongueVue.DUREE_RETOUR + 0.2)
	verifier(lv.phase == "" and camera_jeu.current and not lv.camera.current, "l'image revient toute seule")
	verifier(not _joueuse.occupee and modele.rotation.x == 0.0 and modele.visible, "elle se redresse, libre")
	verifier(not lv._voile.visible, "plus de rond noir")
	verifier(lv.regards == 1, "un regard (%d)" % lv.regards)
	# « Arrêter » pendant le regard.
	_appuyer()
	await _vivre(lv._duree_approche + LongueVue.DUREE_PENCHER + 1.0)
	verifier(lv.phase == "regarde", "elle regarde encore")
	_appuyer()
	verifier(lv.phase == "retour", "« Arrêter » : l'image revient")
	await _vivre(LongueVue.DUREE_RETOUR + 0.1)
	verifier(lv.phase == "" and camera_jeu.current and not _joueuse.occupee, "revenue, libre")
	# Le joystick aussi.
	_appuyer()
	await _vivre(lv._duree_approche + LongueVue.DUREE_PENCHER + 1.0)
	await _vivre(0.2, Vector2(0, 1))
	verifier(lv.phase == "retour", "le joystick : l'image revient")
	await _vivre(LongueVue.DUREE_RETOUR + 0.1)
	verifier(lv.phase == "" and camera_jeu.current, "revenue")
	# Sortir de la montagne en plein regard : tout est remis.
	_appuyer()
	await _vivre(lv._duree_approche + LongueVue.DUREE_PENCHER + 0.5)
	_montagne.arreter()
	verifier(lv.phase == "" and camera_jeu.current and not _joueuse.occupee and modele.visible, "arrêt net : tout est remis")
	_principal.free()
	_remettre()


## La tente (retours iPad : « possibilité d'aller sous la tente pour s'asseoir ou s'allonger ») : on y entre
## en marchant par l'entrée ou avec « Entrer dans la tente » ; dedans, la toile devient transparente et la
## caméra se rapproche ; « S'asseoir » sur le coussin, « S'allonger » dans le sac de couchage ; « Sortir de la
## tente » (au-dessus du gros bouton). Les pans et le fond la retiennent.
func test_tente() -> void:
	await _preparer()
	await _entrer()
	if _montagne == null:
		_remettre()
		return
	var tente := _montagne.tente
	var camera: CameraSuivi = _principal.get_node("CameraSuivi")
	var distance_avant := camera.distance
	var pas := 1.0 / Engine.physics_ticks_per_second
	# Par les pans et le fond : elle ne passe pas, même en sautant.
	for cote: Vector3 in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		var dehors := tente.point(cote.x * 2.4, 0.0, cote.z * 2.6)
		await _poser(Vector2(dehors.x, dehors.z))
		_joueuse.set_physics_process(false)
		var dedans := false
		for i in int(4.0 / pas):
			var l := _local()
			var vers := Vector2(tente.origine.x - l.x, tente.origine.z - l.z)
			_joueuse.entree_simulee = vers.normalized()
			if i % 40 == 3:
				_joueuse.sauter()
			_joueuse.pas_de_physique(pas)
			# Sous la toile (le milieu de son corps), pas sur un pan (où elle glisse).
			if tente.sous_la_toile(_local(), 0.1) and tente.dans_le_volume(_local() + Vector3(0, 0.5, 0)):
				dedans = true
		_joueuse.entree_simulee = Vector2.ZERO
		verifier(not dedans, "par %s : elle ne traverse pas la toile" % cote)
	# Elle y entre en marchant.
	var devant := tente.devant_entree()
	await _poser(Vector2(devant.x, devant.z))
	_joueuse.set_physics_process(false)
	for i in int(3.0 / pas):
		var l := _local()
		var vers := Vector2(tente.milieu().x - l.x, tente.milieu().z - l.z)
		if vers.length() < 0.2:
			break
		_joueuse.entree_simulee = vers.normalized() * 0.75
		_joueuse.pas_de_physique(pas)
		_avancer_lieu(pas)
	_joueuse.entree_simulee = Vector2.ZERO
	await _vivre(1.2)
	verifier(tente.dedans, "elle est entrée en marchant")
	verifier(tente.opacite() < 0.5, "dedans, la toile devient transparente (%.2f)" % tente.opacite())
	verifier(camera.distance <= TenteMontagne.DISTANCE_CAMERA + 0.01, "la caméra se rapproche (%.2f m)" % camera.distance)
	_principal._mettre_a_jour_boutons(true)
	verifier(_principal.bouton_feu.visible and _principal.bouton_feu.text == "Sortir de la tente", "« Sortir de la tente »")
	# « Sortir de la tente ».
	_principal.bouton_feu.pressed.emit()
	verifier(tente.geste == "sortir" and _joueuse.occupee, "elle sort")
	await _vivre(TenteMontagne.DUREE_MARCHE + 1.2)
	verifier(not tente.dedans and not _joueuse.occupee, "elle est dehors, libre")
	verifier(tente.opacite() > 0.99, "la toile est opaque (%.2f)" % tente.opacite())
	verifier(absf(camera.distance - distance_avant) < 0.01, "la caméra a repris sa distance (%.2f m)" % camera.distance)
	# « Entrer dans la tente ».
	verifier(_bouton() == "Entrer dans la tente", "devant l'entrée : « Entrer dans la tente » (%s)" % _bouton())
	_appuyer()
	verifier(tente.geste == "entrer", "elle entre")
	await _vivre(TenteMontagne.DUREE_MARCHE + 0.2)
	verifier(tente.dedans and not _joueuse.occupee and tente.entrees == 2, "elle est sous la tente (%d entrées)" % tente.entrees)
	# S'asseoir sur le coussin, puis s'allonger dans le sac de couchage.
	var actions: ActionsMaison = _principal.actions_maison
	for siege: Array in [["tente:coussin", "s_asseoir", "S'asseoir"], ["tente:sac", "s_allonger", "S'allonger"]]:
		var e: Dictionary = _montagne.sieges.filter(func(q: Dictionary) -> bool: return q["id"] == siege[0])[0]
		var c := (e["boite"] as AABB).get_center()
		await _poser(Vector2(c.x, c.z).lerp(Vector2(tente.milieu().x, tente.milieu().z), 0.6))
		await _vivre(0.1)
		verifier(_bouton() == siege[2], "sous la tente, près de %s : « %s » (%s)" % [siege[0], siege[2], _bouton()])
		verifier(actions.utiliser(actions.indice(siege[0])), "%s : elle s'y met" % siege[0])
		await _vivre_images(0.6)
		verifier(actions.action == siege[1], "%s : %s (%s)" % [siege[0], siege[1], actions.action])
		verifier(_bouton() == "Se lever", "« Se lever » (%s)" % _bouton())
		verifier(not _principal.bouton_feu.visible, "assise ou allongée : pas de « Sortir de la tente »")
		verifier(tente.dedans and tente.opacite() < 0.5, "la toile reste transparente")
		_appuyer()
		await _vivre_images(0.6)
		verifier(actions.action == "" and tente.sous_la_toile(_local()), "%s : elle se relève sous la tente (%s)" % [siege[0], _local()])
	# De dehors : pas de « S'asseoir » sur le coussin à travers la toile.
	var derriere := tente.point(-1.9, 0.0, -0.55)
	await _poser(Vector2(derriere.x, derriere.z))
	verifier(_bouton() != "S'asseoir" and _bouton() != "S'allonger", "de dehors, rien de la tente (%s)" % _bouton())
	_principal.free()
	_remettre()
