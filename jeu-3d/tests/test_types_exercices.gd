extends "res://tests/cas_de_test.gd"
## Types de listes (demande de Damien, déc. 2026) : Mots, Langue, Questions, QCM, Relier les réponses,
## QCM + relier dans l'éditeur (grisés avec la raison), gardés dans liste.json (une ancienne liste
## « revision » devient « questions »), refusés s'ils ne vont pas avec le texte ; le coffre est retiré ;
## l'Interrogation dans la maison avec chaque exercice jusqu'à l'écran de fin (points, étoiles, +5 min,
## boîtes plafonnées à « ça vient », niveaux jusqu'à Ninja et la maison dorée), les leçons gardant leur
## carte ; « M'interroger sur ceux-là » en relier ; l'enquête de l'école avec une liste en QCM et une en
## relier. La liste de test ressemble à une leçon sur les homophones (a / à, et / est, son / sont, ou / où).
## Listes et Sauvegarde sont redirigées vers user://tests_exercices/… ; l'horloge de TempsJeu est fixée.

const JOUR := "2026-12-11"
const HOMOPHONES := "# Les homophones\n« a » est le verbe avoir : on peut dire « avait ». « à » est une préposition.\n\n" \
		+ "Il ___ un vélo rouge. (a / à) = a\nNous allons ___ la plage. (a / à) = à\n" \
		+ "Le chat ___ le chien dorment. (et / est) = et\nMa sœur ___ en sixième. (et / est) = est\n" \
		+ "Il range ___ cartable. (son / sont) = son\nLes enfants ___ partis. (son / sont) = sont\n" \
		+ "Tu veux du thé ___ du café ? (ou / où) = ou\n___ habites-tu ? (ou / où) = où"
## 3 questions, 2 réponses différentes : relier oui, QCM non.
const TROP_COURTE := "Il ___ un vélo. (a / à) = a\nIl ___ faim. (a / à) = a\nJe vais ___ Paris. (a / à) = à"

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_exercices/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.horloge = func() -> String: return JOUR
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Listes.racine_listes = _dossier + "listes/"
	Listes.fichier_progression = _dossier + "progression.json"
	Listes.dossier_import = _dossier + "import/"
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	Listes.demarrer()


func _remettre() -> void:
	get_tree().paused = false
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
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
	(principal.ecran_exercice as EcranExercice).delai = 0.0
	return principal


## La liste des homophones dans la maison `n`, avec l'exercice `exercice`.
func _homophones(n: int, exercice: String) -> bool:
	var erreurs := Listes.enregistrer_liste(n, {"nom": "Les homophones", "type": "revision", "langue_de": "", "langue_vers": "",
			"texte": HOMOPHONES, "images": {}, "exercice": exercice})
	return verifier(erreurs.is_empty(), "liste des homophones enregistrée en « %s » (%s)" % [exercice, erreurs])


func _entrer_par_la_porte(principal: Node, n: int, bouton: String) -> void:
	var maison: MaisonExterieure = principal.village.maison(n)
	principal.joueuse.global_position = maison.point_devant(1.0) + Vector3(0, 0.05, 0)
	await _attendre(2)
	principal.bouton_action.pressed.emit()
	var choix: ChoixPorte = principal.choix_porte
	verifier(choix.est_ouvert(), "maison %d : le choix s'ouvre" % n)
	(choix.get(bouton) as Button).pressed.emit()
	await _attendre(3)


## Répond à l'exercice ouvert (QCM ou relier) : `juste(id)` dit si la carte d'identifiant `id` est réussie.
## Renvoie le jeu joué (« qcm », « paires »), ou "".
func _repondre_exercice(jc: EcranExercice, juste: Callable) -> String:
	var p := jc.partie
	match jc.ecran:
		"qcm":
			var c := p.carte_actuelle()
			var ok: bool = juste.call(int(c["id"]))
			jc.choisir(p.indice_bonne() if ok else (p.indice_bonne() + 1) % p.choix.size())
			if not ok:
				verifier(jc.bouton_suivant.visible and jc.bouton_suivant.text == "Continuer", "QCM raté : « Continuer » après avoir vu la bonne réponse")
				jc.bouton_suivant.pressed.emit()
			return PartieCartes.QCM
		"paires":
			var ids: Array = p.ids_manche()
			for id: int in ids:
				if not juste.call(id):
					var autre: int = ids[(ids.find(id) + 1) % ids.size()]
					if PartieCartes.cle_choix(p.cartes[autre]["a"]) != PartieCartes.cle_choix(p.cartes[id]["a"]):
						verifier(jc.toucher("q", id)["etat"] == "choisie" and jc.toucher("r", autre)["etat"] == "fausse", "relier : une erreur")
			for id: int in ids:
				if jc.ecran == "paires":
					jc.toucher("q", id)
					jc.toucher("r", id)
			return PartieCartes.PAIRES
	return ""


## Joue toute la session d'Interrogation ouverte. `juste(i, item)` : réussi ou pas. Renvoie le nombre
## de fois où chaque façon de répondre a servi : { carte, qcm, paires }.
func _jouer_session(principal: Node, juste: Callable) -> Dictionary:
	var r: SeRappeler = principal.rappel
	var carte: CarteRappel = principal.carte_rappel
	var jc: EcranExercice = principal.ecran_exercice
	var vus := {"carte": 0, "qcm": 0, "paires": 0, "ordre": []}
	var garde := 0
	while not r.finie and garde < 40:
		garde += 1
		var k := -1
		for j in r.cachettes.size():
			if not r.est_faite(j):
				k = j
				break
		if k < 0:
			break
		principal.regarder_cachette(k)
		if jc.est_ouvert():
			verifier(get_tree().paused and not carte.est_ouverte(), "exercice : monde figé, pas de carte")
			var jeu := _repondre_exercice(jc, func(id: int) -> bool: return juste.call(r.indice_de(id), r.liste["items"][r.indice_de(id)]))
			vus[jeu] += 1
			vus["ordre"].append(jeu)
		elif carte.est_ouverte():
			var i: int = principal._element_rappel
			verifier(r.liste["items"][i].get("kind") == "lecon" or r.exercice == PartieCartes.EXERCICE_QUESTIONS,
					"la carte « Je savais / À revoir » seulement pour une leçon (ou en Questions)")
			carte.reveler()
			carte.bouton_pour(1.0 if juste.call(i, r.liste["items"][i]) else 0.0).pressed.emit()
			vus["carte"] += 1
			vus["ordre"].append("carte")
		else:
			verifier(false, "cachette %d : rien ne s'ouvre" % k)
			break
	return vus


func _boites_questions(n: int) -> Array:
	var l: Dictionary = Listes.liste_de_maison(n)
	var b: Array = []
	for i in l["items"].size():
		if l["items"][i].get("kind") != "lecon":
			b.append(Listes.boite(n, int(l["elements"][i]["id"])))
	return b


# --- liste.json -----------------------------------------------------------------------------

func test_liste_json_aller_retour_et_ancien_fichier() -> void:
	var stockage := StockageListes.new(_dossier + "stockage/")
	var base := {"nom": "H", "type": "revision", "texte": HOMOPHONES, "images": {}}
	for e: String in PartieCartes.EXERCICES:
		var l := base.duplicate()
		l["exercice"] = e
		verifier(stockage.ecrire(1, l), "« %s » écrit" % e)
		var json = JSON.parse_string(FileAccess.get_file_as_string(stockage.dossier_maison(1) + "liste.json"))
		verifier(json["type"] == e and not json.has("exercice"), "liste.json : type « %s » (%s)" % [e, json["type"]])
		var lu := stockage.lire(1)
		verifier(lu["type"] == "revision" and lu["exercice"] == e, "relu : questions et leçons, interrogées en « %s »" % e)
	verifier(stockage.ecrire(2, base) and stockage.lire(2)["exercice"] == "questions", "sans précision : « questions »")
	# Une liste.json d'avant (type « revision ») : elle devient « Questions ».
	DirAccess.make_dir_recursive_absolute(stockage.dossier_maison(3))
	var f := FileAccess.open(stockage.dossier_maison(3) + "liste.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"nom": "Ancienne", "type": "revision", "texte": HOMOPHONES, "images": {}, "date": "", "origine": "parents"}))
	f.close()
	var ancienne := stockage.lire(3)
	verifier(ancienne["type"] == "revision" and ancienne["exercice"] == "questions" and Listes.nom_type(ancienne) == "questions",
			"ancienne liste « révision » : type Questions (comme avant)")
	var mots := {"nom": "M", "type": "mots", "texte": "alors\naprès", "images": {}, "exercice": "qcm"}
	verifier(stockage.ecrire(5, mots) and stockage.lire(5)["type"] == "mots" and PartieCartes.exercice_de(stockage.lire(5)) == "questions",
			"liste de mots : toujours la dictée")
	# Dans le jeu : Les volcans (exemple) est une liste « Questions ».
	_rediriger()
	verifier(Listes.nom_type(Listes.liste_de_maison(1)) == "questions" and PartieCartes.exercice_de(Listes.liste_de_maison(1)) == "questions",
			"Les volcans : Questions")
	verifier(Listes.nom_type(Listes.liste_de_maison(2)) == "mots" and Listes.nom_type(Listes.liste_de_maison(3)) == "langue", "mots, langue")
	verifier(_homophones(4, "mixte") and Listes.liste_de_maison(4)["exercice"] == "mixte", "relu par Listes")
	Listes.demarrer()
	verifier(PartieCartes.exercice_de(Listes.liste_de_maison(4)) == "mixte" and Listes.nom_type(Listes.liste_de_maison(4)) == "QCM + relier",
			"gardé après un redémarrage")
	var etats: Array = Listes.etat_maisons()
	verifier(etats[3]["nom_type"] == "QCM + relier", "espace parents : « QCM + relier »")
	_remettre()


# --- Règles -----------------------------------------------------------------------------------

func test_regles_des_exercices() -> void:
	var l := {"type": "revision", "items": FormatRevision.analyser(HOMOPHONES)["items"]}
	for e: String in PartieCartes.EXERCICES:
		verifier(PartieCartes.raison_exercice(l, e) == "", "homophones : « %s » se joue" % e)
	var courte := {"type": "revision", "items": FormatRevision.analyser(TROP_COURTE)["items"]}
	verifier(PartieCartes.raison_exercice(courte, "qcm") == "Il faut au moins 4 réponses différentes", "3 questions, 2 réponses : pas de QCM")
	verifier(PartieCartes.raison_exercice(courte, "paires") == "", "3 questions : relier oui")
	verifier(PartieCartes.raison_exercice(courte, "mixte") != "", "QCM + relier : non")
	verifier(PartieCartes.raison_exercice(courte, "questions") == "", "questions : toujours")
	courte["exercice"] = "qcm"
	verifier(PartieCartes.exercice_de(courte) == "questions", "choisi mais impossible : l'Interrogation reste en questions")
	verifier(PartieCartes.exercice_de({"type": "mots", "exercice": "qcm"}) == "questions", "mots : dictée")
	# Les accents comptent : « a » et « à » sont deux réponses (homophones).
	verifier(PartieCartes.cle_choix("à") != PartieCartes.cle_choix("a") and PartieCartes.cle_choix(" Où ? ") == "où", "a / à, ou / où")
	verifier(PartieCartes.ressemble("et", "est") and PartieCartes.ressemble("son", "sont") and PartieCartes.ressemble("a", "à")
			and not PartieCartes.ressemble("et", "sont"), "ressemblances")
	# QCM : l'homophone fait partie des mauvaises réponses.
	var liste := {"type": "revision", "items": l["items"], "elements": []}
	for i in l["items"].size():
		liste["elements"].append({"id": i + 1, "boite": 0})
	for graine in 10:
		var p := PartieCartes.new()
		verifier(p.commencer_avec(liste, "qcm", [2], null, graine), "QCM sur la carte « Il ___ un vélo rouge »")
		verifier(p.choix.has("a") and p.choix.has("à") and p.choix.size() == 4, "« a » et « à » sont proposées (%s)" % [p.choix])
		var p2 := PartieCartes.new()
		p2.commencer_avec(liste, "qcm", [4], null, graine)
		verifier(p2.choix.has("et") and p2.choix.has("est"), "« et » et « est » (%s)" % [p2.choix])
	# Une erreur ne revient pas (une seule carte), et rien n'est rangé sans magasin.
	var p3 := PartieCartes.new()
	p3.commencer_avec(liste, "qcm", [3], null, 1)
	p3.repondre((p3.indice_bonne() + 1) % 4)
	verifier(p3.file.is_empty() and p3.resultats() == {3: false}, "QCM raté : fini, noté faux")
	var p4 := PartieCartes.new()
	p4.commencer_avec(liste, "paires", [2, 3, 6], null, 1)
	verifier(p4.manches.size() == 1 and p4.ids_manche().size() == 3, "une seule manche de 3")
	p4.toucher("q", 2)
	verifier(p4.toucher("r", 3)["etat"] == "fausse", "« a » n'est pas « à »")
	for id in [2, 3, 6]:
		p4.toucher("q", id)
		p4.toucher("r", id)
	verifier(p4.manche_finie() and p4.resultats() == {2: false, 3: true, 6: true}, "relier : la paire ratée est fausse (%s)" % [p4.resultats()])
	# Boîtes : au plus « ça vient » par un QCM ou un relier, jamais de descente.
	verifier(ReglesRappel.boite_apres_verdict(0, 1.0, Reglages.BOITE_MAX_QCM) == 2 and ReglesRappel.boite_apres_verdict(2, 1.0, Reglages.BOITE_MAX_QCM) == 2
			and ReglesRappel.boite_apres_verdict(3, 1.0, Reglages.BOITE_MAX_QCM) == 3 and ReglesRappel.boite_apres_verdict(3, 0.0, Reglages.BOITE_MAX_QCM) == 1,
			"boîtes : 0 -> 2, 2 -> 2, 3 -> 3, raté -> 1")
	verifier(ReglesRappel.boite_apres_verdict(2, 1.0) == 3, "je savais : jusqu'à 3 (inchangé)")


# --- L'éditeur ------------------------------------------------------------------------------

func test_editeur_six_types() -> void:
	_rediriger()
	var editeur := EditeurListe.new()
	add_child(editeur)
	editeur.ouvrir(4)
	var noms: Array = EditeurListe.TYPES.map(func(t: Array) -> String: return (editeur.boutons_type[t[0]] as Button).text)
	verifier(noms == ["Mots", "Langue", "Questions (je savais / à revoir)", "QCM", "Relier les réponses", "QCM + relier"], "six types (%s)" % [noms])
	for t: String in noms:
		for k in t.length():
			verifier(t.unicode_at(k) < 0x2000, "pas d'emoji dans « %s »" % t)
	verifier(editeur.type_affiche() == "mots" and (editeur.boutons_type["mots"] as Button).button_pressed, "nouvelle liste : Mots")
	verifier(not (editeur.boutons_type["qcm"] as Button).disabled, "zone vide : rien n'est grisé")
	verifier(editeur.choisir_type("questions") and editeur.type == "revision" and editeur.exercice == "questions"
			and (editeur.boutons_type["questions"] as Button).button_pressed and not (editeur.boutons_type["mots"] as Button).button_pressed, "Questions choisi")
	verifier(editeur.boite_revision.visible and editeur.etiquette_zone.text == EditeurListe.ETIQUETTES["revision"], "le texte des questions et leçons")
	editeur.champ_nom.text = "Homophones"
	editeur.zone.text = TROP_COURTE
	editeur.verifier()
	verifier((editeur.boutons_type["qcm"] as Button).disabled and (editeur.boutons_type["mixte"] as Button).disabled
			and not (editeur.boutons_type["paires"] as Button).disabled and not (editeur.boutons_type["mots"] as Button).disabled,
			"QCM et QCM + relier grisés, relier possible")
	verifier(editeur.raisons_type.visible and editeur.raisons_type.text.contains("QCM : il faut au moins 4 réponses différentes"),
			"la raison est écrite (%s)" % editeur.raisons_type.text)
	verifier(not editeur.choisir_type("qcm") and editeur.exercice == "questions", "un type grisé est refusé")
	verifier(editeur.choisir_type("paires") and (editeur.boutons_type["paires"] as Button).button_pressed, "Relier choisi")
	verifier(editeur.raisons_type.text.begins_with(PartieCartes.DESCRIPTIONS_EXERCICES["paires"]), "ce que fait l'enfant (%s)" % editeur.raisons_type.text)
	verifier(editeur.enregistrer(), "enregistrée")
	verifier(Listes.liste_de_maison(4)["exercice"] == "paires" and Listes.stockage.lire(4)["exercice"] == "paires", "« paires » dans liste.json")
	# Corrigée pour n'avoir plus que 2 questions : Relier ne va plus, l'enregistrement est refusé.
	editeur.ouvrir(4)
	verifier(editeur.type_affiche() == "paires" and (editeur.boutons_type["paires"] as Button).button_pressed, "relu : Relier")
	editeur.zone.text = "Il ___ un vélo. (a / à) = a\nJe vais ___ Paris. (a / à) = à"
	editeur.verifier()
	verifier(editeur.bouton_enregistrer.disabled and editeur.erreurs.any(func(e: String) -> bool: return e.begins_with("Le type « Relier les réponses » ne va pas")),
			"plus jouable : refusé (%s)" % [editeur.erreurs])
	verifier(not editeur.enregistrer(), "Enregistrer refusé")
	verifier(Listes.enregistrer_liste(4, {"nom": "X", "type": "revision", "texte": TROP_COURTE, "images": {}, "exercice": "qcm"}).size() == 1,
			"Listes refuse aussi un QCM impossible")
	editeur.choisir_type("questions")
	verifier(editeur.enregistrer() and Listes.liste_de_maison(4)["exercice"] == "questions", "revenu à Questions : enregistrée")
	editeur.ouvrir(3)
	verifier(editeur.type_affiche() == "langue" and not editeur.raisons_type.visible, "une liste de langue : pas de phrase sous les types")
	editeur.queue_free()
	_remettre()


# --- L'Interrogation dans la maison ------------------------------------------------------------

func test_interrogation_en_qcm_jusqu_a_ninja() -> void:
	_rediriger()
	_homophones(4, "qcm")
	var principal := await _principal()
	await _entrer_par_la_porte(principal, 4, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	if not verifier(r != null and r.exercice == "qcm" and r.total_paquet() == 9, "Interrogation en QCM, 9 objets"):
		_remettre()
		return
	var jc: EcranExercice = principal.ecran_exercice
	# Toucher une question : le QCM (4 bulles), le lieu en haut, « Plus tard ».
	var k_q := -1
	var k_l := -1
	for k in r.cachettes.size():
		if r.est_question(r.cachettes[k]["elements"][0]):
			k_q = k if k_q < 0 else k_q
		else:
			k_l = k
	principal.regarder_cachette(k_q)
	verifier(jc.est_ouvert() and jc.ecran == "qcm" and jc.bulles.size() == 4 and get_tree().paused, "QCM ouvert, monde figé")
	verifier(jc._haut.text.contains(", ") and jc._haut.text.ends_with(" · Fait 0/9") and jc.bouton_fermer.visible and jc.bouton_fermer.text == "Plus tard" and not jc.bouton_suivant.visible, "le lieu en haut, « Plus tard » (%s)" % jc._haut.text)
	jc.bouton_fermer.pressed.emit()
	verifier(not jc.est_ouvert() and not get_tree().paused and r.faits.is_empty(), "« Plus tard » : rien n'est noté, le monde repart")
	# La leçon garde sa carte.
	principal.regarder_cachette(k_l)
	verifier(principal.carte_rappel.est_ouverte() and principal.carte_rappel.type_carte == "lecon" and not jc.est_ouvert(), "la leçon : sa carte (Voir le cours)")
	principal.carte_rappel.fermer()
	# Toute la session : une question ratée -> 8 / 9 = 89 % : niveau 2.
	var etoiles := Sauvegarde.etoiles()
	var gagne := int(TempsJeu.etat()["gagne"])
	var ratee := [-1]
	var vus := await _jouer_session(principal, func(i: int, it: Dictionary) -> bool:
		if it.get("kind") != "lecon" and ratee[0] < 0:
			ratee[0] = i
		return i != ratee[0])
	var carte: CarteRappel = principal.carte_rappel
	verifier(vus["qcm"] == 8 and vus["carte"] == 1 and vus["paires"] == 0, "8 QCM, 1 leçon (%s)" % [vus])
	verifier(r.finie and r.points == 8.0 and r.total == 9, "8 / 9 (%s)" % r.points)
	verifier(carte.type_carte == "resultats" and carte.textes.has("8 / 9") and carte.textes.has("Niveau 2 atteint !"), "écran de fin, Niveau 2 (%s)" % [carte.textes])
	verifier(Sauvegarde.etoiles() == etoiles + Reglages.ETOILES_SESSION_RAPPEL, "les 5 étoiles d'une session, pas plus (%d)" % (Sauvegarde.etoiles() - etoiles))
	verifier(int(TempsJeu.etat()["gagne"]) == gagne + Reglages.TEMPS_JEU_SEANCE_MINUTES, "+5 min de jeu")
	var boites := _boites_questions(4)
	verifier(boites.count(2) == 7 and boites.count(1) == 1, "QCM : boîtes plafonnées à 2, la ratée à 1 (%s)" % [boites])
	verifier(Listes.a_revoir(4).size() == 1, "1 à revoir (orange)")
	carte.bouton_fermer.pressed.emit()
	await principal.sortir()
	# « M'interroger sur ceux-là » : la question ratée, en QCM.
	await _entrer_par_la_porte(principal, 4, "bouton_revoir")
	r = principal.rappel
	vus = await _jouer_session(principal, func(_i: int, _it: Dictionary) -> bool: return true)
	verifier(r.partiel and vus["qcm"] == 1 and carte.textes.has("1 / 1") and Listes.niveau(4) == 1, "partiel en QCM : pas de niveau")
	carte.fermer()
	await principal.sortir()
	# Deuxième session complète, tout juste : Ninja, la maison dorée.
	await _entrer_par_la_porte(principal, 4, "bouton_rappel")
	await _jouer_session(principal, func(_i: int, _it: Dictionary) -> bool: return true)
	verifier(Listes.est_ninja(4) and carte.textes.has("Liste Ninja !"), "Ninja par les niveaux (%s)" % [carte.textes])
	carte.bouton_fermer.pressed.emit()
	await principal.sortir()
	verifier(principal.village.maison(4).doree, "la maison 4 devient dorée")
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_interrogation_en_relier() -> void:
	_rediriger()
	_homophones(4, "paires")
	var principal := await _principal()
	await _entrer_par_la_porte(principal, 4, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	var jc: EcranExercice = principal.ecran_exercice
	if not verifier(r != null and r.exercice == "paires", "Interrogation en relier"):
		_remettre()
		return
	var k_q := -1
	for k in r.cachettes.size():
		if k_q < 0 and r.est_question(r.cachettes[k]["elements"][0]):
			k_q = k
	principal.regarder_cachette(k_q)
	verifier(jc.est_ouvert() and jc.ecran == "paires" and jc.partie.ids_manche().size() == 4 and jc.tuiles.size() == 8,
			"8 questions : une manche de 4 (4 + 4)")
	verifier(jc._haut.text.contains("et 3 autres · Fait 0/9"), "en haut : l'objet et 3 autres (%s)" % jc._haut.text)
	jc.fermer()
	verifier(r.faits.is_empty() and not get_tree().paused, "« Plus tard » : rien n'est noté")
	var etoiles := Sauvegarde.etoiles()
	var ratee := [-1]
	var vus := await _jouer_session(principal, func(i: int, it: Dictionary) -> bool:
		if it.get("kind") != "lecon" and ratee[0] < 0:
			ratee[0] = i
		return i != ratee[0])
	var carte: CarteRappel = principal.carte_rappel
	verifier(vus["paires"] == 2 and vus["carte"] == 1 and vus["qcm"] == 0, "2 manches de relier, 1 leçon (%s)" % [vus])
	verifier(r.finie and r.points == 8.0 and carte.textes.has("8 / 9") and carte.textes.has("Niveau 2 atteint !"), "écran de fin : 8 / 9, niveau 2 (%s)" % [carte.textes])
	verifier(Sauvegarde.etoiles() == etoiles + Reglages.ETOILES_SESSION_RAPPEL, "+5 étoiles")
	verifier(carte.textes.has("À retravailler (1)"), "À retravailler (1)")
	var boites := _boites_questions(4)
	verifier(boites.count(2) == 7 and boites.count(1) == 1, "relier : boîtes plafonnées à 2 (%s)" % [boites])
	carte.bouton_fermer.pressed.emit()
	await principal.sortir()
	# « M'interroger sur ceux-là » : une seule question -> une manche de 3, complétée sans être notée.
	await _entrer_par_la_porte(principal, 4, "bouton_revoir")
	r = principal.rappel
	principal.regarder_cachette(0)
	verifier(jc.ecran == "paires" and jc.partie.ids_manche().size() == 3 and principal._exercice_comptees.size() == 1,
			"une question à revoir : 3 paires, une seule notée")
	var autres: Array = jc.partie.ids_manche().filter(func(id: int) -> bool: return id != principal._exercice_comptees[0])
	var boite_avant := Listes.boite(4, autres[0])
	_repondre_exercice(jc, func(id: int) -> bool: return id == principal._exercice_comptees[0])
	verifier(r.finie and r.total == 1 and carte.textes.has("1 / 1"), "partiel fini : 1 / 1")
	verifier(Listes.boite(4, autres[0]) == boite_avant, "les paires ajoutées ne sont pas notées")
	carte.fermer()
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_interrogation_qcm_et_relier() -> void:
	_rediriger()
	_homophones(4, "mixte")
	var principal := await _principal()
	await _entrer_par_la_porte(principal, 4, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	if not verifier(r != null and r.exercice == "mixte", "Interrogation en QCM + relier"):
		_remettre()
		return
	var gagne := int(TempsJeu.etat()["gagne"])
	var vus := await _jouer_session(principal, func(_i: int, _it: Dictionary) -> bool: return true)
	var ordre: Array = vus["ordre"].filter(func(j: String) -> bool: return j != "carte")
	verifier(vus["qcm"] >= 2 and vus["paires"] >= 1 and vus["carte"] == 1, "des QCM et des manches de relier (%s)" % [ordre])
	verifier(ordre[0] == "qcm" and ordre[1] == "paires", "en alternance : un QCM, puis du relier (%s)" % [ordre])
	var carte: CarteRappel = principal.carte_rappel
	verifier(r.finie and r.points == 9.0 and carte.textes.has("9 / 9") and carte.textes.has("Niveau 2 atteint !"), "9 / 9, niveau 2 (%s)" % [carte.textes])
	verifier(int(TempsJeu.etat()["gagne"]) == gagne + Reglages.TEMPS_JEU_SEANCE_MINUTES, "+5 min")
	# « Rejouer » : une nouvelle session, toujours en QCM + relier.
	carte.bouton_rejouer_session.pressed.emit()
	verifier(principal.rappel != r and principal.rappel.exercice == "mixte" and principal.rappel.faits.is_empty(), "Rejouer : une nouvelle session")
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_volcans_restent_en_questions() -> void:
	_rediriger()
	var principal := await _principal()
	await _entrer_par_la_porte(principal, 1, "bouton_rappel")
	var vus := await _jouer_session(principal, func(_i: int, _it: Dictionary) -> bool: return true)
	verifier(vus["carte"] == 12 and vus["qcm"] == 0 and vus["paires"] == 0, "liste d'exemple : « Je savais / À revoir » comme avant (%s)" % [vus])
	principal.carte_rappel.fermer()
	# Plus de coffre : devant la porte, Apprendre et Interrogation seulement.
	await principal.sortir()
	var choix: ChoixPorte = principal.choix_porte
	verifier(choix.get("bouton_coffre") == null and principal.get("coffre") == null, "le coffre est retiré")
	principal.demander_entree(1)
	verifier(choix.est_ouvert() and choix._liste.text.contains("questions"), "devant la porte : « questions » (%s)" % choix._liste.text)
	choix.bouton_annuler.pressed.emit()
	principal.queue_free()
	await _attendre(1)
	_remettre()


# --- L'enquête de l'école -------------------------------------------------------------------

func _devant(principal: Node, point: Vector3, recul := 1.2) -> void:
	var depuis := Vector3(-point.x, 0, -point.z)
	if principal.maison_actuelle != 0:
		depuis = principal.interieur.to_global(Vector3(0, 0, 0.5)) - point
		depuis.y = 0.0
	var dir := depuis.normalized()
	var p := point + dir * recul
	var j: Joueuse = principal.joueuse
	j.global_position = Vector3(p.x, point.y + 0.05, p.z)
	j.rotation.y = atan2(-dir.x, -dir.z)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	await _attendre(2)


func _aller_a_l_indice(principal: Node) -> void:
	var lieu := int(principal.enquete.lieu_actuel()["lieu"])
	if principal.maison_actuelle != lieu:
		if principal.maison_actuelle != 0:
			await principal.sortir()
		if lieu != 0:
			await principal.entrer(lieu)
		await _attendre(1)
	await _devant(principal, principal.enquete.point_repere())


## Une enquête entière avec la liste de la maison `n` ; `juste(etape)` : réussi ou pas. Renvoie les jeux vus.
func _enquete(principal: Node, n: int, juste: Callable) -> Array:
	await principal.entrer(Enquete.NUMERO_ECOLE)
	var e: Enquete = principal.enquete
	principal._liste_enquete_choisie(n)
	await _attendre(2)
	verifier(e.etat == "en_cours" and e.maison == n, "l'enquête commence avec la maison %d" % n)
	var jc: EcranExercice = principal.ecran_exercice
	var cr: CarteRappel = principal.carte_rappel
	var vus: Array = []
	for k in e.nombre_indices():
		await _aller_a_l_indice(principal)
		verifier(principal.regarder_indice(), "indice %d : la question s'ouvre" % (k + 1))
		var ok: bool = juste.call(k)
		if jc.est_ouvert():
			verifier(jc._haut.text == "Indice %d sur %d" % [k + 1, e.nombre_indices()], "« Indice %d sur 4 » en haut (%s)" % [k + 1, jc._haut.text])
			var id_indice := int(e.liste["elements"][e.question()]["id"])
			vus.append(_repondre_exercice(jc, func(id: int) -> bool: return ok or id != id_indice))
		else:
			verifier(cr.est_ouverte() and e.liste["items"][e.question()].get("kind") == "lecon", "la carte seulement pour une leçon")
			cr.reveler()
			cr.bouton_pour(1.0 if ok else 0.0).pressed.emit()
			vus.append("carte")
		var c: CarteEnquete = principal.carte_enquete
		verifier(c.page == "indice" and e.etape == k + 1 and bool(e.dernier_indice["juste"]) == ok, "indice %d : %s, on avance" % [k + 1, "juste" if ok else "faux"])
		c.bouton("Continuer").pressed.emit()
		await _attendre(1)
	verifier(e.a_noisette(), "tous les indices trouvés : Noisette")
	return vus


func test_enquete_avec_une_liste_en_qcm_et_une_en_relier() -> void:
	_rediriger()
	_homophones(4, "qcm")
	var principal := await _principal()
	var vus := await _enquete(principal, 4, func(k: int) -> bool: return k != 1)
	verifier(vus.has("qcm") and not vus.has("paires"), "liste en QCM : des QCM (%s)" % [vus])
	verifier(principal.enquete.justes == 3, "3 justes, une fausse : on avance toujours")
	principal.enquete.abandonner()
	await principal.sortir()
	_homophones(5, "paires")
	vus = await _enquete(principal, 5, func(_k: int) -> bool: return true)
	verifier(vus.has("paires") and not vus.has("qcm"), "liste en relier : des manches de relier (%s)" % [vus])
	var e: Enquete = principal.enquete
	verifier(e.justes == e.nombre_indices(), "tout juste")
	# Une manche de l'enquête : la question de l'indice et 3 autres, aux réponses différentes.
	e.abandonner()
	e.commencer(5, Vector2.ZERO)
	var i := e.question()
	while e.liste["items"][i].get("kind") == "lecon":
		e.questions[0] = (i + 1) % e.liste["items"].size()
		i = e.question()
	var ids := e.ids_exercice("paires")
	var cles := {}
	for id in ids:
		for k in e.liste["elements"].size():
			if int(e.liste["elements"][k]["id"]) == int(id):
				cles[PartieCartes.cle_choix(str(e.liste["items"][k].get("a", "")))] = true
	verifier(ids.size() == Enquete.PAIRES_ENQUETE and cles.size() == ids.size() and int(ids[0]) == int(e.liste["elements"][i]["id"]),
			"relier de l'enquête : 4 paires, la question de l'indice d'abord (%s)" % [ids])
	e.abandonner()
	principal.queue_free()
	await _attendre(1)
	_remettre()
