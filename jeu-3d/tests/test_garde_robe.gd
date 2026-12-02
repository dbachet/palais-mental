extends "res://tests/cas_de_test.gd"
## L'étape 6 : garde-robe (catalogue, achats, tenue gardée), accessoires, visage kawaii, budget du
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
			verifier(int(e.get("prix", -1)) >= 0, "%s:%s a un prix" % [categorie, id])
	verifier(GardeRobe.liste("couleur").size() == 12, "12 couleurs pastel")
	verifier(GardeRobe.liste("peau").size() == 4, "4 teintes de peau")
	verifier(GardeRobe.liste("coiffure").size() >= 3, "3 coiffures ou plus")
	for e: Dictionary in GardeRobe.liste("tenue"):
		for emplacement in PersonnageQuaternius.EMPLACEMENTS:
			verifier(GardeRobe.existe(emplacement, str(e[emplacement])), "tenue %s : %s connu" % [e["id"], emplacement])
			var source := str(GardeRobe.element(emplacement, str(e[emplacement])).get("source", ""))
			verifier(PersonnageQuaternius.SOURCES.has(source), "%s:%s : source « %s » connue" % [emplacement, e[emplacement], source])
	for e: Dictionary in GardeRobe.liste("coiffure"):
		verifier(PersonnageQuaternius.COIFFURES.has(str(e["id"])), "coiffure %s connue du personnage" % e["id"])
	for e: Dictionary in GardeRobe.liste("accessoire"):
		verifier(str(e["id"]) in Accessoires.NOMS, "accessoire %s construit par Accessoires" % e["id"])
	# Un kit de départ gratuit, et des choses à gagner.
	for categorie in ["couleur", "haut", "bas", "chaussures", "coiffure", "accessoire", "tenue"]:
		var gratuits := GardeRobe.liste(categorie).filter(func(e: Dictionary) -> bool: return int(e["prix"]) == 0)
		var payants := GardeRobe.liste(categorie).filter(func(e: Dictionary) -> bool: return int(e["prix"]) > 0)
		verifier(not gratuits.is_empty() and not payants.is_empty(), "%s : du gratuit et du payant" % categorie)
	_rediriger()
	verifier(GardeRobe.manquants(GardeRobe.tenue_defaut()).is_empty(), "la tenue de départ est à elle")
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


## Retour iPad : « le visage reste visible quand on tourne la caméra ». Le lissage du visage
## ramenait aussi l'arrière du crâne et les côtés de la tête sur le dôme de devant. La tête
## préparée doit garder son arrière (comme le corps d'origine) et aucun sommet tourné vers
## l'arrière ne doit porter le visage (UV2 dans [0, 1]).
func test_tete_pleine_de_dos() -> void:
	var tete := load(PersonnageQuaternius.TETE_RES) as Mesh
	var a := tete.surface_get_arrays(0)
	var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var visage_derriere := 0
	for v in sommets.size():
		var dedans := uv2[v].x >= 0.0 and uv2[v].x <= 1.0 and uv2[v].y >= 0.0 and uv2[v].y <= 1.0
		# Tourné vers l'arrière, ou derrière les oreilles (les tempes, vers z = -0,04, en sont).
		if dedans and (normales[v].z < 0.0 or sommets[v].z < -0.06):
			visage_derriere += 1
	verifier(visage_derriere == 0, "aucun sommet de l'arrière de la tête ne porte le visage (%d)" % visage_derriere)
	# La même tête découpée dans le corps d'origine, sans visage kawaii.
	var instance := (load(PersonnageQuaternius.CORPS) as PackedScene).instantiate()
	var corps := instance.get_node("Armature/Skeleton3D/Superhero_Female") as MeshInstance3D
	var origine := MasqueCorps.garder_os(corps.mesh, corps.skin).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	instance.free()
	# Dans la zone du visage (en x et y), la tête va toujours aussi loin vers l'arrière, et y a
	# autant de sommets (rien n'a été tiré vers l'avant).
	var zone := func(p: Vector3) -> bool: return absf(p.x) < 0.05 and p.y > 1.56 and p.y < 1.68
	var etendue := func(liste: PackedVector3Array) -> Vector2:
		var z_min := INF
		var derriere := 0
		for p in liste:
			if zone.call(p):
				z_min = minf(z_min, p.z)
				if p.z < -0.03:
					derriere += 1
		return Vector2(z_min, derriere)
	var avant: Vector2 = etendue.call(origine)
	var apres: Vector2 = etendue.call(sommets)
	verifier(avant.x < -0.08, "repère : l'arrière du crâne d'origine est derrière z = -0,08 (%.3f)" % avant.x)
	verifier_proche(apres.x, avant.x, 0.005, "l'arrière du crâne reste à sa place")
	verifier(apres.y >= avant.y * 0.95, "l'arrière du crâne garde ses sommets (%d sur %d)" % [apres.y, avant.y])


# ---------------------------------------------------------------------------------------
# Achats, tenue gardée, migration
# ---------------------------------------------------------------------------------------

func test_achat() -> void:
	_rediriger()
	var depart := Sauvegarde.etoiles()
	verifier(depart == 0, "sauvegarde neuve : 0 étoile")
	verifier(GardeRobe.possede("accessoire", "noeud"), "le nœud (gratuit) est à elle d'emblée")
	verifier(not GardeRobe.possede("accessoire", "lunettes"), "les lunettes ne sont pas à elle")
	verifier(not GardeRobe.acheter("accessoire", "lunettes"), "pas d'achat sans étoiles")
	verifier(not GardeRobe.possede("accessoire", "lunettes") and Sauvegarde.etoiles() == 0, "rien n'a changé")
	Sauvegarde.ajouter_etoiles(12)
	var prix := GardeRobe.prix("accessoire", "lunettes")
	verifier(GardeRobe.acheter("accessoire", "lunettes"), "achat avec assez d'étoiles")
	verifier(Sauvegarde.etoiles() == 12 - prix, "étoiles débitées (%d)" % Sauvegarde.etoiles())
	verifier(GardeRobe.possede("accessoire", "lunettes"), "les lunettes sont à elle")
	verifier(GardeRobe.possede("couleur", str(GardeRobe.element("accessoire", "lunettes")["couleur"])), "avec leur couleur d'origine")
	verifier(not GardeRobe.acheter("accessoire", "lunettes"), "pas deux fois le même achat")
	verifier(Sauvegarde.etoiles() == 12 - prix, "pas de second débit")
	verifier(not GardeRobe.acheter("accessoire", "inconnu"), "élément inconnu : refusé")
	# Une tenue complète donne ses pièces et ses couleurs.
	Sauvegarde.ajouter_etoiles(100)
	verifier(GardeRobe.acheter("tenue", "exploratrice"), "tenue complète achetée")
	var e := GardeRobe.element("tenue", "exploratrice")
	for emplacement in PersonnageQuaternius.EMPLACEMENTS:
		verifier(GardeRobe.possede(emplacement, str(e[emplacement])), "la tenue donne le %s" % emplacement)
	verifier(GardeRobe.manquants(GardeRobe.avec_tenue_complete(GardeRobe.tenue_defaut(), "exploratrice")).is_empty(),
			"la tenue complète se porte sans autre achat")
	# Relu après redémarrage.
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(_dossier + "sauvegarde.json")
	verifier(relue.possede("accessoire:lunettes") and relue.etoiles() == Sauvegarde.etoiles(), "achats et étoiles écrits")
	relue.free()
	_remettre()


func test_tenue_gardee_apres_redemarrage() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(100)
	GardeRobe.acheter("coiffure", "raie")
	GardeRobe.acheter("accessoire", "couronne")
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
	verifier(s.acheter(["accessoire:sac"], 12) and s.etoiles() == 5, "achat possible après migration")
	s.free()
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and lu["garde_robe"]["achats"] == ["accessoire:sac"], "écrite au schéma actuel")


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
	verifier(modele.process_mode == Node.PROCESS_MODE_ALWAYS, "elle bouge encore (repos, rotation)")
	var angle := modele.rotation.y
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(not is_equal_approx(modele.rotation.y, angle), "elle tourne doucement")
	# Les onglets.
	for o in Atelier.ONGLETS:
		atelier.montrer_onglet(o)
		verifier(atelier.onglet == o and atelier.get_node_or_null("Panneau") != null, "onglet %s" % o)
		var cartes := atelier.find_children("Carte_*", "Button", true, false)
		verifier(cartes.size() >= 4, "onglet %s : des vignettes (%d)" % [o, cartes.size()])
	# Essai immédiat d'une pièce qui n'est pas à elle : portée, mais pas gardée.
	atelier.montrer_onglet("accessoires")
	atelier.choisir("accessoire", "couronne")
	var p := modele.personnage
	verifier(p.accessoires.any(func(a: Array) -> bool: return a[0] == "couronne"), "la couronne est essayée")
	verifier(not atelier.bouton_acheter.disabled, "« Acheter » proposé")
	atelier.demander_achat()
	verifier(not atelier.get_node("Confirmation").visible, "pas de confirmation sans étoiles")
	verifier(not atelier.garder(), "« Garder » refusé tant que la couronne n'est pas achetée")
	verifier(GardeRobe.tenue_portee()["accessoires"].is_empty(), "la tenue gardée n'a pas changé")
	# Avec des étoiles : confirmation, achat, garder.
	Sauvegarde.ajouter_etoiles(20)
	atelier.demander_achat()
	verifier(atelier.get_node("Confirmation").visible, "confirmation de l'achat")
	atelier.confirmer_achat()
	verifier(GardeRobe.possede("accessoire", "couronne") and Sauvegarde.etoiles() == 20 - GardeRobe.prix("accessoire", "couronne"),
			"couronne achetée, étoiles débitées")
	verifier(atelier.garder(), "« Garder cette tenue »")
	verifier(GardeRobe.tenue_portee()["accessoires"] == ["couronne"], "la couronne est gardée")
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
