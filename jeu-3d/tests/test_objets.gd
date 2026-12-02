extends "res://tests/cas_de_test.gd"
## Les objets des cachettes (retour de Damien sur l'iPad : « les objets sont invisibles », « sur
## mental palace, on voyait les objets ») : en « Interrogation », chaque cachette utilisée montre le
## même objet qu'en « Apprendre », au même endroit, et toucher l'objet ouvre la carte
## d'interrogation ; les objets sont visibles (dans l'arbre, boîte englobante non vide qui les
## contient tous, couleurs dans les sommets sans texture, dans le champ de la caméra quand on
## s'en approche) et assez grands.

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_objets/%d_%d/" % [Time.get_ticks_usec(), randi()]


func _rediriger() -> void:
	Listes.racine_listes = _dossier + "listes/"
	Listes.fichier_progression = _dossier + "progression.json"
	Listes.dossier_import = _dossier + "import/"
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	Listes.demarrer()


func _remettre() -> void:
	get_tree().paused = false
	Listes.racine_listes = "user://listes/"
	Listes.fichier_progression = ProgressionListes.CHEMIN_DEFAUT
	Listes.dossier_import = Listes.DOSSIER_IMPORT
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
	Listes.demarrer()


func _attendre(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _principal() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	(principal.camera as CameraSuivi).recentrage_auto = false
	return principal


## Entre dans la maison `n` par le choix devant la porte, avec le bouton `bouton` du choix.
func _entrer_par_la_porte(principal: Node, n: int, bouton: String) -> void:
	var maison: MaisonExterieure = principal.village.maison(n)
	principal.joueuse.global_position = maison.point_devant(1.0) + Vector3(0, 0.05, 0)
	await _attendre(2)
	principal.bouton_action.pressed.emit()
	(principal.choix_porte.get(bouton) as Button).pressed.emit()
	await _attendre(3)


## Les objets de la pièce (cachette -> { objet, position }) d'une session Apprendre ou Interrogation.
func _poses(cachettes: Array) -> Dictionary:
	var resultat := {}
	for c: Dictionary in cachettes:
		resultat[int(c["cachette"])] = {"objet": c["objet"], "position": c["position"]}
	return resultat


## Le maillage des objets est-il visible et bien formé ? `cachettes` : celles de la session.
func _verifier_maillage(principal: Node, mi: MeshInstance3D, cachettes: Array, nom: String) -> void:
	if not verifier(mi != null and is_instance_valid(mi), "%s : un maillage d'objets" % nom):
		return
	verifier(mi.is_visible_in_tree(), "%s : objets visibles (visible dans l'arbre)" % nom)
	verifier(mi.visibility_range_end == 0.0 and mi.visibility_range_begin == 0.0, "%s : pas de plage de visibilité" % nom)
	verifier(mi.mesh != null and mi.mesh.get_surface_count() == 1, "%s : une seule surface (un appel de dessin)" % nom)
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return
	var boite := mi.get_aabb()
	verifier(boite.size.x > 0.3 and boite.size.y > 0.1 and boite.size.z > 0.3, "%s : boîte englobante non vide (%s)" % [nom, boite])
	verifier(mi.custom_aabb.has_volume(), "%s : boîte englobante explicite" % nom)
	var arrays := mi.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var couleurs: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	verifier(sommets.size() > 100 * cachettes.size(), "%s : des sommets pour chaque objet (%d)" % [nom, sommets.size()])
	var maille := AABB(sommets[0], Vector3.ZERO)
	for p in sommets:
		maille = maille.expand(p)
	verifier(mi.custom_aabb.encloses(maille) and mi.mesh.get_aabb().grow(0.001).encloses(maille), "%s : la boîte englobante contient tous les sommets" % nom)
	# Couleurs lues dans la colormap : variées, opaques, ni toutes blanches ni toutes noires.
	var teintes := {}
	var opaques := true
	for c in couleurs:
		teintes[c.to_html(false)] = true
		opaques = opaques and c.a >= 0.99
	verifier(couleurs.size() == sommets.size() and teintes.size() >= 12 and opaques, "%s : couleurs dans les sommets (%d teintes)" % [nom, teintes.size()])
	var matiere := mi.mesh.surface_get_material(0) as StandardMaterial3D
	verifier(matiere != null and matiere.vertex_color_use_as_albedo and matiere.albedo_texture == null
			and matiere.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "%s : matériau opaque, couleurs des sommets, sans texture" % nom)
	# Chaque objet est dans la boîte, et dans le champ de la caméra quand la joueuse s'en approche
	# (à 1,6 m, tournée vers lui, comme pour « Regarder »).
	var camera: Camera3D = principal.camera.camera
	var piece: Transform3D = principal.interieur.global_transform
	var taille_min := INF
	for c: Dictionary in cachettes:
		var centre: Vector3 = c["centre"]
		verifier(boite.has_point(centre), "%s : l'objet de la cachette %d est dans la boîte" % [nom, c["cachette"]])
		var vers_milieu := Vector3(-centre.x, 0, -centre.z)
		var depart: Vector3 = Vector3(centre.x, 0.05, centre.z) + (vers_milieu.normalized() * 1.6 if vers_milieu.length() > 0.01 else Vector3(0, 0, 1.6))
		var regard := Vector3(centre.x, 0, centre.z) - Vector3(depart.x, 0, depart.z)
		principal._placer(piece * depart, atan2(regard.x, regard.z))
		var g := piece * centre
		verifier(camera.is_position_in_frustum(g), "%s : objet %d dans le champ de la caméra" % [nom, c["cachette"]])
		# Sa plus grande dimension, vue de face (à plat à l'écran).
		var taille := Assembleur.boite_modele(ObjetsATrouver.chemin(c["objet"])).size * ObjetsATrouver.echelle(c["objet"])
		var demi := maxf(taille.x, maxf(taille.y, taille.z)) * 0.5
		var cote := camera.global_basis.x * demi
		taille_min = minf(taille_min, camera.unproject_position(g - cote).distance_to(camera.unproject_position(g + cote)))
	# Assez grand pour se voir : au moins 40 points à l'écran (820 de haut) en s'approchant.
	var echelle := 820.0 / principal.get_viewport().get_visible_rect().size.y
	verifier(taille_min * echelle >= 40.0, "%s : objets assez grands à l'écran (%.0f points au moins)" % [nom, taille_min * echelle])


func test_memes_objets_en_interrogation() -> void:
	_rediriger()
	var principal: Node = await _principal()
	# Apprendre : les objets de la pièce.
	await _entrer_par_la_porte(principal, 1, "bouton_decouvrir")
	var d: Decouvrir = principal.decouvrir
	if not verifier(d != null and d.cachettes.size() == 12, "Apprendre : 12 objets"):
		principal.free()
		_remettre()
		return
	var en_apprendre := _poses(d.cachettes)
	var objets_apprendre: Array[String] = d.objets.duplicate()
	_verifier_maillage(principal, d.get_node_or_null("Objets") as MeshInstance3D, d.cachettes, "Apprendre")
	await principal.sortir()
	# Interrogation : les mêmes objets aux mêmes cachettes.
	await _entrer_par_la_porte(principal, 1, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	if not verifier(r != null and r.cachettes.size() == 12, "Interrogation : 12 cachettes"):
		principal.free()
		_remettre()
		return
	var en_interrogation := _poses(r.cachettes)
	verifier(en_interrogation.keys() == en_apprendre.keys(), "mêmes cachettes utilisées")
	for c: int in en_apprendre:
		verifier(en_interrogation.has(c) and en_interrogation[c]["objet"] == en_apprendre[c]["objet"]
				and (en_interrogation[c]["position"] as Vector3).is_equal_approx(en_apprendre[c]["position"]),
				"cachette %d : le même objet au même endroit (%s)" % [c, en_apprendre[c]["objet"]])
	# L'objet de chaque élément est celui écrit dans la sauvegarde.
	for k in r.cachettes.size():
		var i: int = r.cachettes[k]["elements"][0]
		verifier(r.cachettes[k]["objet"] == r.objets[i] and r.objets[i] == objets_apprendre[i], "cachette %d : l'objet de son élément" % k)
	_verifier_maillage(principal, r.maillage_objets(), r.cachettes, "Interrogation")
	# Repères d'état : à faire (halo doux) partout au départ, pas de coche.
	for k in r.cachettes.size():
		verifier(r.etat_cachette(k) == "a_faire" and r.couleur_repere(k).is_equal_approx(SeRappeler.COULEUR_A_FAIRE)
				and not (r.cachettes[k]["coche"] as Sprite3D).visible, "cachette %d : à faire, halo doux" % k)
	# Toucher l'objet (en espace écran, au centre de l'objet) ouvre la carte d'interrogation.
	principal._placer(principal.interieur.point_entree, principal.interieur.regard_entree)
	var camera: Camera3D = principal.camera.camera
	var touche := -1
	var carte: CarteRappel = principal.carte_rappel
	for k in r.cachettes.size():
		var g: Vector3 = principal.interieur.global_transform * (r.cachettes[k]["centre"] as Vector3)
		if camera.is_position_in_frustum(g) and principal.cible_au_toucher(camera.unproject_position(g)).get("indice", -1) == k:
			principal.toucher_ecran(camera.unproject_position(g))
			touche = k
			break
	if verifier(touche >= 0 and carte.est_ouverte() and get_tree().paused, "toucher un objet ouvre la carte d'interrogation, monde figé"):
		var i: int = principal._element_rappel
		verifier(r.cachettes[touche]["elements"].has(i), "la carte est celle de l'élément rangé dans l'objet touché")
		var nom_objet := ObjetsATrouver.nom(r.cachettes[touche]["objet"])
		verifier(carte._lieu.text.to_lower().begins_with(nom_objet) and carte._lieu.text.ends_with(r.cachettes[touche]["nom"]),
				"la carte nomme l'objet et sa cachette (%s)" % carte._lieu.text)
		verifier(not carte.revele, "mêmes règles : la réponse est cachée")
		# Je savais : coche verte, plus de halo, l'objet reste là.
		carte.reveler()
		carte.bouton_pour(1.0).pressed.emit()
		verifier(r.etat_cachette(touche) == "reussi" and (r.cachettes[touche]["coche"] as Sprite3D).visible
				and r.couleur_repere(touche).a == 0.0, "réussi : coche verte")
		verifier(r.maillage_objets() != null and r.maillage_objets().is_visible_in_tree(), "l'objet reste visible après la réponse")
		verifier(r.cibles().all(func(c: Dictionary) -> bool: return c["indice"] != touche), "un objet fait ne se touche plus")
	# À revoir : repère orange avant de répondre ; raté : orange, sans coche.
	var autre := (touche + 1) % r.cachettes.size()
	principal.regarder_cachette(autre)
	carte.reveler()
	var trois := carte.bouton_pour(0.0)
	if verifier(trois != null, "un bouton « À revoir » ou « Presque rien »"):
		trois.pressed.emit()
	verifier(r.etat_cachette(autre) == "rate" and r.couleur_repere(autre).is_equal_approx(SeRappeler.COULEUR_RATE)
			and not (r.cachettes[autre]["coche"] as Sprite3D).visible, "raté : repère orange, pas de coche")
	await principal.sortir()
	await _entrer_par_la_porte(principal, 1, "bouton_rappel")
	r = principal.rappel
	var orange := 0
	for k in r.cachettes.size():
		if r.etat_cachette(k) == "a_revoir":
			orange += 1
			verifier(r.couleur_repere(k).is_equal_approx(SeRappeler.COULEUR_A_REVOIR), "à revoir : repère orange")
	verifier(orange == 1, "nouvelle session : 1 objet à revoir (orange)")
	verifier(_poses(r.cachettes) == en_interrogation, "nouvelle session : toujours les mêmes objets")
	principal.free()
	_remettre()


func test_mots_et_dictee_sur_les_objets() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await _entrer_par_la_porte(principal, 2, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	if not verifier(r != null and r.type_liste() == "mots", "Interrogation d'une liste de mots"):
		principal.free()
		_remettre()
		return
	_verifier_maillage(principal, r.maillage_objets(), r.cachettes, "Interrogation (mots)")
	principal.regarder_cachette(0)
	var carte: CarteRappel = principal.carte_rappel
	verifier(carte.est_ouverte() and carte.en_dictee, "toucher un objet d'une liste de mots ouvre la dictée")
	principal.free()
	_remettre()


func test_taille_des_objets() -> void:
	for id: String in ObjetsATrouver.catalogue():
		var boite := Assembleur.boite_modele(ObjetsATrouver.chemin(id))
		var e := ObjetsATrouver.echelle(id)
		var taille := boite.size * e
		var plus_grand := maxf(taille.x, maxf(taille.y, taille.z))
		verifier(taille.y <= ObjetsATrouver.HAUTEUR_MAX + 0.001 and maxf(taille.x, taille.z) <= ObjetsATrouver.LARGEUR_MAX + 0.001,
				"%s : tient sur sa cachette (%s)" % [id, taille])
		verifier(plus_grand >= 0.355, "%s : assez grand (%.2f m)" % [id, plus_grand])
		verifier_proche(ObjetsATrouver.hauteur(id), taille.y, 0.001, "%s : hauteur posée" % id)
	verifier(ObjetsATrouver.palette() != null, "la colormap du Food Kit se lit")
