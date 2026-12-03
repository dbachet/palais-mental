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
	verifier(_montagne.animaux.animaux.size() == 5, "cinq animaux de montagne (%d)" % _montagne.animaux.animaux.size())
	verifier(_montagne.sieges.size() == 3, "la bûche libre, le banc, le sac de couchage (%d)" % _montagne.sieges.size())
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
	var allongee := ActionsMaison.pose_allongee(_montagne.sieges[2])
	verifier(float(allongee["soulever"]) < 0.05, "le sac de couchage : elle s'y allonge à plat")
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
## traverse ni ne monte sur les bûches, le feu, le tas de bois, la tente, le banc, la longue-vue, les
## pancartes, les arbres et les rochers du camp et du belvédère ; « S'asseoir » reste proposé près de la
## bûche libre, et la guimauve marche toujours (test_feu_et_guimauve).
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
		if (b["nom"] == "un arbre" or b["nom"] == "un rocher") and c.distance_to(Montagne.CLAIRIERE) > 13.0 \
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
	for nom: String in ["le feu", "la bûche 0", "la bûche 1", "la bûche 2", "le tas de bois", "la tente", "le banc", "la longue-vue",
			"un arbre", "un rocher"]:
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
