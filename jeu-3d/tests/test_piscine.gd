extends "res://tests/cas_de_test.gd"
## La piscine (lot 10 de la feuille de route 2, demande de l'enfant : « piscine ») : on y va par le portail
## du nord du village (le jour ; la nuit, il est fermé) et on en ressort devant lui ; « Plonger » la fait
## monter sur le plongeoir et plonger dans le grand bain, où elle nage ; « Jouer au ballon » avec deux
## enfants se finit toujours bien ; les enfants (ballon, plongeons, longueurs) restent sages ; « Mettre mon
## maillot » ne garde rien : sa tenue revient en sortant ; « S'asseoir au bord » et « Sortir de l'eau ».

const JOUR := "2026-12-03"

var _dossier := ""
var _principal: Node
var _joueuse: Joueuse
var _village: Village
var _piscine: Piscine
var _enfants: EnfantsPiscine


func _init() -> void:
	_dossier = "user://tests_piscine/%d_%d/" % [Time.get_ticks_usec(), randi()]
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


## Entre dans la piscine (sans fondu) ; tout n'avance ensuite que quand le test le demande.
func _entrer() -> void:
	_principal.entrer(Piscine.NUMERO)
	await get_tree().process_frame
	await get_tree().physics_frame
	_piscine = _principal.piscine
	_enfants = _piscine.enfants if _piscine else null
	if _piscine:
		_piscine.set_physics_process(false)
		_enfants.set_process(false)


## Pose la joueuse en `p` (x, z, repère de la piscine), sur le sol, tournée vers `regard`.
func _poser(p: Vector2, regard := Vector2.INF) -> void:
	_joueuse.global_position = _piscine.to_global(Vector3(p.x, _piscine.hauteur_sol(p) + 0.05, p.y))
	if regard != Vector2.INF:
		_joueuse.rotation.y = atan2(regard.x - p.x, regard.y - p.y)
	_joueuse.velocity = Vector3.ZERO
	_joueuse.entree_simulee = Vector2.ZERO
	_joueuse.reset_physics_interpolation()
	await _vivre(0.4)


## `secondes` de vie (pas de 1/60 s) : la joueuse, la piscine et les enfants avancent ; `chaque` est
## appelé après chaque pas.
func _vivre(secondes: float, entree := Vector2.ZERO, chaque: Callable = Callable()) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	_joueuse.entree_simulee = entree
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		if _piscine and is_instance_valid(_piscine) and _piscine.is_inside_tree():
			_piscine.avancer(pas)
			_enfants.avancer(pas)
		if chaque.is_valid():
			chaque.call()
	_joueuse.entree_simulee = Vector2.ZERO


func _bouton() -> String:
	_principal._mettre_a_jour_boutons(true)
	return _principal.bouton_action.text if _principal.bouton_action.visible else ""


func _appuyer() -> void:
	_principal._mettre_a_jour_boutons(true)
	_principal.bouton_action.pressed.emit()


func _local() -> Vector3:
	return _piscine.to_local(_joueuse.global_position)


# ---------------------------------------------------------------------------------------

## Le portail est au bout d'un chemin libre depuis la place ; « Entrer » mène à la piscine (un grand
## bassin avec un petit et un grand bain, une pataugeoire, un plongeoir, des transats, 4 enfants) ;
## « Sortir » ramène devant le portail ; la nuit, le portail est fermé.
func test_entrer_et_sortir_par_le_portail() -> void:
	await _preparer()
	verifier(_village.portail_piscine != Vector2.INF, "le village a un portail de piscine")
	var carte := CartePassage.depuis_village(_village)
	var chemin: Array[Vector2] = [Vector2(0, 5.2), Vector2(-5.0, -2.9), Vector2(-8.0, -4.6), Vector2(-8.0, -11.0),
			Vector2(-13.0, -16.0), Vector2(-13.0, -27.6)]
	for i in chemin.size() - 1:
		verifier(carte.ligne_libre(chemin[i], chemin[i + 1]), "chemin libre de %s à %s" % [chemin[i], chemin[i + 1]])
	var devant := _village.point_devant_portail()
	_joueuse.global_position = devant
	_joueuse.rotation.y = PI
	await simuler(_joueuse, 0.3)
	verifier(_bouton() == "Entrer", "devant le portail : « Entrer » (%s)" % _bouton())
	_appuyer()
	await get_tree().process_frame
	await get_tree().physics_frame
	_piscine = _principal.piscine
	verifier(_principal.maison_actuelle == Piscine.NUMERO and _piscine != null, "elle est à la piscine")
	if _piscine == null:
		_remettre()
		return
	_enfants = _piscine.enfants
	_piscine.set_physics_process(false)
	_enfants.set_process(false)
	verifier(not _village.is_inside_tree(), "le village est mis de côté")
	verifier(_piscine.bassin != null and _piscine.pataugeoire != null, "un bassin et une pataugeoire")
	verifier(_piscine.hauteur_sol(Vector2(-3.0, -3.0)) > Piscine.NIVEAU - Joueuse.PROFONDEUR_PIED,
			"on a pied dans le petit bain")
	verifier(Piscine.NIVEAU - _piscine.hauteur_sol(Vector2(5.0, -3.0)) > Joueuse.PROFONDEUR_NAGE + 0.5,
			"on nage dans le grand bain")
	verifier(_piscine.sieges.size() >= 6, "des transats (%d)" % _piscine.sieges.size())
	verifier(_enfants.enfants.size() == 4, "quatre enfants (%d)" % _enfants.enfants.size())
	verifier(_principal.camera.bras.collision_mask == 1, "la caméra du dehors (en plein air)")
	await _vivre(0.5)
	verifier(_joueuse.etat_eau == "" and _joueuse.is_on_floor(), "elle est debout sur la plage, au sec")
	# La sortie : la porte au sud.
	await _poser(Vector2(Piscine.PORTE.x, Piscine.PORTE.z - 1.0))
	verifier(_bouton() == "Sortir", "devant la porte : « Sortir » (%s)" % _bouton())
	_appuyer()
	await get_tree().process_frame
	verifier(_principal.maison_actuelle == 0 and _principal.piscine == null, "elle est ressortie")
	verifier(_village.is_inside_tree(), "le village est revenu")
	verifier(Vector2(_joueuse.global_position.x, _joueuse.global_position.z).distance_to(
			Vector2(devant.x, devant.z)) < 0.2, "devant le portail")
	# La nuit : fermée.
	_village.cycle.regler(true, true)
	await simuler(_joueuse, 0.2)
	verifier(_principal.porte_proche() != Piscine.NUMERO, "la nuit, le portail ne propose pas « Entrer »")
	verifier(_village.get_node("PanneauFerme").visible, "le panneau « Fermée la nuit »")
	_principal.demander_entree(Piscine.NUMERO)
	await get_tree().process_frame
	verifier(_principal.maison_actuelle == 0, "la nuit, on n'entre pas")
	_village.cycle.regler(false, true)
	verifier(not _village.get_node("PanneauFerme").visible and _principal.porte_proche() == Piscine.NUMERO,
			"le matin, le portail rouvre")
	_remettre()


## « Plonger » : elle va au plongeoir, monte, s'élance, vole la tête la première et entre dans le grand
## bain dans un grand plouf ; puis elle nage, libre, à la surface.
func test_plonger_dans_le_grand_bain() -> void:
	await _preparer()
	await _entrer()
	var pied := _piscine.pied_plongeoir()
	await _poser(Vector2(pied.x + 0.6, pied.z), Vector2(pied.x, pied.z))
	verifier(_bouton() == "Plonger", "au pied du plongeoir : « Plonger » (%s)" % _bouton())
	var effets := _joueuse.get_node_or_null("EffetsEau") as EffetsEau
	var ploufs := effets.ploufs if effets else 0
	_appuyer()
	verifier(_piscine.geste == "plongeon" and _joueuse.occupee, "elle part plonger")
	verifier(_bouton() == "", "pendant le plongeon, pas de bouton (%s)" % _bouton())
	var m := {"haut": -INF, "sur_planche": false, "tete_en_bas": false, "x_eau": INF}
	await _vivre(8.0, Vector2.ZERO, func() -> void:
		var l := _local()
		m["haut"] = maxf(m["haut"], l.y)
		if _piscine.phase == "elan":
			m["sur_planche"] = true
		var modele := _joueuse.get_node("Modele") as Node3D
		if (modele.transform.basis * Vector3.UP).y < -0.3:
			m["tete_en_bas"] = true
		if m["x_eau"] == INF and _joueuse.etat_eau != "":
			m["x_eau"] = l.x)
	verifier(m["sur_planche"], "elle s'élance au bout de la planche")
	verifier(m["haut"] > Piscine.PLONGEOIR["haut"] + 0.25, "elle saute au-dessus de la planche (%.2f m)" % m["haut"])
	verifier(m["tete_en_bas"], "elle plonge la tête la première")
	verifier(m["x_eau"] < Piscine.PLONGEOIR["bout"] and m["x_eau"] > Piscine.PENTE_FIN,
			"elle entre dans le grand bain, devant la planche (x = %.2f)" % m["x_eau"])
	verifier(effets == null or effets.ploufs > ploufs, "un plouf")
	verifier(_piscine.geste == "" and not _joueuse.occupee and not _joueuse.allure_menee, "le plongeon est fini")
	verifier(_joueuse.etat_eau == "nage" and _joueuse.zone_eau == _piscine.bassin, "elle nage dans le bassin (%s)" % _joueuse.etat_eau)
	verifier((_joueuse.get_node("Modele") as Node3D).transform.is_equal_approx(Transform3D.IDENTITY), "son modèle est revenu")
	verifier_proche(_joueuse.global_position.y, Piscine.NIVEAU - Joueuse.IMMERSION_NAGE, 0.06, "elle flotte à la surface")
	# Elle nage vers le petit bain et reprend pied.
	await _vivre(6.0, Vector2(-1, 0))
	verifier(_joueuse.etat_eau == "patauge", "elle reprend pied dans le petit bain (%s)" % _joueuse.etat_eau)
	verifier(_local().x < Piscine.PENTE_DEBUT + 1.0, "elle a nagé vers le petit bain (x = %.2f)" % _local().x)
	_remettre()


## « Jouer au ballon » : le ballon vient dans ses mains ; « Renvoyer le ballon » le lance à un enfant qui
## le lui relance ; après quelques passes, bravo, et les enfants reprennent leur jeu.
func test_jouer_au_ballon() -> void:
	await _preparer()
	await _entrer()
	var c := _enfants.centre_jeu()
	await _poser(c + Vector2(0.0, 1.8), c)
	verifier(_joueuse.etat_eau == "patauge", "elle est dans le petit bain (%s)" % _joueuse.etat_eau)
	await _vivre(2.0)
	verifier(_enfants.passes_enfants >= 1, "les enfants se lancent le ballon")
	verifier(_bouton() == "Jouer au ballon", "près d'eux : « Jouer au ballon » (%s)" % _bouton())
	_appuyer()
	verifier(_enfants.jeu, "le jeu commence")
	var renvois := 0
	for essai in 30:
		var m := {"fini": false}
		await _vivre(3.0, Vector2.ZERO, func() -> void:
			if _enfants.etat_ballon == "elle" or not _enfants.jeu:
				m["fini"] = true)
		if not _enfants.jeu:
			break
		await _vivre(0.3)
		if _enfants.etat_ballon == "elle":
			var mains := _enfants.mains(-1)
			verifier(_enfants.ballon.position.distance_to(mains) < 0.1, "le ballon est dans ses mains")
			verifier(_bouton() == "Renvoyer le ballon", "« Renvoyer le ballon » (%s)" % _bouton())
			_appuyer()
			renvois += 1
	verifier(not _enfants.jeu and _enfants.parties == 1, "la partie est finie (%d parties)" % _enfants.parties)
	verifier(renvois == EnfantsPiscine.PASSES_JEU, "elle a renvoyé %d fois le ballon" % renvois)
	await _vivre(4.0)
	verifier(_enfants.etat_ballon != "elle" and _enfants.porteur >= 0, "les enfants ont repris le ballon")
	verifier(_bouton() == "Jouer au ballon", "on peut rejouer (%s)" % _bouton())
	# Si elle s'en va pendant le jeu, le ballon retourne aux enfants.
	_appuyer()
	await _vivre(2.5)
	await _poser(Vector2(8.0, 6.0))
	await _vivre(3.0)
	verifier(not _enfants.jeu and _enfants.porteur >= 0, "elle s'en va : le jeu s'arrête, le ballon revient aux enfants")
	_remettre()


## Une minute à la piscine : l'enfant plonge à son tour (et attend quand elle est sur le plongeoir), un
## autre fait des longueurs, les deux autres se lancent le ballon ; aucun ne sort du terrain, ne passe sous
## le fond ni ne marche sur l'eau ; aucun n'a de corps physique.
func test_les_enfants_restent_sages() -> void:
	await _preparer()
	await _entrer()
	await _poser(Vector2(-9.0, 8.0))
	var m := {"hors": "", "sous_le_fond": "", "sur_l_eau": ""}
	await _vivre(60.0, Vector2.ZERO, func() -> void:
		for e in _enfants.enfants:
			var p := e.position
			if not Piscine.TERRAIN.grow(-0.4).has_point(Vector2(p.x, p.z)):
				m["hors"] = "%s en %s" % [e.nom, p]
			if p.y < _piscine.hauteur_sol(Vector2(p.x, p.z)) - 0.05 and _enfants._etat_plongeur != "sous_eau":
				m["sous_le_fond"] = "%s en %s" % [e.nom, p]
			# Au-dessus du bassin, on est dans l'eau, sur le plongeoir ou en vol (le plongeon).
			if Piscine.BASSIN.has_point(Vector2(p.x, p.z)) and p.y > Piscine.NIVEAU + 0.05 and not _piscine.sur_le_plongeoir(p) \
					and _enfants._etat_plongeur not in ["vol", "sous_eau", "echelle", "elan"]:
				m["sur_l_eau"] = "%s en %s (%s)" % [e.nom, p, _enfants._etat_plongeur])
	verifier(m["hors"] == "", "les enfants restent sur le terrain (%s)" % m["hors"])
	verifier(m["sous_le_fond"] == "", "jamais sous le fond (%s)" % m["sous_le_fond"])
	verifier(m["sur_l_eau"] == "", "personne ne marche sur l'eau (%s)" % m["sur_l_eau"])
	verifier(_enfants.plongeons >= 2, "l'enfant plonge à son tour (%d plongeons)" % _enfants.plongeons)
	verifier(_enfants.longueurs >= 3, "un enfant fait des longueurs (%d)" % _enfants.longueurs)
	verifier(_enfants.passes_enfants >= 20, "les enfants se lancent le ballon (%d passes)" % _enfants.passes_enfants)
	for e in _enfants.enfants:
		verifier(e.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s : aucun corps physique" % e.nom)
		verifier(e.personnage != null and e.personnage.pieces["chaussures"] == "tongs", "%s : en tenue de bain" % e.nom)
	# Elle monte sur le plongeoir : l'enfant attend son tour au pied de l'escalier.
	var pied := _piscine.pied_plongeoir()
	await _poser(Vector2(Piscine.PLONGEOIR["base"] - 0.5, Piscine.PLONGEOIR["z"]))
	_joueuse.global_position = _piscine.to_global(Vector3(Piscine.PLONGEOIR["base"] - 0.5, Piscine.PLONGEOIR["haut"] + 0.05, Piscine.PLONGEOIR["z"]))
	await _vivre(0.3)
	verifier(_piscine.sur_le_plongeoir(_local()), "elle est sur la planche")
	var n := {"monte": false}
	await _vivre(25.0, Vector2.ZERO, func() -> void:
		if _enfants._etat_plongeur in ["monte", "elan", "vol"]:
			n["monte"] = true)
	verifier(not n["monte"], "l'enfant ne monte pas tant qu'elle est sur le plongeoir")
	var e := _enfants.enfants[_enfants._plongeur]
	verifier(Vector2(e.position.x, e.position.z).distance_to(Vector2(pied.x, pied.z)) < 0.3, "elle attend au pied de l'escalier")
	_remettre()


## « Mettre mon maillot » : sa tenue avec le maillot de bain, sans rien garder ; « Remettre ma tenue » ;
## en sortant, sa tenue revient toute seule.
func test_mettre_son_maillot() -> void:
	await _preparer()
	var modele := _joueuse.get_node("Modele") as ModelePersonnage
	var avant: Dictionary = GardeRobe.tenue_portee()
	var haut_avant: String = modele.personnage.pieces["haut"]
	verifier(not _principal.bouton_maillot.visible, "dehors, pas de « Mettre mon maillot »")
	await _entrer()
	_principal._mettre_a_jour_boutons(true)
	verifier(_principal.bouton_maillot.visible and _principal.bouton_maillot.text == "Mettre mon maillot",
			"à la piscine : « Mettre mon maillot »")
	verifier(modele.personnage.pieces["haut"] == haut_avant, "elle n'est pas mise en maillot d'office")
	_principal.bouton_maillot.pressed.emit()
	verifier(modele.personnage.pieces["haut"] == "maillot" and modele.personnage.pieces["chaussures"] == "tongs",
			"elle est en maillot (%s)" % [modele.personnage.pieces])
	verifier(_principal.bouton_maillot.text == "Remettre ma tenue", "le bouton propose « Remettre ma tenue »")
	verifier(GardeRobe.tenue_portee() == avant, "rien n'est gardé")
	_principal.bouton_maillot.pressed.emit()
	verifier(modele.personnage.pieces["haut"] == haut_avant, "« Remettre ma tenue » : sa tenue revient")
	_principal.bouton_maillot.pressed.emit()
	await _poser(Vector2(Piscine.PORTE.x, Piscine.PORTE.z - 1.0))
	_principal.sortir()
	await get_tree().process_frame
	verifier(_principal.maison_actuelle == 0, "elle est ressortie")
	verifier(modele.personnage.pieces["haut"] == haut_avant and not _principal.en_maillot, "en sortant, sa tenue revient")
	verifier(GardeRobe.tenue_portee() == avant, "sa tenue gardée n'a pas changé")
	verifier(not _principal.bouton_maillot.visible, "plus de bouton maillot dehors")
	_remettre()


## « S'asseoir au bord » : assise sur la margelle, face à l'eau, les pieds dans l'eau ; le joystick la
## relève. « Sortir de l'eau » : près d'un bord, en nageant, elle se hisse sur la plage.
func test_s_asseoir_au_bord_et_sortir_de_l_eau() -> void:
	await _preparer()
	await _entrer()
	var bord := Vector2(2.6, Piscine.BASSIN.end.y + 0.45)
	await _poser(bord, Vector2(2.6, 0.0))
	verifier(_bouton() == "S'asseoir au bord", "au bord : « S'asseoir au bord » (%s)" % _bouton())
	_appuyer()
	await _vivre(1.0)
	verifier(_piscine.geste == "bord" and _joueuse.occupee, "elle est assise au bord")
	verifier(_bouton() == "Se lever", "« Se lever » (%s)" % _bouton())
	var pieds := (_joueuse.get_node("Modele") as Node3D).global_position
	verifier(_piscine.to_local(pieds).z < Piscine.BASSIN.end.y + 0.1, "assise sur la margelle, au-dessus de l'eau")
	verifier(_joueuse.etat_eau == "", "son corps reste au sec")
	await _vivre(0.5, Vector2(0, 1))
	await _vivre(0.5)
	verifier(_piscine.geste == "" and not _joueuse.occupee, "le joystick la relève")
	verifier((_joueuse.get_node("Modele") as Node3D).transform.is_equal_approx(Transform3D.IDENTITY), "son modèle est revenu")
	verifier(_local().z > Piscine.BASSIN.end.y, "debout sur la plage")
	# Dans le grand bain, près du bord sud : « Sortir de l'eau ».
	_joueuse.global_position = _piscine.to_global(Vector3(2.6, Piscine.NIVEAU - Joueuse.IMMERSION_NAGE, Piscine.BASSIN.end.y - 0.5))
	_joueuse.reset_physics_interpolation()
	await _vivre(0.5)
	verifier(_joueuse.etat_eau != "", "elle est dans l'eau (%s)" % _joueuse.etat_eau)
	verifier(_bouton() == "Sortir de l'eau", "près du bord : « Sortir de l'eau » (%s)" % _bouton())
	_appuyer()
	await _vivre(1.5)
	verifier(_piscine.geste == "" and not _joueuse.occupee, "elle est sortie")
	verifier(_joueuse.etat_eau == "" and _local().z > Piscine.BASSIN.end.y, "sur la plage, au sec (%s)" % _local())
	_remettre()


## Les compagnons la suivent à la piscine (au-dessus de l'eau quand elle nage) ; aucun animal.
func test_compagnons_et_pas_d_animaux() -> void:
	await _preparer(["fee", "dragon", "licorne"])
	await _entrer()
	var suite: SuiteCompagnons = _principal.compagnons
	verifier(suite.nombre() == 3, "trois compagnons (%d)" % suite.nombre())
	verifier(_piscine.find_children("*", "Animal", true, false).is_empty(), "aucun animal à la piscine")
	_joueuse.global_position = _piscine.to_global(Vector3(4.0, Piscine.NIVEAU - Joueuse.IMMERSION_NAGE, -3.0))
	_joueuse.reset_physics_interpolation()
	suite.set_process(false)
	suite.interpolation = false
	await _vivre(0.2)
	suite.replacer()
	await _vivre(3.0, Vector2(0.6, 0.0), func() -> void: suite.avancer(1.0 / 60.0))
	verifier(_joueuse.etat_eau == "nage", "elle nage")
	var base := _joueuse.global_position
	for k in suite.nombre():
		var p: Vector3 = suite.etats[k]["pos"]
		verifier(Vector2(p.x - base.x, p.z - base.z).length() < 1.6, "compagnon %d près d'elle" % k)
		verifier(p.y > Piscine.NIVEAU + 0.3, "compagnon %d au-dessus de l'eau (%.2f m)" % [k, p.y - Piscine.NIVEAU])
	suite.set_process(true)
	suite.interpolation = true
	_remettre()
