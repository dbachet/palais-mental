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
			# La tuile de droite juste pour la carte `id` : la sienne, ou (propositions d'un bloc) celle
			# dont le texte est sa réponse ; une fausse : une autre tuile au texte différent.
			var bonne_tuile := func(id: int) -> int:
				if not p.reutilisables:
					return id
				for k: int in p.reponses_manche:
					if PartieCartes.cle_choix(p.reponses_manche[k]) == PartieCartes.cle_choix(p.cartes[id]["a"]):
						return k
				return -1
			for id: int in ids:
				if not juste.call(id):
					for k: int in p.reponses_manche:
						if PartieCartes.cle_choix(p.reponses_manche[k]) != PartieCartes.cle_choix(p.cartes[id]["a"]):
							verifier(jc.toucher("q", id)["etat"] == "choisie" and jc.toucher("r", k)["etat"] == "fausse", "relier : une erreur")
							break
			for id: int in ids:
				if jc.ecran == "paires":
					jc.toucher("q", id)
					jc.toucher("r", bonne_tuile.call(id))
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


# --- Propositions entre crochets (demande de Damien, déc. 2026) ---------------------------------
# « Un QCM est formé d'une question/phrase à compléter, de propositions et d'une réponse. Une liste à
# relier a plusieurs questions/phrases à compléter, plusieurs propositions […] et une réponse par item. »

const QCM_CROCHETS := "[a, à, as] Il __ un chat. : a\n[ou, où, houx] __ est ton sac ? : où"
const RELIER_CROCHETS := "[a, à, ou, où, sont, son]\nIl __ un chat. = a\nIl va __ l'école. = à\n__ est ton sac ? = où\nElle __ faim. = a"
## Deux QCM sur une ligne, un bloc à relier de 7 questions (manches de 4 et 3), une leçon.
const MIXTE_CROCHETS := "# Les homophones\n« a » est le verbe avoir : on peut dire « avait ».\n\n" + QCM_CROCHETS \
		+ "\n\n[a, à, ou, où, sont, son]\nIl va __ l'école. = à\nElle __ faim. = a\nIls __ partis. = sont\nIl range __ cartable. = son\n" \
		+ "Tu viens __ pas ? = ou\nC'est __ ? = où\nIl __ froid. = a"


func _liste_de(texte: String) -> Dictionary:
	var l := {"type": "revision", "items": FormatRevision.analyser(texte)["items"], "elements": []}
	for i in l["items"].size():
		l["elements"].append({"id": i + 1, "boite": 0})
	return l


func _enregistrer(n: int, texte: String, exercice: String) -> bool:
	var erreurs := Listes.enregistrer_liste(n, {"nom": "Crochets", "type": "revision", "langue_de": "", "langue_vers": "",
			"texte": texte, "images": {}, "exercice": exercice})
	return verifier(erreurs.is_empty(), "liste à crochets enregistrée en « %s » (%s)" % [exercice, erreurs])


func test_propositions_lecture_du_texte() -> void:
	var lu := FormatRevision.analyser(QCM_CROCHETS)
	verifier(lu["errors"].is_empty() and lu["items"] == [
			{"q": "Il __ un chat.", "a": "a", "bloc": 0, "propositions": ["a", "à", "as"], "qcm_ligne": true},
			{"q": "__ est ton sac ?", "a": "où", "bloc": 0, "propositions": ["ou", "où", "houx"], "qcm_ligne": true}],
			"QCM sur une ligne : question, réponse après « : », ses propositions (%s)" % [lu])
	lu = FormatRevision.analyser(RELIER_CROCHETS)
	verifier(lu["errors"].is_empty() and lu["items"].size() == 4 and lu["items"].all(func(it: Dictionary) -> bool:
			return it["propositions"] == ["a", "à", "ou", "où", "sont", "son"] and not it.has("qcm_ligne") and it["bloc"] == 0),
			"relier : la ligne [ … ] seule donne les propositions du bloc (%s)" % [lu])
	verifier(lu["items"][3]["q"] == "Elle __ faim." and lu["items"][3]["a"] == "a", "une proposition sert deux fois (« a »)")
	# Variantes acceptées.
	lu = FormatRevision.analyser("[1,5 ; 2,5 ; 3] La moitié de 5 ? = 2,5\n[oui, non] Paris est en France ? | oui")
	verifier(lu["errors"].is_empty() and lu["items"][0]["propositions"] == ["1,5", "2,5", "3"] and lu["items"][1]["a"] == "oui",
			"« ; » quand une proposition a une virgule ; « = » et « | » aussi (%s)" % [lu])
	lu = FormatRevision.analyser("[a, à, as]\nIl __ un chat. : a\nIl va __ l'école : à")
	verifier(lu["errors"].is_empty() and lu["items"][1]["a"] == "à", "relier : « question : réponse » aussi (%s)" % [lu])
	lu = FormatRevision.analyser("[Heure, Minute] Il est 10:30, que vaut « 30 » ? : Minute")
	verifier(lu["items"].size() == 1 and lu["items"][0]["q"] == "Il est 10:30, que vaut « 30 » ?", "la réponse suit le dernier « : »")
	lu = FormatRevision.analyser("[ a , A , à ,, ] Il __ un chat. : a")
	verifier(lu["items"][0]["propositions"] == ["a", "à"], "vides et doublons retirés (%s)" % [lu["items"]])
	# Erreurs.
	var erreurs := func(t: String) -> Array: return FormatRevision.analyser(t)["errors"]
	verifier(erreurs.call("[a, as] Il __ un chat. : à") == ["Ligne 1 : la réponse « à » n'est pas dans les propositions"],
			"réponse absente des propositions (les accents comptent)")
	verifier(erreurs.call("[a, à]\nIl __ un chat. = a\nTu __ faim. = as") == ["Ligne 3 : la réponse « as » n'est pas dans les propositions"], "relier aussi")
	verifier(erreurs.call("[a, à Il __ un chat. : a") == ["Ligne 1 : " + FormatRevision.SANS_FERMETURE], "« ] » oublié")
	verifier(erreurs.call("[a] Il __ un chat. : a") == ["Ligne 1 : " + FormatRevision.DEUX_PROPOSITIONS], "une seule proposition")
	verifier((erreurs.call("[a, à] Il __ un chat.")[0] as String).begins_with("Ligne 1 : il manque la réponse"), "QCM sans réponse")
	verifier((erreurs.call("[a, à]\nIl __ un chat.")[0] as String).begins_with("Ligne 2 : il manque la réponse"), "relier : ligne sans réponse")
	verifier(erreurs.call("[a, à]\n[ou, où]\nIl __ un chat. = a") == ["Ligne 2 : une seule ligne de propositions [ … ] par bloc"], "deux lignes de propositions")
	verifier((erreurs.call("[a, à]")[0] as String).begins_with("Ligne 1 : des propositions sans question"), "propositions sans question")
	verifier(erreurs.call("[a, à] Il __ un chat. : a\n[📷 1]").size() == 1, "une image ne va pas dans un bloc de questions")
	# Ce qui ne change pas (comme l'app web) : l'image, « : » hors crochets, « [ » au milieu d'une ligne, un titre.
	verifier(FormatRevision.analyser("[📷 1]")["items"] == [Corpus_lecon("", "", 1)], "« [📷 1] » reste une image")
	verifier(FormatRevision.analyser("Heure : midi = 12")["items"] == [{"q": "Heure : midi", "a": "12", "bloc": 0}], "« : » dans une question normale")
	verifier(FormatRevision.analyser("Capitale : Rome")["items"][0].get("kind") == "lecon", "« : » sans crochets : une leçon, comme avant")
	verifier(FormatRevision.analyser("x = [b, c]")["items"] == [{"q": "x", "a": "[b, c]", "bloc": 0}], "« [ » au milieu : rien ne change")
	verifier(FormatRevision.analyser("# Titre\n[a, b] texte")["items"][0]["texte"] == "[a, b] texte", "une leçon à titre garde ses crochets")
	# L'aperçu montre aux parents ce qui a été compris.
	var a := FormatRevision.apercu(FormatRevision.analyser(QCM_CROCHETS + "\n\n" + RELIER_CROCHETS)["items"])
	verifier(a["lignes"][0]["texte"].contains("2 avec ses propositions") and a["lignes"][1]["texte"].contains("propositions : a, à, ou, où, sont, son"),
			"aperçu : propositions (%s)" % [a["lignes"]])
	# Les identifiants restent (memeCle : même question) quand on ajoute des crochets à une liste.
	var anciens: Array = []
	for it: Dictionary in FormatRevision.analyser("Il __ un chat. = a\n__ est ton sac ? = où")["items"]:
		anciens.append({"id": anciens.size() + 7, "cle": it})
	var trouves: Array = ProgressionListes.associer(anciens, FormatRevision.analyser(QCM_CROCHETS)["items"], "revision")
	verifier(trouves.map(func(c: Variant) -> Variant: return null if c == null else c["id"]) == [7, 8], "progression gardée (%s)" % [trouves])


static func Corpus_lecon(titre: String, texte: String, image: Variant) -> Dictionary:
	return {"kind": "lecon", "titre": titre, "texte": texte, "image": image, "bloc": 0}


func test_propositions_qcm_et_relier_reutilisable() -> void:
	var l := _liste_de(QCM_CROCHETS)
	for e: String in PartieCartes.EXERCICES:
		verifier(PartieCartes.raison_exercice(l, e) == "", "2 questions à crochets, 2 réponses : « %s » se joue" % e)
	var melange := _liste_de(QCM_CROCHETS + "\n\nIl __ faim. = a")
	verifier(PartieCartes.raison_exercice(melange, "qcm") != "", "une question sans crochets : la règle des 4 réponses revient")
	# QCM : toutes les propositions écrites, et elles seules.
	for graine in 5:
		var p := PartieCartes.new()
		verifier(p.commencer_avec(l, "qcm", [2], null, graine), "QCM à crochets")
		var tri: Array = p.choix.duplicate()
		tri.sort()
		verifier(tri == ["houx", "ou", "où"] and p.choix[p.indice_bonne()] == "où", "QCM : ses 3 propositions (%s)" % [p.choix])
	var r := _liste_de(RELIER_CROCHETS)
	var p := PartieCartes.new()
	p.commencer_avec(r, "qcm", [3], null, 1)
	verifier(p.choix.size() == 6, "en QCM, une question d'un bloc à relier prend les 6 propositions du bloc (%s)" % [p.choix])
	# Relier : la colonne de droite est celle des propositions, qui resservent.
	var pr := PartieCartes.new()
	verifier(pr.commencer_avec(r, "paires", [1, 2, 3, 4], null, 1) and pr.reutilisables and pr.reponses_manche.size() == 6,
			"relier : 4 questions, 6 propositions (%s)" % [pr.reponses_manche])
	var cle_de := func(texte: String) -> int:
		for k: int in pr.reponses_manche:
			if pr.reponses_manche[k] == texte:
				return k
		return -1
	pr.toucher("q", 1)
	verifier(pr.toucher("r", cle_de.call("a"))["etat"] == "trouvee", "« Il __ un chat. » = « a »")
	pr.toucher("q", 4)
	verifier(pr.toucher("r", cle_de.call("son"))["etat"] == "fausse", "« son » est une proposition inutile")
	pr.toucher("q", 4)
	verifier(pr.toucher("r", cle_de.call("a"))["etat"] == "trouvee" and pr.utilisees[cle_de.call("a")] == 2, "« a » resservi pour « Elle __ faim. »")
	verifier(pr.toucher("r", cle_de.call("a"))["etat"] == "choisie", "une proposition servie se touche encore")
	pr.toucher("r", cle_de.call("a"))
	pr.toucher("q", 2)
	pr.toucher("r", cle_de.call("à"))
	pr.toucher("q", 3)
	pr.toucher("r", cle_de.call("où"))
	verifier(pr.manche_finie() and pr.resultats() == {1: true, 2: true, 3: true, 4: false}, "manche finie, l'erreur notée (%s)" % [pr.resultats()])
	# L'écran : tuiles des propositions, la marque légère, la question remplie.
	var jc := EcranExercice.new()
	add_child(jc)
	jc.delai = 0.0
	verifier(jc.ouvrir(r, "paires", [1, 2, 3, 4], "Test", 1) and jc.tuiles.size() == 10
			and jc.textes[0].contains("elle peut servir plusieurs fois"), "écran : 4 + 6 tuiles (%s)" % [jc.textes])
	var k_a: int = -1
	for k: int in jc.partie.reponses_manche:
		if jc.partie.reponses_manche[k] == "a":
			k_a = k
	jc.toucher("q", 1)
	jc.toucher("r", k_a)
	var tuile_a: Button = jc.tuiles["r:%d" % k_a]
	var tuile_q: Button = jc.tuiles["q:1"]
	verifier(not tuile_a.disabled and tuile_q.disabled and tuile_q.text == "Il a un chat.", "« a » reste à toucher ; « Il a un chat. » (%s)" % tuile_q.text)
	verifier((tuile_a.get_theme_stylebox("normal") as StyleBoxFlat).bg_color != Color(1.0, 0.99, 0.97), "« a » marquée légèrement")
	verifier(EcranExercice.question_remplie("Capitale ?", "Rome") == "Capitale ? : Rome", "sans « __ » : question : réponse")
	jc.fermer()
	# Sans crochets : rien ne change (une tuile par réponse, utilisée une fois).
	var h := _liste_de(HOMOPHONES)
	var ph := PartieCartes.new()
	ph.commencer_avec(h, "paires", [2, 3, 6], null, 1)
	verifier(not ph.reutilisables and ph.reponses_manche.keys() == [2, 3, 6], "sans crochets : comme avant")
	jc.queue_free()


func test_propositions_editeur() -> void:
	_rediriger()
	var editeur := EditeurListe.new()
	add_child(editeur)
	editeur.ouvrir(4)
	editeur.choisir_type("questions")
	verifier(not editeur.aide_propositions.visible, "Questions : pas d'aide sur les propositions")
	editeur.champ_nom.text = "Homophones"
	editeur.zone.text = QCM_CROCHETS
	editeur.verifier()
	verifier(not (editeur.boutons_type["qcm"] as Button).disabled and not (editeur.boutons_type["paires"] as Button).disabled
			and not (editeur.boutons_type["mixte"] as Button).disabled, "2 questions à crochets : rien de grisé")
	verifier(editeur.choisir_type("qcm") and editeur.aide_propositions.visible and editeur.aide_propositions.text.contains("[a, à, as] Il __ un chat. : a"),
			"QCM : l'aide avec l'exemple")
	verifier(editeur.zone.placeholder_text == EditeurListe.PLACEHOLDERS_CHOIX["qcm"], "exemple dans la zone vide")
	for t: String in [editeur.aide_propositions.text, FormatRevision.CONSIGNE_QCM, FormatRevision.CONSIGNE_RELIER, FormatRevision.CONSIGNE_MIXTE]:
		for k in t.length():
			if t.unicode_at(k) >= 0x2000 and not "«»…’".contains(t[k]):
				verifier(false, "pas d'emoji : %s" % t[k])
				break
	verifier(FormatRevision.consigne_pour("qcm").contains("[a, à, as] Il __ un chat. : a") and FormatRevision.consigne_pour("paires").contains("[a, à, ou, où, sont, son]")
			and FormatRevision.consigne_pour("questions") == FormatRevision.CONSIGNE, "consigne pour IA selon le type")
	editeur.copier_consigne()
	verifier(editeur.etiquette_message.text == "Consigne copiée ! Colle-la dans ton IA", "consigne copiée")
	verifier(editeur.enregistrer() and Listes.liste_de_maison(4)["exercice"] == "qcm", "enregistrée en QCM")
	editeur.ouvrir(4)
	editeur.zone.text = "[a, as] Il __ un chat. : à"
	editeur.verifier()
	verifier(editeur.bouton_enregistrer.disabled and editeur.etiquette_erreurs.text.contains("la réponse « à » n'est pas dans les propositions"),
			"réponse absente : erreur affichée, refusé (%s)" % editeur.etiquette_erreurs.text)
	verifier(not editeur.enregistrer(), "Enregistrer refusé")
	editeur.annuler_edition()
	editeur.queue_free()
	_remettre()


func test_propositions_interrogation_mixte() -> void:
	_rediriger()
	_enregistrer(4, MIXTE_CROCHETS, "mixte")
	var principal := await _principal()
	await _entrer_par_la_porte(principal, 4, "bouton_rappel")
	var r: SeRappeler = principal.rappel
	var jc: EcranExercice = principal.ecran_exercice
	if not verifier(r != null and r.exercice == "mixte", "Interrogation en QCM + relier"):
		_remettre()
		return
	for i in r.liste["items"].size():
		var it: Dictionary = r.liste["items"][i]
		if it.get("kind") == "lecon":
			continue
		var attendu := PartieCartes.QCM if it.get("qcm_ligne", false) else PartieCartes.PAIRES
		verifier(r.exercice_pour(i) == attendu, "« %s » : %s" % [it["q"], attendu])
	# Le premier relier : 4 questions du bloc (7 = 4 + 3), face aux 6 propositions.
	var i_bloc := -1
	for i in r.liste["items"].size():
		if i_bloc < 0 and r.liste["items"][i].has("propositions") and not r.liste["items"][i].has("qcm_ligne"):
			i_bloc = i
	var m := r.manche_relier(i_bloc)
	verifier(m["ids"].size() == 4 and m["comptees"] == m["ids"], "manche de 4, toutes notées (%s)" % [m])
	var vus := await _jouer_session(principal, func(_i: int, _it: Dictionary) -> bool: return true)
	verifier(vus["qcm"] == 2 and vus["paires"] == 2 and vus["carte"] == 1, "2 QCM, 2 manches de relier (4 + 3), 1 leçon (%s)" % [vus])
	verifier(r.finie and r.points == 10.0 and principal.carte_rappel.textes.has("10 / 10"), "écran de fin : 10 / 10 (%s)" % [principal.carte_rappel.textes])
	verifier(_boites_questions(4).all(func(b: int) -> bool: return b == 2), "boîtes à « ça vient »")
	principal.carte_rappel.bouton_fermer.pressed.emit()
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_propositions_enquete() -> void:
	_rediriger()
	_enregistrer(5, MIXTE_CROCHETS, "mixte")
	var principal := await _principal()
	await principal.entrer(Enquete.NUMERO_ECOLE)
	var e: Enquete = principal.enquete
	e.commencer(5, Vector2.ZERO)
	var jc: EcranExercice = principal.ecran_exercice
	for i in e.liste["items"].size():
		var it: Dictionary = e.liste["items"][i]
		if it.get("kind") == "lecon":
			continue
		e.questions[0] = i
		e.etape = 0
		var jeu := e.exercice_question()
		var ids := e.ids_exercice(jeu)
		if it.get("qcm_ligne", false):
			verifier(jeu == "qcm" and ids.size() == 1, "indice « %s » : un QCM" % it["q"])
			verifier(jc.ouvrir(e.liste, jeu, ids, "Indice 1 sur 4", 1), "l'écran s'ouvre")
			var tri: Array = jc.partie.choix.duplicate()
			tri.sort()
			var attendues: Array = it["propositions"].duplicate()
			attendues.sort()
			verifier(tri == attendues, "l'indice prend les mêmes propositions (%s)" % [jc.partie.choix])
		else:
			var meme_bloc := ids.all(func(id: int) -> bool:
				for k in e.liste["elements"].size():
					if int(e.liste["elements"][k]["id"]) == id:
						return e.liste["items"][k].get("propositions") == it["propositions"] and not e.liste["items"][k].has("qcm_ligne")
				return false)
			verifier(jeu == "paires" and ids.size() == Enquete.PAIRES_ENQUETE and meme_bloc and int(ids[0]) == int(e.liste["elements"][i]["id"]),
					"indice « %s » : relier avec 3 autres questions du bloc (%s)" % [it["q"], ids])
			verifier(jc.ouvrir(e.liste, jeu, ids, "Indice 1 sur 4", 1) and jc.partie.reutilisables and jc.partie.reponses_manche.size() == 6,
					"les mêmes 6 propositions, qui resservent")
		jc.fermer()
	e.abandonner()
	await principal.sortir()
	# Une enquête entière avec cette liste : chaque indice se résout.
	var vus := await _enquete(principal, 5, func(_k: int) -> bool: return true)
	verifier(vus.size() == 4 and principal.enquete.justes == 4, "4 indices, tous justes (%s)" % [vus])
	principal.enquete.abandonner()
	principal.queue_free()
	await _attendre(1)
	_remettre()
