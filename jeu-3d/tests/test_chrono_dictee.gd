extends "res://tests/cas_de_test.gd"
## Le chronomètre de la dictée (demande de Damien, déc. 2026 : « dans l'ancienne version, il y avait
## une barre de progression pour le timing ») : la barre de startInterrogationTimer() (js/app.js),
## 30 s + 5 s par lettre à trouver, corail doux sous 30 %, validation d'elle-même à zéro, en pause
## carte fermée, app en arrière-plan ou espace parents ouvert ; le réglage de l'espace parents
## (« Chronomètre de la dictée », oui au départ), gardé dans la sauvegarde.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_chrono/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _utiliser_sauvegarde_de_test() -> void:
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")


func _remettre_sauvegarde() -> void:
	Voix.arreter()
	Sons.arreter()
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


## Une carte d'Interrogation seule, ouverte sur le mot `mot` (niveau 1 : 2 lettres à trouver).
func _carte_mot(mot := "maison") -> CarteRappel:
	var carte := CarteRappel.new()
	add_child(carte)
	# Le temps n'avance que quand le test le dit (pas à chaque image).
	carte.set_process(false)
	var alea := RandomNumberGenerator.new()
	alea.seed = 7
	var motif := ReglesRappel.motif_mot(mot, 0, ReglesRappel.niveau_max_mots([mot]), alea)
	motif["etoiles"] = 1
	carte.ouvrir_rappel({"type": "mots", "items": [{"mot": mot}]}, 0, "Salon", 0, motif)
	return carte


func test_duree_et_seuil_bas() -> void:
	verifier_proche(ChronoDictee.duree_pour(2), 40.0, 0.001, "niveau 1 : 30 + 2 × 5 = 40 s")
	verifier_proche(ChronoDictee.duree_pour(8), 70.0, 0.001, "mot entier de 8 lettres : 70 s")
	verifier_proche(ChronoDictee.duree_pour(0), 30.0, 0.001, "la base seule")
	var c := ChronoDictee.new()
	add_child(c)
	var finis := [0]
	c.fini.connect(func() -> void: finis[0] += 1)
	c.demarrer(40.0)
	verifier(c.en_marche and is_equal_approx(c.fraction(), 1.0) and not c.est_bas() and c.couleur() == ChronoDictee.COULEUR_MENTHE,
			"pleine et menthe au départ")
	c.avancer(28.0)
	verifier(is_equal_approx(c.fraction(), 0.3) and not c.est_bas(), "30 % pile : pas encore basse (remaining / duration < 0.3)")
	c.avancer(0.1)
	verifier(c.est_bas(), "sous 30 % : basse")
	verifier(c.teinte > 0.0 and c.teinte < 1.0, "le corail arrive en fondu, sans à-coup (%.2f)" % c.teinte)
	c.avancer(2.0)
	verifier(c.couleur().is_equal_approx(ChronoDictee.COULEUR_BAS), "puis corail doux")
	verifier(finis[0] == 0, "pas fini avant zéro")
	c.avancer(20.0)
	verifier(finis[0] == 1 and not c.en_marche and c.fraction() == 0.0, "à zéro : fini une fois, arrêtée")
	c.avancer(5.0)
	verifier(finis[0] == 1, "jamais deux fois")
	c.demarrer(30.0)
	verifier(c.fraction() == 1.0 and c.teinte == 0.0, "un nouveau mot : pleine et menthe")
	c.free()


func test_carte_valide_d_elle_meme_a_zero() -> void:
	_utiliser_sauvegarde_de_test()
	verifier(ChronoDictee.actif(), "activé au départ")
	var carte := _carte_mot()
	var ch := carte.chrono
	if not verifier(ch != null and ch.en_marche, "la barre est là"):
		return
	verifier(carte._contenu.get_child(0) == ch, "en haut de la carte, au-dessus du titre")
	verifier_proche(ch.duree, ChronoDictee.duree_pour(int(carte.cases.motif["nombre"])), 0.001, "30 s + 5 s par lettre à trouver")
	var attendu := ReglesRappel.lettres_attendues(carte.cases.mot, carte.cases.motif)
	carte.taper(attendu.substr(0, 1))
	carte._process(ch.duree - 1.0)
	verifier(not carte.revele and ch.est_bas(), "presque vide : pas encore validée, basse")
	carte._process(1.5)
	verifier(carte.revele and carte.derniere_reponse.get("saisie") == attendu.substr(0, 1) and not carte.juste,
			"à zéro : ce qui est tapé est validé (%s)" % [carte.derniere_reponse])
	verifier(carte.bouton_continuer.visible and not carte.clavier.visible, "puis « Continuer », comme avec « Valider »")
	carte.free()
	# Rien de tapé : validé quand même (validateAnswer() de l'app web), faux.
	var vide := _carte_mot()
	vide._process(vide.chrono.duree + 1.0)
	verifier(vide.revele and vide.derniere_reponse.get("saisie") == "" and not vide.juste, "rien de tapé : validé, faux")
	vide.free()
	# Validé à temps : la barre s'arrête (rien ne tourne pendant l'animation du mot).
	var juste := _carte_mot()
	juste.taper(ReglesRappel.lettres_attendues(juste.cases.mot, juste.cases.motif))
	juste._process(5.0)
	juste.valider()
	var reste := juste.chrono.restant
	juste._process(100.0)
	verifier(juste.juste and not juste.chrono.en_marche and is_equal_approx(juste.chrono.restant, reste) and not juste.chrono_compte(),
			"validée à temps : la barre s'arrête")
	juste.free()
	_remettre_sauvegarde()


func test_pause() -> void:
	_utiliser_sauvegarde_de_test()
	var carte := _carte_mot()
	var ch := carte.chrono
	carte._process(4.0)
	var reste := ch.restant
	verifier_proche(reste, ch.duree - 4.0, 0.001, "le temps compte, carte ouverte")
	# L'espace parents ouvert par-dessus.
	var parents_ouvert := [true]
	carte.en_pause = func() -> bool: return parents_ouvert[0]
	carte._process(30.0)
	verifier(is_equal_approx(ch.restant, reste), "espace parents ouvert : en pause")
	parents_ouvert[0] = false
	# L'app en arrière-plan.
	TempsJeu.au_premier_plan = false
	carte._process(30.0)
	verifier(is_equal_approx(ch.restant, reste), "app en arrière-plan : en pause")
	TempsJeu.au_premier_plan = true
	carte._process(1.0)
	verifier_proche(ch.restant, reste - 1.0, 0.001, "de retour : le temps reprend")
	# « Plus tard » : la carte se ferme.
	carte.bouton_plus_tard.pressed.emit()
	carte._process(100.0)
	verifier(not carte.visible and not carte.revele and ch.restant > 0.0, "« Plus tard » : en pause, rien de validé")
	carte.free()
	# Rouverte (ou le mot suivant) : la barre repart pleine.
	var autre := _carte_mot("aujourd'hui")
	verifier(autre.chrono.fraction() == 1.0 and autre.chrono.en_marche, "chaque mot : la barre repart pleine")
	autre.free()
	_remettre_sauvegarde()


func test_reglage_desactive() -> void:
	_utiliser_sauvegarde_de_test()
	ChronoDictee.regler(false)
	var carte := _carte_mot()
	verifier(carte.chrono == null and carte.find_children("*", "ChronoDictee", true, false).is_empty(), "désactivé : pas de barre")
	carte._process(1000.0)
	verifier(not carte.revele, "désactivé : jamais validée d'elle-même")
	carte.free()
	ChronoDictee.regler(true)
	# Pas de barre pour une question (révision), ni dans Apprendre (CarteDecouverte).
	var question := CarteRappel.new()
	add_child(question)
	question.ouvrir_rappel({"type": "revision", "items": [{"q": "Capitale de la France ?", "a": "Paris"}]}, 0, "Salon", 0)
	verifier(question.chrono == null and question.find_children("*", "ChronoDictee", true, false).is_empty(), "question : pas de barre")
	question.free()
	var apprendre := CarteDecouverte.new()
	add_child(apprendre)
	apprendre.ouvrir_element({"type": "mots", "items": [{"mot": "maison"}]}, 0)
	verifier(apprendre.find_children("*", "ChronoDictee", true, false).is_empty(), "Apprendre : pas de barre")
	apprendre.free()
	_remettre_sauvegarde()


func test_reglage_enregistre_et_relu() -> void:
	_utiliser_sauvegarde_de_test()
	ChronoDictee.regler(false)
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(_dossier + "sauvegarde.json")
	verifier(relue.reglage("chrono_dictee", true) == false, "désactivé : relu tel quel")
	relue.free()
	ChronoDictee.regler(true)
	verifier(ChronoDictee.actif(), "réactivé")
	# Une sauvegarde d'avant (schéma 13 sans la clé) : activé, le reste gardé, sans changer de schéma.
	var ancien := _dossier + "ancienne.json"
	var f := FileAccess.open(ancien, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 13, "etoiles": 9, "reglages": {"bruits_pas": true}}))
	f.close()
	Sauvegarde.utiliser(ancien)
	verifier(ChronoDictee.actif() and Sauvegarde.etoiles() == 9 and Sauvegarde.reglage("bruits_pas", false) == true,
			"ancien fichier : chronomètre activé, le reste gardé")
	verifier(Sauvegarde.donnees["schema"] == Sauvegarde.SCHEMA, "schéma inchangé (%d)" % Sauvegarde.SCHEMA)
	# Une valeur abîmée : activé.
	Sauvegarde.regler("chrono_dictee", "oui")
	verifier(ChronoDictee.actif(), "valeur abîmée : activé")
	_remettre_sauvegarde()


func test_espace_parents_et_dictee_du_jeu() -> void:
	Listes.racine_listes = _dossier + "listes/"
	Listes.fichier_progression = _dossier + "progression.json"
	Listes.dossier_import = _dossier + "import/"
	_utiliser_sauvegarde_de_test()
	Listes.demarrer()
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	var espace: EspaceParents = principal.get_node("EspaceParents")
	espace.ouvrir()
	espace.afficher_panneau()
	verifier(espace.bouton_chrono_oui.button_pressed and not espace.bouton_chrono_non.button_pressed, "« Chronomètre de la dictée » : Oui au départ")
	verifier(espace.find_child("AideChrono", true, false) != null, "une ligne dit ce qu'il fait")
	espace.bouton_chrono_non.button_pressed = true
	verifier(not ChronoDictee.actif() and not espace.bouton_chrono_oui.button_pressed, "Non : désactivé et enregistré")
	espace.bouton_chrono_oui.button_pressed = true
	verifier(ChronoDictee.actif(), "Oui : réactivé")
	espace.fermer()
	# Une vraie dictée : la maison 2 (mots), en Interrogation.
	await principal.entrer(2, "rappel")
	var carte: CarteRappel = principal.carte_rappel
	principal.regarder_cachette(0)
	await get_tree().process_frame
	if not verifier(carte.en_dictee and carte.chrono != null, "maison 2 : la dictée a sa barre"):
		return
	verifier_proche(carte.chrono.duree, ChronoDictee.duree_pour(int(carte.cases.motif["nombre"])), 0.001, "durée du mot")
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(carte.chrono.restant < carte.chrono.duree, "le temps passe tout seul, image après image")
	verifier(carte.en_pause.is_valid(), "la scène principale branche l'espace parents")
	espace.ouvrir()
	var reste := carte.chrono.restant
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(is_equal_approx(carte.chrono.restant, reste) and not carte.chrono_compte(), "espace parents ouvert : en pause")
	espace.fermer()
	# Le clavier ne cache toujours pas les cases avec la barre en plus.
	await get_tree().process_frame
	verifier(carte.cases.get_global_rect().end.y <= carte.clavier.get_global_rect().position.y, "la barre ne pousse pas les cases sous le clavier")
	carte.fermer()
	await principal.sortir()
	principal.queue_free()
	get_tree().paused = false
	Listes.racine_listes = "user://listes/"
	Listes.fichier_progression = ProgressionListes.CHEMIN_DEFAUT
	Listes.dossier_import = Listes.DOSSIER_IMPORT
	_remettre_sauvegarde()
	Listes.demarrer()
