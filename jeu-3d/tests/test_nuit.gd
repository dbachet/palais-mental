extends "res://tests/cas_de_test.gd"
## La nuit avec des monstres gentils (lot 7 de la feuille de route 2, demande de l'enfant) : le bouton
## « Nuit » / « Jour » fait passer le village de l'un à l'autre en douceur ; la nuit reste lisible ; les
## petits monstres ne sont là que la nuit, restent dans les passages, ne la poursuivent jamais ; « Dire
## bonjour », « Jouer à cache-cache » et « Trouvé ! » marchent ; les animaux dorment ; les compagnons
## brillent dehors ; les maisons ne changent pas ; la nuit est gardée dans les réglages (même schéma).

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-03"

var _dossier := ""
var _principal: Node
var _joueuse: Joueuse
var _village: Village
var _cycle: CycleJour
var _monstres: MonstresNuit
var _animaux: AnimauxVillage


func _init() -> void:
	_dossier = "user://tests_nuit/%d_%d/" % [Time.get_ticks_usec(), randi()]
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
	camera.lacet = 0.0
	_joueuse.simulation = true
	_village = _principal.village
	_cycle = _village.cycle
	_monstres = _village.monstres
	_animaux = _village.animaux
	# Tout n'avance que quand le test le demande.
	_cycle.set_process(false)
	_animaux.set_process(false)


func _remettre() -> void:
	get_tree().paused = false
	Sons.arreter()
	Compagnon.regler_lueur(0.0)
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


## La nuit tout de suite (sans transition), les monstres avancés seulement par le test.
func _nuit() -> void:
	_cycle.regler(true, true)
	_monstres.set_process(false)


func _poser_joueuse(p: Vector2, regard := Vector2.INF) -> void:
	_joueuse.global_position = Vector3(p.x, 0.1, p.y)
	if regard != Vector2.INF:
		_joueuse.rotation.y = atan2(regard.x - p.x, regard.y - p.y)
	_joueuse.velocity = Vector3.ZERO
	_joueuse.entree_simulee = Vector2.ZERO
	_joueuse.reset_physics_interpolation()
	await simuler(_joueuse, 0.3)


## `secondes` de vie du village (pas de 1/60 s) : la joueuse avance avec `entree`, le cycle, les animaux
## et les monstres avancent ; `chaque` est appelé après chaque pas.
func _vivre(secondes: float, entree := Vector2.ZERO, chaque: Callable = Callable()) -> void:
	_joueuse.set_physics_process(false)
	await get_tree().physics_frame
	_joueuse.entree_simulee = entree
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		_joueuse.pas_de_physique(pas)
		_cycle.avancer(pas)
		_animaux.avancer(pas)
		if _monstres.presents or _monstres.visible:
			_monstres.avancer(pas)
		if chaque.is_valid():
			chaque.call()
	_joueuse.entree_simulee = Vector2.ZERO


func _bouton() -> String:
	_principal._mettre_a_jour_boutons(true)
	return _principal.bouton_action.text if _principal.bouton_action.visible else ""


## Une place libre à `recul` m du monstre, devant lui (ou autour).
func _pres_de(m: Monstre, recul := 1.2) -> Vector2:
	var p := m.promeneur.position
	var avant := Vector2(sin(m.promeneur.cap), cos(m.promeneur.cap))
	for k in 16:
		var q := p + avant.rotated(k * TAU / 16.0) * recul
		if _monstres.carte.ligne_libre(p, q):
			return q
	return _monstres.carte.plus_proche_libre(p + avant * recul)


## Le monstre `k` dans un endroit bien dégagé (4 m autour), pour jouer avec lui.
func _degager(k: int) -> Monstre:
	var m := _monstres.monstres[k]
	var carte := _monstres.carte
	for x in range(-22, 23, 2):
		for z in range(-22, 23, 2):
			var q := Vector2(x, z)
			var ok := q.length() > 8.0
			for a in 8:
				if ok and not carte.ligne_libre(q, q + Vector2.from_angle(a * TAU / 8.0) * 3.0):
					ok = false
			if ok:
				m.promeneur.placer(q)
				m.promeneur.domaine_centre = q
				return m
	return m


# ---------------------------------------------------------------------------------------

## Le bouton « Nuit » : la nuit vient en DUREE s (le crépuscule au milieu), puis « Jour » ramène le matin.
func test_jour_et_nuit_au_bouton() -> void:
	await _preparer()
	verifier(not _cycle.est_nuit() and _cycle.nuit == 0.0, "le jeu commence le jour")
	verifier(not _village.decor_nuit.visible, "de jour, aucune lumière de nuit n'est dessinée")
	_principal._mettre_a_jour_boutons(true)
	var b: Button = _principal.bouton_nuit
	verifier(b.visible and b.text == "Nuit" and b.icon != null, "dehors : le bouton « Nuit », avec sa lune (%s)" % b.text)
	var haut_jour := (_village._ciel as ProceduralSkyMaterial).sky_top_color
	b.pressed.emit()
	verifier(_cycle.est_nuit() and _cycle.en_transition(), "la nuit arrive")
	verifier(Sons.dernier == "nuit", "une petite berceuse (%s)" % Sons.dernier)
	verifier(b.text == "Jour", "le bouton devient « Jour » (%s)" % b.text)
	verifier(Sauvegarde.reglage("nuit", false) == true, "la nuit est gardée dans les réglages")
	await _vivre(CycleJour.DUREE * 0.5)
	verifier_proche(_cycle.nuit, 0.5, 0.03, "à mi-chemin : le crépuscule")
	var horizon := (_village._ciel as ProceduralSkyMaterial).sky_horizon_color
	verifier(horizon.r > horizon.b, "le crépuscule est rose à l'horizon (%s)" % horizon)
	await _vivre(CycleJour.DUREE * 0.5 + 0.2)
	verifier(_cycle.nuit == 1.0 and not _cycle.en_transition(), "la nuit est là")
	var haut_nuit := (_village._ciel as ProceduralSkyMaterial).sky_top_color
	verifier(haut_nuit.get_luminance() < haut_jour.get_luminance() * 0.5 and haut_nuit.b > haut_nuit.r,
			"ciel bleu-violet profond (%s)" % haut_nuit)
	verifier(_village.decor_nuit.visible, "étoiles, lanternes, fenêtres et lucioles allumées")
	verifier(_village._environnement.ambient_light_color.is_equal_approx(CycleJour.teinte("ambiante", 1.0)), "lumière de la nuit")
	b.pressed.emit()
	verifier(not _cycle.est_nuit() and Sons.dernier == "matin" and b.text == "Nuit", "« Jour » : le matin revient")
	await _vivre(CycleJour.DUREE + 0.2)
	verifier(_cycle.nuit == 0.0 and not _village.decor_nuit.visible, "plein jour, plus rien de la nuit")
	verifier((_village._ciel as ProceduralSkyMaterial).sky_top_color.is_equal_approx(haut_jour), "le ciel du jour, comme avant")
	verifier(Sauvegarde.reglage("nuit", true) == false, "le jour est gardé")
	_remettre()


## Jamais trop sombre : une surface blanche reçoit la nuit plus de 40 % de la lumière du jour ; le ciel
## n'est jamais noir ; les lumières de la nuit sont là (8 lanternes, 45 fenêtres, des étoiles, des
## lucioles), en peu d'appels de dessin et sans aucune lumière du moteur.
func test_la_nuit_reste_lisible() -> void:
	await _preparer()
	var rapport := CycleJour.eclairage(1.0) / CycleJour.eclairage(0.0)
	verifier(rapport > 0.4, "la nuit garde %.0f %% de la lumière du jour (plus de 40 %%)" % (rapport * 100.0))
	for v in [0.25, 0.5, 0.75]:
		verifier(CycleJour.eclairage(v) >= CycleJour.eclairage(1.0) - 0.001, "jamais plus sombre que la nuit (%.2f)" % v)
	for nom in ["haut", "horizon"]:
		verifier(CycleJour.teinte(nom, 1.0).get_luminance() > 0.15, "ciel de nuit pas noir (%s)" % nom)
	var d := _village.decor_nuit
	verifier(d.compter("Verres") == _village.lanternes.size() and _village.lanternes.size() == 8, "8 lanternes allumées")
	verifier(d.compter("Fenetres") == 45, "45 fenêtres éclairées, l'école comprise (%d)" % d.compter("Fenetres"))
	verifier(d.compter("Etoiles") >= 150 and d.compter("Lucioles") >= 30, "des étoiles et des lucioles")
	var dessins := d.find_children("*", "GeometryInstance3D", true, false)
	verifier(dessins.size() <= 7, "7 appels de dessin au plus pour tout le décor de la nuit (%d)" % dessins.size())
	verifier(_village.find_children("*", "Light3D", true, false).size() == 1, "aucune lumière ajoutée (le soleil seul)")
	_remettre()


## Les monstres n'existent que la nuit : rien de jour (ni dessiné ni calculé), ils arrivent l'un après
## l'autre à la nuit, et s'en vont au matin.
func test_monstres_seulement_la_nuit() -> void:
	await _preparer()
	verifier(_monstres.monstres.size() >= 6, "au moins 6 petits monstres (%d)" % _monstres.monstres.size())
	verifier(not _monstres.visible and not _monstres.is_processing() and _monstres.visibles() == 0, "de jour : aucun monstre")
	var m := _monstres.monstres[0]
	await _poser_joueuse(_pres_de(m))
	verifier(_monstres.cible_proche(_joueuse.global_position).is_empty(), "de jour : aucun bouton de monstre")
	_principal.basculer_nuit()
	_monstres.set_process(false)
	await _vivre(1.0)
	var arrives := _monstres.visibles()
	verifier(arrives < _monstres.monstres.size(), "ils arrivent l'un après l'autre (%d d'abord)" % arrives)
	await _vivre(5.0)
	verifier(_monstres.visibles() == _monstres.monstres.size(), "la nuit, tous sont là (%d)" % _monstres.visibles())
	verifier(_monstres.monstres.all(func(x: Monstre) -> bool: return x.apparition == 1.0), "tous en entier")
	_principal.basculer_nuit()
	await _vivre(5.0)
	verifier(_monstres.visibles() == 0 and not _monstres.visible and not _monstres.is_processing(), "au matin, ils sont partis")
	_remettre()


## Deux minutes de promenade de nuit, et des parties de cache-cache : chaque monstre, à chaque pas,
## hors des maisons, arbres, bancs, clôtures et de l'eau, dans le village, près de son coin, sans saut.
func test_monstres_restent_dans_les_passages() -> void:
	await _preparer()
	_nuit()
	await _poser_joueuse(Vector2(-26, 26))
	var fautes := {"obstacle": 0, "eau": 0, "hors": 0, "loin": 0, "saut": 0, "carte": 0}
	var avant: Array[Vector2] = []
	var parcours: Array[float] = []
	for m in _monstres.monstres:
		avant.append(m.promeneur.position)
		parcours.append(0.0)
	var c := Vector2(_village.mare.global_position.x, _village.mare.global_position.z)
	var r := _village.mare.rayon
	var verif := func() -> void:
		for i in _monstres.monstres.size():
			var m := _monstres.monstres[i]
			var p := m.promeneur.position
			parcours[i] += p.distance_to(avant[i])
			if p.distance_to(avant[i]) > 0.1:
				fautes["saut"] += 1
			avant[i] = p
			if not _monstres.carte.libre(p):
				fautes["carte"] += 1
			if absf(p.x) > 28.6 or absf(p.y) > 28.6:
				fautes["hors"] += 1
			if p.distance_to(c) < r + 0.3:
				fautes["eau"] += 1
			if not m.cache and p.distance_to(m.promeneur.domaine_centre) > m.promeneur.domaine_rayon + 2.5:
				fautes["loin"] += 1
			for o in _village.obstacles:
				if GrilleNavigation.dans_obstacle(o, p, 0.05):
					fautes["obstacle"] += 1
	await _vivre(60.0, Vector2.ZERO, verif)
	# Cache-cache avec trois d'entre eux (elle est loin : ils courent quand même se cacher).
	for k in 3:
		_monstres.monstres[k].salue = true
		verifier(_monstres.jouer(k), "le monstre %d joue à cache-cache" % k)
	await _vivre(60.0, Vector2.ZERO, verif)
	verifier(fautes["obstacle"] == 0 and fautes["carte"] == 0, "jamais dans une maison, un arbre, un banc, une clôture (%d, %d)" % [fautes["obstacle"], fautes["carte"]])
	verifier(fautes["eau"] == 0, "jamais dans l'eau (%d)" % fautes["eau"])
	verifier(fautes["hors"] == 0, "jamais hors du village (%d)" % fautes["hors"])
	verifier(fautes["loin"] == 0, "jamais loin de son coin, sauf pour se cacher (%d)" % fautes["loin"])
	verifier(fautes["saut"] == 0, "jamais de saut (%d)" % fautes["saut"])
	var bougent := parcours.filter(func(d: float) -> bool: return d > 3.0).size()
	verifier(bougent >= parcours.size() - 1, "ils se promènent (%d sur %d)" % [bougent, parcours.size()])
	_remettre()


## Près d'un monstre : « Dire bonjour » (il danse, étincelles, « coucou », il la suit un peu), puis
## « Jouer à cache-cache » (il rit et court se cacher derrière un abri, d'où il sort la tête), puis,
## près de sa cachette, « Trouvé ! » (il sort en dansant). Elle lui fait un signe de la main.
func test_dire_bonjour_et_jouer_a_cache_cache() -> void:
	await _preparer()
	_nuit()
	var k := 1
	var m := _degager(k)
	await _poser_joueuse(Vector2(m.promeneur.position.x + 6.0, m.promeneur.position.y), m.promeneur.position)
	verifier(_bouton() == "" or not _bouton() in MonstresNuit.TEXTES.values(), "loin : pas de bouton de monstre")
	var place := _pres_de(m)
	await _poser_joueuse(place, m.promeneur.position)
	await _vivre(0.3)
	verifier(m.promeneur.etat == "regarde", "il la regarde (%s)" % m.promeneur.etat)
	verifier(_bouton() == "Dire bonjour", "près de lui : « Dire bonjour » (%s)" % _bouton())
	var coucous := int(Sons.joues.get("coucou", 0))
	_principal.bouton_action.pressed.emit()
	verifier(m.danses == 1 and m.est_joyeux() and m.salue, "il danse")
	verifier(_monstres.etincelles_visibles(), "des étincelles")
	verifier(int(Sons.joues.get("coucou", 0)) == coucous + 1, "un « coucou » tout doux")
	var modele := _joueuse.get_node("Modele") as ModelePersonnage
	verifier(modele.personnage.en_action(), "elle lui fait signe")
	verifier(m.promeneur.etat == "suit", "puis il la suit un moment")
	verifier(not _monstres.interagir(k), "rien d'autre pendant sa danse")
	await _vivre(Monstre.DUREE_DANSE + 0.2)
	verifier(_bouton() == "Jouer à cache-cache", "ensuite : « Jouer à cache-cache » (%s)" % _bouton())
	var rires := _monstres.rires
	_principal.bouton_action.pressed.emit()
	verifier(m.cache and _monstres.parties == 1, "il part se cacher")
	verifier(_monstres.rires == rires + 1 and Sons.dernier == "rire", "en riant tout doucement")
	await _vivre(12.0)
	verifier(m.dans_sa_cachette(), "il est dans sa cachette")
	var abri := INF
	for a: Dictionary in _village.abris:
		abri = minf(abri, m.promeneur.position.distance_to(a["centre"]) - float(a["rayon"]))
	verifier(abri < 1.2, "contre un buisson, un arbre ou un rocher (%.2f m)" % abri)
	var pj := Vector2(_joueuse.global_position.x, _joueuse.global_position.z)
	verifier(m.promeneur.position.distance_to(pj) > 3.0, "assez loin d'elle pour jouer")
	verifier(_bouton() != "Trouvé !", "de loin : pas encore « Trouvé ! »")
	var cache_ici := m.promeneur.position
	await _vivre(3.0)
	verifier(m.promeneur.position == cache_ici, "il reste caché")
	await _poser_joueuse(_monstres.carte.plus_proche_libre(cache_ici + (pj - cache_ici).normalized() * 1.5), cache_ici)
	await _vivre(0.1)
	verifier(_bouton() == "Trouvé !", "près de lui : « Trouvé ! » (%s)" % _bouton())
	_principal.bouton_action.pressed.emit()
	verifier(not m.cache and _monstres.trouves == 1 and m.danses == 2, "trouvé : il sort en dansant")
	verifier(Sons.dernier == "coucou", "et dit coucou")
	await _vivre(Monstre.DUREE_DANSE + 0.2)
	verifier(_bouton() == "Jouer à cache-cache", "on peut rejouer (%s)" % _bouton())
	_remettre()


## Retours iPad (« elle ne se cache pas vraiment ») : chaque monstre qui joue se cache vraiment ; une fois
## tassé dans sa cachette, aucun coin de son corps n'est vu de là où elle était ni de la caméra.
func test_les_monstres_se_cachent_vraiment() -> void:
	await _preparer()
	_nuit()
	var cachettes := Cachettes.du_village(_village)
	for k in [0, 3, 5, 7]:
		var m := _monstres.monstres[k]
		m.apparition = 1.0
		m.salue = true
		m.poser(0.0)
		await _poser_joueuse(_pres_de(m, 1.5), m.promeneur.position)
		_principal.camera.lacet = _joueuse.rotation.y + PI
		_principal.camera.placer_immediatement()
		await get_tree().process_frame
		var yeux: Array[Vector3] = [_joueuse.global_position + Vector3(0, EnfantsVillage.HAUTEUR_YEUX, 0),
				_principal.camera.camera.global_position]
		verifier(_monstres.jouer(k), "monstre %d : il part se cacher" % k)
		var attente := 0.0
		while not m.dans_sa_cachette() and attente < 25.0:
			await _vivre(0.5)
			attente += 0.5
		verifier(m.dans_sa_cachette(), "monstre %d : dans sa cachette" % k)
		# Tassé (entre deux coups d'œil) : les sommets de son corps et de ses bras (un sur quatre).
		m.temps_cache = 0.0
		m.poser(0.0)
		var vus := 0
		for gi in m.instances():
			var mi := gi as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for surface in mi.mesh.get_surface_count():
				var sommets: PackedVector3Array = mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for j in range(0, sommets.size(), 4):
					var point := mi.global_transform * sommets[j]
					for oeil in yeux:
						if not cachettes.cache(oeil, point):
							vus += 1
		var t: Vector2 = _monstres._taille(m)
		print("    monstre %d (%s) caché en %s (voulu %s, taille %s, prévu %d) : %d points vus" % [k, m.espece, m.promeneur.position,
				m.get_meta("cachette", Vector2.INF), t, cachettes.points_vus(m.get_meta("cachette", Vector2.INF), 0.0, t.x, t.y, yeux), vus])
		verifier(vus == 0, "monstre %d : on ne le voit pas (%d points vus)" % [k, vus])
		_monstres.trouver(k)
		await _vivre(Monstre.DUREE_DANSE + 0.5)
	_remettre()


## Pas trouvé après DUREE_CACHE_MAX s : il revient tout seul vers elle.
func test_cache_cache_il_revient_seul() -> void:
	await _preparer()
	_nuit()
	var m := _degager(2)
	await _poser_joueuse(_pres_de(m), m.promeneur.position)
	m.salue = true
	verifier(_monstres.jouer(2), "il part se cacher")
	var attente := 0.0
	while not m.dans_sa_cachette() and attente < 20.0:
		await _vivre(1.0)
		attente += 1.0
	verifier(m.dans_sa_cachette(), "il est dans sa cachette")
	# Elle le cherche par là (à 5 m), sans le trouver : sa cachette dépend du hasard et peut être loin.
	var cache_ici := m.promeneur.position
	var pres := Vector2(_joueuse.global_position.x, _joueuse.global_position.z)
	await _poser_joueuse(_monstres.carte.plus_proche_libre(cache_ici + (pres - cache_ici).normalized() * 5.0), cache_ici)
	await _vivre(MonstresNuit.DUREE_CACHE_MAX + 2.0 - attente)
	verifier(not m.cache, "il n'est plus caché")
	verifier(m.promeneur.etat == "suit", "il revient vers elle")
	await _vivre(4.0)
	var pj := Vector2(_joueuse.global_position.x, _joueuse.global_position.z)
	verifier(m.promeneur.position.distance_to(pj) < 2.5, "il est revenu près d'elle (%.2f m)" % m.promeneur.position.distance_to(pj))
	_remettre()


## Toucher un monstre à l'écran (de près) lui dit bonjour.
func test_toucher_un_monstre() -> void:
	await _preparer()
	_nuit()
	var m := _degager(0)
	await _poser_joueuse(_pres_de(m, 1.4), m.promeneur.position)
	await _vivre(0.2)
	var camera: CameraSuivi = _principal.get_node("CameraSuivi")
	camera.lacet = wrapf(_joueuse.rotation.y + PI + 0.6, -PI, PI)
	camera.placer_immediatement()
	await get_tree().process_frame
	await get_tree().process_frame
	var ecran := camera.camera.unproject_position(m.global_transform * Vector3(0, m.haut * 0.55, 0))
	verifier(_principal.toucher_ecran(ecran), "toucher le monstre fait quelque chose")
	verifier(m.salue and m.est_joyeux() and _monstres.bonjours == 1, "il dit bonjour en dansant")
	_remettre()


## Ils ne la poursuivent jamais : elle reste dans le coin d'un monstre, il la regarde mais ne vient pas
## sur elle ; elle marche droit sur lui, il s'écarte et elle n'est jamais arrêtée.
func test_ils_ne_la_poursuivent_pas() -> void:
	await _preparer()
	_nuit()
	var m := _degager(5)
	var p := m.promeneur.position
	await _poser_joueuse(p + Vector2(2.0, 0.0), p)
	var mini := [INF]
	var suit := [false]
	await _vivre(30.0, Vector2.ZERO, func() -> void:
		var pj := Vector2(_joueuse.global_position.x, _joueuse.global_position.z)
		for x in _monstres.monstres:
			mini[0] = minf(mini[0], x.promeneur.position.distance_to(pj))
			if x.promeneur.etat == "suit":
				suit[0] = true)
	verifier(mini[0] > 0.55, "aucun monstre ne vient sur elle (%.2f m au plus près)" % mini[0])
	verifier(not suit[0], "aucun ne la suit sans qu'elle l'ait salué")
	verifier(_monstres.find_children("*", "CollisionObject3D", true, false).is_empty(), "aucun corps physique")
	var depart := _joueuse.global_position
	var pj := Vector2(depart.x, depart.z)
	var vers := (m.promeneur.position - pj).normalized()
	await _vivre(3.5, vers * 0.6)
	var fait := Vector2(_joueuse.global_position.x - depart.x, _joueuse.global_position.z - depart.z).length()
	verifier(fait > 2.4, "elle n'est pas arrêtée par lui (%.2f m)" % fait)
	_remettre()


## La nuit, les animaux rentrent à leur coin, se couchent et dorment (des « z » montent) ; une caresse ne
## les réveille pas ; les canards dorment sur l'eau (pas de miettes) ; au matin, ils repartent.
func test_les_animaux_dorment_la_nuit() -> void:
	await _preparer()
	await _poser_joueuse(Vector2(-26, 26))
	_principal.basculer_nuit()
	_monstres.set_process(false)
	await _vivre(25.0)
	verifier(_animaux.endormis() == _animaux.animaux.size(), "tous dorment (%d sur %d)" % [_animaux.endormis(), _animaux.animaux.size()])
	verifier(_animaux.animaux.all(func(a: Animal) -> bool: return a.promeneur.geste == "dort"), "couchés")
	verifier(_animaux._zzz.visible, "des « z » au-dessus d'eux")
	var places: Array[Vector2] = []
	for a in _animaux.animaux:
		places.append(a.promeneur.position)
	await _vivre(10.0)
	var bouge := 0.0
	for i in places.size():
		bouge = maxf(bouge, places[i].distance_to(_animaux.animaux[i].promeneur.position))
	verifier(bouge < 0.05, "ils ne bougent plus (%.2f m)" % bouge)
	# Une caresse au chat endormi : des cœurs, un ronron, il dort toujours.
	var k := -1
	for i in _animaux.animaux.size():
		if _animaux.animaux[i].espece == "chat":
			k = i
			break
	var chat := _animaux.animaux[k]
	await _poser_joueuse(_animaux.carte.plus_proche_libre(chat.promeneur.position + Vector2(0.9, 0.0)), chat.promeneur.position)
	verifier(_bouton() == "Caresser le chat", "près du chat endormi : « Caresser le chat » (%s)" % _bouton())
	_principal.bouton_action.pressed.emit()
	verifier(_animaux.coeurs_visibles() and Sons.dernier == "ronron", "des cœurs et un ronron")
	await _vivre(2.0)
	verifier(chat.promeneur.dort and chat.promeneur.etat == "dort", "il dort toujours")
	# Au bord de la mare : les canards dorment, pas de miettes.
	var c := Vector2(_village.mare.global_position.x, _village.mare.global_position.z)
	await _poser_joueuse(c + Vector2(0, -(_village.mare.rayon + 0.6)), c)
	verifier(_animaux.cible_proche(_joueuse.global_position).is_empty() or _bouton() != "Nourrir les canards",
			"la nuit, on laisse dormir les canards")
	_principal.basculer_nuit()
	await _vivre(20.0)
	verifier(_animaux.endormis() == 0 and not _animaux._zzz.visible, "au matin, tous réveillés")
	var bougent := 0
	for i in places.size():
		if places[i].distance_to(_animaux.animaux[i].promeneur.position) > 0.3:
			bougent += 1
	verifier(bougent >= 3, "et ils se promènent de nouveau (%d)" % bougent)
	_remettre()


## Les compagnons brillent doucement dehors la nuit, pas de jour ni dans les maisons.
func test_les_compagnons_brillent_la_nuit() -> void:
	await _preparer(["fee", "lapin"])
	verifier(Compagnon.lueur == 0.0, "de jour : pas de lueur")
	_nuit()
	verifier(Compagnon.lueur > 0.2, "la nuit, dehors : ils brillent (%.2f)" % Compagnon.lueur)
	var mat := Compagnon._mat_corps()
	verifier(is_equal_approx(float(mat.get_shader_parameter("lueur")), Compagnon.lueur), "le matériau des compagnons brille")
	await _principal.entrer(1)
	verifier(Compagnon.lueur == 0.0, "dans une maison : pas de lueur")
	await _principal.sortir()
	verifier(Compagnon.lueur > 0.2, "dehors de nouveau : ils brillent")
	_remettre()


## Les maisons ne changent pas la nuit : pas de bouton « Jour », la même lumière dedans, Apprendre marche ;
## dehors, c'est toujours la nuit.
func test_les_maisons_ne_changent_pas_la_nuit() -> void:
	await _preparer()
	await _principal.entrer(1, "decouvrir")
	var env_jour: Environment = (_principal.interieur.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var ambiante_jour := env_jour.ambient_light_color
	await _principal.sortir()
	_nuit()
	await _principal.entrer(1, "decouvrir")
	_principal._mettre_a_jour_boutons(true)
	verifier(not _principal.bouton_nuit.visible, "dans une maison : pas de bouton « Jour »")
	var env: Environment = (_principal.interieur.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	verifier(env.ambient_light_color == ambiante_jour, "la même lumière dans la maison")
	verifier(_principal.decouvrir != null and _principal.decouvrir.total() > 0, "Apprendre marche la nuit")
	await _principal.sortir()
	_principal._mettre_a_jour_boutons(true)
	verifier(_cycle.est_nuit() and _principal.bouton_nuit.visible and _principal.bouton_nuit.text == "Jour", "dehors : toujours la nuit")
	_remettre()


## La nuit est gardée dans les réglages (même schéma, 8) : relancé, le jeu reprend la nuit, monstres là ;
## une ancienne sauvegarde sans ce réglage commence le jour.
func test_la_nuit_est_gardee() -> void:
	var fichier := _dossier + "garde.json"
	await _preparer([], fichier)
	_principal.basculer_nuit()
	Sauvegarde.enregistrer()
	var lu = SauvegardeScript.lire_fichier(fichier)
	verifier(lu is Dictionary and lu["reglages"]["nuit"] == true and int(lu["schema"]) == Sauvegarde.SCHEMA, "« nuit » écrit dans les réglages, schéma actuel")
	_principal.queue_free()
	await get_tree().process_frame
	await _preparer([], fichier)
	verifier(_cycle.est_nuit() and _cycle.nuit == 1.0, "relancé : la nuit tout de suite")
	verifier(_monstres.visibles() == _monstres.monstres.size(), "les monstres sont là")
	verifier(_principal.bouton_nuit.text == "Jour", "le bouton propose le jour")
	_principal.queue_free()
	await get_tree().process_frame
	var ancien := _dossier + "ancienne.json"
	var f := FileAccess.open(ancien, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 7, "etoiles": 5, "reglages": {"vitesse_lettres": 1.0}}))
	f.close()
	await _preparer([], ancien)
	verifier(not _cycle.est_nuit() and Sauvegarde.etoiles() == 5, "ancienne sauvegarde : le jour, étoiles gardées")
	verifier(Sauvegarde.SCHEMA >= 8, "pas de nouveau schéma pour ce lot (8, puis 9 avec les magasins)")
	_remettre()


## Chaque monstre : 3 appels de dessin, peu de triangles, aucun corps physique ni ombre portée, caché au loin.
func test_chaque_monstre_est_leger() -> void:
	for e in ModelesMonstres.ESPECES:
		for c in ModelesMonstres.couleurs(e):
			var m := Monstre.new()
			m.espece = e
			m.couleur = c
			add_child(m)
			var appels := 0
			var triangles := 0
			for g in m.instances():
				var mi := g as MeshInstance3D
				appels += mi.mesh.get_surface_count()
				triangles += (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				verifier(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s : pas d'ombre portée" % e)
				verifier(mi.visibility_range_end == Monstre.DISTANCE_MAX, "%s : caché au loin" % e)
			verifier(appels == 3, "%s %s : 3 appels de dessin (%d)" % [e, c, appels])
			verifier(triangles <= 7000, "%s %s : %d triangles (7 000 au plus)" % [e, c, triangles])
			verifier(m.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s : aucun corps physique" % e)
			m.free()
