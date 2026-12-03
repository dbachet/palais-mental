extends "res://tests/cas_de_test.gd"
## L'aire de jeux et les enfants du village (lot 9 de la feuille de route 2, demande de l'enfant :
## « enfants (balançoire, toboggan) ») : l'aire est au bout d'un chemin, sur un sol souple ; « Se
## balancer » l'assied sur une balançoire (le bouton ou le joystick la fait descendre) ; « Glisser » la
## fait monter, glisser jusqu'en bas et se relever, sans traverser la glissière ; les enfants restent dans
## les passages, prennent les jeux à tour de rôle sans jamais prendre le sien ni la gêner ; « Jouer à
## chat » et « Jouer à cache-cache » se finissent toujours bien ; la nuit, ils rentrent chez eux (les
## compagnons et les animaux, eux, continuent) ; chaque enfant reste léger.

const JOUR := "2026-12-03"

var _dossier := ""
var _principal: Node
var _joueuse: Joueuse
var _village: Village
var _aire: AireDeJeux
var _enfants: EnfantsVillage
var _animaux: AnimauxVillage
var _cycle: CycleJour


func _init() -> void:
	_dossier = "user://tests_aire/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _preparer(compagnons: Array = [], fichier := "") -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(fichier if fichier != "" else _dossier + "sauvegarde_%d.json" % randi())
	if not compagnons.is_empty():
		Sauvegarde.garder_compagnons({"debloques": compagnons, "choisis": compagnons, "couleurs": {}, "noms": {}})
	_principal = await charger_principal()
	_principal.duree_fondu = 0.0
	_joueuse = _principal.get_node("Joueuse")
	var camera: CameraSuivi = _principal.get_node("CameraSuivi")
	camera.recentrage_auto = false
	camera.lacet = 0.0  # le joystick (x, y) pousse alors vers (x, 0, y) dans le monde
	_joueuse.simulation = true
	_village = _principal.village
	_aire = _village.aire
	_enfants = _village.enfants
	_animaux = _village.animaux
	_cycle = _village.cycle
	# Tout n'avance que quand le test le demande.
	_aire.set_physics_process(false)
	_enfants.set_process(false)
	_animaux.set_process(false)
	_cycle.set_process(false)
	if _village.monstres:
		_village.monstres.set_process(false)


func _remettre() -> void:
	get_tree().paused = false
	Sons.arreter()
	Compagnon.regler_lueur(0.0)
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _poser_joueuse(p: Vector2, regard := Vector2.INF) -> void:
	_joueuse.global_position = Vector3(p.x, 0.1, p.y)
	if regard != Vector2.INF:
		_joueuse.rotation.y = atan2(regard.x - p.x, regard.y - p.y)
	_joueuse.velocity = Vector3.ZERO
	_joueuse.entree_simulee = Vector2.ZERO
	_joueuse.reset_physics_interpolation()
	await simuler(_joueuse, 0.3)


## `secondes` de vie (pas de 1/60 s) : la joueuse avance avec `entree`, l'aire, les enfants, les animaux
## et le cycle avancent ; `chaque` est appelé après chaque pas (il peut changer l'entrée).
func _vivre(secondes: float, entree := Vector2.ZERO, chaque: Callable = Callable()) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	_joueuse.entree_simulee = entree
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		_aire.avancer(pas)
		_enfants.avancer(pas)
		_animaux.avancer(pas)
		_cycle.avancer(pas)
		if chaque.is_valid():
			chaque.call()
	_joueuse.entree_simulee = Vector2.ZERO


func _bouton() -> String:
	_principal._mettre_a_jour_boutons(true)
	return _principal.bouton_action.text if _principal.bouton_action.visible else ""


func _appuyer() -> void:
	_principal._mettre_a_jour_boutons(true)
	_principal.bouton_action.pressed.emit()


func _plat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Les enfants loin de l'aire (ils ne viennent pas se mettre entre elle et un jeu).
func _eloigner_enfants() -> void:
	for e in _enfants.enfants:
		_enfants._renoncer(e)
		e.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-3.5, 3.6)))
		e.envie = 999.0
		e.suivre_promeneur()


# ---------------------------------------------------------------------------------------

## L'aire est dans le village : deux balançoires, un toboggan, un tape-cul ; un sol souple sans herbe ;
## un chemin libre depuis la place ; on peut atteindre chaque jeu à pied.
func test_l_aire_est_dans_le_village() -> void:
	await _preparer()
	verifier(_aire != null and _enfants != null, "l'aire et les enfants sont construits")
	var types := {}
	for poste in _aire.postes:
		types[poste["type"]] = int(types.get(poste["type"], 0)) + 1
	verifier(types.get("balancoire", 0) == 2 and types.get("toboggan", 0) == 1 and types.get("tape_cul", 0) == 1,
			"deux balançoires, un toboggan, un tape-cul (%s)" % types)
	verifier(_aire.zone.has_point(_aire.centre) and absf(_aire.centre.x) < 28.0 and absf(_aire.centre.y) < 28.0,
			"l'aire est dans le village (%s)" % _aire.centre)
	verifier_proche(_village.hauteur_sol(_aire.centre), 0.02, 0.01, "le sol souple est à plat")
	var carte := _enfants.carte
	var chemin: Array[Vector2] = [Vector2(0, 5.2), Vector2(8.0, 4.6), Vector2(8.0, 11.0), Vector2(15.4, 16.4), _aire.centre + Vector2(0, 0.8)]
	for i in chemin.size() - 1:
		verifier(carte.ligne_libre(chemin[i], chemin[i + 1]), "chemin libre de %s à %s" % [chemin[i], chemin[i + 1]])
	for k in _aire.postes.size():
		var a := _plat(_aire.acces(k))
		verifier(carte.libre(a), "%s : son accès est libre (%s)" % [_aire.postes[k]["id"], a])
		verifier(_aire.sur_le_sol(a, 0.6), "%s : son accès est sur l'aire" % _aire.postes[k]["id"])
	for z in _aire.zones_interdites:
		var c: Vector2 = z.get("centre", Vector2.INF) if z.has("centre") else Vector2.INF
		if c != Vector2.INF:
			verifier(not carte.libre(c), "les enfants ne traversent pas les jeux (%s)" % c)
	verifier(_village.find_children("AireDeJeux", "", true, false).size() == 1, "une seule aire")
	_remettre()


## « Se balancer » : elle s'assied, la balançoire prend de l'élan ; « Descendre » la ralentit et la pose
## debout ; le joystick fait de même ; figer le monde la libère tout de suite.
func test_se_balancer_et_descendre() -> void:
	await _preparer()
	_eloigner_enfants()
	var k := _aire.indice("balancoire:0")
	var a := _plat(_aire.acces(k))
	var s: Vector3 = _aire.postes[k]["sol"]
	await _poser_joueuse(a, _plat(s))
	verifier(_bouton() == "Se balancer", "devant la balançoire : « Se balancer » (%s)" % _bouton())
	_appuyer()
	verifier(_aire.poste_joueuse >= 0 and _joueuse.occupee, "elle monte")
	verifier(_aire.postes[_aire.poste_joueuse]["type"] == "balancoire", "sur une balançoire")
	k = _aire.poste_joueuse
	# (Les lambdas de GDScript copient les variables locales : les mesures vont dans un dictionnaire.)
	var m := {"amplitude": 0.0}
	await _vivre(6.0, Vector2.ZERO, func() -> void: m["amplitude"] = maxf(m["amplitude"], absf(float(_aire.postes[k]["angle"]))))
	verifier(_aire.postes[k]["etat"] == "balance", "elle se balance (%s)" % _aire.postes[k]["etat"])
	verifier(m["amplitude"] > 0.35, "la balançoire prend de l'élan (%.2f rad)" % m["amplitude"])
	var modele := _joueuse.get_node("Modele") as Node3D
	verifier(modele.global_position.y > 0.05, "assise au-dessus du sol (%.2f m)" % modele.global_position.y)
	verifier(_bouton() == "Descendre", "le bouton propose « Descendre » (%s)" % _bouton())
	_appuyer()
	await _vivre(3.0)
	verifier(_aire.poste_joueuse == -1 and not _joueuse.occupee, "elle est descendue")
	verifier(_plat(_joueuse.global_position).distance_to(a) < 0.3, "debout devant la balançoire")
	verifier(modele.transform.is_equal_approx(Transform3D.IDENTITY), "son modèle est revenu à sa place")
	verifier(_aire.libre(k), "la balançoire est libre")
	# Au joystick.
	_aire.utiliser(k)
	await _vivre(3.0)
	verifier(_aire.postes[k]["etat"] == "balance", "remontée")
	await _vivre(0.3, Vector2(0, 1))
	verifier(_aire.postes[k]["etat"] in ["ralentit", ""], "le joystick la fait ralentir (%s)" % _aire.postes[k]["etat"])
	await _vivre(3.0)
	verifier(_aire.poste_joueuse == -1 and not _joueuse.occupee, "puis elle descend")
	await _vivre(1.0, Vector2(0, 1))
	verifier(_plat(_joueuse.global_position).distance_to(a) > 0.5, "et elle repart à pied")
	# Le monde figé (une fenêtre, une maison) : libérée tout de suite.
	await _poser_joueuse(a, _plat(s))
	_aire.utiliser(k)
	await _vivre(1.0)
	_principal.figer(true)
	verifier(_aire.poste_joueuse == -1 and not _joueuse.occupee and _aire.libre(k), "figer : libérée tout de suite")
	_principal.figer(false)
	verifier(_aire.balancements == 3, "trois fois sur la balançoire (%d)" % _aire.balancements)
	_remettre()


## « Glisser » : elle monte l'échelle, glisse tout le long (toujours au-dessus de la glissière), se relève
## au pied, sur le sol ; pas de bouton pendant la glissade ; les enfants tout près se réjouissent.
func test_glisser_du_haut_en_bas() -> void:
	await _preparer()
	_eloigner_enfants()
	var k := _aire.indice("toboggan")
	var a := _plat(_aire.acces(k))
	var tour: Vector3 = _aire.postes[k]["tour"]
	await _poser_joueuse(a, _plat(tour))
	verifier(_bouton() == "Glisser", "au pied de l'échelle : « Glisser » (%s)" % _bouton())
	_appuyer()
	verifier(_aire.poste_joueuse == k and _joueuse.occupee, "elle monte")
	var etats: Array[String] = []
	var fautes := {"dessous": 0, "bouton": 0, "recul": 0}
	var m := {"plus_haut": 0.0, "s_avant": 0.0}
	var modele := _joueuse.get_node("Modele") as Node3D
	var personnage := (modele as ModelePersonnage).personnage
	var verif := func() -> void:
		var poste: Dictionary = _aire.postes[k]
		var etat: String = poste["etat"]
		if etat != "" and (etats.is_empty() or etats[etats.size() - 1] != etat):
			etats.append(etat)
		m["plus_haut"] = maxf(m["plus_haut"], modele.global_position.y)
		if etat == "glisse":
			var s := float(poste["s"])
			if s < m["s_avant"] - 0.001:
				fautes["recul"] += 1
			m["s_avant"] = s
			# Les hanches (le bas du bassin assis) jamais sous le fond de la glissière.
			var fond: Vector3 = _aire.to_global(_aire.point_glissiere(s)[0])
			var dessous := personnage.epaisseur_dessous() if personnage else 0.0
			var hanches := modele.global_transform * Vector3(0, AireDeJeux.FESSES - dessous, -(AireDeJeux.AVANCE_ASSISE - 0.04))
			if hanches.y < fond.y - 0.03:
				fautes["dessous"] += 1
		if etat in ["glisse", "monte"] and not _aire.cible_proche(_joueuse.global_position).is_empty():
			fautes["bouton"] += 1
	await _vivre(8.0, Vector2.ZERO, verif)
	verifier(etats == ["monte", "assis_haut", "glisse", "fin"], "monter, s'asseoir, glisser, se relever (%s)" % [etats])
	verifier(m["plus_haut"] > AireDeJeux.PLATEFORME - 0.1, "elle est montée en haut (%.2f m)" % m["plus_haut"])
	verifier(fautes["dessous"] == 0, "jamais sous la glissière (%d)" % fautes["dessous"])
	verifier(fautes["recul"] == 0, "elle glisse toujours vers le bas (%d)" % fautes["recul"])
	verifier(fautes["bouton"] == 0, "pas de bouton pendant la glissade (%d)" % fautes["bouton"])
	verifier(_aire.poste_joueuse == -1 and not _joueuse.occupee and _aire.glissades == 1, "elle est arrivée, libre")
	var sortie: Vector3 = _aire.to_global(_aire.postes[k]["sortie"])
	verifier(_plat(_joueuse.global_position).distance_to(_plat(sortie)) < 0.3, "debout au pied du toboggan")
	await simuler(_joueuse, 0.5)
	verifier(_joueuse.is_on_floor() and absf(_joueuse.global_position.y - _village.hauteur_sol(_plat(sortie))) < 0.12,
			"sur le sol (%.2f m)" % _joueuse.global_position.y)
	# Un enfant tout près : il se réjouit et dit bravo.
	var e := _enfants.enfants[0]
	e.promeneur.placer(_enfants.carte.plus_proche_libre(_plat(sortie) + Vector2(-2.0, 0.6)))
	e.suivre_promeneur()
	await _poser_joueuse(a, _plat(tour))
	_aire.utiliser(k)
	await _vivre(7.0)
	verifier(_aire.glissades == 2 and _enfants.applaudissements >= 1, "une glissade applaudie (%d)" % _enfants.applaudissements)
	verifier(_enfants.enfants.any(func(x: Enfant) -> bool: return x.derniere_phrase in EnfantsVillage.BRAVOS),
			"« Bravo ! » ou « Youpi ! »")
	_remettre()


## Chaque enfant : le personnage du jeu avec sa tenue, peu d'appels de dessin, pas trop de triangles,
## aucune ombre portée, les maillages partagés ; figé au loin, caché très loin.
func test_chaque_enfant_est_leger() -> void:
	await _preparer()
	verifier(_enfants.enfants.size() >= 3 and _enfants.enfants.size() <= 4, "3 ou 4 enfants (%d)" % _enfants.enfants.size())
	var garcons := 0
	var coiffures := {}
	var maillages := {}
	for e in _enfants.enfants:
		verifier(e.personnage != null, "%s : son personnage est assemblé" % e.nom)
		if e.personnage == null:
			continue
		if e.garcon:
			garcons += 1
		coiffures[e.personnage.coiffure] = true
		var surfaces := 0
		var triangles := 0
		for n in e.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not mi.visible or mi.mesh == null:
				continue
			verifier(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s : pas d'ombre portée (%s)" % [e.nom, mi.name])
			maillages[mi.mesh] = int(maillages.get(mi.mesh, 0)) + 1
			surfaces += mi.mesh.get_surface_count()
			for s in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(s)
				var ind = arrays[Mesh.ARRAY_INDEX]
				if ind is PackedInt32Array and (ind as PackedInt32Array).size() > 0:
					triangles += (ind as PackedInt32Array).size() / 3
				else:
					triangles += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		verifier(surfaces >= 3 and surfaces <= 7, "%s : %d appels de dessin (7 au plus)" % [e.nom, surfaces])
		verifier(triangles <= 24000, "%s : %d triangles (24 000 au plus)" % [e.nom, triangles])
		verifier(e.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s : aucun corps physique" % e.nom)
	verifier(garcons >= 1 and garcons < _enfants.enfants.size(), "des filles et des garçons (%d garçons)" % garcons)
	verifier(coiffures.size() >= 3, "des coiffures différentes (%s)" % [coiffures.keys()])
	var partages := 0
	for m in maillages:
		if int(maillages[m]) > 1:
			partages += 1
	verifier(partages >= 1, "les maillages des pièces sont partagés entre eux (%d)" % partages)
	var e0 := _enfants.enfants[0]
	e0.regler_detail(Enfant.DISTANCE_ANIMEE + 2.0)
	verifier(e0.lointain and not e0.personnage.lecteur.active and e0.visible, "au loin : figé, toujours dessiné")
	e0.regler_detail(Enfant.DISTANCE_MAX + 2.0)
	verifier(not e0.visible, "très loin : plus dessiné")
	e0.regler_detail(4.0)
	verifier(not e0.lointain and e0.personnage.lecteur.active and e0.visible, "de près : animé")
	_remettre()


## Deux minutes de vie, elle sur une balançoire puis debout sur l'aire : chaque enfant libre reste dans
## les passages (jamais à travers un jeu, un arbre, une maison), sur l'aire ou tout près ; ils prennent des
## jeux, jamais le sien, jamais à deux sur une même place ; ils ne viennent jamais sur elle.
func test_les_enfants_jouent_sans_la_gener() -> void:
	await _preparer()
	var k := _aire.indice("balancoire:1")
	await _poser_joueuse(_plat(_aire.acces(k)), _plat(_aire.postes[k]["sol"]))
	_aire.utiliser(k)
	var fautes := {"passage": 0, "loin": 0, "sien": 0, "double": 0, "sur_elle": 0, "saut": 0}
	var avant: Array[Vector2] = []
	var modes: Array[String] = []
	for e in _enfants.enfants:
		avant.append(e.promeneur.position)
		modes.append(e.mode)
	var tours_vus := {}
	var verif := func() -> void:
		var pj := _plat(_joueuse.global_position)
		var places := {}
		for i in _enfants.enfants.size():
			var e := _enfants.enfants[i]
			var p := e.promeneur.position
			if p.distance_to(avant[i]) > 0.15 and e.mode == "libre" and modes[i] == "libre":
				fautes["saut"] += 1
			avant[i] = p
			modes[i] = e.mode
			if e.mode == "libre":
				if not _enfants.carte.libre(p):
					fautes["passage"] += 1
				if not _aire.sur_le_sol(p, 3.0):
					fautes["loin"] += 1
				if p.distance_to(pj) < 0.4:
					fautes["sur_elle"] += 1
			elif e.mode == "poste":
				tours_vus[_aire.postes[e.poste]["id"]] = true
				var cle := "%d:%s" % [e.poste, e.second]
				if places.has(cle):
					fautes["double"] += 1
				places[cle] = true
			var pk := _aire.occupe_par(e)
			if pk >= 0 and pk == _aire.poste_joueuse and _aire.postes[pk]["type"] != "tape_cul":
				fautes["sien"] += 1
	await _vivre(60.0, Vector2.ZERO, verif)
	verifier(_aire.postes[k]["occupant"] == _joueuse, "elle est toujours sur sa balançoire")
	_aire.terminer()
	await _vivre(60.0, Vector2.ZERO, verif)
	for f in fautes:
		verifier(fautes[f] == 0, "%s : %d fois" % [f, fautes[f]])
	verifier(_enfants.tours >= 2, "ils prennent les jeux chacun leur tour (%d tours : %s)" % [_enfants.tours, tours_vus.keys()])
	_remettre()


## « Jouer à chat » : il court, ralentit, on le touche ; il compte, la poursuit et la touche à son tour ;
## la partie se finit bien, puis il propose cache-cache.
func test_jouer_a_chat() -> void:
	await _preparer()
	var e := _enfants.enfants[0]
	for x in _enfants.enfants:
		if x != e:
			x.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-3.5, 3.6)))
			x.envie = 999.0
	e.prochain_jeu = "chat"
	e.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(0.5, 1.6)))
	e.suivre_promeneur()
	var ici := _enfants.carte.plus_proche_libre(e.promeneur.position + Vector2(-1.0, 0.0))
	await _poser_joueuse(ici, e.promeneur.position)
	verifier(_bouton() == "Jouer à chat", "près de lui : « Jouer à chat » (%s)" % _bouton())
	_appuyer()
	verifier(_enfants.jeu == "chat" and _enfants.phase == "fuit", "c'est elle le chat, il se sauve")
	# Elle lui court après (le joystick vers lui).
	var phases: Array[String] = ["fuit"]
	var poursuivre := func() -> void:
		if _enfants.phase != phases[phases.size() - 1] and _enfants.phase != "":
			phases.append(_enfants.phase)
		var vers := e.promeneur.position - _plat(_joueuse.global_position)
		_joueuse.entree_simulee = vers.normalized() if _enfants.phase == "fuit" and vers.length() > 0.3 else Vector2.ZERO
	await _vivre(25.0, Vector2.ZERO, poursuivre)
	verifier(phases.has("compte"), "elle l'a touché : il compte (%s)" % [phases])
	await _vivre(16.0, Vector2.ZERO, poursuivre)
	verifier(phases.has("poursuit") and phases.has("fin"), "il la poursuit, puis la partie se finit (%s)" % [phases])
	verifier(_enfants.jeu == "" and _enfants.parties_chat == 1, "une partie de chat finie (%d)" % _enfants.parties_chat)
	verifier(e.prochain_jeu == "cache", "la prochaine fois : cache-cache")
	verifier(e.phrases >= 3, "il a parlé pendant le jeu (%d phrases)" % e.phrases)
	# Une seconde partie où elle court trop vite : c'est quand même gagné.
	_enfants.jouer(0, "chat")
	_enfants._attrape()
	await _vivre(3.0)
	verifier(_enfants.phase == "poursuit", "il la poursuit")
	_enfants.temps_phase = EnfantsVillage.DUREE_POURSUITE + 0.1
	await _vivre(2.0)
	verifier(e.derniere_phrase == "Tu cours trop vite ! Bravo !" or _enfants.parties_chat == 2, "« Tu cours trop vite ! Bravo ! »")
	await _vivre(1.0)
	verifier(_enfants.jeu == "" and _enfants.parties_chat == 2, "deux parties, aucune perdue")
	_remettre()


## « Jouer à cache-cache » : il court se cacher, elle le trouve (« Trouvé ! »), il se réjouit.
func test_jouer_a_cache_cache() -> void:
	await _preparer()
	var e := _enfants.enfants[1]
	await _poser_joueuse(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-1.0, 0.8)))
	e.prochain_jeu = "cache"
	e.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(0.5, 1.6)))
	e.suivre_promeneur()
	verifier(_enfants.interagir(1) and _enfants.jeu == "cache", "il part se cacher")
	await _vivre(20.0)
	verifier(_enfants.phase == "cache", "il est caché (%s)" % _enfants.phase)
	verifier(_enfants.carte.libre(e.promeneur.position), "dans un passage")
	var ici := _enfants.carte.plus_proche_libre(e.promeneur.position + Vector2(1.0, 0.0), "sol", 1.6)
	await _poser_joueuse(ici, e.promeneur.position)
	verifier(_bouton() == "Trouvé !", "près de lui : « Trouvé ! » (%s)" % _bouton())
	_appuyer()
	verifier(e.est_joyeux() and e.derniere_phrase == "Tu m'as trouvé ! Bravo !", "il se réjouit")
	await _vivre(2.0)
	verifier(_enfants.jeu == "" and _enfants.parties_cache == 1 and e.mode == "libre", "partie finie, il rejoue librement")
	_remettre()


## Le tape-cul : elle s'assied, un enfant vient en face ; elle descend, il descend aussi.
func test_tape_cul_avec_un_enfant() -> void:
	await _preparer()
	var k := _aire.indice("tape_cul")
	var axe: Vector3 = _aire.postes[k]["axe"]
	await _poser_joueuse(_plat(_aire.acces(k)), _plat(axe))
	verifier(_bouton() == "Faire du tape-cul", "« Faire du tape-cul » (%s)" % _bouton())
	_appuyer()
	var angles := {"min": INF, "max": -INF}
	await _vivre(14.0, Vector2.ZERO, func() -> void:
		var an := float(_aire.postes[k]["angle"])
		angles["min"] = minf(angles["min"], an)
		angles["max"] = maxf(angles["max"], an))
	var ami: Node3D = _aire.postes[k]["occupant2"]
	verifier(ami is Enfant, "un enfant est venu en face")
	verifier(angles["max"] - angles["min"] > 0.3, "ça monte et ça descend (%.2f rad)" % (angles["max"] - angles["min"]))
	_appuyer()
	verifier(_aire.poste_joueuse == -1 and not _joueuse.occupee, "« Descendre » : elle descend")
	await _vivre(2.0)
	verifier(_aire.postes[k]["occupant2"] == null and ami is Enfant and (ami as Enfant).mode == "libre", "il descend aussi")
	_remettre()


## La nuit : ils disent bonne nuit et rentrent chez eux par le chemin ; plus de bouton pour eux ; les
## compagnons brillent et suivent toujours, les animaux dorment ; au matin, ils reviennent sur l'aire.
func test_la_nuit_ils_rentrent_chez_eux() -> void:
	await _preparer(["fee", "lapin"])
	await _poser_joueuse(Vector2(-26, 26))
	_principal.basculer_nuit()
	verifier(not _enfants.presents, "la nuit : plus de jeux")
	verifier(_enfants.enfants.all(func(e: Enfant) -> bool: return e.mode == "rentre"), "ils rentrent")
	var hors := {"n": 0}
	await _vivre(80.0, Vector2.ZERO, func() -> void:
		for e in _enfants.enfants:
			if e.mode == "rentre" and not _enfants.carte.libre(e.promeneur.position):
				hors["n"] += 1)
	verifier(_enfants.enfants.all(func(e: Enfant) -> bool: return e.mode == "maison" and not e.visible),
			"tous chez eux (%s)" % [_enfants.enfants.map(func(e: Enfant) -> String: return e.mode)])
	verifier(hors["n"] == 0, "par les passages (%d)" % hors["n"])
	verifier(_enfants.cibles().is_empty() and _enfants.cible_proche(Vector3(_aire.centre.x, 0, _aire.centre.y)).is_empty(),
			"personne à qui proposer un jeu")
	verifier(_principal.compagnons.nombre() == 2 and Compagnon.lueur > 0.2, "les compagnons sont là et brillent (%d, %.2f)" % [_principal.compagnons.nombre(), Compagnon.lueur])
	verifier(_animaux.endormis() == _animaux.animaux.size(), "les animaux dorment")
	# Les jeux, eux, restent là : elle peut se balancer la nuit.
	var k := _aire.indice("balancoire:0")
	await _poser_joueuse(_plat(_aire.acces(k)), _plat(_aire.postes[k]["sol"]))
	verifier(_bouton() == "Se balancer", "la nuit, la balançoire marche (%s)" % _bouton())
	_principal.basculer_nuit()
	await _vivre(70.0)
	verifier(_enfants.presents and _enfants.enfants.all(func(e: Enfant) -> bool: return e.visible and e.mode in ["libre", "poste"]),
			"au matin, ils sont revenus (%s)" % [_enfants.enfants.map(func(e: Enfant) -> String: return e.mode)])
	verifier(_enfants.enfants.all(func(e: Enfant) -> bool: return _aire.sur_le_sol(e.promeneur.position, 3.0)), "sur l'aire")
	_remettre()


## Relancé la nuit : ils sont déjà chez eux, rien n'est dessiné.
func test_relance_la_nuit() -> void:
	var fichier := _dossier + "nuit.json"
	await _preparer([], fichier)
	_principal.basculer_nuit()
	Sauvegarde.enregistrer()
	_principal.queue_free()
	await get_tree().process_frame
	await _preparer([], fichier)
	verifier(_cycle.est_nuit() and not _enfants.presents, "la nuit tout de suite")
	verifier(_enfants.enfants.all(func(e: Enfant) -> bool: return e.mode == "maison" and not e.visible), "déjà chez eux")
	_principal.basculer_nuit()
	Sauvegarde.enregistrer()
	_remettre()
