extends "res://tests/cas_de_test.gd"
## Décisions du 2 déc. 2026 (« Tout gratuit, temps par séance, petites demandes de l'enfant ») :
## tout est gratuit (atelier, Décorer), +5 min de jeu par séance terminée (Apprendre,
## Interrogation, partie du coffre ; 45 min au plus ; aucun temps compté pendant la révision),
## bancs et transats du village, bonbonnières, course plus rapide.
## La Sauvegarde est redirigée vers user://tests_demandes_enfant/… ; l'horloge de TempsJeu est
## fixée par le test.

const JOUR := "2026-12-02"

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_demandes_enfant/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())


func _remettre() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


func _principal() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	return principal


func _personnage(principal: Node) -> PersonnageQuaternius:
	return (principal.joueuse.get_node("Modele") as ModelePersonnage).personnage


## Pose la joueuse devant l'élément `k` de `actions`, à `ecart` m du bord de sa boîte (ou de son
## support), tournée vers lui.
func _devant(principal: Node, actions: ActionsMaison, k: int, ecart: float) -> void:
	var e: Dictionary = actions.elements[k]
	var b: AABB = e.get("support", e["boite"])
	var devant: Vector3 = e["devant"]
	var demi := Vector2(b.size.x, b.size.z) * 0.5
	var rayon := 1.0 / maxf(absf(devant.x) / maxf(demi.x, 0.01), absf(devant.z) / maxf(demi.y, 0.01))
	var joueuse: Joueuse = principal.joueuse
	joueuse.global_position = actions.to_global(Vector3(b.get_center().x, 0.0, b.get_center().z) + devant * (rayon + ecart)) + Vector3(0, 0.03, 0)
	joueuse.rotation.y = atan2(devant.x, devant.z) + PI
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame
	principal._mettre_a_jour_boutons(true)


## Vrai si le texte ressemble à un prix (« 12 étoiles », « 3 ★ »).
static func _prix(texte: String) -> bool:
	var re := RegEx.create_from_string("\\d+\\s*(étoile|★)")
	return re.search(texte) != null


# ---------------------------------------------------------------------------------------
# A. Tout est gratuit
# ---------------------------------------------------------------------------------------

func test_tout_est_gratuit() -> void:
	_rediriger()
	verifier(Sauvegarde.etoiles() == 0, "aucune étoile au départ")
	# Garde-robe : tout est à elle, sans prix.
	for categorie: String in ["haut", "bas", "chaussures", "tenue", "coiffure", "accessoire", "tete", "cheveux", "couleur", "fard", "levres", "blush", "peau"]:
		for e: Dictionary in GardeRobe.liste(categorie):
			verifier(not e.has("prix"), "%s:%s sans prix" % [categorie, e["id"]])
			verifier(GardeRobe.possede(categorie, str(e["id"])), "%s:%s est à elle" % [categorie, e["id"]])
	var methodes: Array = (load("res://scripts/perso/garde_robe.gd") as Script).get_script_method_list().map(func(m: Dictionary) -> String: return m.name)
	verifier(not methodes.has("acheter") and not methodes.has("prix"), "plus d'achat dans la garde-robe")
	verifier(not Sauvegarde.has_method("acheter"), "plus d'achat dans la sauvegarde")
	# Décorer : chaque meuble et chaque objet, sans rien gagner ni acheter.
	var principal: Node = await _principal()
	await principal.entrer(6)
	var m: MaMaison = principal.ma_maison
	var inventaire := m.inventaire()
	var meubles := 0
	var objets := 0
	for e: Dictionary in inventaire:
		verifier(m.total(str(e["cle"])) >= Reglages.EXEMPLAIRES_GRATUITS, "%s disponible gratuitement" % e["cle"])
		meubles += 1 if str(e["cle"]).begins_with("meuble:") else 0
		objets += 1 if str(e["cle"]).begins_with("objet:") else 0
	verifier(meubles == Recompenses.MEUBLES.size(), "tous les meubles gagnables sont proposés (%d)" % meubles)
	verifier(objets == ObjetsATrouver.catalogue().size(), "tous les objets à trouver sont proposés (%d)" % objets)
	principal.ouvrir_decoration()
	await get_tree().process_frame
	for b: Button in principal.meubler.find_children("*", "Button", true, false):
		verifier(not _prix(b.text) and not b.text.contains("Acheter"), "Décorer : aucun prix (%s)" % b.text)
	principal.meubler.fermer()
	# Atelier : pas de prix, compteur d'étoiles toujours visible.
	principal.ouvrir_atelier()
	var atelier: Atelier = principal.atelier
	for o in Atelier.ONGLETS:
		# Lot 4 : seuls les compagnons ont un prix en étoiles (décision de Damien).
		if o == "compagnons":
			continue
		atelier.montrer_onglet(o)
		for b: Button in atelier.find_children("*", "Button", true, false):
			verifier(not _prix(b.text) and b.text != "Acheter", "atelier %s : aucun prix (%s)" % [o, b.text])
	verifier((atelier.find_child("Etoiles", true, false) as Label).visible, "le compteur d'étoiles reste visible")
	atelier.choisir("accessoire", "couronne")
	verifier(atelier.garder() and Sauvegarde.etoiles() == 0, "la couronne gardée sans étoile")
	atelier.fermer()
	# Les étoiles se gagnent toujours (elles serviront pour les compagnons) et rien ne les dépense.
	Sauvegarde.ajouter_etoiles(12)
	verifier(Sauvegarde.etoiles() == 12, "les étoiles se gagnent toujours")
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# B. Temps de jeu par séance
# ---------------------------------------------------------------------------------------

func _verifier_annonce(fin: Node, quoi: String) -> void:
	var etiquette := fin.find_child("MinutesGagnees", true, false) as Label
	verifier(etiquette != null and etiquette.text == "+5 min de jeu", "%s : « +5 min de jeu » sur l'écran de fin" % quoi)
	var avant := int(Sons.joues.get("minutes", 0))
	await _attendre(StyleJeu.DELAI_SON_MINUTES + 2.0)
	verifier(int(Sons.joues.get("minutes", 0)) == avant + 1, "%s : un petit son pour les minutes" % quoi)


func test_seance_apprendre_donne_cinq_minutes() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(1, "decouvrir")
	var d: Decouvrir = principal.decouvrir
	verifier(TempsJeu.restant() == 900.0, "15 minutes offertes")
	for k in d.cachettes.size():
		principal.regarder_cachette(k)
		TempsJeu.activite()
		TempsJeu.avancer(30.0)
		principal.carte.fermer()
	verifier(TempsJeu.restant() == 1200.0, "pièce finie en Apprendre : 20 minutes, rien de compté pendant la révision (%.0f)" % TempsJeu.restant())
	await _verifier_annonce(principal.carte, "Apprendre")
	principal.free()
	_remettre()


func test_seance_interrogation_donne_cinq_minutes() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(1, "rappel")
	var r: SeRappeler = principal.rappel
	var garde := 0
	while not r.finie and garde < 200:
		garde += 1
		for k in r.cachettes.size():
			if r.element_a_montrer(k) >= 0 and not r.finie:
				principal.rappeler_cachette(k)
				principal.carte_rappel.reveler()
				TempsJeu.activite()
				TempsJeu.avancer(20.0)
				principal.carte_rappel.donner_verdict(1.0)
	verifier(r.finie, "Interrogation finie")
	verifier(TempsJeu.restant() == 1200.0, "Interrogation finie : 20 minutes (%.0f)" % TempsJeu.restant())
	await _verifier_annonce(principal.carte_rappel, "Interrogation")
	principal.free()
	_remettre()


func test_partie_du_coffre_donne_cinq_minutes_une_fois() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(1, "coffre")
	principal.ouvrir_coffre()
	var jeu: JeuCoffre = principal.jeu_coffre
	jeu.delai = 0.0
	jeu.commencer("qcm", 3)
	var garde := 0
	while jeu.ecran == "qcm" and garde < 30:
		garde += 1
		jeu.bulles[jeu.partie.indice_bonne()].pressed.emit()
	verifier(jeu.ecran == "resultats", "partie de QCM finie")
	verifier(TempsJeu.restant() == 1200.0 and jeu.minutes_gagnees == 5, "partie du coffre : +5 min")
	await _verifier_annonce(jeu, "Coffre")
	# Réafficher les mêmes résultats ne redonne rien.
	jeu.afficher_resultats()
	verifier(TempsJeu.restant() == 1200.0, "une partie ne compte qu'une fois")
	# Au plafond : plus d'annonce.
	Sauvegarde.garder_temps_jeu({"date": JOUR, "utilise": 0.0, "gagne": 30})
	jeu.commencer("qcm", 4)
	garde = 0
	while jeu.ecran == "qcm" and garde < 30:
		garde += 1
		jeu.bulles[jeu.partie.indice_bonne()].pressed.emit()
	verifier(TempsJeu.minutes_du_jour() == 45 and jeu.find_child("MinutesGagnees", true, false) == null,
			"au plafond de 45 min : rien de plus, pas d'annonce")
	principal.free()
	_remettre()


func test_regle_du_temps() -> void:
	verifier(Reglages.TEMPS_JEU_OFFERT_MINUTES == 15 and Reglages.TEMPS_JEU_SEANCE_MINUTES == 5
			and Reglages.TEMPS_JEU_MAX_MINUTES == 45 and Reglages.TEMPS_JEU_PAUSE_APRES_SECONDES == 60, "15 / +5 / 45 / pause 60 s")
	_rediriger()
	Sauvegarde.ajouter_etoiles(50)
	var gagne := 0
	for k in 10:
		gagne += TempsJeu.gagner_seance()
	verifier(gagne == 30 and TempsJeu.minutes_du_jour() == 45, "10 séances : 30 minutes gagnées, 45 au total")
	verifier(Sauvegarde.etoiles() == 50, "aucune étoile dépensée")
	# Le panneau de fin propose une séance, plus d'achat.
	var panneau := PanneauTemps.new()
	add_child(panneau)
	verifier(panneau.find_child("Acheter", true, false) == null, "plus de bouton « Acheter »")
	panneau.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# C1. Courir plus vite
# ---------------------------------------------------------------------------------------

func test_course_plus_rapide() -> void:
	_rediriger()
	var principal: Node = await _principal()
	var joueuse: Joueuse = principal.joueuse
	verifier(joueuse.vitesse_course >= 3.6 and joueuse.vitesse_course <= 3.75, "course : environ +20 à 25 %% (%.2f m/s)" % joueuse.vitesse_course)
	joueuse.global_position = Vector3(0, 0.05, 0)
	joueuse.reset_physics_interpolation()
	joueuse.simulation = true
	joueuse.entree_simulee = Vector2(0, -1)
	await simuler(joueuse, 1.5)
	var v := Vector2(joueuse.velocity.x, joueuse.velocity.z).length()
	verifier_proche(v, joueuse.vitesse_course, 0.15, "elle court à la nouvelle vitesse")
	var p := _personnage(principal)
	var modele := joueuse.get_node("Modele") as ModelePersonnage
	modele.definir_vitesse(v)
	verifier(p.animation_jouee() == "Jog_Fwd", "animation de course (%s)" % p.animation_jouee())
	verifier_proche(p.lecteur.speed_scale * p.vitesse_nominale("Jog_Fwd"), v, 0.05, "les pieds ne glissent pas (rythme accordé)")
	joueuse.simulation = false
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# C2. Bancs et transats du village
# ---------------------------------------------------------------------------------------

func _indice(actions: ActionsMaison, modele: String) -> int:
	for k in actions.elements.size():
		if actions.elements[k].get("modele", "") == modele:
			return k
	return -1


func test_bancs_et_transats() -> void:
	_rediriger()
	Engine.time_scale = 2.0
	var principal: Node = await _principal()
	var actions: ActionsMaison = principal.actions_village
	if not verifier(actions != null and principal.actions_en_cours() == actions, "dehors : les actions du village"):
		principal.free()
		_remettre()
		return
	var bancs := actions.elements.filter(func(e: Dictionary) -> bool: return e.get("modele", "") == "banc")
	var transats := actions.elements.filter(func(e: Dictionary) -> bool: return e.get("modele", "") == "transat")
	verifier(bancs.size() >= 2, "les bancs du village sont utilisables (%d)" % bancs.size())
	verifier(transats.size() == 3, "trois transats (%d)" % transats.size())
	var modele := principal.joueuse.get_node("Modele") as Node3D
	for genre: String in ["banc", "transat"]:
		var k := _indice(actions, genre)
		var e: Dictionary = actions.elements[k]
		var attendu := "S'asseoir" if genre == "banc" else "S'allonger"
		await _devant(principal, actions, k, 2.0)
		verifier(principal._cible.get("type", "") != "utiliser" or principal._cible.get("valeur", -1) != k, "%s : pas de bouton à 2 m" % genre)
		await _devant(principal, actions, k, 0.7)
		var bouton: Button = principal.bouton_action
		verifier(bouton.visible and bouton.text == attendu, "%s : « %s » tout près (%s)" % [genre, attendu, bouton.text])
		bouton.pressed.emit()
		await _attendre(0.9)
		verifier(principal.joueuse.occupee and bouton.text == "Se lever", "%s : « Se lever »" % genre)
		if genre == "banc":
			verifier(_personnage(principal).animation_jouee() == "Sitting_Idle", "assise (%s)" % _personnage(principal).animation_jouee())
			verifier(modele.position.y > 0.2, "assise sur le banc (%.2f m)" % modele.position.y)
		else:
			verifier_proche(modele.rotation.x, -PI * 0.5, 0.05, "couchée sur le transat")
			verifier(modele.position.y > 0.25, "sur le matelas (%.2f m)" % modele.position.y)
		bouton.pressed.emit()
		await _attendre(0.6)
		verifier(not principal.joueuse.occupee and modele.position.is_zero_approx(), "%s : debout" % genre)
		var pied := actions.to_local(principal.joueuse.global_position)
		verifier(ActionsMaison.distance_a(e, pied) > 0.05, "%s : debout à côté, pas dedans (%.2f m)" % [genre, ActionsMaison.distance_a(e, pied)])
	# Toucher un banc à l'écran : elle s'assied.
	var kb := _indice(actions, "banc")
	await _devant(principal, actions, kb, 1.2)
	await _attendre(0.2)
	var ecran: Vector2 = principal.camera.camera.unproject_position(actions.to_global((actions.elements[kb]["boite"] as AABB).get_center()))
	verifier(principal.toucher_ecran(ecran), "toucher le banc fait quelque chose")
	await _attendre(0.3)
	verifier(actions.action == "s_asseoir", "toucher le banc : elle s'assied")
	# Entrer dans une maison : elle est debout et libre.
	principal.joueuse.sauter()
	await _attendre(0.4)
	await principal.entrer(1)
	verifier(not principal.joueuse.occupee and principal.actions_en_cours() != actions, "dans une maison : plus les actions du village")
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# C3. Bonbonnières
# ---------------------------------------------------------------------------------------

func test_bonbonnieres_placees() -> void:
	_rediriger()
	var principal: Node = await _principal()
	for n in [1, 2, 3, 4, 5, 6]:
		await principal.entrer(n)
		var interieur: Interieur = principal.interieur
		var noeud := interieur.find_child("Bonbonniere", true, false) as Bonbonniere
		if n in [1, 5]:
			verifier(noeud == null and interieur.bonbonniere.is_empty(), "maison %d : pas de bonbonnière" % n)
		elif n == 6:
			# Ma maison : un objet de Décorer, posé au départ sur sa petite table (test_bonbonniere.gd).
			verifier(noeud == null and interieur.bonbonniere.is_empty(), "Ma maison : plus de bonbonnière fixe")
			var m: MaMaison = principal.ma_maison
			verifier(m.poses("deco:bonbonniere") == 1, "Ma maison : sa bonbonnière de Décorer est posée")
			var actions: ActionsMaison = principal.actions_en_cours()
			verifier(actions != null and actions.elements.any(func(e: Dictionary) -> bool: return e["action"] == "bonbon"),
					"Ma maison : on peut prendre un bonbon")
		elif verifier(noeud != null and not interieur.bonbonniere.is_empty(), "maison %d : une bonbonnière" % n):
			var support: AABB = interieur.bonbonniere["support"]
			var p: Vector3 = interieur.bonbonniere["position"]
			verifier(support.size != Vector3.ZERO, "maison %d : posée sur un meuble" % n)
			verifier_proche(p.y, support.end.y, 0.04, "maison %d : au ras du dessus du meuble" % n)
			verifier(p.x > support.position.x and p.x < support.end.x and p.z > support.position.z and p.z < support.end.z,
					"maison %d : au-dessus du meuble" % n)
			verifier(interieur.dans_la_piece(p, 0.1), "maison %d : dans la pièce" % n)
			for c: Dictionary in interieur.cachettes:
				var d := Vector2(p.x, p.z).distance_to(Vector2(c["position"].x, c["position"].z))
				verifier(d > 0.45, "maison %d : loin de la cachette « %s » (%.2f m)" % [n, c["nom"], d])
			var actions: ActionsMaison = principal.actions_en_cours()
			verifier(actions != null and actions.elements.any(func(e: Dictionary) -> bool: return e["action"] == "bonbon"),
					"maison %d : on peut prendre un bonbon" % n)
		await principal.sortir()
	principal.free()
	_remettre()


func test_prendre_un_bonbon() -> void:
	_rediriger()
	Engine.time_scale = 2.0
	Sauvegarde.ajouter_au_sac("cupcake")
	var principal: Node = await _principal()
	await principal.entrer(2, "decouvrir")
	var actions: ActionsMaison = principal.actions_en_cours()
	if not verifier(actions != null and actions.elements.size() == 1, "maison 2 : une seule action, la bonbonnière"):
		principal.free()
		_remettre()
		return
	var avant := JSON.stringify(Sauvegarde.donnees)
	var boites: Array = Listes.liste_de_maison(2)["elements"].map(func(e: Dictionary) -> int: return e["boite"])
	# Du côté libre de la table (au nord, loin de la chaise à coussin et de sa cachette).
	var bocal: Vector3 = principal.interieur.bonbonniere["position"]
	var support: AABB = principal.interieur.bonbonniere["support"]
	var joueuse: Joueuse = principal.joueuse
	joueuse.global_position = principal.interieur.to_global(Vector3(bocal.x, 0.03, support.position.z - 0.35))
	joueuse.rotation.y = 0.0
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame
	principal._mettre_a_jour_boutons(true)
	var bouton: Button = principal.bouton_action
	verifier(bouton.visible and bouton.text == "Prendre un bonbon", "« Prendre un bonbon » (%s)" % bouton.text)
	var sons := int(Sons.joues.get("bonbon", 0))
	bouton.pressed.emit()
	verifier(principal.joueuse.occupee, "elle prend un bonbon")
	await _attendre(0.9)
	verifier(int(Sons.joues.get("bonbon", 0)) == sons + 1, "petit « tinc » du couvercle")
	var p := _personnage(principal)
	verifier(p.animation_jouee() == AnimationManger.NOM, "animation Manger (%s)" % p.animation_jouee())
	var main := p.squelette.get_node_or_null("EnMain")
	verifier(main != null and main.find_child("Bonbon", true, false) != null, "le bonbon est dans sa main")
	await _attendre(AnimationManger.DUREE)
	verifier(not principal.joueuse.occupee and p.squelette.get_node_or_null("EnMain") == null, "fini : le bonbon est mangé")
	verifier(actions.bonbons_pris == 1, "un bonbon pris")
	verifier(JSON.stringify(Sauvegarde.donnees) == avant, "rien n'est écrit dans la sauvegarde")
	var apres: Array = Listes.liste_de_maison(2)["elements"].map(func(e: Dictionary) -> int: return e["boite"])
	verifier(apres == boites and Sauvegarde.quantite("cupcake") == 1, "rien ne change dans la révision ni dans le sac")
	principal.free()
	_remettre()
