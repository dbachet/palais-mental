extends "res://tests/cas_de_test.gd"
## « Se rappeler », « Me rappeler ceux-là », le coffre, la maison dorée (étape 5), et les retours
## de Damien sur l'iPad : toucher en espace écran (cible cachée par un meuble, en hauteur, deux
## cibles proches), visionneuse d'image au doigt, zoom de la caméra en pinçant.
## Parties automatiques dans la maison 1 (Les volcans) : les boîtes, le niveau, les étoiles, le
## meuble offert, Ninja et le coffre rare sont vérifiés dans la sauvegarde après chaque étape.
## Chaque test a son dossier sous user://tests_rappel/ (autoloads Listes et Sauvegarde redirigés).

var _dossier := ""


class Sonde:
	extends Node
	var pas := 0

	func _physics_process(_delta: float) -> void:
		pas += 1


func _init() -> void:
	_dossier = "user://tests_rappel/%d_%d/" % [Time.get_ticks_usec(), randi()]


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
	var choix: ChoixPorte = principal.choix_porte
	verifier(choix.est_ouvert() and get_tree().paused, "maison %d : le choix s'ouvre, monde figé" % n)
	(choix.get(bouton) as Button).pressed.emit()
	await _attendre(3)


## Le monde est figé pendant une carte : la joueuse ne bouge pas malgré le joystick simulé.
func _verifier_pause(principal: Node, nom: String) -> void:
	var joueuse: Joueuse = principal.joueuse
	var sonde: Sonde = principal.interieur.get_node_or_null("Sonde")
	if sonde == null:
		sonde = Sonde.new()
		sonde.name = "Sonde"
		principal.interieur.add_child(sonde)
	verifier(get_tree().paused and not principal.joystick.visible, "%s : monde en pause, joystick masqué" % nom)
	var avant := joueuse.global_position
	var pas := sonde.pas
	joueuse.simulation = true
	joueuse.entree_simulee = Vector2(0, -1)
	await _attendre(5)
	verifier(joueuse.global_position.is_equal_approx(avant) and sonde.pas == pas, "%s : la joueuse ne bouge pas" % nom)
	joueuse.simulation = false
	joueuse.entree_simulee = Vector2.ZERO


## Joue toute la session ouverte : `verdict(i, item)` donne les points de l'élément `i`.
func _jouer_session(principal: Node, verdict: Callable, verifier_pause := false) -> void:
	var r: SeRappeler = principal.rappel
	var carte: CarteRappel = principal.carte_rappel
	var garde := 0
	while not r.finie and garde < 40:
		garde += 1
		var k := -1
		for j in r.cachettes.size():
			if r.etat_cachette(j) != "fait":
				k = j
				break
		if k < 0:
			break
		principal.regarder_cachette(k)
		if not verifier(carte.est_ouverte() and not carte.revele, "cachette %d : la carte de rappel s'ouvre" % k):
			return
		if verifier_pause and garde == 1:
			await _verifier_pause(principal, "carte de rappel")
		var i: int = principal._element_rappel
		carte.reveler()
		var points: float = verdict.call(i, r.liste["items"][i])
		var b := carte.bouton_pour(points)
		if not verifier(b != null, "un bouton pour %s point" % points):
			return
		b.pressed.emit()


func test_partie_se_rappeler_maison_1() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await _entrer_par_la_porte(principal, 1, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	if not verifier(r != null and principal.decouvrir == null and principal.maison_actuelle == 1, "mode Se rappeler dans la maison 1"):
		_remettre()
		return
	verifier(not get_tree().paused, "le monde tourne")
	verifier(r.cachettes.size() == 12 and r.total_paquet() == 12, "12 repères")
	verifier(principal.compteur_vus.visible and principal.compteur_vus.text == "Fait 0/12", "compteur « Fait 0/12 » (%s)" % principal.compteur_vus.text)
	verifier(principal.interieur.find_child("Objets", true, false) == null, "les objets ne sont plus là")
	for k in 12:
		verifier(r.couleur_repere(k).is_equal_approx(SeRappeler.COULEUR_A_FAIRE), "repère %d : doux (à faire)" % k)
	verifier(r.niveau_depart == 0, "niveau 1 (0) au départ")
	# 1. Toucher un repère (en espace écran) ouvre la carte, monde figé.
	var camera: Camera3D = principal.camera.camera
	var touche := -1
	for k in r.cachettes.size():
		var p: Vector3 = principal.interieur.global_transform * (r.cachettes[k]["centre"] as Vector3)
		if camera.is_position_in_frustum(p) and principal.toucher_ecran(camera.unproject_position(p)):
			touche = k
			break
	var carte: CarteRappel = principal.carte_rappel
	if verifier(touche >= 0 and carte.est_ouverte(), "toucher un repère ouvre sa carte"):
		await _verifier_pause(principal, "carte touchée")
		carte.fermer()
		verifier(not get_tree().paused and not carte.est_ouverte(), "« Plus tard » : le monde repart, rien n'est noté")
		verifier(r.faits.is_empty(), "rien n'est fait")
	# 2. Une question : la question, « Voir la réponse », puis 2 boutons.
	var k_question := -1
	var k_lecon := -1
	for k in r.cachettes.size():
		var it: Dictionary = r.liste["items"][r.cachettes[k]["elements"][0]]
		if it.get("kind") == "lecon" and k_lecon < 0 and it.get("titre", "") == "Le magma":
			k_lecon = k
		elif it.get("kind") != "lecon" and k_question < 0:
			k_question = k
	principal.regarder_cachette(k_question)
	var item_q: Dictionary = r.liste["items"][principal._element_rappel]
	verifier(carte.type_carte == "question" and carte.textes.has(item_q["q"]) and not carte.textes.has(item_q["a"]),
			"question : la question, pas la réponse")
	verifier(carte.bouton_reveler.visible and carte.bouton_reveler.text == "Voir la réponse" and carte.bouton_ecouter.visible, "« Voir la réponse », « Écouter »")
	verifier(carte.boutons_verdict.is_empty(), "pas encore de verdict")
	carte.bouton_reveler.pressed.emit()
	verifier(carte.revele and carte.textes.has(item_q["a"]) and carte.boutons_verdict.size() == 2, "révélée : la réponse et 2 boutons")
	verifier(carte.bouton_pour(0.0).text == "À revoir" and carte.bouton_pour(1.0).text == "Je savais", "« À revoir » / « Je savais »")
	carte.bouton_pour(1.0).pressed.emit()
	var id_q := r.id_de(r.cachettes[k_question]["elements"][0])
	verifier(not get_tree().paused and Listes.boite(1, id_q) == 2, "Je savais : boîte 0 -> 2, monde relancé")
	var lu = load("res://scripts/autoload/sauvegarde.gd").lire_fichier(Sauvegarde.chemin)
	verifier(lu["listes"]["1"]["elements"].filter(func(e: Dictionary) -> bool: return e["id"] == id_q)[0]["boite"] == 2, "la boîte est déjà écrite dans le fichier")
	verifier(r.couleur_repere(k_question).a == 0.0 and (r.cachettes[k_question]["coche"] as Sprite3D).visible, "repère éteint, coche")
	verifier(principal.compteur_vus.text == "Fait 1/12", "compteur « Fait 1/12 »")
	# 3. Une leçon au niveau 1 : le titre et les 5 premiers mots ; 3 boutons.
	principal.regarder_cachette(k_lecon)
	verifier(carte.type_carte == "lecon" and carte.textes.has("Le magma") and carte.textes.has("Sous le volcan, la roche…"),
			"leçon, niveau 1 : titre et 5 mots (%s)" % [carte.textes])
	verifier(carte.textes.has("Raconte ce que tu sais, à voix haute ou dans ta tête.") and carte.bouton_reveler.text == "Voir le cours", "consigne et « Voir le cours »")
	carte.reveler()
	verifier(carte.boutons_verdict.size() == 3 and carte.bouton_pour(0.5).text == "Une partie" and carte.bouton_pour(0.0).text == "Presque rien"
			and carte.bouton_pour(1.0).text == "L'essentiel", "3 boutons : 0, ½, 1")
	verifier(carte.textes.has("Il attend dans une poche, la chambre magmatique."), "le cours entier")
	carte.bouton_pour(0.5).pressed.emit()
	var id_l := r.id_de(r.cachettes[k_lecon]["elements"][0])
	verifier(Listes.boite(1, id_l) == 1 and r.points == 1.5, "Une partie : ½ point, boîte 1 (à revoir)")
	# 4. Le reste : tout « Je savais » sauf une question « À revoir » -> 10,5 / 12 = 87,5 % : niveau 2.
	var etoiles_avant := Sauvegarde.etoiles()
	var une_a_revoir := [false]
	await _jouer_session(principal, func(_i: int, it: Dictionary) -> float:
		if it.get("kind") != "lecon" and not une_a_revoir[0]:
			une_a_revoir[0] = true
			return 0.0
		return 1.0)
	verifier(r.finie and r.points == 10.5 and r.total == 12, "session finie : 10,5 / 12 (%s / %d)" % [r.points, r.total])
	verifier(carte.est_ouverte() and carte.type_carte == "resultats" and get_tree().paused, "l'écran de fin s'ouvre, monde figé")
	verifier(carte.textes.has("10,5 / 12") and carte.textes.has("Niveau 2 atteint !"), "10,5 / 12, « Niveau 2 atteint ! » (%s)" % [carte.textes])
	verifier(carte.textes.has("À retravailler (2)"), "À retravailler (2)")
	verifier(Sauvegarde.etoiles() == etoiles_avant + 5, "+5 étoiles")
	verifier(Listes.niveau(1) == 1 and Listes.progression.niveau(1) == 1, "niveau 1 enregistré (Niveau 2)")
	var meubles: Dictionary = Sauvegarde.donnees["meubles"]
	verifier(meubles.size() == 1 and Recompenses.MEUBLES.has(meubles.keys()[0]), "un meuble offert dans le sac (%s)" % [meubles])
	verifier(Array(carte.textes).any(func(t: String) -> bool: return t.begins_with("Nouveau meuble : ")), "le meuble est annoncé")
	verifier(Listes.a_revoir(1).size() == 2, "2 éléments à revoir")
	carte.bouton_fermer.pressed.emit()
	verifier(not get_tree().paused, "« Continuer » : le monde repart")
	verifier(int(Sauvegarde.donnees["rappels"]["1"]) == 1, "session comptée")
	# 5. Sortir : devant la porte, « Me rappeler ceux-là » et les repères orange.
	await principal.sortir()
	await _entrer_par_la_porte(principal, 1, "bouton_revoir")
	r = principal.rappel
	verifier(r != null and r.partiel and r.total_paquet() == 2, "Me rappeler ceux-là : 2 éléments seulement")
	for k in r.cachettes.size():
		verifier(r.couleur_repere(k).is_equal_approx(SeRappeler.COULEUR_A_REVOIR), "repère orange (à revoir)")
	await _jouer_session(principal, func(_i: int, _it: Dictionary) -> float: return 1.0)
	verifier(r.finie and Listes.niveau(1) == 1 and carte.textes.has("2 / 2"), "partiel réussi : pas de changement de niveau")
	verifier(not Array(carte.textes).any(func(t: String) -> bool: return t.contains("atteint")), "partiel : pas de niveau annoncé")
	carte.fermer()
	await principal.sortir()
	# 6. Session complète au niveau 2 : la leçon n'a plus que son titre ; tout juste -> Ninja.
	await _entrer_par_la_porte(principal, 1, "bouton_rappel")
	r = principal.rappel
	verifier(r.niveau_depart == 1, "niveau 2 (1)")
	for k in r.cachettes.size():
		if r.liste["items"][r.cachettes[k]["elements"][0]].get("titre", "") == "Le magma":
			principal.regarder_cachette(k)
			verifier(carte.textes.has("Le magma") and not Array(carte.textes).any(func(t: String) -> bool: return t.begins_with("Sous le")),
					"leçon, niveau 2 : le titre seul (%s)" % [carte.textes])
			carte.fermer()
	etoiles_avant = Sauvegarde.etoiles()
	await _jouer_session(principal, func(_i: int, _it: Dictionary) -> float: return 1.0, true)
	verifier(carte.textes.has("Liste Ninja !") and carte.textes.has("Ta maison devient dorée !"), "« Liste Ninja ! » (%s)" % [carte.textes])
	verifier(Listes.est_ninja(1) and Listes.niveau(1) == 2, "la liste est Ninja")
	verifier(int(Sauvegarde.donnees["coffres_rares"]) == 1, "un coffre rare")
	verifier(Sauvegarde.etoiles() == etoiles_avant + 5 + 10, "+5 étoiles et +10 du coffre rare (%d)" % (Sauvegarde.etoiles() - etoiles_avant))
	var rares := Recompenses.OBJETS_RARES.filter(func(o: String) -> bool: return Sauvegarde.quantite(o) > 0)
	verifier(rares.size() == 1, "un objet rare dans le sac")
	verifier(Sauvegarde.donnees["meubles"].size() == 2, "un 2e meuble (niveau gagné)")
	carte.bouton_fermer.pressed.emit()
	await principal.sortir()
	# 7. La maison dorée sur la place.
	var maison: MaisonExterieure = principal.village.maison(1)
	verifier(maison.doree and maison.etincelles.visible, "maison 1 dorée, avec ses étincelles")
	verifier(not principal.village.maison(2).doree, "maison 2 pas dorée")
	# Une liste Ninja reste Ninja : « Niveau maximum : Ninja ».
	await _entrer_par_la_porte(principal, 1, "bouton_rappel")
	await _jouer_session(principal, func(_i: int, _it: Dictionary) -> float: return 0.0)
	verifier(Listes.est_ninja(1) and carte.textes.has("Niveau maximum : Ninja"), "Ninja ne redescend jamais")
	carte.fermer()
	await principal.sortir()
	_remettre()


func test_mots_et_langue_sans_clavier() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(2, "rappel")
	var r: SeRappeler = principal.rappel
	var carte: CarteRappel = principal.carte_rappel
	verifier(r.niveau_max == 10 and r.niveau_depart == 0, "mots invariables : Ninja au niveau 10 (« aujourd'hui »)")
	principal.regarder_cachette(0)
	verifier(carte.type_carte == "mot" and carte.cases != null, "mot : des cases")
	var mot: String = r.liste["items"][principal._element_rappel]["mot"]
	verifier(carte.cases.nombre_cases_vides() == mini(2, mot.length()), "niveau 1 : 2 lettres à trouver (%s)" % carte.cases.texte())
	verifier(Voix.journal.back()["texte"] == mot, "le mot est dit à voix haute")
	verifier(carte.bouton_ecouter.text == "Réécouter" and carte.bouton_reveler.text == "Voir le mot", "« Réécouter », « Voir le mot »")
	verifier(carte.textes.has("Épelle-le dans ta tête ou sur une feuille."), "consigne sans clavier")
	verifier(carte.find_children("*", "LineEdit", true, false).is_empty() and carte.find_children("*", "TextEdit", true, false).is_empty(), "aucun clavier")
	carte.reveler()
	verifier(carte.animation != null and carte.animation.mot == mot, "« Voir le mot » : le mot s'anime lettre par lettre")
	var etoiles := Sauvegarde.etoiles()
	carte.bouton_pour(1.0).pressed.emit()
	verifier(Sauvegarde.etoiles() == etoiles + 1, "un mot su : 1 étoile (1 + niveau 0)")
	# Toute la session « Je savais » : sans faute, niveau 2, bonus 5, coffre rare.
	await _jouer_session(principal, func(_i: int, _it: Dictionary) -> float: return 1.0)
	verifier(Listes.niveau(2) == 1 and carte.textes.has("Niveau 2 atteint : Moyen !"), "mots : niveau 2 (%s)" % [carte.textes])
	verifier(int(Sauvegarde.donnees["coffres_rares"]) == 1, "sans faute : coffre rare")
	carte.fermer()
	# Au niveau 2 : 3 lettres à trouver.
	principal._rejouer_rappel()
	r = principal.rappel
	principal.regarder_cachette(0)
	mot = r.liste["items"][principal._element_rappel]["mot"]
	verifier(carte.cases.nombre_cases_vides() == mini(3, mot.length()), "niveau 2 : 3 lettres à trouver")
	carte.fermer()
	await principal.sortir()
	# Niveau Ninja : aucune case.
	Listes.regler_niveau(2, 10)
	await principal.entrer(2, "rappel")
	principal.regarder_cachette(0)
	verifier(principal.carte_rappel.cases == null, "Ninja : aucune case")
	principal.carte_rappel.fermer()
	await principal.sortir()
	verifier(principal.village.maison(2).doree, "liste de mots Ninja : maison dorée")
	# Langue : le mot montré dit en anglais, les cases sur la traduction.
	await principal.entrer(3, "rappel")
	principal.regarder_cachette(0)
	var it: Dictionary = principal.rappel.liste["items"][principal._element_rappel]
	verifier(carte.type_carte == "langue" and carte.textes.has(it["de"]) and carte.textes.has("en français :"), "langue : le mot montré, « en français : »")
	verifier(Voix.journal.back() == {"texte": it["de"], "langue": "en-GB"}, "dit en anglais")
	verifier(carte.cases != null and carte.cases.mot == it["vers"], "les cases sont celles de la traduction")
	verifier(carte.bouton_reveler.text == "Voir la traduction", "« Voir la traduction »")
	carte.reveler()
	verifier(carte.animation.mot == it["vers"], "la traduction s'anime")
	var id_langue := int(principal.rappel.liste["elements"][principal._element_rappel]["id"])
	carte.bouton_pour(0.0).pressed.emit()
	verifier(Listes.boite(3, id_langue) == Reglages.BOITE_A_REVOIR and Listes.a_revoir(3).has(id_langue), "langue : « À revoir » -> boîte 1, à revoir")
	await principal.sortir()
	_remettre()


func test_coffre_qcm_et_paires() -> void:
	_rediriger()
	var principal: Node = await _principal()
	# Maison 2 (mots) : le coffre est grisé, avec une raison.
	principal.joueuse.global_position = principal.village.maison(2).point_devant(1.0) + Vector3(0, 0.05, 0)
	await _attendre(2)
	principal.bouton_action.pressed.emit()
	var choix: ChoixPorte = principal.choix_porte
	verifier(choix.bouton_coffre.disabled and choix.raison_coffre.visible and choix.raison_coffre.text == "Les mots se révisent en se rappelant",
			"mots : coffre grisé avec la raison")
	choix.bouton_annuler.pressed.emit()
	await _attendre(2)
	# Maison 1 : le coffre.
	await _entrer_par_la_porte(principal, 1, "bouton_coffre")
	var coffre: Coffre = principal.coffre
	if not verifier(coffre != null and principal.rappel == null and principal.decouvrir == null, "un coffre dans la pièce"):
		_remettre()
		return
	verifier(principal.interieur.dans_la_piece(coffre.position, 0.3), "le coffre est dans la pièce")
	# S'approcher : « Ouvrir le coffre ».
	var c := coffre.centre()
	var vers := Vector3(-c.x, 0, -c.z).normalized()
	principal.joueuse.global_position = Vector3(c.x, 0.05, c.z) + vers * 0.9
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Ouvrir le coffre", "« Ouvrir le coffre » (%s)" % principal.bouton_action.text)
	principal.bouton_action.pressed.emit()
	var jeu: JeuCoffre = principal.jeu_coffre
	verifier(jeu.est_ouvert() and jeu.ecran == "menu", "le coffre s'ouvre sur le choix du jeu")
	await _verifier_pause(principal, "coffre")
	verifier(not jeu.bouton_qcm.disabled and not jeu.bouton_paires.disabled, "QCM et paires proposés")
	jeu.delai = 0.0
	# QCM : une erreur sur la première carte, puis tout juste.
	var etoiles := Sauvegarde.etoiles()
	jeu.commencer("qcm", 11)
	verifier(jeu.ecran == "qcm" and jeu.bulles.size() == 4, "QCM : 4 bulles")
	var premiere: int = jeu.partie.carte_actuelle()["id"]
	var bonne := jeu.partie.indice_bonne()
	jeu.bulles[(bonne + 1) % 4].pressed.emit()
	verifier(jeu.bouton_suivant.visible and jeu.bulles[bonne].disabled, "erreur : la bonne réponse est montrée, « Suivant »")
	verifier(Listes.boite(1, premiere) == 1, "erreur : à revoir")
	jeu.bouton_suivant.pressed.emit()
	var garde := 0
	while jeu.ecran == "qcm" and garde < 30:
		garde += 1
		jeu.bulles[jeu.partie.indice_bonne()].pressed.emit()
	verifier(jeu.ecran == "resultats", "fin du QCM")
	verifier(jeu.partie.total == 8 and jeu.partie.justes == 7 and Sauvegarde.etoiles() == etoiles + 7, "7 justes du premier coup, 7 étoiles")
	for e: Dictionary in Listes.liste_de_maison(1)["elements"]:
		verifier(int(e["boite"]) <= 2, "QCM : aucune carte au-delà de « ça vient »")
	verifier(Listes.boite(1, premiere) == 1, "la carte ratée reste à revoir")
	verifier(jeu.textes.has("À revoir (1)"), "À revoir (1)")
	# Paires : aucune boîte ne change.
	var boites_avant: Array = Listes.liste_de_maison(1)["elements"].map(func(e: Dictionary) -> int: return e["boite"])
	etoiles = Sauvegarde.etoiles()
	jeu.afficher_menu()
	jeu.commencer("paires", 5)
	verifier(jeu.ecran == "paires" and jeu.tuiles.size() == 8, "paires : manche de 4 (8 tuiles)")
	garde = 0
	while jeu.ecran == "paires" and garde < 30:
		garde += 1
		for id in jeu.partie.ids_manche():
			(jeu.tuiles["q:%d" % id] as Button).pressed.emit()
			(jeu.tuiles["r:%d" % id] as Button).pressed.emit()
	verifier(jeu.ecran == "resultats" and jeu.partie.justes == 8, "toutes les paires")
	verifier(Sauvegarde.etoiles() == etoiles + 8 + 5, "8 étoiles + 5 de bonus (sans faute)")
	var boites_apres: Array = Listes.liste_de_maison(1)["elements"].map(func(e: Dictionary) -> int: return e["boite"])
	verifier(boites_apres == boites_avant, "paires : aucune boîte changée")
	jeu.bouton_fermer.pressed.emit()
	verifier(not get_tree().paused and not jeu.est_ouvert(), "fermer : le monde repart")
	# Toucher le coffre (en espace écran) l'ouvre aussi.
	var cam: Camera3D = principal.camera.camera
	var p: Vector3 = principal.interieur.global_transform * coffre.centre()
	if cam.is_position_in_frustum(p):
		verifier(principal.toucher_ecran(cam.unproject_position(p)) and jeu.est_ouvert(), "toucher le coffre l'ouvre")
		jeu.fermer()
	await principal.sortir()
	_remettre()


func test_place_du_coffre_dans_chaque_maison() -> void:
	for n in range(1, 6):
		var piece := Interieur.creer(n)
		add_child(piece)
		var place := piece.place_coffre()
		var p: Vector3 = place["position"]
		verifier(piece.dans_la_piece(p, 0.3), "maison %d : coffre dans la pièce (%s)" % [n, p])
		verifier(Vector2(p.x, p.z).distance_to(Vector2(piece.point_porte.x, piece.point_porte.z)) >= 1.4, "maison %d : loin de la porte" % n)
		for o in piece.obstacles:
			verifier(not GrilleNavigation.dans_obstacle(o, Vector2(p.x, p.z), 0.45), "maison %d : pas sur un meuble" % n)
		piece.free()


# --- Toucher en espace écran, bouton à 2 m ---------------------------------------------------

func test_toucher_cible_cachee_en_hauteur_et_proche() -> void:
	_rediriger()
	var principal: Node = await _principal()
	await principal.entrer(1, "decouvrir")
	var d: Decouvrir = principal.decouvrir
	var cam: Camera3D = principal.camera.camera
	var joueuse: Joueuse = principal.joueuse
	var espace: PhysicsDirectSpaceState3D = principal.get_world_3d().direct_space_state
	# 1. Une cible derrière un meuble (le rayon de la caméra vers elle est bloqué) est quand même
	#    choisie par le toucher.
	var trouvee := -1
	var positions := [principal.interieur.point_entree, Vector3(0, 0.05, 0.5), Vector3(1.2, 0.05, 1.2), Vector3(-1.2, 0.05, 1.2)]
	for depart in positions:
		for angle in range(0, 360, 30):
			joueuse.global_position = depart
			joueuse.rotation.y = deg_to_rad(angle)
			principal.camera.placer_immediatement()
			await _attendre(1)
			for k in d.cachettes.size():
				var cible: Vector3 = principal.interieur.global_transform * (d.cachettes[k]["centre"] as Vector3)
				if not cam.is_position_in_frustum(cible):
					continue
				var requete := PhysicsRayQueryParameters3D.create(cam.global_position, cible, 1)
				var bloque: Dictionary = espace.intersect_ray(requete)
				if bloque.is_empty():
					continue
				var proj := cam.unproject_position(cible)
				var choisie: Dictionary = principal.cible_au_toucher(proj)
				if choisie.get("type") == "cachette" and choisie.get("indice") == k:
					trouvee = k
					break
			if trouvee >= 0:
				break
		if trouvee >= 0:
			break
	if verifier(trouvee >= 0, "une cible cachée par un meuble est choisie au toucher"):
		var proj2 := cam.unproject_position(principal.interieur.global_transform * (d.cachettes[trouvee]["centre"] as Vector3))
		verifier(principal.toucher_ecran(proj2 + Vector2(30, -20)) and principal.carte.est_ouverte(), "même à 36 px du doigt, la carte s'ouvre")
		principal.carte.fermer()
	# 2. Deux cibles proches : la plus proche du doigt.
	joueuse.global_position = principal.interieur.point_entree
	joueuse.rotation.y = PI
	principal.camera.placer_immediatement()
	await _attendre(1)
	var projections := {}
	for k in d.cachettes.size():
		var p: Vector3 = principal.interieur.global_transform * (d.cachettes[k]["centre"] as Vector3)
		if cam.is_position_in_frustum(p) and not cam.is_position_behind(p):
			projections[k] = cam.unproject_position(p)
	var paire := []
	var meilleur := INF
	for a in projections:
		for b in projections:
			if a < b and projections[a].distance_to(projections[b]) < meilleur and projections[a].distance_to(projections[b]) > 12.0:
				meilleur = projections[a].distance_to(projections[b])
				paire = [a, b]
	if verifier(paire.size() == 2, "deux cibles à l'écran"):
		var pa: Vector2 = projections[paire[0]]
		var pb: Vector2 = projections[paire[1]]
		var doigt := pa.lerp(pb, 0.3)
		verifier(principal.cible_au_toucher(doigt).get("indice") == paire[0], "le doigt plus près de A : A")
		verifier(principal.cible_au_toucher(pa.lerp(pb, 0.7)).get("indice") == paire[1], "plus près de B : B")
	verifier(principal.cible_au_toucher(Vector2(-500, -500)).is_empty(), "loin de tout : rien")
	# 3. Une cible en hauteur (la plus haute) : le bouton à 2 m la vise, sans la voir.
	var haute := 0
	for k in d.cachettes.size():
		if (d.cachettes[k]["position"] as Vector3).y > (d.cachettes[haute]["position"] as Vector3).y:
			haute = k
	var centre_haut: Vector3 = d.cachettes[haute]["centre"]
	var demi := Vector2(principal.interieur.taille.x, principal.interieur.taille.z) * 0.5
	var grille := GrilleNavigation.new(Rect2(-demi, demi * 2.0), principal.interieur.obstacles, 0.28, 0.25)
	var place := Vector3.INF
	# Une place libre à moins de 2 m (à plat) d'où le bouton vise la cible haute.
	for i in range(-24, 25):
		for j in range(-24, 25):
			if place != Vector3.INF:
				break
			var q := Vector2(i, j) * 0.125
			var dist := q.distance_to(Vector2(centre_haut.x, centre_haut.z))
			if dist < 0.9 or dist > 1.95 or not grille.est_libre(q) or not principal.interieur.dans_la_piece(Vector3(q.x, 0.5, q.y), 0.3):
				continue
			joueuse.global_position = principal.interieur.global_transform * Vector3(q.x, 0.05, q.y)
			principal._mettre_a_jour_boutons(true)
			if principal._cible.get("valeur") == haute:
				place = Vector3(q.x, 0.05, q.y)
	if verifier(place != Vector3.INF, "une place à moins de 2 m de la cible la plus haute (%.2f m)" % centre_haut.y):
		joueuse.global_position = principal.interieur.global_transform * place
		joueuse.rotation.y = 0.0
		principal._mettre_a_jour_boutons(true)
		verifier(principal.bouton_action.visible and principal.bouton_action.text == "Regarder" and principal._cible.get("valeur") == haute,
				"à %.2f m : « Regarder » vise l'objet en hauteur" % Vector2(place.x, place.z).distance_to(Vector2(centre_haut.x, centre_haut.z)))
		principal.bouton_action.pressed.emit()
		verifier(principal.carte.est_ouverte(), "le bouton ouvre sa carte")
		principal.carte.fermer()
	# 4. Les objets pas encore vus ont un halo visible à travers les meubles ; il s'éteint une fois vu.
	verifier(d.halo_allume(1), "halo allumé (pas vu)")
	verifier(d.halo_allume(haute) == false, "halo éteint une fois vu")
	var matiere := (d.get_node("Halos") as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0) as ShaderMaterial
	verifier(matiere.shader.code.contains("depth_test_disabled"), "le halo se dessine sans test de profondeur")
	await principal.sortir()
	_remettre()


# --- Visionneuse d'image et zoom de la caméra ---------------------------------------------------

func _toucher(index: int, p: Vector2, appui: bool, double := false) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = p
	e.pressed = appui
	e.double_tap = double
	return e


func _glisser(index: int, de: Vector2, vers: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = vers
	e.relative = vers - de
	return e


func test_visionneuse_glisser_pincer_double_toucher() -> void:
	var v := VisionneuseImage.new()
	v.size = Vector2(800, 600)
	add_child(v)
	v.size = Vector2(800, 600)
	var image := Image.create(400, 300, false, Image.FORMAT_RGBA8)
	image.fill(Color.CORAL)
	v.texture = ImageTexture.create_from_image(image)
	verifier(v.taille_ajustee() == Vector2(800, 600) and v.zoom == 1.0, "à ×1, l'image tient dans la vue")
	# Glisser à ×1 : rien ne bouge (l'image ne sort pas de l'écran).
	v._gui_input(_toucher(0, Vector2(400, 300), true))
	v._gui_input(_glisser(0, Vector2(400, 300), Vector2(600, 400)))
	v._gui_input(_toucher(0, Vector2(600, 400), false))
	verifier(v.decalage == Vector2.ZERO, "×1 : pas de déplacement")
	# Double-toucher : ×2,5 à l'endroit touché, puis ×1.
	v._gui_input(_toucher(0, Vector2(200, 150), true, true))
	v._gui_input(_toucher(0, Vector2(200, 150), false))
	verifier(is_equal_approx(v.zoom, 2.5), "double-toucher : ×2,5 (%s)" % v.zoom)
	var r := v.rectangle_image()
	verifier(r.position.x <= 0.0 and r.position.y <= 0.0 and r.end.x >= 800.0 and r.end.y >= 600.0, "l'image couvre la vue")
	# Le point touché reste sous le doigt (au bord près) : le coin haut-gauche se rapproche.
	verifier(r.position.x > -800.0 * 1.5 * 0.5 - 1.0, "zoom vers l'endroit touché")
	# Glisser : se déplace, mais reste borné.
	var avant := v.decalage
	v._gui_input(_toucher(0, Vector2(400, 300), true))
	v._gui_input(_glisser(0, Vector2(400, 300), Vector2(350, 280)))
	verifier(v.decalage.is_equal_approx(avant + Vector2(-50, -20)), "glisser déplace l'image (%s -> %s)" % [avant, v.decalage])
	v._gui_input(_glisser(0, Vector2(350, 280), Vector2(-5000, -5000)))
	v._gui_input(_toucher(0, Vector2(-5000, -5000), false))
	var marge := (v.taille_ajustee() * v.zoom - v.size) * 0.5
	verifier(v.decalage.is_equal_approx(-marge), "glisser loin : bornée au bord (%s, marge %s)" % [v.decalage, marge])
	r = v.rectangle_image()
	verifier(is_equal_approx(r.end.x, 800.0) and is_equal_approx(r.end.y, 600.0), "le bord de l'image s'arrête au bord de la vue")
	v._gui_input(_toucher(0, Vector2(400, 300), true, true))
	v._gui_input(_toucher(0, Vector2(400, 300), false))
	verifier(v.zoom == 1.0 and v.decalage == Vector2.ZERO, "double-toucher encore : ×1")
	# Pincer à deux doigts (deux index) : écarter zoome, entre ×1 et ×4.
	v._gui_input(_toucher(0, Vector2(300, 300), true))
	v._gui_input(_toucher(1, Vector2(500, 300), true))
	v._gui_input(_glisser(1, Vector2(500, 300), Vector2(700, 300)))
	verifier(is_equal_approx(v.zoom, 2.0), "écarter de 200 à 400 px : ×2 (%s)" % v.zoom)
	v._gui_input(_glisser(1, Vector2(700, 300), Vector2(3000, 300)))
	verifier(v.zoom == VisionneuseImage.ZOOM_MAX, "au plus ×4")
	v._gui_input(_glisser(1, Vector2(3000, 300), Vector2(310, 300)))
	verifier(v.zoom == VisionneuseImage.ZOOM_MIN, "au moins ×1")
	v._gui_input(_toucher(1, Vector2(310, 300), false))
	v._gui_input(_toucher(0, Vector2(300, 300), false))
	v.free()
	# Dans la carte : l'image de la leçon s'ouvre dans la visionneuse, « Fermer » toujours visible.
	var carte := CarteDecouverte.new()
	add_child(carte)
	carte._ouvrir_image(ImageTexture.create_from_image(image), "Un titre très long " .repeat(10), true)
	await get_tree().process_frame
	var fermer: Button = carte.vue_image.find_child("FermerImage", true, false)
	verifier(fermer.visible and fermer.get_global_rect().end.x <= carte.get_viewport().get_visible_rect().size.x + 1.0, "« Fermer » visible, même avec un long titre")
	carte.free()


func test_zoom_camera_en_pincant() -> void:
	_rediriger()
	var principal: Node = await _principal()
	var cam: CameraSuivi = principal.camera
	var largeur := principal.get_viewport().get_visible_rect().size.x
	verifier(cam.distance_min == 2.5 and cam.distance_max == 7.0, "dehors : 2,5 à 7 m")
	var depart := cam.distance
	var lacet := cam.lacet
	var tangage := cam.tangage
	var a := Vector2(largeur * 0.7, 400)
	var b := Vector2(largeur * 0.85, 400)
	cam._input(_toucher(4, a, true))
	cam._input(_toucher(5, b, true))
	# Écarter les doigts : la caméra se rapproche ; aucun tour.
	var b2 := b + Vector2(b.x - a.x, 0)
	cam._input(_glisser(5, b, b2))
	verifier(cam.distance < depart and is_equal_approx(cam.distance, maxf(2.5, depart * 0.5)), "écarter : plus près (%s -> %s)" % [depart, cam.distance])
	verifier(cam.lacet == lacet and cam.tangage == tangage, "pincer ne fait pas tourner la caméra")
	cam._input(_glisser(4, a, a + Vector2(-80, 0)))
	verifier(cam.lacet == lacet, "l'autre doigt non plus")
	# Rapprocher très fort : borné à 7 m.
	cam._input(_glisser(5, b2, a + Vector2(-70, 0)))
	verifier(cam.distance == 7.0, "borné à 7 m (%s)" % cam.distance)
	cam._input(_toucher(5, a, false))
	cam._input(_toucher(4, a, false))
	verifier(is_equal_approx(float(Sauvegarde.reglage("camera_dehors", 0.0)), 7.0), "la distance dehors est mémorisée")
	# Un doigt seul tourne de nouveau ; un doigt à gauche (joystick) ne zoome jamais.
	cam._input(_toucher(6, a, true))
	cam._input(_glisser(6, a, a + Vector2(40, 0)))
	verifier(cam.lacet != lacet and cam.distance == 7.0, "un doigt : la caméra tourne")
	cam._input(_toucher(6, a, false))
	cam._input(_toucher(7, Vector2(100, 600), true))
	cam._input(_toucher(8, a, true))
	cam._input(_glisser(8, a, a + Vector2(100, 0)))
	verifier(cam.distance == 7.0, "joystick + un doigt à droite : pas de zoom")
	cam._input(_toucher(8, a, false))
	cam._input(_toucher(7, Vector2(100, 600), false))
	# Molette.
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP
	ev.pressed = true
	cam._input(ev)
	verifier(is_equal_approx(cam.distance, 6.3), "molette : plus près (%s)" % cam.distance)
	# Dedans : 2 à 4,5 m, valeur à part.
	await principal.entrer(4)
	verifier(cam.distance_min == 2.0 and cam.distance_max == 4.5 and is_equal_approx(cam.distance, 3.4), "dedans : 2 à 4,5 m, 3,4 m au départ")
	cam.regler_distance(1.0)
	verifier(cam.distance == 2.0, "dedans : au moins 2 m")
	cam.distance_reglee.emit(cam.distance)
	await principal.sortir()
	verifier(is_equal_approx(cam.distance, 6.3), "dehors : la distance mémorisée revient")
	await principal.entrer(4)
	verifier(is_equal_approx(cam.distance, 2.0), "dedans : la sienne aussi")
	await principal.sortir()
	_remettre()
