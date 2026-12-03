extends "res://tests/cas_de_test.gd"
## L'étape 6 : garde-robe (catalogue, tout gratuit depuis le 2 déc. 2026, tenue gardée), accessoires, visage kawaii, budget du
## personnage et atelier (dans « Ma maison », le monde figé).
## La Sauvegarde est redirigée vers user://tests_garde_robe/… le temps de chaque test.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_garde_robe/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")


func _remettre() -> void:
	get_tree().paused = false
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _nouveau_modele() -> ModelePersonnage:
	var modele := ModelePersonnage.new()
	add_child(modele)
	await get_tree().process_frame
	return modele


# ---------------------------------------------------------------------------------------
# Catalogue
# ---------------------------------------------------------------------------------------

func test_catalogue_valide() -> void:
	for categorie: String in GardeRobe.SECTIONS:
		var liste := GardeRobe.liste(categorie)
		verifier(not liste.is_empty(), "catégorie « %s » non vide" % categorie)
		var ids := {}
		for e: Dictionary in liste:
			var id := str(e.get("id", ""))
			verifier(id != "" and not ids.has(id), "%s : identifiant « %s » unique" % [categorie, id])
			ids[id] = true
			verifier(str(e.get("nom", "")) != "", "%s:%s a un nom" % [categorie, id])
			verifier(not e.has("prix"), "%s:%s n'a plus de prix (tout est gratuit)" % [categorie, id])
	verifier(GardeRobe.liste("couleur").size() == 12, "12 couleurs pastel")
	verifier(GardeRobe.liste("peau").size() == 4, "4 teintes de peau")
	verifier(GardeRobe.liste("coiffure").size() >= 3, "3 coiffures ou plus")
	for e: Dictionary in GardeRobe.liste("tenue"):
		for emplacement in PersonnageQuaternius.EMPLACEMENTS:
			verifier(GardeRobe.existe(emplacement, str(e[emplacement])), "tenue %s : %s connu" % [e["id"], emplacement])
			var source := str(GardeRobe.element(emplacement, str(e[emplacement])).get("source", ""))
			verifier(PersonnageQuaternius.source_connue(source), "%s:%s : source « %s » connue" % [emplacement, e[emplacement], source])
	for e: Dictionary in GardeRobe.liste("coiffure"):
		verifier(PersonnageQuaternius.COIFFURES.has(str(e["id"])), "coiffure %s connue du personnage" % e["id"])
	for e: Dictionary in GardeRobe.liste("accessoire"):
		verifier(str(e["id"]) in Accessoires.NOMS, "accessoire %s construit par Accessoires" % e["id"])
	# Tout est gratuit : chaque élément du catalogue est à elle, sans étoiles.
	_rediriger()
	verifier(Sauvegarde.etoiles() == 0, "sauvegarde neuve : 0 étoile")
	for categorie: String in GardeRobe.SECTIONS:
		for e: Dictionary in GardeRobe.liste(categorie):
			verifier(GardeRobe.possede(categorie, str(e["id"])), "%s:%s est à elle" % [categorie, e["id"]])
	verifier(not GardeRobe.possede("accessoire", "inconnu"), "un élément inconnu n'existe pas")
	_remettre()


func test_tenue_propre() -> void:
	var t := GardeRobe.tenue_propre({"haut": "inconnu", "coiffure": "longs", "accessoires": Array(Accessoires.NOMS) + ["x", "noeud"],
			"couleurs": {"haut": "bleu_nuit"}, "maquillage": {"levres": "rose", "paillettes": true}})
	var depart := GardeRobe.tenue_defaut()
	verifier(t["haut"] == depart["haut"], "un haut inconnu reprend celui de départ")
	verifier(t["coiffure"] == "longs", "une coiffure connue est gardée")
	verifier(t["accessoires"].size() == Accessoires.MAXIMUM, "8 accessoires au plus (%d)" % t["accessoires"].size())
	verifier(not t["accessoires"].has("x"), "accessoire inconnu retiré")
	verifier(t["couleurs"]["haut"] == depart["couleurs"]["haut"], "couleur inconnue : celle de départ")
	for a: String in t["accessoires"]:
		verifier(GardeRobe.existe("couleur", t["couleurs"][a]), "l'accessoire %s a une couleur" % a)
	verifier(t["maquillage"]["levres"] == "rose" and t["maquillage"]["paillettes"] == true, "maquillage gardé")
	verifier(GardeRobe.tenue_propre("n'importe quoi") == depart, "pas un dictionnaire : la tenue de départ")


# ---------------------------------------------------------------------------------------
# Assemblage et budget
# ---------------------------------------------------------------------------------------

func test_chaque_piece_s_assemble() -> void:
	_rediriger()
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		_remettre()
		return
	var depart := GardeRobe.tenue_defaut()
	for emplacement in PersonnageQuaternius.EMPLACEMENTS:
		for e: Dictionary in GardeRobe.liste(emplacement):
			var t := depart.duplicate(true)
			t[emplacement] = str(e["id"])
			GardeRobe.appliquer(p, t)
			var noeud := p.squelette.get_node_or_null(PersonnageQuaternius.NOEUDS[emplacement]) as MeshInstance3D
			verifier(noeud != null and noeud.mesh != null and p.pieces[emplacement] == str(e["source"]),
					"%s « %s » porté" % [emplacement, e["id"]])
	for e: Dictionary in GardeRobe.liste("coiffure"):
		var t := depart.duplicate(true)
		t["coiffure"] = str(e["id"])
		GardeRobe.appliquer(p, t)
		await get_tree().process_frame
		verifier(p.coiffure == str(e["id"]) and p.squelette.find_children("Cheveux*", "MeshInstance3D", false, false).size() == 1,
				"coiffure « %s » portée, seule" % e["id"])
	for nom in Accessoires.NOMS:
		var t := depart.duplicate(true)
		t["accessoires"] = [nom]
		GardeRobe.appliquer(p, t)
		await get_tree().process_frame
		var acc := p.squelette.get_node_or_null("Accessoires") as MeshInstance3D
		verifier(acc != null and MasqueCorps.nombre_triangles(acc.mesh) > 0, "accessoire « %s » porté" % nom)
		if acc:
			verifier(acc.get_node_or_null(acc.skeleton) == p.squelette and acc.skin != null, "%s skinné sur le squelette" % nom)
	for e: Dictionary in GardeRobe.liste("peau"):
		var t := depart.duplicate(true)
		t["peau"] = str(e["id"])
		GardeRobe.appliquer(p, t)
		var teinte: Color = (p.materiau("peau") as ShaderMaterial).get_shader_parameter("teinte_peau")
		verifier(teinte.is_equal_approx(e["couleur"]), "teinte de peau « %s »" % e["id"])
	_remettre()


func test_combinaison_typique_et_budget() -> void:
	_rediriger()
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		_remettre()
		return
	# Tenue complète + coiffure + 2 accessoires + maquillage.
	var t := GardeRobe.avec_tenue_complete(GardeRobe.tenue_defaut(), "exploratrice")
	t["coiffure"] = "longs"
	t["accessoires"] = ["noeud", "lunettes"]
	t["maquillage"] = {"fard": "lavande", "blush": "rose", "levres": "corail", "paillettes": true}
	GardeRobe.appliquer(p, t)
	await get_tree().process_frame
	verifier(p.pieces == {"haut": "exploratrice", "bas": "exploratrice", "chaussures": "exploratrice"}, "tenue complète portée")
	verifier(p.accessoires.size() == 2, "2 accessoires")
	var peau := p.materiau("peau") as ShaderMaterial
	verifier(float(peau.get_shader_parameter("force_fard")) > 0.0 and float(peau.get_shader_parameter("force_levres")) > 0.0
			and float(peau.get_shader_parameter("force_paillettes")) > 0.0, "maquillage appliqué")
	verifier((peau.get_shader_parameter("couleur_levres") as Color).is_equal_approx(GardeRobe.couleur("levres", "corail")),
			"rouge à lèvres corail")
	var m := p.mesures()
	verifier(m["surfaces"] + m["ombres"] <= 25 and m["triangles"] <= 45000,
			"combinaison typique dans le budget (%d appels, %d triangles)" % [m["surfaces"] + m["ombres"], m["triangles"]])
	# Le pire cas : les pièces les plus lourdes et 8 accessoires.
	var pire := t.duplicate(true)
	pire["coiffure"] = "chignons"
	pire["accessoires"] = Array(Accessoires.NOMS)
	GardeRobe.appliquer(p, pire)
	await get_tree().process_frame
	verifier(p.accessoires.size() == Accessoires.MAXIMUM, "8 accessoires à la fois")
	m = p.mesures()
	verifier(m["surfaces"] + m["ombres"] <= 25, "au plus 25 appels de dessin, ombres comprises (%d)" % (m["surfaces"] + m["ombres"]))
	verifier(m["triangles"] <= 45000, "au plus 45 000 triangles (%d)" % m["triangles"])
	# Plus de 8 : les 8 premiers seulement.
	var neuf: Array = []
	for nom in Accessoires.NOMS:
		neuf.append([nom, Color.WHITE])
	neuf.append(["noeud", Color.WHITE])
	p.definir_accessoires(neuf)
	verifier(p.accessoires.size() == Accessoires.MAXIMUM, "jamais plus de 8 accessoires")
	_remettre()


func test_accessoires_prepares_a_jour() -> void:
	# assets/genere/accessoires/*.tres doivent correspondre à un nouveau calcul
	# (sinon : relancer outils/preparer_personnage.gd).
	for nom in Accessoires.NOMS:
		verifier(ResourceLoader.exists(Accessoires.chemin(nom)), "%s préparé" % nom)
		var enregistre := Accessoires.charger(nom)
		var calcule := Accessoires.construire(nom)
		verifier(MasqueCorps.nombre_triangles(enregistre) == MasqueCorps.nombre_triangles(calcule)
				and enregistre.get_surface_count() == calcule.get_surface_count(), "%s.tres est à jour" % nom)
		verifier(MasqueCorps.nombre_triangles(calcule) <= 1500, "%s : petit (%d triangles)" % [nom, MasqueCorps.nombre_triangles(calcule)])


func test_visage_kawaii() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	var tete := p.squelette.get_node("Tete") as MeshInstance3D
	verifier(tete.get_surface_override_material(0) is ShaderMaterial, "la tête utilise le shader du visage")
	var tableaux := tete.mesh.surface_get_arrays(0)
	verifier(tableaux[Mesh.ARRAY_TEX_UV2] != null, "la tête a ses coordonnées de visage (UV2)")
	var peau := tete.get_surface_override_material(0) as ShaderMaterial
	for nom in ["visage_couleur", "visage_masques", "visage_sourcils", "texture_peau"]:
		verifier(peau.get_shader_parameter(nom) is Texture2D, "texture %s chargée" % nom)
	verifier(float(peau.get_shader_parameter("force_blush")) > 0.0, "joues roses par défaut")


## Retour iPad : « le visage reste visible quand on tourne la caméra ». Depuis la vraie chibi
## (lot 2), la tête est une sphère construite (TeteChibi) : aucun sommet tourné vers l'arrière ne
## doit porter le visage (UV2 dans [0, 1]), et la tête est pleine de dos (l'arrière du crâne au fond
## de la sphère, avec ses sommets, et aucun trou : chaque arête de la sphère a deux triangles).
func test_tete_pleine_de_dos() -> void:
	var tete := load(PersonnageQuaternius.TETE_RES) as Mesh
	var a := tete.surface_get_arrays(0)
	var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var visage_derriere := 0
	for v in sommets.size():
		var dedans := uv2[v].x >= 0.0 and uv2[v].x <= 1.0 and uv2[v].y >= 0.0 and uv2[v].y <= 1.0
		# Tourné vers l'arrière, ou derrière les oreilles.
		if dedans and (normales[v].z < 0.0 or sommets[v].z < -0.06):
			visage_derriere += 1
	verifier(visage_derriere == 0, "aucun sommet de l'arrière de la tête ne porte le visage (%d)" % visage_derriere)
	# Dans la zone du visage (en x et y), la tête va jusqu'au fond de la sphère, avec des sommets.
	var z_min := INF
	var derriere := 0
	for p in sommets:
		if absf(p.x) < 0.05 and p.y > 1.56 and p.y < 1.68:
			z_min = minf(z_min, p.z)
			if p.z < TeteChibi.C.z - 0.05:
				derriere += 1
	verifier_proche(z_min, TeteChibi.surface(Vector3.FORWARD).z, 0.006, "l'arrière du crâne est au fond de la sphère")
	verifier(derriere >= 20, "l'arrière du crâne a ses sommets (%d)" % derriere)
	# Aucun trou dans la sphère (les arêtes du bord sont celles du cou, ouvert en bas et en haut).
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var aretes := {}
	for t in range(0, index.size(), 3):
		for k in 3:
			var i0 := index[t + k]
			var i1 := index[t + (k + 1) % 3]
			var cle := Vector2i(mini(i0, i1), maxi(i0, i1))
			aretes[cle] = int(aretes.get(cle, 0)) + 1
	var bords := 0
	for cle: Vector2i in aretes:
		if aretes[cle] != 2 and sommets[cle.x].y > 1.565 and sommets[cle.y].y > 1.565:
			bords += 1
	verifier(bords == 0, "la tête est fermée (%d arêtes de bord)" % bords)


# ---------------------------------------------------------------------------------------
# Tenue gardée, migration
# ---------------------------------------------------------------------------------------

func test_tenue_gardee_apres_redemarrage() -> void:
	_rediriger()
	var t := GardeRobe.tenue_defaut()
	t["coiffure"] = "raie"
	t["accessoires"] = ["couronne", "noeud"]
	t["couleurs"]["haut"] = "menthe"
	t = GardeRobe.tenue_propre(t)
	Sauvegarde.garder_tenue(t)
	# « Redémarrage » : la sauvegarde est relue, un nouveau personnage la porte.
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	verifier(GardeRobe.tenue_portee() == t, "la tenue gardée est relue")
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if verifier(p != null, "personnage assemblé"):
		verifier(p.coiffure == "raie", "coiffure gardée portée")
		verifier(p.accessoires.size() == 2 and p.accessoires[0][0] == "couronne", "accessoires gardés portés")
		verifier(p.couleur_de("haut").is_equal_approx(GardeRobe.couleur("couleur", "menthe")), "couleur du haut gardée")
		# Une autre tenue gardée (depuis l'atelier) : le personnage la porte aussitôt.
		var autre := t.duplicate(true)
		autre["coiffure"] = "longs"
		Sauvegarde.garder_tenue(autre)
		verifier(p.coiffure == "longs", "nouvelle tenue gardée portée tout de suite")
	_remettre()


func test_migration_schema_2_vers_3() -> void:
	var chemin := _dossier + "ancienne.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 2, "etoiles": 17, "sac": {"cupcake": 1}, "meubles": {"lamp": 1},
			"reglages": {"vitesse_lettres": 0.8}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA >= 3, "schéma actuel : 3 ou plus (4 depuis l'étape 7)")
	verifier(s.schema_lu == 2 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 2 lu, migré au schéma actuel")
	verifier(s.etoiles() == 17 and s.quantite("cupcake") == 1 and s.nombre_meubles("lamp") == 1, "le reste est gardé")
	verifier(s.donnees["garde_robe"] == {"achats": [], "tenue": {}}, "garde-robe vide ajoutée")
	verifier(GardeRobe.tenue_propre(s.tenue()) == GardeRobe.tenue_defaut(), "tenue de départ")
	s.garder_tenue({"coiffure": "raie"})
	s.free()
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and lu["garde_robe"]["tenue"] == {"coiffure": "raie"}
			and int(lu["etoiles"]) == 17, "écrite au schéma actuel, étoiles gardées")


# ---------------------------------------------------------------------------------------
# L'atelier
# ---------------------------------------------------------------------------------------

func test_atelier_fige_le_monde() -> void:
	_rediriger()
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	var interieur: Interieur = principal.interieur
	if not verifier(interieur != null and interieur.miroir != Vector3.INF, "Ma maison a un miroir"):
		principal.free()
		_remettre()
		return
	var joueuse: Joueuse = principal.joueuse
	var miroir := interieur.global_transform * interieur.miroir
	# Loin du miroir : pas de bouton « Atelier » ; à 1,5 m : le bouton.
	joueuse.global_position = miroir + Vector3(0, 0.05, 2.6)
	await get_tree().process_frame
	verifier(principal.cible_proche().get("type", "") != "atelier", "à 2,6 m : pas d'atelier")
	joueuse.global_position = miroir + Vector3(0, 0.05, 1.5)
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.cible_proche().get("type", "") == "atelier", "à 1,5 m : l'atelier")
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Atelier", "bouton « Atelier »")
	principal._action()
	var atelier: Atelier = principal.atelier
	verifier(atelier.est_ouvert() and atelier.visible, "l'atelier est ouvert")
	verifier(get_tree().paused, "le monde est figé")
	verifier(not principal.joystick.visible and not principal.bouton_action.visible, "joystick et boutons cachés")
	verifier(get_viewport().get_camera_3d().name == "CameraAtelier", "caméra de l'atelier")
	verifier(joueuse.global_position.distance_to(miroir) < 1.2, "la joueuse est devant le miroir")
	var modele: ModelePersonnage = joueuse.get_node("Modele")
	verifier(modele.process_mode == Node.PROCESS_MODE_ALWAYS, "elle bouge encore (animation de repos)")
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(modele.rotation.y == 0.0, "elle reste immobile, de face (plus de rotation toute seule)")
	# Les onglets.
	for o in Atelier.ONGLETS:
		atelier.montrer_onglet(o)
		verifier(atelier.onglet == o and atelier.get_node_or_null("Panneau") != null, "onglet %s" % o)
		# Lot 4 : l'onglet Compagnons a ses propres cartes (« Compagnon_* », avec leur prix en
		# étoiles : tests/test_compagnons.gd).
		var cartes := atelier.find_children("Compagnon_*" if o == "compagnons" else "Carte_*", "Button", true, false)
		verifier(cartes.size() >= 4, "onglet %s : des vignettes (%d)" % [o, cartes.size()])
	# Tout est gratuit (sauf les compagnons) : ni prix, ni « Acheter », ni confirmation ; le compteur
	# d'étoiles reste.
	verifier(atelier.find_child("Acheter", true, false) == null and atelier.find_child("Confirmation", true, false) == null,
			"plus de bouton « Acheter » ni de confirmation")
	verifier((atelier.find_child("Etoiles", true, false) as Label).visible, "le compteur d'étoiles reste visible")
	for o in Atelier.ONGLETS:
		atelier.montrer_onglet(o)
		for c: Button in atelier.find_children("Carte_*", "Button", true, false):
			verifier(RegEx.create_from_string("\\d+\\s*étoile").search(c.text) == null and not c.text.contains("à toi") and not c.text.contains("\n"),
					"onglet %s : la carte ne montre que le nom (%s)" % [o, c.text.replace("\n", " / ")])
	# Essai immédiat de n'importe quelle pièce, gardée sans étoiles.
	atelier.montrer_onglet("accessoires")
	atelier.choisir("accessoire", "couronne")
	var p := modele.personnage
	verifier(p.accessoires.any(func(a: Array) -> bool: return a[0] == "couronne"), "la couronne est essayée")
	verifier(Sauvegarde.etoiles() == 0, "sans aucune étoile")
	verifier(atelier.garder(), "« Garder cette tenue » sans rien acheter")
	verifier(GardeRobe.tenue_portee()["accessoires"] == ["couronne"], "la couronne est gardée")
	verifier(Sauvegarde.etoiles() == 0, "aucune étoile dépensée")
	# Un essai non gardé disparaît en fermant.
	atelier.choisir("coiffure", "longs")
	verifier(p.coiffure == "longs", "coiffure essayée")
	atelier.fermer()
	await get_tree().process_frame
	verifier(not atelier.est_ouvert() and not get_tree().paused, "fermé : le monde repart")
	verifier(principal.joystick.visible, "joystick revenu")
	verifier(get_viewport().get_camera_3d() == principal.camera.camera, "caméra de suivi revenue")
	verifier(p.coiffure == GardeRobe.tenue_portee()["coiffure"], "l'essai non gardé est retiré")
	verifier(p.accessoires.size() == 1 and p.accessoires[0][0] == "couronne", "la tenue gardée reste")
	# Toucher le miroir ouvre aussi l'atelier.
	await get_tree().process_frame
	var cam: Camera3D = principal.camera.camera
	var cible := interieur.global_transform * (interieur.miroir + Vector3(0, 0.95, 0))
	if verifier(not cam.is_position_behind(cible), "le miroir est devant la caméra"):
		verifier(principal.toucher_ecran(cam.unproject_position(cible)), "toucher le miroir")
		verifier(atelier.est_ouvert() and get_tree().paused, "l'atelier s'ouvre au toucher")
		atelier.fermer()
	principal.free()
	_remettre()
