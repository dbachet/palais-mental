extends "res://tests/cas_de_test.gd"
## Lot 4 de la feuille de route 2 : les compagnons fantaisie (Compagnon, CatalogueCompagnons,
## SuiteCompagnons, onglet « Compagnons » de l'atelier, sauvegarde schéma 8).
## La Sauvegarde est redirigée vers user://tests_compagnons/… ; l'horloge de TempsJeu est fixée.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-03"

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_compagnons/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())


func _remettre() -> void:
	get_tree().paused = false
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _principal() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	return principal


## Débloque et emmène ces espèces sans dépenser d'étoiles (préparation des tests de la suite).
func _donner(especes: Array) -> void:
	Sauvegarde.garder_compagnons({"debloques": especes, "choisis": especes, "couleurs": {}, "noms": {}})


# ---------------------------------------------------------------------------------------

func test_especes_prix_et_budget() -> void:
	var especes := CatalogueCompagnons.especes()
	verifier(especes.size() == 5 and Array(especes) == Array(Compagnon.ESPECES), "5 espèces : fée, lapin, dragon (aperçu), mouton, chat-licorne")
	var avant := 0
	for e: String in especes:
		var p := CatalogueCompagnons.prix(e)
		verifier(p > avant, "%s : prix croissant (%d)" % [e, p])
		avant = p
		verifier(Compagnon.couleurs_de(e).size() == 4, "%s : 4 couleurs" % e)
		for c: String in Compagnon.couleurs_de(e):
			verifier(CatalogueCompagnons.vignette(e, c) != null, "vignette %s %s" % [e, c])
			# Chaque compagnon : peu d'appels de dessin, peu de triangles, aucun corps physique.
			var comp := Compagnon.new()
			comp.espece = e
			comp.couleur = c
			add_child(comp)
			var appels := 0
			var triangles := 0
			for n in comp.find_children("*", "", true, false):
				if n is CollisionObject3D:
					verifier(false, "%s : aucun corps physique" % e)
				if n is MeshInstance3D:
					appels += 1
					var m: Mesh = (n as MeshInstance3D).mesh
					for s in m.get_surface_count():
						var a := m.surface_get_arrays(s)
						var ind = a[Mesh.ARRAY_INDEX]
						triangles += ((ind as PackedInt32Array).size() if ind != null and not (ind as PackedInt32Array).is_empty() else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
				elif n is CPUParticles3D:
					appels += 1
			verifier(appels <= 7, "%s %s : %d appels de dessin (7 au plus)" % [e, c, appels])
			verifier(triangles <= 6000, "%s %s : %d triangles (6 000 au plus)" % [e, c, triangles])
			comp.free()
	verifier(CatalogueCompagnons.prix(especes[0]) <= 10, "le premier vite (10 étoiles au plus)")
	verifier(CatalogueCompagnons.prix(especes[-1]) <= 100, "le dernier reste atteignable (100 étoiles au plus)")


func test_debloquer_depense_les_bonnes_etoiles() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(9)
	verifier(not CatalogueCompagnons.debloquer("fee"), "9 étoiles : la fée (10) est refusée")
	verifier(Sauvegarde.etoiles() == 9 and not CatalogueCompagnons.est_debloque("fee"), "rien n'est dépensé ni débloqué")
	Sauvegarde.ajouter_etoiles(3)
	verifier(CatalogueCompagnons.debloquer("fee"), "12 étoiles : la fée est débloquée")
	verifier(Sauvegarde.etoiles() == 2, "10 étoiles dépensées, 2 restent")
	verifier(CatalogueCompagnons.est_debloque("fee") and CatalogueCompagnons.est_choisi("fee"), "elle la suit tout de suite")
	verifier(not CatalogueCompagnons.debloquer("fee") and Sauvegarde.etoiles() == 2, "jamais deux fois")
	verifier(not CatalogueCompagnons.debloquer("licorne") and Sauvegarde.etoiles() == 2, "le chat-licorne (75) refusé")
	verifier(not CatalogueCompagnons.debloquer("inconnu") and Sauvegarde.etoiles() == 2, "une espèce inconnue : rien")
	verifier(CatalogueCompagnons.etoiles_manquantes("lapin") == 18, "il manque 18 étoiles pour le lapin")
	# Couleur et nom : gratuits, seulement pour un compagnon débloqué, seulement des choix de la liste.
	verifier(CatalogueCompagnons.colorer("fee", "menthe") and CatalogueCompagnons.couleur("fee") == "menthe", "couleur changée")
	verifier(not CatalogueCompagnons.colorer("fee", "noir") and CatalogueCompagnons.couleur("fee") == "menthe", "couleur inconnue refusée")
	verifier(not CatalogueCompagnons.colorer("lapin", "rose"), "pas de couleur pour un compagnon pas débloqué")
	verifier(CatalogueCompagnons.nom("fee") == "Paillette", "nom de départ")
	verifier(CatalogueCompagnons.renommer("fee", "Plume") and CatalogueCompagnons.nom("fee") == "Plume", "renommée Plume")
	verifier(not CatalogueCompagnons.renommer("fee", "Toto"), "seulement un nom de la liste")
	verifier(Sauvegarde.etoiles() == 2, "couleur et nom n'ont rien coûté")
	_remettre()


func test_trois_au_plus() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(200)
	for e in ["fee", "lapin", "dragon", "mouton"]:
		verifier(CatalogueCompagnons.debloquer(e), "%s débloqué" % e)
	verifier(Sauvegarde.etoiles() == 200 - 10 - 20 - 35 - 50, "les prix exacts sont dépensés")
	verifier(Array(CatalogueCompagnons.choisis()) == ["fee", "lapin", "dragon"], "les 3 premiers la suivent, dans l'ordre")
	verifier(not CatalogueCompagnons.est_choisi("mouton"), "le 4e reste à la maison")
	verifier(not CatalogueCompagnons.emmener("mouton", true), "pas de 4e compagnon")
	verifier(CatalogueCompagnons.emmener("lapin", false) and CatalogueCompagnons.emmener("mouton", true), "on en laisse un, on en emmène un autre")
	verifier(Array(CatalogueCompagnons.choisis()) == ["fee", "dragon", "mouton"], "3 compagnons")
	verifier(not CatalogueCompagnons.emmener("licorne", true), "pas débloqué : pas emmené")
	_remettre()


func test_sauvegarde_et_migration() -> void:
	var chemin := _dossier + "schema7.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 7, "etoiles": 23, "sac": {"cupcake": 1},
			"garde_robe": {"achats": [], "tenue": {"coiffure": "raie"}},
			"temps_jeu": {"date": JOUR, "utilise": 30.0, "gagne": 5}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA >= 8, "schéma actuel : 8 ou plus (9 depuis les magasins)")
	verifier(s.schema_lu == 7 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 7 lu, migré au schéma actuel")
	verifier(s.compagnons() == {"debloques": [], "choisis": [], "couleurs": {}, "noms": {}}, "aucun compagnon au départ")
	verifier(s.etoiles() == 23 and s.temps_jeu()["gagne"] == 5 and s.tenue() == {"coiffure": "raie"}, "le reste est gardé, les étoiles aussi")
	# Aller-retour : ce qui est écrit est relu à l'identique.
	var c := {"debloques": ["fee", "dragon", "lapin"], "choisis": ["dragon", "fee"], "couleurs": {"fee": "lilas"}, "noms": {"dragon": "Bulle"}}
	s.garder_compagnons(c)
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and lu["compagnons"]["choisis"] == ["dragon", "fee"], "écrit au schéma actuel")
	s.utiliser(chemin)
	verifier(s.compagnons() == c, "relu à l'identique")
	# Des données abîmées : nettoyées (doublons, choisis pas débloqués, plus de 3, mauvais types).
	s.garder_compagnons({"debloques": ["fee", "fee", "lapin", "dragon", "mouton", 7], "choisis": ["licorne", "fee", "lapin", "dragon", "mouton"],
			"couleurs": "rose", "noms": {"fee": 12}})
	var p: Dictionary = s.compagnons()
	verifier(p["debloques"] == ["fee", "lapin", "dragon", "mouton", "7"], "débloqués sans doublon")
	verifier(p["choisis"] == ["fee", "lapin", "dragon"], "3 choisis au plus, tous débloqués")
	verifier(p["couleurs"] == {} and p["noms"] == {"fee": "12"}, "couleurs et noms relus proprement")
	s.free()
	# Une sauvegarde du schéma 1 aussi.
	var chemin1 := _dossier + "schema1.json"
	f = FileAccess.open(chemin1, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 1, "etoiles": 12}))
	f.close()
	s = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin1)
	verifier(s.donnees["schema"] == SauvegardeScript.SCHEMA and s.etoiles() == 12 and s.compagnons()["debloques"] == [], "schéma 1 : migré au schéma actuel, sans compagnon")
	s.free()


func test_atelier_onglet_compagnons() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(14)
	var principal: Node = await _principal()
	await principal.entrer(6)
	principal.ouvrir_atelier()
	var a: Atelier = principal.atelier
	verifier(not principal.compagnons.visible, "les compagnons se cachent pendant l'atelier")
	a.montrer_onglet("compagnons")
	await get_tree().process_frame
	for e: String in CatalogueCompagnons.especes():
		var carte := a.find_child("Compagnon_" + e, true, false) as Button
		verifier(carte != null and carte.icon != null, "carte et vignette de %s" % e)
		if carte:
			verifier(carte.text.contains("%d étoiles" % CatalogueCompagnons.prix(e)), "%s : le prix est écrit (« %s »)" % [e, carte.text])
	verifier(a.compagnon_vu == "fee" and is_instance_valid(a.vitrine) and a.vitrine.espece == "fee", "la fée tourne dans la vitrine")
	verifier(not a.modele.visible, "la fille est cachée pendant l'onglet")
	var angle := a.vitrine.rotation.y
	await get_tree().create_timer(0.3, true).timeout
	verifier(absf(angle_difference(angle, a.vitrine.rotation.y)) > 0.05, "la vitrine tourne")
	# Pas assez d'étoiles : le bouton est grisé.
	a.voir_compagnon("lapin")
	var b := a.find_child("Debloquer", true, false) as Button
	verifier(b != null and b.disabled, "lapin (20) avec 14 étoiles : « Débloquer » grisé")
	verifier(a.find_child("Manque", true, false) != null, "il est écrit combien d'étoiles manquent")
	# Assez : une question avant de dépenser ; « Non » ne dépense rien.
	a.voir_compagnon("fee")
	b = a.find_child("Debloquer", true, false) as Button
	verifier(b != null and not b.disabled, "fée (10) avec 14 étoiles : « Débloquer » possible")
	b.pressed.emit()
	var oui := a.find_child("Oui", true, false) as Button
	var non := a.find_child("Non", true, false) as Button
	verifier(oui != null and non != null and Sauvegarde.etoiles() == 14, "la question « Oui / Non », rien dépensé")
	non.pressed.emit()
	verifier(Sauvegarde.etoiles() == 14 and not CatalogueCompagnons.est_debloque("fee"), "« Non » : rien dépensé")
	(a.find_child("Debloquer", true, false) as Button).pressed.emit()
	(a.find_child("Oui", true, false) as Button).pressed.emit()
	verifier(Sauvegarde.etoiles() == 4 and CatalogueCompagnons.est_choisi("fee"), "« Oui » : 10 étoiles dépensées, elle la suit")
	verifier(a.find_child("Emmener", true, false) != null, "« Laisser à la maison » proposé")
	# Couleur et nom au doigt.
	(a.find_child("Couleur_lilas", true, false) as Button).pressed.emit()
	(a.find_child("Nom_Myrtille", true, false) as Button).pressed.emit()
	verifier(CatalogueCompagnons.couleur("fee") == "lilas" and CatalogueCompagnons.nom("fee") == "Myrtille", "couleur et nom choisis")
	await get_tree().process_frame
	verifier(a.vitrine.couleur == "lilas", "la vitrine change de couleur")
	verifier(a.find_child("Compagnon_fee", true, false).text.begins_with("Myrtille"), "la carte porte son nom")
	a.fermer()
	await get_tree().process_frame
	verifier(principal.joueuse.get_node("Modele").visible, "la fille revient en fermant")
	verifier(principal.compagnons.visible and principal.compagnons.nombre() == 1, "la fée la suit")
	verifier(principal.compagnons.compagnons[0].couleur == "lilas", "dans sa couleur")
	principal.free()
	_remettre()


## Marche le long de `chemin` ([[entrée du joystick, secondes], …]) ; à chaque pas, chaque compagnon
## visible est hors des murs et des meubles, assez près d'elle, sans saut de position. Rend le
## nombre de téléportations.
func _marcher(principal: Node, chemin: Array, verifier_meubles := false) -> int:
	var joueuse: Joueuse = principal.joueuse
	var suite: SuiteCompagnons = principal.compagnons
	var camera: CameraSuivi = principal.camera
	camera.recentrage_auto = false
	camera.lacet = 0.0
	joueuse.simulation = true
	joueuse.set_physics_process(false)
	suite.set_process(false)
	suite.interpolation = false
	await get_tree().physics_frame
	var pas := 1.0 / Engine.physics_ticks_per_second
	var espace := suite.get_world_3d().direct_space_state
	var sonde := SphereShape3D.new()
	sonde.radius = 0.09
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sonde
	q.collision_mask = 1
	q.exclude = [joueuse.get_rid()]
	var avant: Array = []
	for e in suite.etats:
		avant.append(e["pos"])
	var teleportations := 0
	var echecs_mur := 0
	var echecs_meuble := 0
	var echecs_loin := 0
	var echecs_saut := 0
	for segment: Array in chemin:
		joueuse.entree_simulee = segment[0]
		for i in int(round(float(segment[1]) / pas)):
			joueuse.pas_de_physique(pas)
			suite.avancer(pas)
			var base := joueuse.global_position
			for k in suite.nombre():
				var c := suite.compagnons[k]
				var p: Vector3 = suite.etats[k]["pos"]
				var saut := p.distance_to(avant[k])
				avant[k] = p
				if saut > SuiteCompagnons.VITESSE_MAX * pas + 0.12:
					if c.apparition < 0.5:
						teleportations += 1
					else:
						echecs_saut += 1
				if c.apparition < 0.05:
					continue
				if c.apparition < 0.5:
					continue
				q.transform = Transform3D(Basis(), p)
				if not espace.intersect_shape(q, 1).is_empty():
					echecs_mur += 1
				if verifier_meubles and suite.dans_un_meuble(p, 0.0):
					echecs_meuble += 1
				# Au-delà de DISTANCE_MAX il rapetisse (0,35 s) avant de revenir : 1 m de marge en courant.
				if Vector2(p.x - base.x, p.z - base.z).length() > SuiteCompagnons.DISTANCE_MAX + 1.0:
					echecs_loin += 1
	verifier(echecs_mur == 0, "jamais dans un mur ni dans le décor (%d pas fautifs)" % echecs_mur)
	verifier(echecs_meuble == 0, "jamais dans un meuble posé (%d pas fautifs)" % echecs_meuble)
	verifier(echecs_loin == 0, "jamais trop loin d'elle (%d pas fautifs)" % echecs_loin)
	verifier(echecs_saut == 0, "mouvement continu, sans à-coup visible (%d sauts)" % echecs_saut)
	# Arrêtée : tous reviennent près d'elle, entiers et en vue.
	joueuse.entree_simulee = Vector2.ZERO
	for i in int(2.5 / pas):
		joueuse.pas_de_physique(pas)
		suite.avancer(pas)
	var base := joueuse.global_position
	for k in suite.nombre():
		var p: Vector3 = suite.etats[k]["pos"]
		verifier(Vector2(p.x - base.x, p.z - base.z).length() < 1.6, "compagnon %d revenu près d'elle (%.2f m)" % [k, Vector2(p.x - base.x, p.z - base.z).length()])
		verifier(suite.compagnons[k].apparition > 0.99, "compagnon %d bien là" % k)
		var r := PhysicsRayQueryParameters3D.create(base + Vector3.UP * SuiteCompagnons.POITRINE, p, 1, [joueuse.get_rid()])
		verifier(espace.intersect_ray(r).is_empty(), "compagnon %d en vue" % k)
	joueuse.simulation = false
	joueuse.set_physics_process(true)
	suite.set_process(true)
	suite.interpolation = true
	return teleportations


func test_suivre_dans_le_village() -> void:
	_rediriger()
	_donner(["fee", "lapin", "dragon"])
	var principal: Node = await _principal()
	var suite: SuiteCompagnons = principal.compagnons
	verifier(suite.nombre() == 3, "3 compagnons la suivent")
	for n in suite.find_children("*", "CollisionObject3D", true, false):
		verifier(false, "aucun corps physique dans la suite : ils ne la bloquent jamais (%s)" % n.name)
	# Sur la place : contre la fontaine, vers l'ouest, en courant vers les maisons du nord, contre une
	# façade, puis le long d'une clôture.
	var chemin := [[Vector2(0, -1), 2.0], [Vector2(-0.6, 0), 3.0], [Vector2(0, -1), 5.0], [Vector2(1, 0), 4.0],
			[Vector2(0, 1), 2.0], [Vector2(-1, -0.2), 6.0], [Vector2(0, 0.6), 3.0]]
	var depart: Vector3 = principal.joueuse.global_position
	var teleportations := await _marcher(principal, chemin)
	print("   (village : %d retours doux)" % teleportations)
	verifier(teleportations <= 6, "peu de retours doux (%d)" % teleportations)
	verifier(principal.joueuse.global_position.distance_to(depart) > 3.0, "elle a bien marché")
	# Une bonne réponse : ils se réjouissent.
	Sons.jouer("juste")
	verifier(suite.compagnons.all(func(c: Compagnon) -> bool: return c.est_joyeux()), "« juste » : un bond de joie")
	principal.free()
	_remettre()


func test_suivre_dans_ma_maison() -> void:
	_rediriger()
	_donner(["mouton", "licorne", "lapin"])
	var principal: Node = await _principal()
	await principal.entrer(6)
	var m: MaMaison = principal.ma_maison
	verifier(principal.compagnons.ma_maison == m, "la suite connaît les meubles posés de Ma maison")
	# Des meubles posés partout (sans collision : elle passe au travers, pas eux).
	var cases: Array = m.cases_utilisables(0)
	var inventaire: Array = m.inventaire()
	var n := mini(22, inventaire.size())
	for i in n:
		var k := int(float(i) * cases.size() / n) % cases.size()
		while not m.case_libre(cases[k]):
			k = (k + 1) % cases.size()
		m.poser(inventaire[i]["cle"], cases[k], i % 4)
	principal.compagnons.replacer()
	var chemin := [[Vector2(-0.6, 0), 3.0], [Vector2(0, -0.6), 4.0], [Vector2(0.6, 0), 5.0], [Vector2(0, 0.6), 3.0],
			[Vector2(1, 0), 4.0], [Vector2(0, -0.6), 2.0], [Vector2(-1, 0), 6.0], [Vector2(0, 1), 3.0]]
	var teleportations := await _marcher(principal, chemin, true)
	print("   (Ma maison : %d retours doux)" % teleportations)
	verifier(teleportations <= 6, "peu de retours doux (%d)" % teleportations)
	# Toujours dans la maison.
	var emprise: Rect2 = principal.interieur.emprise()
	for k in principal.compagnons.nombre():
		var p: Vector3 = principal.interieur.to_local(principal.compagnons.etats[k]["pos"])
		verifier(emprise.has_point(Vector2(p.x, p.z)), "compagnon %d dans la maison" % k)
	# Sortir : ils reviennent avec elle, devant la porte.
	await principal.sortir()
	var base: Vector3 = principal.joueuse.global_position
	for k in principal.compagnons.nombre():
		var p: Vector3 = principal.compagnons.etats[k]["pos"]
		verifier(Vector2(p.x - base.x, p.z - base.z).length() < 1.6, "dehors, compagnon %d près d'elle" % k)
	principal.free()
	_remettre()
