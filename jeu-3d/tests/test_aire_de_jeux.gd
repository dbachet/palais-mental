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


## « Jouer à chat » : il court, ralentit, on le touche ; elle peut rester le chat (« Je reste le chat ! ») ;
## sinon il compte et marche vers elle en riant, s'arrête à un bras d'elle et la touche de la main (jamais
## plus près, jamais en courant) ; la partie se finit bien, puis il propose cache-cache.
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
	verifier(e.derniere_phrase.contains("C'est toi le chat") and e.derniere_phrase.contains("Attrape-moi"), "« C'est toi le chat ! Attrape-moi ! »")
	# Elle lui court après (le joystick vers lui).
	var phases: Array[String] = ["fuit"]
	var m := {"pres": INF, "vite": 0.0, "avant": e.promeneur.position}
	var poursuivre := func() -> void:
		if _enfants.phase != phases[phases.size() - 1] and _enfants.phase != "":
			phases.append(_enfants.phase)
		var vers := e.promeneur.position - _plat(_joueuse.global_position)
		_joueuse.entree_simulee = vers.normalized() if _enfants.phase == "fuit" and vers.length() > 0.3 else Vector2.ZERO
		if _enfants.phase == "poursuit":
			m["pres"] = minf(m["pres"], vers.length())
			m["vite"] = maxf(m["vite"], e.promeneur.position.distance_to(m["avant"]) * 60.0)
		m["avant"] = e.promeneur.position
	await _vivre(25.0, Vector2.ZERO, poursuivre)
	verifier(phases.has("choix"), "elle l'a touché (%s)" % [phases])
	await _vivre(16.0, Vector2.ZERO, poursuivre)
	verifier(phases.has("compte") and phases.has("poursuit") and phases.has("fin"), "il compte, la poursuit, puis la partie se finit (%s)" % [phases])
	verifier(m["pres"] > EnfantsVillage.DISTANCE_AMICALE - 0.25, "il s'arrête à un bras d'elle (%.2f m)" % m["pres"])
	verifier(m["vite"] < EnfantsVillage.VITESSE_POURSUITE + 0.3, "il marche vers elle, sans courir (%.2f m/s)" % m["vite"])
	verifier(_enfants.jeu == "" and _enfants.parties_chat == 1, "une partie de chat finie (%d)" % _enfants.parties_chat)
	verifier(e.prochain_jeu == "cache", "la prochaine fois : cache-cache")
	verifier(e.phrases >= 4, "il a parlé pendant le jeu (%d phrases)" % e.phrases)
	# Elle choisit de rester le chat : il repart en riant.
	e.promeneur.placer(_enfants.carte.plus_proche_libre(_plat(_joueuse.global_position) + Vector2(1.0, 0.0)))
	_enfants.jouer(0, "chat")
	_enfants._attrape()
	verifier(_bouton() == "Je reste le chat !", "après « Touché ! » : « Je reste le chat ! » (%s)" % _bouton())
	_appuyer()
	verifier(_enfants.phase == "fuit" and e.derniere_phrase.contains("Attrape-moi"), "il repart : « Attrape-moi encore ! »")
	# Une partie où elle court trop vite : c'est quand même gagné.
	_enfants._attrape()
	await _vivre(EnfantsVillage.DUREE_CHOIX + 2.0)
	verifier(_enfants.phase == "poursuit", "il la poursuit (%s)" % _enfants.phase)
	_enfants.temps_phase = EnfantsVillage.DUREE_POURSUITE + 0.1
	await _vivre(0.1)
	verifier(e.derniere_phrase == "Tu cours trop vite ! Bravo !", "« Tu cours trop vite ! Bravo ! » (%s)" % e.derniere_phrase)
	await _vivre(2.0)
	verifier(_enfants.jeu == "" and _enfants.parties_chat == 2, "deux parties, aucune perdue")
	_remettre()


## « Jouer à cache-cache » : elle compte les yeux fermés (le voile, de 1 à 10) pendant qu'il marche à une
## vraie cachette ; au début, on ne le voit ni de ses yeux ni de la caméra ; il sort la tête de temps en
## temps ; elle le trouve (« Trouvé ! »), il se réjouit.
func test_jouer_a_cache_cache() -> void:
	await _preparer()
	var e := _enfants.enfants[1]
	_eloigner_enfants()
	await _poser_joueuse(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-1.0, 0.8)), _aire.centre + Vector2(3, 0))
	await get_tree().process_frame
	e.prochain_jeu = "cache"
	e.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(0.5, 1.6)))
	e.suivre_promeneur()
	var nombres: Array[int] = []
	_enfants.compte_joueuse.connect(func(n: int) -> void: nombres.append(n))
	var yeux := _enfants.yeux()
	verifier(_enfants.interagir(1) and _enfants.jeu == "cache", "il part se cacher")
	verifier(_principal.voile_compte != null and _principal.voile_compte.visible, "elle compte les yeux fermés (le voile)")
	await _jusqu_a_cache()
	verifier(_enfants.phase == "cache" and e.accroupi, "il est caché, assis par terre (%s)" % _enfants.phase)
	await _vivre(3.0)
	verifier(nombres.has(10) and nombres[nombres.size() - 1] == 0 and not _principal.voile_compte.visible,
			"elle a compté jusqu'à dix, puis ouvert les yeux (%s)" % [nombres])
	verifier(_enfants.carte.libre(e.promeneur.position), "dans un passage")
	var vus: Array = await _points_vus(e, yeux)
	verifier(vus.is_empty(), "on ne le voit pas d'où elle a compté (%d points vus : %s)" % [vus.size(), vus.slice(0, 3)])
	var ici := _enfants.carte.plus_proche_libre(e.promeneur.position + Vector2(1.0, 0.0), "sol", 1.6)
	await _vivre(EnfantsVillage.PERIODE_COUCOU + 0.5)
	verifier(_enfants.coucous >= 1, "il sort la tête de temps en temps (%d)" % _enfants.coucous)
	await _poser_joueuse(ici, e.promeneur.position)
	verifier(_bouton() == "Trouvé !", "près de lui : « Trouvé ! » (%s)" % _bouton())
	_appuyer()
	verifier(e.est_joyeux() and e.derniere_phrase == "Tu m'as trouvé ! Bravo !" and not e.accroupi, "il se réjouit")
	await _vivre(2.0)
	verifier(_enfants.jeu == "" and _enfants.parties_cache == 1 and e.mode in ["libre", "revient"], "partie finie, il rejoue librement")
	verifier(e.prochain_jeu == "cherche", "la prochaine fois : c'est elle qui se cache")
	await _vivre(25.0)
	verifier(e.mode == "libre" and _aire.sur_le_sol(e.promeneur.position, 2.5), "il est revenu sur l'aire (%s)" % e.mode)
	_remettre()


## Vit jusqu'à ce que l'enfant soit arrivé à sa cachette (au plus 25 s).
func _jusqu_a_cache() -> void:
	for k in 100:
		if _enfants.phase != "court":
			break
		await _vivre(0.25)
	# (La pose assise se fond en 0,2 s : on laisse passer quelques images.)
	await get_tree().create_timer(0.4).timeout


## Les points du corps de `e` (sommets skinnés, un sur dix) qu'on voit d'un des `yeux` (Cachettes).
func _points_vus(e: Enfant, yeux: Array[Vector3]) -> Array:
	var sq := e.personnage.squelette
	var poses := await _poses(sq)
	var cachettes := Cachettes.du_village(_village)
	var vus := []
	var sommets := _sommets(sq, poses)
	var haut := -INF
	for sommet: Array in sommets:
		haut = maxf(haut, (sommet[0] as Vector3).y - e.global_position.y)
	print("    %s caché : le haut de sa tête à %.2f m" % [e.nom, haut])
	for j in range(0, sommets.size(), 10):
		var p: Vector3 = sommets[j][0]
		for oeil in yeux:
			if not cachettes.cache(oeil, p):
				vus.append(p)
				break
	return vus


## Cache-cache : quelle que soit la cachette tirée, on ne le voit pas au début ; de plusieurs places de l'aire.
func test_il_se_cache_vraiment() -> void:
	await _preparer()
	_eloigner_enfants()
	var e := _enfants.enfants[2]
	var places := [Vector2(-1.0, 0.8), Vector2(2.0, -0.5), Vector2(-2.5, 2.0), Vector2(0.5, 3.0)]
	for k in places.size():
		# Elle est tournée vers lui, la caméra derrière elle (comme quand elle appuie sur le bouton).
		var ici := _enfants.carte.plus_proche_libre(_aire.centre + (places[k] as Vector2))
		var lui := _enfants.carte.plus_proche_libre(ici + Vector2(1.3, 0).rotated(k * 1.7))
		e.mode = "libre"
		e.promeneur.placer(lui)
		e.suivre_promeneur()
		await _poser_joueuse(ici, lui)
		_principal.camera.lacet = _joueuse.rotation.y + PI
		_principal.camera.placer_immediatement()
		await get_tree().process_frame
		var yeux := _enfants.yeux()
		verifier(_enfants.jouer(2, "cache"), "partie %d : il part se cacher" % k)
		await _jusqu_a_cache()
		verifier(_enfants.phase == "cache", "partie %d : caché (%s)" % [k, _enfants.phase])
		var vus: Array = await _points_vus(e, yeux)
		var prevu := Cachettes.du_village(_village).points_vus(e.promeneur.position, 0.02, EnfantsVillage.HAUT_CACHE, 0.26, yeux)
		print("    partie %d : caché en %s (prévu %d, %d points vus : %s)" % [k, e.promeneur.position, prevu, vus.size(), vus.slice(0, 4)])
		verifier(vus.is_empty(), "partie %d : on ne le voit pas (%d points vus)" % [k, vus.size()])
		_enfants._trouve()
		await _vivre(2.0)
	_remettre()


## Elle part loin pendant un jeu (40 m) : jamais de jeu cassé sans rien dire. À chat ou quand il est caché,
## il dit « On rejoue plus tard ? » et revient sur l'aire ; tout redevient normal. Quand il la cherche, elle
## a quitté l'aire : pareil.
func test_elle_part_loin() -> void:
	await _preparer()
	_eloigner_enfants()
	var e := _enfants.enfants[0]
	for quoi in ["cache", "chat", "cherche"]:
		await _poser_joueuse(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-1.0, 0.8)))
		e.mode = "libre"
		e.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(0.5, 1.6)))
		e.suivre_promeneur()
		verifier(_enfants.jouer(0, quoi), "%s : le jeu commence" % quoi)
		await _vivre(12.0 if quoi == "cache" else 1.0)
		# Elle s'en va loin, à l'autre bout du village.
		await _poser_joueuse(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-40.0, -13.0)))
		verifier(_plat(_joueuse.global_position).distance_to(_aire.centre) > 38.0, "%s : elle est à 40 m" % quoi)
		await _vivre(4.0)
		verifier(_enfants.jeu == "" and not e.accroupi, "%s : le jeu s'arrête (%s / %s)" % [quoi, _enfants.jeu, _enfants.phase])
		verifier(e.derniere_phrase == "On rejoue plus tard ?", "%s : « On rejoue plus tard ? » (%s)" % [quoi, e.derniere_phrase])
		verifier(_principal.voile_compte == null or not _principal.voile_compte.visible, "%s : plus de voile" % quoi)
		await _vivre(30.0)
		verifier(e.mode == "libre" and _aire.sur_le_sol(e.promeneur.position, 2.5), "%s : il est revenu sur l'aire (%s, %s)" % [quoi, e.mode, e.promeneur.position])
	verifier(_enfants.parties_arretees == 3, "trois parties arrêtées gentiment (%d)" % _enfants.parties_arretees)
	_remettre()


## « Je me cache ! » : il compte tout haut, tourné de l'autre côté ; elle part se cacher loin (derrière la
## Maison Ciel, à 15 m de l'aire) ; il fouille deux cachettes, puis vient la trouver par les
## passages : « Trouvée ! ». Et quand elle entre dans une maison, il le dit gentiment.
func test_il_la_cherche_et_la_trouve() -> void:
	await _preparer()
	_eloigner_enfants()
	var e := _enfants.enfants[3]
	await _poser_joueuse(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-1.0, 0.8)))
	e.prochain_jeu = "cherche"
	e.promeneur.placer(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(0.5, 1.6)))
	e.suivre_promeneur()
	verifier(_bouton() == "Je me cache !" or _bouton() == "", "le bouton propose « Je me cache ! » (%s)" % _bouton())
	verifier(_enfants.interagir(3) and _enfants.jeu == "cherche" and _enfants.phase == "compte_enfant", "il compte")
	# Elle court se cacher derrière la Maison Ciel (le chemin du village, par les passages).
	var cachette := _enfants.carte.plus_proche_libre(Vector2(10.2, 4.0))
	var chemin := _enfants.carte.chemin(_plat(_joueuse.global_position), cachette)
	verifier(not chemin.is_empty(), "un chemin vers sa cachette")
	var etat := {"k": 0, "phases": [], "pres": INF}
	var aller := func() -> void:
		var ph := _enfants.phase
		if ph != "" and (etat["phases"].is_empty() or etat["phases"][etat["phases"].size() - 1] != ph):
			etat["phases"].append(ph)
		var pj := _plat(_joueuse.global_position)
		if etat["k"] < chemin.size():
			if pj.distance_to(chemin[etat["k"]]) < 0.3:
				etat["k"] += 1
		_joueuse.entree_simulee = (chemin[etat["k"]] - pj).normalized() if etat["k"] < chemin.size() else Vector2.ZERO
	await _vivre(11.0, Vector2.ZERO, aller)
	verifier(e.phrases >= 10, "il a compté tout haut (%d phrases)" % e.phrases)
	verifier(_plat(_joueuse.global_position).distance_to(cachette) < 1.0, "elle est cachée (%s)" % _plat(_joueuse.global_position))
	await _vivre(60.0, Vector2.ZERO, func() -> void:
		var ph := _enfants.phase
		if ph != "" and (etat["phases"].is_empty() or etat["phases"][etat["phases"].size() - 1] != ph):
			etat["phases"].append(ph)
		etat["pres"] = minf(etat["pres"], e.promeneur.position.distance_to(_plat(_joueuse.global_position))))
	verifier(_enfants.fouilles >= 1, "il a fouillé des cachettes (%d)" % _enfants.fouilles)
	verifier(_enfants.trouvees == 1, "il l'a trouvée (%s, au plus près %.1f m)" % [etat["phases"], etat["pres"]])
	verifier(etat["phases"].has("cherche") and etat["phases"].has("vient"), "il cherche, puis vient (%s)" % [etat["phases"]])
	verifier(e.derniere_phrase.begins_with("Trouvée !"), "« Trouvée ! » (%s)" % e.derniere_phrase)
	verifier(_enfants.jeu == "" and _enfants.parties_cherche == 1, "partie finie")
	await _vivre(40.0)
	verifier(e.mode == "libre" and _aire.sur_le_sol(e.promeneur.position, 2.5), "il est revenu sur l'aire (%s)" % e.mode)
	# Elle entre dans une maison pendant qu'il cherche : il le dit gentiment, rien ne reste cassé.
	_enfants.jouer(3, "cherche")
	await _vivre(12.0)
	_enfants.arreter_jeu()
	verifier(_enfants.jeu == "" and e.derniere_phrase == "On rejoue plus tard ?", "« On rejoue plus tard ? »")
	_remettre()


## Les jambes bougent toujours (retours iPad : « la fille ne bouge pas les jambes ») : chaque fois qu'un
## enfant se déplace (promenade, chat, cache-cache, il cherche, il revient, il rentre le soir), il marche
## ou court, avec un rythme d'animation qui suit sa vitesse, et il regarde où il va.
func test_les_enfants_bougent_les_jambes() -> void:
	await _preparer()
	var fautes := {"glisse": 0, "dos": 0}
	var vus := {"marche": 0, "course": 0}
	# (Sa vitesse sur un quart de seconde : un petit pas de côté d'une image n'est pas une marche.)
	var traces: Array = []
	for e in _enfants.enfants:
		traces.append([])
	var exemple := {"texte": ""}
	var verif := func() -> void:
		for i in _enfants.enfants.size():
			var e := _enfants.enfants[i]
			var p := e.promeneur.position
			var trace: Array = traces[i]
			trace.append(p)
			if trace.size() > 16:
				trace.pop_front()
			if trace.size() < 16 or e.mode in ["poste", "maison"] or e.accroupi:
				continue
			var dir: Vector2 = p - (trace[0] as Vector2)
			var v := dir.length() / 0.25
			var saut := false
			for k in range(1, trace.size()):
				saut = saut or (trace[k] as Vector2).distance_to(trace[k - 1]) > 0.3
			if saut:
				continue
			if v > 0.35:
				var etat := e.personnage.etat()
				var anim := e.personnage.animation_jouee()
				if not (etat in ["marche", "course"] and anim in ["Walk", "Jog_Fwd"] and e.personnage.lecteur.speed_scale > 0.2 and e.vitesse_animee > 0.2):
					fautes["glisse"] += 1
					if exemple["texte"] == "":
						exemple["texte"] = "%s %s à %.2f m/s : %s %s ×%.2f (vue %.2f, promeneur %s %.2f, t %.1f)" % [e.nom, e.mode, v, etat, anim,
								e.personnage.lecteur.speed_scale, e.vitesse_vue, e.promeneur.etat, e.promeneur.vitesse, e.temps_mode]
				else:
					vus[etat] += 1
				if v > 0.6 and absf(angle_difference(e.rotation.y, atan2(dir.x, dir.y))) > 1.2:
					fautes["dos"] += 1
	# Une minute de promenade et de jeux sur l'aire, elle au milieu.
	await _poser_joueuse(_enfants.carte.plus_proche_libre(_aire.centre + Vector2(-1.0, 0.8)))
	await _vivre(30.0, Vector2.ZERO, verif)
	# Chat (elle le poursuit), après un coucou (le geste ne fige plus les jambes).
	var e0 := _enfants.enfants[0]
	e0.saluer()
	_enfants.jouer(0, "chat")
	await _vivre(12.0, Vector2.ZERO, func() -> void:
		var vers := e0.promeneur.position - _plat(_joueuse.global_position)
		_joueuse.entree_simulee = vers.normalized() * 0.6 if _enfants.phase == "fuit" and vers.length() > 0.3 else Vector2.ZERO
		verif.call())
	_enfants._attrape()
	await _vivre(14.0, Vector2(0.15, 0.0), verif)
	# Cache-cache : il court à sa cachette, puis revient.
	await _vivre(3.0)
	var e1 := _enfants.enfants[1]
	if e1.mode == "libre":
		_enfants.jouer(1, "cache")
		await _vivre(15.0, Vector2.ZERO, verif)
		_enfants._trouve()
		await _vivre(20.0, Vector2.ZERO, verif)
	# Il la cherche.
	await _vivre(3.0)
	var e2 := _enfants.enfants[2]
	if e2.mode == "libre" and _enfants.jeu == "":
		_enfants.jouer(2, "cherche")
		await _vivre(30.0, Vector2.ZERO, verif)
	# Le soir, ils rentrent à pied.
	_principal.basculer_nuit()
	await _vivre(20.0, Vector2.ZERO, verif)
	print("    pas : %d en marchant, %d en courant" % [vus["marche"], vus["course"]])
	verifier(fautes["glisse"] == 0, "jamais un enfant qui glisse sans bouger les jambes (%d : %s)" % [fautes["glisse"], exemple["texte"]])
	verifier(fautes["dos"] * 200 <= vus["marche"] + vus["course"], "il regarde où il va (%d fois de dos)" % fautes["dos"])
	verifier(vus["marche"] > 100 and vus["course"] > 30, "ils marchent et ils courent (%s)" % [vus])
	_principal.basculer_nuit()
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


# ---------------------------------------------------------------------------------------
# Retours iPad : « bug jambes sur toboggan »
# ---------------------------------------------------------------------------------------

## Les poses globales des os, telles qu'affichées (après ModificateurChibi et PoseAssise).
func _poses(sq: Skeleton3D) -> Array:
	var poses := []
	sq.skeleton_updated.connect(func() -> void:
		if poses.is_empty():
			for i in sq.get_bone_count():
				poses.append(sq.get_bone_global_pose(i)), CONNECT_ONE_SHOT)
	for k in 30:
		if not poses.is_empty():
			break
		await get_tree().process_frame
	return poses


## Les sommets skinnés (un sur deux) des pièces visibles, repère du monde : [position, nom de l'os principal].
func _sommets(sq: Skeleton3D, poses: Array) -> Array:
	var liste := []
	for mi in sq.get_children():
		if not mi is MeshInstance3D or not mi.visible or mi.mesh == null or mi.skin == null:
			continue
		var skin: Skin = mi.skin
		var os_de := PackedInt32Array()
		for i in skin.get_bind_count():
			var o := skin.get_bind_bone(i)
			os_de.append(o if o != -1 else sq.find_bone(skin.get_bind_name(i)))
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null or v.is_empty():
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var n := bo.size() / v.size()
			for j in range(0, v.size(), 2):
				var p := Vector3.ZERO
				var os_principal := -1
				var poids_max := 0.0
				for q in n:
					var poids := w[j * n + q]
					if poids <= 0.0:
						continue
					var lien := bo[j * n + q]
					p += poids * ((poses[os_de[lien]] as Transform3D) * skin.get_bind_pose(lien) * v[j])
					if poids > poids_max:
						poids_max = poids
						os_principal = os_de[lien]
				liste.append([sq.global_transform * p, sq.get_bone_name(os_principal) if os_principal >= 0 else ""])
	return liste


## Le dessus du fond de la glissière à la verticale de `x` (repère de l'aire) ; NAN hors de la glissière.
func _dessus_glissiere(x: float) -> float:
	var profil: PackedVector3Array = _aire._profil
	for k in range(1, profil.size()):
		var a := profil[k - 1]
		var b := profil[k]
		if x <= a.x and x >= b.x:
			return lerpf(a.y, b.y, (a.x - x) / maxf(a.x - b.x, 0.0001))
	return NAN


## Ce qui passe dans la glissière pour `qui` posé sur le toboggan : { pire (m, négatif : dans le fond),
## os, rebords (sommets dans un rebord) }.
func _dans_la_glissiere(sq: Skeleton3D) -> Dictionary:
	var poses := await _poses(sq)
	var r := {"pire": INF, "os": "", "rebords": 0, "jambes_dessus": INF}
	if poses.size() != sq.get_bone_count():
		return r
	var k := _aire.indice("toboggan")
	var cz := float((_aire.postes[k]["tour"] as Vector3).z)
	for sommet: Array in _sommets(sq, poses):
		var p := _aire.to_local(sommet[0])
		var dessus := _dessus_glissiere(p.x)
		if is_nan(dessus):
			continue
		var dz := absf(p.z - cz)
		var h := p.y - dessus
		if dz < AireDeJeux.LARGEUR_TOBOGGAN * 0.5 and h > -0.06 and h < r["pire"]:
			r["pire"] = h
			r["os"] = sommet[1]
		if dz >= AireDeJeux.LARGEUR_TOBOGGAN * 0.5 - 0.005 and dz < AireDeJeux.LARGEUR_TOBOGGAN * 0.5 + 0.05 and h > -0.05 and h < 0.115:
			r["rebords"] += 1
		var nom: String = sommet[1]
		if dz < AireDeJeux.LARGEUR_TOBOGGAN * 0.5 and (nom.begins_with("calf") or nom.begins_with("foot") or nom.begins_with("ball")):
			r["jambes_dessus"] = minf(r["jambes_dessus"], h)
	return r


## Glisse `qui` jusqu'à `l` m le long de la glissière (ou jusqu'à l'état `etat_voulu`), puis mesure.
func _glisser_jusqu_a(k: int, l: float, etat_voulu := "glisse") -> void:
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in 1200:
		var poste: Dictionary = _aire.postes[k]
		if poste["etat"] == etat_voulu and (etat_voulu != "glisse" or float(poste["s"]) >= l):
			break
		_aire.avancer(pas)


## « Glisser » : assise jambes tendues le long de la glissière, rien ne passe dans le fond ni dans les
## rebords, en haut, dans la pente, dans la courbe du bas et au bout plat ; pareil pour un enfant.
func test_glisser_jambes_hors_de_la_glissiere() -> void:
	await _preparer()
	_eloigner_enfants()
	var k := _aire.indice("toboggan")
	var a := _plat(_aire.acces(k))
	await _poser_joueuse(a, _plat(_aire.postes[k]["tour"]))
	_appuyer()
	var modele := _joueuse.get_node("Modele") as ModelePersonnage
	var sq := modele.personnage.squelette
	_glisser_jusqu_a(k, 0.0, "assis_haut")
	_aire.avancer(1.0 / 60.0)
	await get_tree().create_timer(0.3).timeout
	var lieux := [["en haut", -1.0]]
	for l: float in [0.4, 1.0, 1.6, 2.1, 2.5, 2.8, 3.2]:
		lieux.append(["à %.1f m" % l, l])
	for lieu: Array in lieux:
		if float(lieu[1]) >= 0.0:
			_glisser_jusqu_a(k, float(lieu[1]))
		var r: Dictionary = await _dans_la_glissiere(sq)
		print("    elle %s : %.3f m (%s), jambes %.3f m, rebords %d" % [lieu[0], r["pire"], r["os"], r["jambes_dessus"], r["rebords"]])
		verifier(r["pire"] > -0.004, "elle %s : rien dans le fond de la glissière (%.3f m, %s)" % [lieu[0], r["pire"], r["os"]])
		verifier(r["rebords"] == 0, "elle %s : rien dans les rebords (%d)" % [lieu[0], r["rebords"]])
		verifier(float(r["jambes_dessus"]) < 0.12, "elle %s : les jambes posées sur la glissière (%.3f m)" % [lieu[0], r["jambes_dessus"]])
	_glisser_jusqu_a(k, 0.0, "")
	verifier(_aire.poste_joueuse == -1 and _aire.glissades == 1, "elle est arrivée en bas")
	# Un enfant glisse aussi, les jambes tendues sur la glissière.
	var e := _enfants.enfants[1]
	e.mode = "poste"
	e.poste = k
	verifier(_aire.monter(k, e), "un enfant monte sur le toboggan")
	for l: float in [-1.0, 1.0, 2.5]:
		if l < 0.0:
			_glisser_jusqu_a(k, 0.0, "assis_haut")
			_aire.avancer(1.0 / 60.0)
			await get_tree().create_timer(0.3).timeout
		else:
			_glisser_jusqu_a(k, l)
		var r: Dictionary = await _dans_la_glissiere(e.personnage.squelette)
		print("    %s à %.1f m : %.3f m (%s), jambes %.3f m" % [e.nom, l, r["pire"], r["os"], r["jambes_dessus"]])
		verifier(r["pire"] > -0.004 and r["rebords"] == 0, "%s à %.1f m : rien dans la glissière (%.3f m, %s)" % [e.nom, l, r["pire"], r["os"]])
		verifier(float(r["jambes_dessus"]) < 0.12, "%s à %.1f m : les jambes sur la glissière" % [e.nom, l])
	_glisser_jusqu_a(k, 0.0, "")
	_remettre()
