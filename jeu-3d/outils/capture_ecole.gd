extends "res://outils/capture.gd"
## Captures de l'école et de l'enquête (lot 12) : comme capture.gd (mêmes options), avec en plus
##   ecole=classe        dans la classe, la joueuse à « recul » m devant la maîtresse, la caméra derrière elle
##   ecole=intro         …et « Parler à la maîtresse » : la première phrase (panneau et bulle)
##   ecole=choix         …et « Suite » jusqu'au choix de la liste
##   ecole=question      …la liste « liste » choisie, devant le panier : la question du premier indice
##                       (« saisie=juste|faux » et « valider=1 » pour une dictée ; « revele=1 » pour une révision)
##   ecole=indice        …répondu (« repondre=juste|faux ») : le dessin et la phrase de l'indice
##   ecole=guide         …« Continuer », puis dehors, à « recul » m du prochain indice, tournée à moitié vers lui :
##                       le guide en haut (flèche, ronds) et l'indice qui brille
##   ecole=noisette      tous les indices répondus, devant Noisette endormie (« Réveiller Noisette »)
##   ecole=reveil        …et Noisette réveillée (capture « apres » s plus tard)
##   ecole=merci         …ramenée à l'école : Noisette dans son panier, la maîtresse remercie
##   ecole=fin           …puis le panneau de fin (étoiles, minutes, badge)
## « cote » : elle se tourne de ce nombre de degrés à côté de l'indice (pour le voir à côté d'elle).
## Utilisation : CAPTURE=capture_ecole.gd IMAGES_FIXES=1 ./outils/capture.sh ecole=question liste=2 saisie=faux valider=1


func _initialize() -> void:
	_options["ecole"] = ""
	_options["liste"] = "1"
	_options["repondre"] = "juste"
	super()


func _capturer() -> void:
	if _options["ecole"] == "":
		await super()
		return
	var sauvegarde = root.get_node("Sauvegarde")
	for suffixe in ["", ".1", ".2", ".3", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://capture_sauvegarde.json" + suffixe))
	sauvegarde.utiliser("user://capture_sauvegarde.json")
	var principal: Node = load("res://scenes/principal.tscn").instantiate()
	root.add_child(principal)
	await process_frame
	principal.duree_fondu = 0.0
	var e: String = _options["ecole"]
	var camera: CameraSuivi = principal.camera
	camera.recentrage_auto = false
	if e in ["classe", "intro", "choix", "question", "indice", "guide"]:
		await principal.entrer(11)
		_devant(principal, principal.ecole.point_maitresse(), float(_options["recul"]) if _options["recul"] != "1.1" else 2.3)
		await _attendre_jeu(1.2)
	if e in ["intro", "choix"]:
		principal.parler_maitresse()
		await _attendre_jeu(0.6)
	if e == "choix":
		var c = principal.carte_enquete
		while c.page == "intro":
			c.suivant()
		await _attendre_jeu(0.3)
	if e in ["question", "indice", "guide"]:
		principal.parler_maitresse()
		var c = principal.carte_enquete
		while c.page == "intro":
			c.suivant()
		c.bouton_liste(int(_options["liste"])).pressed.emit()
		await _attendre_jeu(0.4)
		var panier: Vector2 = principal.ecole.panier
		_devant(principal, principal.interieur.to_global(Vector3(panier.x, 0, panier.y)), 1.3)
		await _attendre_jeu(0.5)
		if not principal.regarder_indice():
			print("ÉCHEC : pas d'indice à regarder")
		_dictee(principal)
		await _attendre_jeu(0.4)
	if e in ["indice", "guide"]:
		_repondre(principal, _options["repondre"] == "juste")
		await _attendre_jeu(0.6)
	if e == "guide":
		principal.carte_enquete.bouton("Continuer").pressed.emit()
		await principal.sortir()
		var cible: Vector3 = principal.enquete.point_repere()
		_devant(principal, cible, float(_options["recul"]) if _options["recul"] != "1.1" else 6.0, deg_to_rad(float(_options["cote"])))
		await _attendre_jeu(1.0)
	if e in ["noisette", "reveil", "merci", "fin"]:
		await principal.entrer(11)
		principal.parler_maitresse()
		var c = principal.carte_enquete
		while c.page == "intro":
			c.suivant()
		c.bouton_liste(int(_options["liste"])).pressed.emit()
		var enquete = principal.enquete
		for k in enquete.nombre_indices():
			if principal.maison_actuelle != enquete.lieux[k]["lieu"]:
				if principal.maison_actuelle != 0:
					await principal.sortir()
				else:
					await principal.entrer(int(enquete.lieux[k]["lieu"]))
			_devant(principal, enquete.point_repere(), 1.2)
			await _attendre_jeu(0.1)
			principal.regarder_indice()
			_repondre(principal, k != 1)
			principal.carte_enquete.bouton("Continuer").pressed.emit()
		if principal.maison_actuelle != 0:
			await principal.sortir()
		_devant(principal, enquete.point_repere(), float(_options["recul"]) if _options["recul"] != "1.1" else 1.9, deg_to_rad(float(_options["cote"])))
		await _attendre_jeu(1.2)
		if e in ["reveil", "merci", "fin"]:
			principal.duree_fondu = 0.4
			principal.reveiller_noisette()
			await _attendre_jeu({"reveil": float(_options["apres"]), "merci": 4.6, "fin": 7.0}[e])
	if _options["nuit"] != "" and principal.village.cycle:
		principal.village.cycle.regler(true, true)
	for i in int(_options["images"]):
		await process_frame
	await RenderingServer.frame_post_draw
	print("Mesure : %d appels de dessin, %d primitives, %d objets dessinés" % [
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)


## La joueuse à `recul` m de `point` (monde), tournée vers lui (puis de `cote` à côté, pour qu'elle ne le
## cache pas), la caméra derrière elle.
func _devant(principal: Node, point: Vector3, recul: float, cote := 0.0) -> void:
	var joueuse: Joueuse = principal.joueuse
	# Dans la classe : du côté du milieu de la pièce ; dehors : du côté de la place.
	var depuis := Vector3(-point.x, 0, -point.z)
	if principal.maison_actuelle != 0:
		depuis = principal.interieur.to_global(Vector3(0, 0, 0.5)) - point
		depuis.y = 0.0
	var dir := depuis.normalized()
	var p := point + dir * recul
	joueuse.global_position = Vector3(p.x, point.y + 0.05, p.z)
	joueuse.rotation.y = atan2(-dir.x, -dir.z) + cote
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.lacet = joueuse.rotation.y + PI
	principal.camera.placer_immediatement()
	principal.compagnons.replacer()


## La dictée (mots, langue) de la carte ouverte : « saisie », « valider » ; « revele » pour une révision.
func _dictee(principal: Node) -> void:
	var cr = principal.carte_rappel
	if _options["revele"] == "1":
		cr.reveler()
	if _options["saisie"] == "juste":
		cr.taper(ReglesRappel.lettres_attendues(cr.cases.mot, cr.cases.motif))
	elif _options["saisie"] != "":
		cr.taper(str(_options["saisie"]))
	if _options["valider"] == "1":
		cr.valider()


## Répond à la question ouverte : juste ou faux, comme elle le ferait (dictée ou auto-évaluation).
func _repondre(principal: Node, juste: bool) -> void:
	var cr = principal.carte_rappel
	if not cr.visible:
		return
	if cr.en_dictee:
		if not cr.revele:
			if cr.cases.saisie.is_empty():
				cr.taper(ReglesRappel.lettres_attendues(cr.cases.mot, cr.cases.motif) if juste else "zz")
			cr.valider()
		cr.donner_verdict(1.0 if cr.juste else 0.0)
	else:
		if not cr.revele:
			cr.reveler()
		cr.donner_verdict(1.0 if juste else 0.0)
