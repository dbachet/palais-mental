extends "res://tests/cas_de_test.gd"
## Demande de l'enfant (2 déc. 2026) : « une autre pièce dans Ma maison ». La chambre, à l'est de la
## grande pièce, reliée par un passage sans porte : construite (murs, fenêtres, meubles fixes,
## plafonnier, collisions, plafond), on y passe à pied sans fondu et sans qu'un mur cache la joueuse,
## on la décore comme la grande pièce (vue de haut, grille, « Pièce 1 » / « Pièce 2 »), chaque objet
## garde sa pièce dans la sauvegarde (schéma 7, migration du schéma 6), les actions, le saut et le
## temps de jeu marchent dans la chambre, et le miroir de l'atelier reste dans la grande pièce.
## La Sauvegarde est redirigée vers user://tests_deuxieme_piece/… ; le temps de jeu est piloté.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-02"

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_deuxieme_piece/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())
	# Ma maison vide au départ (une sauvegarde neuve a sa bonbonnière depuis le schéma 12 : test_bonbonniere.gd).
	Sauvegarde.garder_placements([])


func _remettre() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _ma_maison() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	return principal


## Pose la joueuse en `p` (repère de la maison), tournée vers `regard`, la caméra derrière elle.
func _poser(principal: Node, p: Vector3, regard := Vector3.FORWARD) -> void:
	var joueuse: Joueuse = principal.joueuse
	joueuse.global_position = principal.interieur.to_global(p + Vector3(0, 0.05, 0))
	joueuse.rotation.y = atan2(regard.x, regard.z)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.lacet = wrapf(joueuse.rotation.y + PI, -PI, PI)
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame


## L'entrée du joystick qui fait aller vers `direction` (repère du monde) avec la caméra actuelle.
func _entree_vers(principal: Node, direction: Vector3, force := 1.0) -> Vector2:
	var d := Basis(Vector3.UP, -principal.camera.lacet) * direction.normalized()
	return Vector2(d.x, d.z) * force


func _local(principal: Node) -> Vector3:
	return principal.interieur.to_local(principal.joueuse.global_position)


func _clic(p: Vector2) -> void:
	for appuye in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appuye
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if appuye else 0
		e.device = InputEvent.DEVICE_ID_EMULATION
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
	await get_tree().process_frame


## Vrai si un mur commun montré se trouve entre la caméra et le buste de la joueuse.
func _mur_entre(principal: Node) -> bool:
	var interieur: Interieur = principal.interieur
	var cam := interieur.to_local(principal.camera.camera.global_position)
	var buste := _local(principal) + Vector3(0, 0.7, 0)
	for o: Dictionary in interieur.ouvertures:
		var n: Vector2 = o["normale"]
		var plan: float = (o["centre"] as Vector2).dot(n)
		var dc := Vector2(cam.x, cam.z).dot(n) - plan
		var dj := Vector2(buste.x, buste.z).dot(n) - plan
		if dc * dj >= 0.0:
			continue
		var q := cam.lerp(buste, dc / (dc - dj))
		var le_long := (Vector2(q.x, q.z) - (o["centre"] as Vector2)).dot(o["axe"])
		if absf(le_long) < float(o["largeur"]) * 0.5 and q.y < float(o["hauteur"]):
			continue  # par le passage
		# Côté de la caméra : la face de cette pièce-là est tournée vers elle.
		var piece_camera: int = o["pieces"][0] if dc < 0.0 else o["pieces"][1]
		var mur := interieur.mur_commun(piece_camera)
		if mur and mur.visible:
			return true
	return false


# ---------------------------------------------------------------------------------------
# La chambre
# ---------------------------------------------------------------------------------------

func test_la_chambre_est_construite() -> void:
	var interieur := Interieur.creer(6)
	add_child(interieur)
	verifier(interieur.salles.size() == 2 and interieur.pieces == PackedStringArray(["rez", "chambre"]), "Ma maison : deux pièces")
	var chambre: Dictionary = interieur.salles[1]
	var t: Vector3 = chambre["taille"]
	verifier(t.x >= 5.0 and t.x <= 6.5 and t.z >= 5.0 and t.z <= 6.5 and t.y == interieur.taille.y,
			"une chambre d'une taille proche de la grande pièce (%s)" % t)
	verifier(chambre["nom"] == "La chambre", "elle a un nom")
	# Collée à la grande pièce, à l'est, sans la chevaucher.
	var c: Vector3 = chambre["centre"]
	verifier(is_equal_approx(c.x - t.x * 0.5, interieur.taille.x * 0.5), "le mur ouest de la chambre est le mur est de la grande pièce")
	verifier(interieur.ouvertures.size() == 1, "un passage")
	var o: Dictionary = interieur.ouvertures[0]
	verifier(float(o["largeur"]) >= 1.2 and float(o["hauteur"]) >= 2.0, "un passage large et haut (%.1f × %.1f m)" % [o["largeur"], o["hauteur"]])
	verifier(o["pieces"] == [0, 1] and o["normale"] == Vector2(1, 0), "de la grande pièce vers la chambre")
	verifier(interieur.fenetres.all(func(f: Dictionary) -> bool: return f["mur"] != "est"), "plus de fenêtre sur le mur commun")
	# Ses fenêtres, ses couleurs, ses meubles fixes, son plafonnier, ses maillages.
	var cfg := ConfigFile.new()
	cfg.load(Interieur.chemin_config(6))
	verifier((cfg.get_value("chambre", "fenetres", []) as Array).size() >= 2, "des fenêtres dans la chambre")
	verifier(cfg.get_value("chambre", "mur") != cfg.get_value("rez", "mur") and cfg.get_value("chambre", "sol") != cfg.get_value("rez", "sol"),
			"des murs et un sol d'une autre couleur")
	var fixes := interieur.meubles.filter(func(m: Dictionary) -> bool: return int(m["piece"]) == 1)
	verifier(fixes.size() >= 4, "des meubles fixes dans la chambre (%d)" % fixes.size())
	for modele in ["bedSingle", "loungeChair", "lampSquareFloor"]:
		verifier(fixes.any(func(m: Dictionary) -> bool: return m["modele"] == modele), "la chambre a un %s" % modele)
	for m: Dictionary in fixes:
		var b: AABB = m["boite"]
		verifier(interieur.piece_de(b.get_center() * Vector3(1, 0, 1)) == 1, "%s est dans la chambre" % m["id"])
	verifier(interieur.get_node_or_null("Piece2/Coque2") != null and interieur.get_node_or_null("Piece2/Meubles2") != null,
			"la coque et les meubles de la chambre")
	verifier(interieur.get_node_or_null("Piece2/Plafonnier2") is OmniLight3D, "un plafonnier dans la chambre")
	verifier(interieur.find_children("*", "OmniLight3D", true, false).size() == 2, "deux lumières en tout (PLAN §7 : 4 au plus)")
	verifier(interieur.mur_commun(0) != null and interieur.mur_commun(1) != null, "le mur commun a une face dans chaque pièce")
	# Le miroir de l'atelier et la porte de sortie restent dans la grande pièce.
	verifier(interieur.piece_de(interieur.miroir) == 0, "le miroir est dans la grande pièce")
	verifier(interieur.piece_de(interieur.point_entree) == 0 and interieur.point_porte.x == 0.0, "on entre par la grande pièce")
	# Le passage : libre de meubles, et toute la chambre est atteignable à pied depuis l'entrée.
	var grille := interieur.grille_navigation()
	var entree := Vector2(interieur.point_entree.x, interieur.point_entree.z)
	var seuil: Vector2 = o["centre"]
	verifier(grille.est_libre(seuil), "le seuil est libre")
	verifier(not grille.chemin(entree, Vector2(c.x, c.z + 1.4)).is_empty(), "on va à pied de l'entrée au milieu de la chambre")
	verifier(not grille.est_libre(Vector2(3.0, 2.0)) and not grille.est_libre(Vector2(3.0, -2.5)),
			"le mur commun est plein de part et d'autre du passage")
	# Dans la pièce où elle est, seule la face du mur commun de cette pièce se voit ; sur le seuil, aucune.
	interieur.montrer_murs(Vector3(0, 0, 0))
	verifier(interieur.mur_commun(0).visible and not interieur.mur_commun(1).visible, "dans la grande pièce : sa face")
	interieur.montrer_murs(c)
	verifier(not interieur.mur_commun(0).visible and interieur.mur_commun(1).visible, "dans la chambre : sa face")
	interieur.montrer_murs(Vector3(3.05, 0, -0.75))
	verifier(not interieur.mur_commun(0).visible and not interieur.mur_commun(1).visible, "sur le seuil : aucune")
	interieur.montrer_murs(Vector3(2.8, 0, 2.0))
	verifier(interieur.mur_commun(0).visible, "le long du mur, loin du passage : le mur reste")
	interieur.free()


func test_l_exterieur_ne_change_pas() -> void:
	var principal: Node = await charger_principal()
	var maison := principal.village.maison(6) as MaisonExterieure
	verifier(maison != null and maison.numero == 6, "Ma maison est toujours dans le village")
	var porte: Vector3 = maison.point_porte()
	verifier(Vector2(porte.x, porte.z).length() > 5.0, "sa porte est toujours au même endroit")
	principal.free()


# ---------------------------------------------------------------------------------------
# Passer d'une pièce à l'autre à pied
# ---------------------------------------------------------------------------------------

func test_passer_d_une_piece_a_l_autre_a_pied() -> void:
	_rediriger()
	var principal: Node = await _ma_maison()
	var joueuse: Joueuse = principal.joueuse
	var interieur: Interieur = principal.interieur
	joueuse.simulation = true
	# Contre le mur commun, loin du passage : il l'arrête (collision).
	await _poser(principal, Vector3(2.0, 0, 2.0), Vector3.RIGHT)
	joueuse.entree_simulee = _entree_vers(principal, Vector3.RIGHT)
	await simuler(joueuse, 1.5)
	var p := _local(principal)
	verifier(p.x < 3.0 and principal.piece_actuelle() == 0, "le mur commun l'arrête hors du passage (x = %.2f)" % p.x)
	# Par le passage, en temps réel : la caméra la suit, aucun mur entre elles, aucun fondu.
	joueuse.set_physics_process(true)
	await _poser(principal, Vector3(1.2, 0, -0.75), Vector3.RIGHT)
	verifier(principal.piece_actuelle() == 0, "au départ, dans la grande pièce")
	joueuse.entree_simulee = _entree_vers(principal, Vector3.RIGHT, 0.6)
	var cache := 0
	var fondu := false
	var pieces_vues := {}
	for i in 240:
		await get_tree().process_frame
		if _mur_entre(principal):
			cache += 1
		if principal.en_transition or principal.get_node("Fondu/Noir").color.a > 0.0:
			fondu = true
		pieces_vues[principal.piece_actuelle()] = true
		if _local(principal).x > 4.6:
			break
	joueuse.entree_simulee = Vector2.ZERO
	p = _local(principal)
	verifier(p.x > 4.0 and principal.piece_actuelle() == 1, "elle est dans la chambre (%s)" % p)
	verifier(absf(p.y) < 0.1 and joueuse.is_on_floor(), "sur le sol de la chambre (y = %.2f)" % p.y)
	verifier(pieces_vues.has(0) and pieces_vues.has(1), "elle est passée par les deux pièces")
	verifier(cache == 0, "aucun mur entre la caméra et elle pendant le passage (%d images)" % cache)
	verifier(not fondu and principal.maison_actuelle == 6 and principal.interieur == interieur, "sans fondu ni chargement")
	verifier(interieur.mur_commun(1).visible and not interieur.mur_commun(0).visible, "dans la chambre, la face de la chambre")
	verifier(principal.bouton_decorer.visible and principal.bouton_sortir.visible, "« Décorer » et « Sortir » restent là")
	# Les murs du fond de la chambre l'arrêtent.
	joueuse.entree_simulee = _entree_vers(principal, Vector3.RIGHT)
	await simuler(joueuse, 2.0)
	p = _local(principal)
	verifier(p.x < interieur.emprise().end.x and interieur.piece_de(p) == 1, "le mur est de la chambre l'arrête (x = %.2f)" % p.x)
	# Et retour : de la chambre vers la grande pièce, la caméra derrière elle.
	joueuse.set_physics_process(true)
	await _poser(principal, Vector3(4.6, 0, -0.75), Vector3.LEFT)
	joueuse.entree_simulee = _entree_vers(principal, Vector3.LEFT, 0.6)
	cache = 0
	for i in 240:
		await get_tree().process_frame
		if _mur_entre(principal):
			cache += 1
		if _local(principal).x < 1.6:
			break
	joueuse.entree_simulee = Vector2.ZERO
	verifier(principal.piece_actuelle() == 0 and _local(principal).x < 2.5, "revenue dans la grande pièce (%s)" % _local(principal))
	verifier(cache == 0, "aucun mur entre la caméra et elle au retour (%d images)" % cache)
	verifier(interieur.mur_commun(0).visible and not interieur.mur_commun(1).visible, "la face de la grande pièce est revenue")
	joueuse.simulation = false
	principal.free()
	_remettre()


func test_saut_et_plafond_dans_la_chambre() -> void:
	_rediriger()
	var principal: Node = await _ma_maison()
	var joueuse: Joueuse = principal.joueuse
	var interieur: Interieur = principal.interieur
	var t: Vector3 = interieur.salles[1]["taille"]
	principal.camera.recentrage_auto = false
	joueuse.simulation = true
	var c: Vector3 = interieur.salles[1]["centre"]
	await _poser(principal, c + Vector3(-0.6, 0, 1.2))
	await simuler(joueuse, 0.3)
	var y0 := joueuse.global_position.y
	verifier(joueuse.sauter(), "elle saute dans la chambre")
	await simuler(joueuse, 1.4)
	verifier(joueuse.sommet_saut - y0 >= 0.8 and not joueuse.en_saut, "un vrai saut, puis posée (%.2f m)" % (joueuse.sommet_saut - y0))
	# Sur chaque meuble fixe de la chambre : elle saute et court sans passer le plafond ni sortir.
	var essais := 0
	for m: Dictionary in interieur.meubles:
		if int(m["piece"]) != 1 or not m["collision"]:
			continue
		var b: AABB = m["boite"]
		var dessus := b.get_center() + Vector3(0, b.size.y * 0.5 + 0.05, 0)
		dessus.y = minf(dessus.y, t.y - 1.2)
		joueuse.global_position = interieur.to_global(dessus)
		joueuse.velocity = Vector3.ZERO
		joueuse.reset_physics_interpolation()
		await simuler(joueuse, 0.4)
		joueuse.entree_simulee = Vector2(-1, 0) if essais % 2 == 0 else Vector2(0, 1)
		for k in 15:
			joueuse.sauter()
			await simuler(joueuse, 0.1)
		joueuse.entree_simulee = Vector2.ZERO
		await simuler(joueuse, 1.0)
		essais += 1
		var p := _local(principal)
		verifier(interieur.dans_la_piece(Vector3(p.x, maxf(p.y, 0.0), p.z), 0.1), "%s : reste dans la maison (%s)" % [m["id"], p])
		verifier(joueuse.sommet_saut + ((joueuse.get_node("Forme") as CollisionShape3D).shape as CapsuleShape3D).height <= t.y + 0.05, "%s : la tête ne passe pas le plafond (%.2f)" % [m["id"], joueuse.sommet_saut])
		verifier(not joueuse.en_saut, "%s : posée" % m["id"])
	verifier(essais >= 4, "les meubles de la chambre essayés (%d)" % essais)
	joueuse.simulation = false
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Décorer la chambre
# ---------------------------------------------------------------------------------------

func test_decorer_la_chambre() -> void:
	_rediriger()
	var principal: Node = await _ma_maison()
	var m: MaMaison = principal.ma_maison
	var interieur: Interieur = principal.interieur
	var cases := m.cases_utilisables(1)
	verifier(cases.size() >= 25, "au moins 25 cases où poser dans la chambre (%d)" % cases.size())
	verifier(cases.all(func(c: Vector2i) -> bool: return m.piece_de_case(c) == 1 and c.x >= 8), "les cases de la chambre suivent celles de la grande pièce")
	# Le passage reste libre : ses cases, de chaque côté, ne sont jamais proposées.
	var seuil: Vector2 = interieur.ouvertures[0]["centre"]
	for dx in [-0.375, 0.375]:
		verifier(not m.case_utilisable(m.case_de(Vector3(seuil.x + dx, 0, seuil.y - 0.3))), "pas de case dans le passage (%.2f)" % dx)
	verifier(not m.case_utilisable(m.case_de((interieur.meuble("lit_chambre")["boite"] as AABB).get_center())), "pas sur le lit de la chambre")
	verifier(m.dessus_fixes.keys().any(func(c: Vector2i) -> bool: return m.piece_de_case(c) == 1), "le lit de la chambre a un dessus où poser")
	# Dans la chambre, « Décorer » s'ouvre sur la chambre.
	var c: Vector3 = interieur.salles[1]["centre"]
	await _poser(principal, c + Vector3(-0.6, 0, 1.2))
	verifier(principal.piece_actuelle() == 1, "elle est dans la chambre")
	principal.bouton_decorer.pressed.emit()
	var d: Meubler = principal.meubler
	await get_tree().process_frame
	verifier(d.est_ouvert() and d.piece == 1, "Décorer : la chambre (pièce %d)" % (d.piece + 1))
	verifier(d.selecteur.visible and d.boutons_pieces.size() == 2 and d.boutons_pieces[0].size.y >= 64,
			"« Pièce 1 » et « Pièce 2 » : deux gros boutons")
	var vue := interieur.to_local(d.camera.global_position)
	verifier(vue.x > 4.0 and vue.y > 8.0, "la caméra est au-dessus de la chambre (%s)" % vue)
	verifier(interieur.mur_commun(1).visible and not interieur.mur_commun(0).visible, "vue de haut : la face du mur de la chambre")
	var grille := m.get_node_or_null("Grille") as MeshInstance3D
	verifier(grille != null and (grille.mesh as ArrayMesh).get_aabb().position.x >= 2.9, "la grille ne montre que la chambre")
	var a: Vector2i = cases[0]
	var b: Vector2i = cases[cases.size() / 2]
	var fin: Vector2i = cases[cases.size() - 1]
	verifier(d.case_a_l_ecran(d.ecran_de_case(a)) == a and d.case_a_l_ecran(d.ecran_de_case(fin)) == fin, "le doigt vise les cases de la chambre")
	# Une case de la grande pièce n'est pas visée depuis la chambre.
	var dehors := m.cases_utilisables(0)[5]
	var vise := d.case_a_l_ecran(d.ecran_de_case(dehors))
	verifier(vise != dehors and (vise.x < 0 or m.piece_de_case(vise) == 1), "pas de case de la grande pièce depuis la chambre")
	# Poser par le doigt, sur le sol et sur une table.
	d.choisir("offert:tableCoffee")
	await _clic(d.ecran_de_case(a))
	verifier(m.objet_en(a) == 0 and m.objets[0]["cle"] == "offert:tableCoffee", "table basse posée dans la chambre")
	d.choisir("objet:cupcake")
	await _clic(d.ecran_de_case(a))
	verifier(m.objet_dessus(a) == 1, "un cupcake sur la table de la chambre")
	await _clic(d.ecran_de_case(b))
	verifier(m.objet_en(b) == 2, "un cupcake par terre dans la chambre")
	# Toucher : quart de tour ; glisser : la table emporte son cupcake.
	d.choix = ""
	await _clic(d.ecran_de_case(b))
	verifier(int(m.objets[2]["angle"]) == 1, "toucher : quart de tour")
	var vers: Vector2i = cases[cases.size() - 3]
	while not m.case_libre(vers):
		vers = cases[cases.find(vers) - 1]
	# Le doigt sur la table chargée prend d'abord le cupcake : glissé de la table au sol, puis rendu.
	d.appui(d.ecran_de_case(a))
	d.glisser(d.ecran_de_case(vers))
	verifier(m.objets[1]["case"] == a and m.objets[1]["dessus"], "rien n'est écrit avant le lâcher")
	d.relacher(d.ecran_de_case(vers))
	verifier(m.objet_en(vers) == 1 and m.objet_dessus(a) < 0, "glisser : le cupcake de la table au sol (%s)" % vers)
	d.appui(d.ecran_de_case(vers))
	d.glisser(d.ecran_de_case(a))
	d.relacher(d.ecran_de_case(a))
	verifier(m.objet_dessus(a) == 1, "et du sol à la table")
	# Déplacer la table : elle emporte ce qu'elle porte.
	verifier(m.deplacer(0, vers) and m.objet_en(vers) == 0 and m.objet_dessus(vers) == 1, "la table déplacée emporte son cupcake")
	# Appui long : ranger le cupcake par terre.
	d.appui(d.ecran_de_case(b))
	d.avancer(0.7)
	verifier(m.objet_en(b) < 0 and m.objets.size() == 2, "appui long : rangé")
	# « Pièce 1 » : la grande pièce, sa grille ; on y pose ; « Pièce 2 » : retour.
	d.boutons_pieces[0].pressed.emit()
	await get_tree().create_timer(0.6, true, false, true).timeout
	verifier(d.piece == 0 and interieur.to_local(d.camera.global_position).x < 1.0, "« Pièce 1 » : la grande pièce vue de haut")
	verifier(interieur.mur_commun(0).visible and not interieur.mur_commun(1).visible, "vue de la grande pièce : sa face du mur")
	var g0 := m.cases_utilisables(0)[4]
	verifier(d.case_a_l_ecran(d.ecran_de_case(g0)) == g0, "le doigt vise les cases de la grande pièce")
	d.choisir("offert:books")
	await _clic(d.ecran_de_case(g0))
	verifier(m.objet_en(g0) == 2, "des livres posés dans la grande pièce")
	d.boutons_pieces[1].pressed.emit()
	await get_tree().create_timer(0.6, true, false, true).timeout
	verifier(d.piece == 1 and interieur.to_local(d.camera.global_position).x > 4.0, "« Pièce 2 » : retour dans la chambre")
	verifier(TempsJeu.restant() <= Reglages.TEMPS_JEU_OFFERT_MINUTES * 60.0, "le temps de jeu est là")
	d.bouton_fini.pressed.emit()
	await get_tree().process_frame
	verifier(not d.est_ouvert() and not get_tree().paused and principal.joueuse.visible, "« J'ai fini » : retour dans la chambre")
	await get_tree().process_frame
	verifier(interieur.mur_commun(1).visible and not interieur.mur_commun(0).visible, "elle est dans la chambre : sa face du mur")
	# Sauvegarde : la pièce et la case dans la pièce.
	var bruts := Sauvegarde.placements()
	verifier(bruts.size() == 3, "trois objets écrits (%d)" % bruts.size())
	var dans_chambre := bruts.filter(func(o: Dictionary) -> bool: return o["piece"] == 1)
	verifier(dans_chambre.size() == 2 and dans_chambre.all(func(o: Dictionary) -> bool: return int(o["case"][0]) < 7),
			"la table et son cupcake : pièce 2, cases de la chambre (%s)" % [dans_chambre])
	verifier(bruts.filter(func(o: Dictionary) -> bool: return o["piece"] == 0).size() == 1, "les livres : pièce 1")
	var attendu := m.objets.duplicate(true)
	principal.free()
	# Relance : une nouvelle Sauvegarde sur le même fichier, et Ma maison reconstruite à l'identique.
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(Sauvegarde.chemin)
	verifier(relue.placements() == bruts, "relu tel quel du fichier")
	relue.free()
	Sauvegarde.utiliser(Sauvegarde.chemin)
	principal = await _ma_maison()
	verifier(principal.ma_maison.objets == attendu, "après la relance : mêmes objets, mêmes pièces, mêmes cases")
	principal.free()
	_remettre()


func test_migration_schema_6_vers_7() -> void:
	_rediriger()
	var chemin := _dossier + "schema6.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 6, "etoiles": 4, "sac": {"cupcake": 1},
			"maison": {"objets": [{"cle": "offert:tableCoffee", "case": [2, 3], "angle": 1, "dessus": false},
					{"cle": "objet:cupcake", "case": [2, 3], "angle": 0, "dessus": true},
					{"cle": "offert:books", "case": [1, 5], "angle": 2, "dessus": false}]},
			"temps_jeu": {"date": JOUR, "utilise": 30.0, "gagne": 5}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA >= 7, "schéma actuel : 7 ou plus (8 depuis les compagnons)")
	verifier(s.schema_lu == 6 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 6 lu, migré au schéma actuel")
	var p: Array = s.placements()
	# Schéma 12 : plus la bonbonnière, sur sa table de la grande pièce.
	verifier(p.size() == 4 and p.all(func(o: Dictionary) -> bool: return o["piece"] == 0), "les anciens objets vont dans la pièce 1")
	verifier(p[0]["case"] == [2, 3] and p[0]["angle"] == 1 and p[1]["dessus"] == true and p[2]["case"] == [1, 5],
			"leurs cases, angles et « dessus » ne changent pas")
	verifier(s.temps_jeu()["gagne"] == 5 and s.etoiles() == 4, "le reste est gardé")
	s.free()
	# Dans le jeu : les objets sont dans la grande pièce, aux mêmes cases qu'avant.
	Sauvegarde.utiliser(chemin)
	var principal: Node = await _ma_maison()
	var m: MaMaison = principal.ma_maison
	verifier(m.objets.size() == 4 and m.objets.all(func(o: Dictionary) -> bool: return m.piece_de_case(o["case"]) == 0),
			"dans la grande pièce")
	verifier(m.objet_en(Vector2i(2, 3)) == 0 and m.objet_dessus(Vector2i(2, 3)) == 1 and m.objet_en(Vector2i(1, 5)) == 2,
			"aux mêmes cases")
	principal.free()
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA, "réécrit au schéma actuel")
	# Une pièce qui n'existe pas, ou une case hors de la chambre : oubliées à la relecture.
	var bruts := Sauvegarde.placements()
	bruts.append({"cle": "offert:rugSquare", "piece": 5, "case": [1, 1], "angle": 0})
	bruts.append({"cle": "offert:chairCushion", "piece": 1, "case": [7, 0], "angle": 0})
	bruts.append({"cle": "offert:plantSmall2", "piece": 1, "case": [1, 4], "angle": 3})
	Sauvegarde.garder_placements(bruts)
	principal = await _ma_maison()
	m = principal.ma_maison
	verifier(m.objets.size() == 5 and m.objets[4]["cle"] == "offert:plantSmall2" and m.objets[4]["case"] == Vector2i(9, 4),
			"pièce inconnue et case hors de la chambre oubliées ; la plante est dans la chambre")
	verifier(Sauvegarde.placements().size() == 5, "et la sauvegarde est nettoyée")
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Les actions, le temps de jeu et l'atelier
# ---------------------------------------------------------------------------------------

## L'élément d'ActionsMaison de `cle` (« fixe:id » ou clé d'inventaire), ou -1.
func _element(actions: ActionsMaison, cle: String) -> int:
	for k in actions.elements.size():
		var id: String = actions.elements[k]["id"]
		if id == cle or id.begins_with(cle + "@"):
			return k
	return -1


## Pose la joueuse à `ecart` m du bord de l'élément `k`, du côté du milieu de la chambre.
func _approcher(principal: Node, k: int, ecart: float) -> void:
	var actions: ActionsMaison = principal.actions_maison
	var b: AABB = actions.elements[k]["boite"]
	var milieu: Vector3 = principal.interieur.salles[1]["centre"]
	var devant := milieu - Vector3(b.get_center().x, 0, b.get_center().z)
	devant = devant.normalized() if devant.length() > 0.3 else Vector3.BACK
	var rayon := 1.0 / maxf(absf(devant.x) / maxf(b.size.x * 0.5, 0.01), absf(devant.z) / maxf(b.size.z * 0.5, 0.01))
	var joueuse: Joueuse = principal.joueuse
	joueuse.global_position = actions.to_global(Vector3(b.get_center().x, 0.02, b.get_center().z) + devant * (rayon + ecart))
	joueuse.rotation.y = atan2(-devant.x, -devant.z)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


func test_actions_dans_la_chambre() -> void:
	_rediriger()
	Sauvegarde.donnees["meubles"]["lampRoundTable"] = 1
	Sauvegarde.enregistrer()
	Engine.time_scale = 2.0
	var principal: Node = await _ma_maison()
	var m: MaMaison = principal.ma_maison
	var interieur: Interieur = principal.interieur
	# Des objets posés dans la chambre, loin les uns des autres.
	var cases := m.cases_utilisables(1)
	var poses := {"objet:cupcake": cases[1], "offert:chairCushion": cases[cases.size() / 2],
			"meuble:lampRoundTable": cases[cases.size() - 2], "offert:books": cases[cases.size() / 2 - 8]}
	for cle: String in poses:
		verifier(m.poser(cle, poses[cle]), "%s posé dans la chambre" % cle)
	var actions: ActionsMaison = principal.actions_maison
	var attendus := {
		"objet:cupcake": ["manger", "Manger", "Manger"],
		"offert:chairCushion": ["s_asseoir", "S'asseoir", "Sitting_Idle"],
		"meuble:lampRoundTable": ["allumer", "Allumer", "Interact"],
		"offert:books": ["toucher", "Toucher", "Interact"],
		"fixe:lit_chambre": ["s_allonger", "S'allonger", "Idle"],
		"fixe:fauteuil": ["s_asseoir", "S'asseoir", "Sitting_Idle"],
		"fixe:lampadaire_chambre": ["allumer", "Allumer", "Interact"],
	}
	var personnage := (principal.joueuse.get_node("Modele") as ModelePersonnage).personnage
	for cle: String in attendus:
		var attendu: Array = attendus[cle]
		var k := _element(actions, cle)
		if not verifier(k >= 0, "%s : on peut s'en servir dans la chambre" % cle):
			continue
		verifier(actions.elements[k]["action"] == attendu[0], "%s : action « %s »" % [cle, attendu[0]])
		# Tout près (la chambre est meublée : à 1,5 m, un autre meuble peut être plus proche).
		await _approcher(principal, k, 0.35)
		await get_tree().process_frame
		verifier(principal.piece_actuelle() == 1, "%s : elle est dans la chambre" % cle)
		var bouton: Button = principal.bouton_action
		verifier(bouton.visible and bouton.text == attendu[1] and principal._cible.get("valeur", -2) == k,
				"%s : « %s » tout près (%s)" % [cle, attendu[1], bouton.text])
		bouton.pressed.emit()
		await _attendre(0.9)
		verifier(personnage.animation_jouee() == attendu[2], "%s : animation %s (%s)" % [cle, attendu[2], personnage.animation_jouee()])
		match attendu[0]:
			"manger":
				verifier(m.caches.size() == 1, "la gourmandise a quitté sa place")
				await _attendre(4.0)
				verifier(m.caches.is_empty() and not principal.joueuse.occupee, "revenue à sa place, elle peut bouger")
			"s_asseoir", "s_allonger":
				verifier(bouton.text == "Se lever", "« Se lever »")
				bouton.pressed.emit()
				await _attendre(0.8)
				var p := _local(principal)
				verifier(not principal.joueuse.occupee and interieur.piece_de(p, 0.25) == 1,
						"%s : relevée dans la chambre, loin des murs (%s)" % [cle, p])
			"allumer":
				verifier(actions.lampe_allumee(actions.elements[k]["id"]), "%s : allumée" % cle)
				await _attendre(1.0)
			_:
				await _attendre(1.0)
				verifier(not principal.joueuse.occupee, "%s : fini" % cle)
	# Deux plafonniers : deux lampes allumées au plus (PLAN §7 : 4 lumières).
	verifier(actions.lampes_max() == 2, "deux lampes au plus dans Ma maison à deux pièces")
	actions.basculer_lampe("fixe:lampadaire")
	verifier(actions.lampes.size() == 2, "une troisième lampe éteint la plus ancienne (%d)" % actions.lampes.size())
	verifier(interieur.find_children("*", "OmniLight3D", true, false).filter(func(l: Node) -> bool: return not l.is_queued_for_deletion()).size() <= 4,
			"4 lumières au plus")
	principal.free()
	_remettre()


func test_temps_de_jeu_et_atelier_depuis_la_chambre() -> void:
	_rediriger()
	var principal: Node = await _ma_maison()
	var interieur: Interieur = principal.interieur
	await _poser(principal, (interieur.salles[1]["centre"] as Vector3) + Vector3(0, 0, 1.2))
	verifier(principal.piece_actuelle() == 1, "dans la chambre")
	var avant := TempsJeu.restant()
	TempsJeu.activite()
	TempsJeu.avancer(10.0)
	verifier_proche(TempsJeu.restant(), avant - 10.0, 0.01, "le temps de jeu compte dans la chambre")
	await _poser(principal, Vector3(0, 0, 0.5))
	TempsJeu.activite()
	TempsJeu.avancer(10.0)
	verifier_proche(TempsJeu.restant(), avant - 20.0, 0.01, "et dans la grande pièce")
	# L'atelier reste devant le miroir de la grande pièce : pas de bouton « Atelier » dans la chambre.
	await _poser(principal, (interieur.salles[1]["centre"] as Vector3) + Vector3(-1.5, 0, -0.75))
	verifier(principal.cible_proche().get("type", "") != "atelier", "pas d'atelier dans la chambre")
	principal.ouvrir_atelier()
	verifier(principal.atelier.est_ouvert() and interieur.piece_de(_local(principal)) == 0, "l'atelier s'ouvre devant le miroir, dans la grande pièce")
	principal.atelier.fermer()
	await get_tree().process_frame
	principal.free()
	_remettre()
