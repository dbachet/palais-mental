extends "res://tests/cas_de_test.gd"
## Les animaux du village (lot 6 de la feuille de route 2, demande de l'enfant) : faits par code
## (ModelesAnimaux, Animal), peu coûteux, menés par un Promeneur sur une CartePassage. Ils restent hors
## des maisons, arbres, bancs, clôtures et de l'eau (les canards, eux, sur la mare), jamais loin de leur
## coin ni hors du village ; ils la regardent quand elle approche et ne la gênent jamais ; près d'eux,
## « Caresser le chat » (« Nourrir les canards ») les rend joyeux (cœurs, son doux) et ils la suivent ;
## la sauvegarde n'est pas touchée.

const JOUR := "2026-12-03"

var _dossier := ""
var _principal: Node
var _joueuse: Joueuse
var _village: Village
var _animaux: AnimauxVillage


func _init() -> void:
	_dossier = "user://tests_animaux/%d_%d/" % [Time.get_ticks_usec(), randi()]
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
	camera.lacet = 0.0  # le joystick (x, y) pousse alors vers (x, 0, y) dans le monde
	_joueuse.simulation = true
	_village = _principal.village
	_animaux = _village.animaux
	# Les animaux n'avancent que quand le test le demande (pas de temps réel).
	_animaux.set_process(false)


func _remettre() -> void:
	get_tree().paused = false
	Sons.arreter()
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


## `secondes` de vie du village (pas de 1/60 s, celui de la physique) : la joueuse avance avec `entree`, les animaux
## avancent, `chaque` est appelé après chaque pas.
func _vivre(secondes: float, entree := Vector2.ZERO, chaque: Callable = Callable()) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	_joueuse.entree_simulee = entree
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		_animaux.avancer(pas)
		if chaque.is_valid():
			chaque.call()
	_joueuse.entree_simulee = Vector2.ZERO


func _premier(espece: String) -> int:
	for i in _animaux.animaux.size():
		if _animaux.animaux[i].espece == espece:
			return i
	return -1


func _mettre_a_jour_bouton() -> void:
	_principal._mettre_a_jour_boutons(true)


# ---------------------------------------------------------------------------------------

## Chaque espèce et chaque robe : peu d'appels de dessin, peu de triangles, aucun corps physique,
## une copie lointaine d'un seul maillage qui prend le relais à distance.
func test_chaque_espece_est_legere() -> void:
	var especes := 0
	for e: String in Animal.ESPECES:
		var robes := ModelesAnimaux.robes(e)
		verifier(not robes.is_empty(), "%s : au moins une robe" % e)
		for r: String in robes:
			especes += 1
			var a := Animal.new()
			a.espece = e
			a.robe = r
			add_child(a)
			var de_pres := 0
			var triangles := 0
			for g in a.instances():
				var mi := g as MeshInstance3D
				verifier(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s : pas d'ombre portée" % e)
				if mi.name == "Loin":
					verifier(mi.visibility_range_begin == Animal.DISTANCE_DETAIL and mi.visibility_range_end == Animal.DISTANCE_MAX,
							"%s : la copie lointaine prend le relais (%.0f à %.0f m)" % [e, mi.visibility_range_begin, mi.visibility_range_end])
					verifier(mi.mesh.get_surface_count() == 1, "%s : la copie lointaine est un seul maillage" % e)
					var tri_loin := (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					verifier(tri_loin <= 2500, "%s %s : copie lointaine de %d triangles (2 500 au plus)" % [e, r, tri_loin])
					continue
				de_pres += mi.mesh.get_surface_count()
				verifier(mi.visibility_range_end == Animal.DISTANCE_DETAIL, "%s : détail caché au loin" % e)
				var ind = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
				triangles += (ind as PackedInt32Array).size() / 3
			verifier(de_pres >= 2 and de_pres <= 5, "%s %s : %d appels de dessin de près (2 à 5)" % [e, r, de_pres])
			verifier(triangles <= 4500, "%s %s : %d triangles (4 500 au plus)" % [e, r, triangles])
			verifier(a.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s : aucun corps physique" % e)
			a.free()
	verifier(especes >= 10, "au moins 10 sortes d'animaux (%d)" % especes)


## La carte des passages : les maisons, la fontaine, les bancs, les arbres et la rive sont interdits,
## l'eau de la mare est pour les canards, le pré et la place sont libres, rien au-delà de la clôture.
func test_carte_des_passages() -> void:
	await _preparer()
	var carte := _animaux.carte
	for m in _village.maisons:
		verifier(not carte.libre(Vector2(m.position.x, m.position.z)), "maison %d interdite" % m.numero)
	verifier(not carte.libre(Vector2.ZERO), "fontaine interdite")
	var c := Vector2(_village.mare.global_position.x, _village.mare.global_position.z)
	verifier(carte.libre(c, "eau") and not carte.libre(c), "milieu de la mare : pour les canards seulement")
	verifier(not carte.libre(c + Vector2(_village.mare.rayon, 0), "eau") and not carte.libre(c + Vector2(_village.mare.rayon, 0)),
			"bord de la mare : ni pour l'un ni pour l'autre")
	verifier(carte.libre(Vector2(0, 5.2)), "place libre")
	verifier(not carte.libre(Vector2(29.5, 0)) and not carte.libre(Vector2(0, -29.5)), "rien contre la clôture du bord")
	for s in _village.sieges:
		var b: AABB = s["boite"]
		verifier(not carte.libre(Vector2(b.get_center().x, b.get_center().z)), "%s interdit" % s["id"])
	_remettre()


## Deux minutes de promenade, la joueuse loin : chaque animal à chaque pas hors des obstacles et de
## l'eau (les canards sur l'eau), dans le village, près de son coin ; et ils bougent vraiment.
func test_promenade_sans_traverser() -> void:
	await _preparer()
	await _poser_joueuse(Vector2(-26, 26))
	var depart: Array[Vector2] = []
	var parcours: Array[float] = []
	var avant: Array[Vector2] = []
	for a in _animaux.animaux:
		depart.append(a.promeneur.position)
		avant.append(a.promeneur.position)
		parcours.append(0.0)
	var fautes := {"obstacle": 0, "eau": 0, "hors": 0, "loin": 0, "saut": 0}
	var c := Vector2(_village.mare.global_position.x, _village.mare.global_position.z)
	var r := _village.mare.rayon
	var verif := func() -> void:
		for i in _animaux.animaux.size():
			var a := _animaux.animaux[i]
			var p := a.promeneur.position
			parcours[i] += p.distance_to(avant[i])
			if p.distance_to(avant[i]) > 0.15:
				fautes["saut"] += 1
			avant[i] = p
			if absf(p.x) > 28.6 or absf(p.y) > 28.6:
				fautes["hors"] += 1
			if p.distance_to(a.promeneur.domaine_centre) > a.promeneur.domaine_rayon + 2.5:
				fautes["loin"] += 1
			if a.promeneur.milieu == "eau":
				if p.distance_to(c) > r - 0.3:
					fautes["eau"] += 1
				continue
			if p.distance_to(c) < r + 0.3:
				fautes["eau"] += 1
			for o in _village.obstacles:
				if GrilleNavigation.dans_obstacle(o, p, 0.05):
					fautes["obstacle"] += 1
	await _vivre(120.0, Vector2.ZERO, verif)
	verifier(fautes["obstacle"] == 0, "jamais dans une maison, un arbre, un banc, une clôture (%d)" % fautes["obstacle"])
	verifier(fautes["eau"] == 0, "jamais dans l'eau ; les canards toujours sur l'eau (%d)" % fautes["eau"])
	verifier(fautes["hors"] == 0, "jamais hors du village (%d)" % fautes["hors"])
	verifier(fautes["loin"] == 0, "jamais loin de son coin (%d)" % fautes["loin"])
	verifier(fautes["saut"] == 0, "jamais de saut (%d)" % fautes["saut"])
	var bougent := 0
	for i in parcours.size():
		if parcours[i] > 3.0:
			bougent += 1
	print("   (parcours : %s m)" % ", ".join(parcours.map(func(d: float) -> String: return "%.0f" % d)))
	verifier(bougent >= parcours.size() - 1, "ils se promènent (%d sur %d ont fait plus de 3 m)" % [bougent, parcours.size()])
	_remettre()


## Elle approche : il s'arrête et la regarde ; elle marche droit sur lui : il s'écarte, elle n'est
## jamais arrêtée (aucun corps physique).
func test_ils_la_regardent_et_ne_la_genent_pas() -> void:
	await _preparer()
	var k := _premier("chien")
	var a := _animaux.animaux[k]
	# Un endroit dégagé du pré (une bande de 5 m sur 1,6 m sans rien), le chien au milieu.
	var carte := _animaux.carte
	var debut := Vector2.INF
	for x in range(-24, 24, 2):
		for z in range(-24, 24, 2):
			var q := Vector2(x, z)
			var ok := true
			for dz in [-0.8, 0.0, 0.8]:
				if not carte.ligne_libre(q + Vector2(0, dz), q + Vector2(5.0, dz)):
					ok = false
			if ok and q.distance_to(Vector2(21, -20.6)) > 6.0:
				debut = q
				break
		if debut != Vector2.INF:
			break
	verifier(debut != Vector2.INF, "un endroit dégagé")
	a.promeneur.placer(debut + Vector2(3.0, 0.0))
	a.promeneur.cap = -PI * 0.5  # il regarde vers -x, vers elle
	a.promeneur.domaine_centre = a.promeneur.position
	var p := a.promeneur.position
	var place := debut + Vector2(1.2, 0.0)
	await _poser_joueuse(place, p)
	await _vivre(1.0)
	verifier(a.promeneur.etat == "regarde", "il s'arrête et la regarde (%s)" % a.promeneur.etat)
	verifier(a.promeneur.regard.distance_to(place) < 0.3, "il la regarde")
	var tete := a.get_node("Corps/Tete") as Node3D
	var vers := a.to_local(_joueuse.global_position)
	verifier(absf(tete.rotation.y - clampf(atan2(vers.x, vers.z), -1.1, 1.1)) < 0.35, "sa tête est tournée vers elle")
	verifier(_animaux.find_children("*", "CollisionObject3D", true, false).is_empty(), "aucun corps physique chez les animaux")
	# Elle marche droit sur lui : elle passe, il s'écarte.
	var depart := _joueuse.global_position
	var vers_lui := (a.promeneur.position - place).normalized()
	var mini := [INF]
	await _vivre(3.0, vers_lui * 0.6, func() -> void:
		mini[0] = minf(mini[0], a.promeneur.position.distance_to(Vector2(_joueuse.global_position.x, _joueuse.global_position.z))))
	var fait := Vector2(_joueuse.global_position.x - depart.x, _joueuse.global_position.z - depart.z).length()
	verifier(fait > 2.1, "elle n'est pas arrêtée par lui (elle le dépasse) (%.2f m)" % fait)
	verifier(mini[0] > 0.2, "il s'écarte d'elle (%.2f m au plus près)" % mini[0])
	_remettre()


## Près d'un chat : « Caresser le chat » ; le bouton le rend joyeux (cœurs, ronron) puis il la suit ;
## loin, pas de bouton.
func test_caresser_le_chat() -> void:
	await _preparer(["fee", "lapin", "dragon"])
	var k := _premier("chat")
	var a := _animaux.animaux[k]
	var p := a.promeneur.position
	var dir := Vector2(sin(a.promeneur.cap), cos(a.promeneur.cap))
	await _poser_joueuse(_animaux.carte.plus_proche_libre(p + dir * 4.0), p)
	await _vivre(0.2)
	_mettre_a_jour_bouton()
	verifier(not (_principal.bouton_action.visible and _principal.bouton_action.text.begins_with("Caresser")), "loin : pas de « Caresser »")
	p = a.promeneur.position
	await _poser_joueuse(_animaux.carte.plus_proche_libre(p + dir * 1.0), p)
	await _vivre(0.2)
	_mettre_a_jour_bouton()
	verifier(_principal.bouton_action.visible and _principal.bouton_action.text == "Caresser le chat",
			"près du chat : « Caresser le chat » (%s)" % _principal.bouton_action.text)
	var avant := Sons.joues.get("ronron", 0) as int
	_principal.bouton_action.pressed.emit()
	verifier(_animaux.caresses == 1, "une caresse")
	verifier(a.est_joyeux(), "le chat se réjouit")
	verifier(_animaux.coeurs_visibles(), "des cœurs s'envolent")
	verifier(int(Sons.joues.get("ronron", 0)) == avant + 1, "il ronronne")
	verifier(a.promeneur.etat == "suit", "puis il la suit")
	verifier(not _animaux.caresser(k), "pas deux caresses pendant la même joie")
	# Elle s'en va : il la suit (après sa joie), sans se perdre.
	await _vivre(Animal.DUREE_JOIE + 0.2)
	var dirs := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]
	var choisi := Vector2(1, 0)
	var pj := Vector2(_joueuse.global_position.x, _joueuse.global_position.z)
	for d: Vector2 in dirs:
		if _animaux.carte.ligne_libre(pj, pj + d * 3.0):
			choisi = d
			break
	await _vivre(3.0, choisi * 0.55)
	var d := a.promeneur.position.distance_to(Vector2(_joueuse.global_position.x, _joueuse.global_position.z))
	verifier(d < 1.8, "il l'a suivie (%.2f m d'elle)" % d)
	# Les compagnons sont toujours là et près d'elle.
	var suite: SuiteCompagnons = _principal.compagnons
	verifier(suite.nombre() == 3, "les compagnons la suivent toujours")
	_remettre()


## Toucher un animal à l'écran (de près) le caresse aussi.
func test_toucher_un_animal() -> void:
	await _preparer()
	var k := _premier("lapin")
	var a := _animaux.animaux[k]
	var p := a.promeneur.position
	var dir := Vector2(sin(a.promeneur.cap), cos(a.promeneur.cap))
	await _poser_joueuse(_animaux.carte.plus_proche_libre(p + dir * 1.2), p)
	var camera: CameraSuivi = _principal.get_node("CameraSuivi")
	camera.lacet = wrapf(_joueuse.rotation.y + PI + 0.6, -PI, PI)
	camera.placer_immediatement()
	camera.lacet = wrapf(_joueuse.rotation.y + PI + 0.6, -PI, PI)
	await get_tree().process_frame
	await get_tree().process_frame
	var ecran := camera.camera.unproject_position(a.global_transform * Vector3(0, a.haut * 0.6, 0))
	verifier(_principal.toucher_ecran(ecran), "toucher le lapin fait quelque chose")
	verifier(_animaux.caresses == 1 and a.est_joyeux(), "le lapin est caressé")
	_remettre()


## Au bord de la mare : « Nourrir les canards » ; des miettes tombent sur l'eau, les canards (et les
## canetons) viennent les picorer, sans quitter l'eau.
func test_nourrir_les_canards() -> void:
	await _preparer()
	var k := _premier("canard")
	var a := _animaux.animaux[k]
	var c := Vector2(_village.mare.global_position.x, _village.mare.global_position.z)
	var r := _village.mare.rayon
	# Elle va au bord, du côté nord (à l'ouest, il y a les transats).
	var bord := c + Vector2(0, -(r + 0.6))
	await _poser_joueuse(bord, c)
	await _vivre(8.0)  # les canards curieux viennent vers elle
	_mettre_a_jour_bouton()
	var proche := _animaux.cible_proche(_joueuse.global_position)
	verifier(not proche.is_empty() and _animaux.animaux[proche["indice"]].promeneur.milieu == "eau",
			"les canards viennent au bord, vers elle")
	verifier(_principal.bouton_action.visible and _principal.bouton_action.text == "Nourrir les canards",
			"au bord : « Nourrir les canards » (%s)" % _principal.bouton_action.text)
	_principal.bouton_action.pressed.emit()
	verifier(_animaux.miettes() > 0, "des miettes sur l'eau (%d)" % _animaux.miettes())
	verifier(Sons.dernier == "coin", "un « coin » tout doux")
	var dans_l_eau := [true]
	await _vivre(20.0, Vector2.ZERO, func() -> void:
		for b in _animaux.animaux:
			if b.promeneur.milieu == "eau" and b.promeneur.position.distance_to(c) > r - 0.3:
				dans_l_eau[0] = false)
	verifier(_animaux.miettes() == 0, "toutes les miettes mangées (%d restent)" % _animaux.miettes())
	verifier(dans_l_eau[0], "les canards restent sur l'eau")
	verifier(a.promeneur.milieu == "eau", "le canard nage")
	_remettre()


## Les canetons suivent leur mère, le poussin suit la poule.
func test_les_petits_suivent_leur_mere() -> void:
	await _preparer()
	await _poser_joueuse(Vector2(-26, 26))
	await _vivre(40.0)
	for a in _animaux.animaux:
		var m := a.promeneur.meneur
		if m == null:
			continue
		verifier(a.promeneur.position.distance_to(m.position) < 1.2, "%s près de son meneur (%.2f m)" % [a.espece, a.promeneur.position.distance_to(m.position)])
	_remettre()


## Caresser ne change rien à la sauvegarde (même schéma, aucune nouvelle clé).
func test_la_sauvegarde_n_est_pas_touchee() -> void:
	await _preparer()
	Sauvegarde.enregistrer()
	var avant := JSON.stringify(Sauvegarde.donnees, "", true)
	for k in _animaux.animaux.size():
		_animaux.caresser(k)
	await _vivre(2.0)
	verifier(JSON.stringify(Sauvegarde.donnees, "", true) == avant, "la sauvegarde est la même")
	verifier(Sauvegarde.SCHEMA >= 8, "pas de nouveau schéma pour ce lot (8, puis 9 avec les magasins)")
	_remettre()
