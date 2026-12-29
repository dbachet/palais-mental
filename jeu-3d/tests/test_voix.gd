extends "res://tests/cas_de_test.gd"
## Réglages de la voix (étape 8) : débit et voix de chaque langue choisis dans l'espace parents,
## gardés dans la Sauvegarde sans changer de schéma (une ancienne sauvegarde reçoit les valeurs par
## défaut), « Essayer la voix ». Les voix du système sont remplacées par des voix inventées
## (Voix.simuler) : rien n'est dit pour de vrai, chaque énoncé va dans Voix.envoyes.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const VOIX := [
	{"id": "voix.fr.amelie", "name": "Amélie", "language": "fr-CA"},
	{"id": "voix.fr.thomas", "name": "Thomas", "language": "fr-FR"},
	{"id": "voix.fr.audrey", "name": "Audrey", "language": "fr_FR"},
	{"id": "voix.en.daniel", "name": "Daniel", "language": "en-GB"},
	{"id": "voix.de.anna", "name": "Anna", "language": "de-DE"},
]

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_voix/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _preparer() -> void:
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	Voix.simuler(VOIX)


func _remettre() -> void:
	Voix.arreter()
	Voix.simuler([])
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func test_valeurs_par_defaut_et_ancienne_sauvegarde() -> void:
	_preparer()
	verifier_proche(Voix.debit(), 0.8, 0.001, "débit par défaut 0,8 (speakWord())")
	verifier(Voix.voix_choisie("fr") == "", "voix française : choix automatique par défaut")
	# Une sauvegarde du schéma 5 d'avant l'étape 8 (sans « debit_voix » ni « voix »).
	var ancien := _dossier + "ancienne.json"
	var f := FileAccess.open(ancien, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 5, "etoiles": 7, "reglages": {"vitesse_lettres": 1.0, "volume_sons": 0.5}}))
	f.close()
	Sauvegarde.utiliser(ancien)
	verifier(Sauvegarde.etoiles() == 7 and is_equal_approx(float(Sauvegarde.reglage("volume_sons", 0.0)), 0.5),
			"ancienne sauvegarde : étoiles et volume gardés")
	verifier_proche(Voix.debit(), 0.8, 0.001, "ancienne sauvegarde : débit par défaut")
	verifier(Sauvegarde.donnees["reglages"].has("debit_voix") and Sauvegarde.donnees["reglages"]["voix"] == {},
			"les clés de la voix sont ajoutées avec leur valeur par défaut")
	verifier(int(Sauvegarde.donnees["schema"]) == Sauvegarde.SCHEMA, "la sauvegarde est remise au schéma courant (%d)" % Sauvegarde.SCHEMA)
	# Une valeur abîmée ne casse rien.
	Sauvegarde.donnees["reglages"]["voix"] = "n'importe quoi"
	Sauvegarde.donnees["reglages"]["debit_voix"] = 40.0
	verifier(Voix.voix_choisie("fr") == "" and is_equal_approx(Voix.debit(), Voix.DEBIT_MAX), "valeurs abîmées : automatique, débit borné")
	_remettre()


func test_voix_par_langue_choix_et_relecture() -> void:
	_preparer()
	var fr := Voix.voix_de_langue("fr")
	verifier(fr.size() == 3, "3 voix françaises (fr-FR, fr_FR, fr-CA)")
	verifier(fr[0]["langue"] == "fr-FR" and fr[1]["langue"] == "fr-FR" and fr[2]["id"] == "voix.fr.amelie",
			"la région exacte d'abord, puis les autres (%s)" % [fr])
	verifier(fr[0]["nom"] == "Audrey" and fr[1]["nom"] == "Thomas", "puis par nom")
	verifier(Voix.voix_de_langue("es").is_empty(), "aucune voix espagnole")
	verifier(Voix.voix_pour("fr-FR") == "voix.fr.thomas", "automatique : la première voix fr-FR du système")
	Voix.choisir_voix("fr", "voix.fr.amelie")
	verifier(Voix.voix_pour("fr-FR") == "voix.fr.amelie", "la voix choisie passe avant la langue exacte")
	Voix.regler_debit(1.1)
	Voix.dire("Bonjour", "fr-FR")
	verifier(Voix.envoyes.back() == {"texte": "Bonjour", "voix": "voix.fr.amelie", "debit": 1.1},
			"la voix et le débit choisis sont envoyés au système (%s)" % [Voix.envoyes.back()])
	Voix.regler_debit(0.1)
	verifier_proche(Voix.debit(), Voix.DEBIT_MIN, 0.001, "débit borné en bas")
	Voix.regler_debit(0.95)
	# Relu par une autre Sauvegarde (relance du jeu).
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(_dossier + "sauvegarde.json")
	verifier(relue.reglage("voix", {}).get("fr", "") == "voix.fr.amelie", "voix française relue")
	verifier_proche(float(relue.reglage("debit_voix", 0.0)), 0.95, 0.001, "débit relu")
	relue.free()
	# La voix choisie a disparu de l'appareil (voix supprimée) : retour au choix automatique.
	Voix.simuler(VOIX.slice(1))
	verifier(Voix.voix_pour("fr-FR") == "voix.fr.thomas", "voix choisie absente : choix automatique")
	# Retour à l'automatique.
	Voix.choisir_voix("fr", "")
	verifier(Voix.voix_choisie("fr") == "" and not Sauvegarde.donnees["reglages"]["voix"].has("fr"), "« Automatique » efface le choix")
	# Une langue : la voix de la langue, au débit choisi.
	Voix.essayer("de")
	verifier(Voix.envoyes.back() == {"texte": Voix.PHRASES_ESSAI["de"], "voix": "voix.de.anna", "debit": 0.95}, "essai en allemand")
	_remettre()


## Retour de Damien (« c'est insupportable ») : en « Automatique », le jeu prenait la première voix de la
## langue, donc la plus légère (Thomas), même avec une meilleure installée. Identifiants d'Apple.
func test_automatique_prend_la_meilleure_voix_installee() -> void:
	_preparer()
	var eddy := {"id": "com.apple.eloquence.fr-FR.Eddy", "name": "Eddy", "language": "fr-FR"}
	var leger := {"id": "com.apple.voice.super-compact.fr-FR.Thomas", "name": "Thomas", "language": "fr-FR"}
	var compact := {"id": "com.apple.voice.compact.fr-FR.Thomas", "name": "Thomas", "language": "fr-FR"}
	var ameliore := {"id": "com.apple.voice.enhanced.fr-FR.Thomas", "name": "Thomas (améliorée)", "language": "fr-FR"}
	var premium := {"id": "com.apple.voice.premium.fr-FR.Audrey", "name": "Audrey (Premium)", "language": "fr-FR"}
	var quebec := {"id": "com.apple.voice.premium.fr-CA.Amelie", "name": "Amélie (Premium)", "language": "fr-CA"}
	var liste := [eddy, leger]
	Voix.simuler(liste)
	verifier(Voix.voix_pour("fr-FR") == leger["id"], "une voix robotique Eloquence passe après toutes les autres")
	for meilleure: Dictionary in [compact, ameliore, premium]:
		liste = liste + [meilleure]
		Voix.simuler(liste)
		verifier(Voix.voix_pour("fr-FR") == meilleure["id"], "la meilleure voix installée : %s" % meilleure["id"])
	Voix.simuler([quebec, leger])
	verifier(Voix.voix_pour("fr-FR") == leger["id"], "l'accent de la langue exacte passe avant la qualité")
	Voix.simuler([{"id": "voix.fr.a", "name": "A", "language": "fr-CA"}, quebec])
	verifier(Voix.voix_pour("fr-FR") == quebec["id"], "sans voix fr-FR : la meilleure des voix proches")
	Voix.simuler([leger, premium])
	Voix.choisir_voix("fr", leger["id"])
	verifier(Voix.voix_pour("fr-FR") == leger["id"], "la voix choisie par le parent passe avant la meilleure")
	_remettre()


func test_voix_telechargee_prise_au_retour_dans_le_jeu() -> void:
	_preparer()
	verifier(Voix.voix_pour("fr-FR") == "voix.fr.thomas", "avant : Thomas")
	# Le parent télécharge une voix dans les réglages de l'iPad, puis revient dans le jeu.
	Voix.voix_simulees = VOIX + [{"id": "com.apple.voice.premium.fr-FR.Audrey", "name": "Audrey (Premium)", "language": "fr-FR"}]
	verifier(Voix.voix_pour("fr-FR") == "voix.fr.thomas", "le choix est gardé tant qu'on reste dans le jeu")
	Voix.notification(NOTIFICATION_APPLICATION_RESUMED)
	verifier(Voix.voix_pour("fr-FR") == "com.apple.voice.premium.fr-FR.Audrey", "au retour : la nouvelle voix, sans rien régler")
	_remettre()


func test_le_trou_d_une_phrase_devient_une_pause() -> void:
	_preparer()
	verifier(Voix.pour_la_voix("Il __ un chat.") == "Il … un chat.", "« __ » devient une pause")
	verifier(Voix.pour_la_voix("_____ est ton sac ?") == "… est ton sac ?", "un trou plus long aussi, une seule fois")
	verifier(Voix.pour_la_voix("aujourd'hui") == "aujourd'hui", "le reste ne change pas")
	Voix.dire("Le chien va __ la niche.")
	verifier(Voix.envoyes.back()["texte"] == "Le chien va … la niche." and Voix.journal.back()["texte"] == "Le chien va __ la niche.",
			"la voix reçoit la pause (%s)" % [Voix.envoyes.back()])
	_remettre()


func test_reglages_de_la_voix_dans_l_espace_parents() -> void:
	_preparer()
	var espace := EspaceParents.new()
	add_child(espace)
	espace.ouvrir()
	espace.afficher_panneau()
	await get_tree().process_frame
	verifier(espace.curseur_debit.is_visible_in_tree(), "le curseur de vitesse est visible")
	verifier_proche(espace.curseur_debit.value, 0.8, 0.001, "le curseur montre 0,8")
	verifier(espace.rangees_voix.size() == 4, "une rangée par langue (fr, en, es, de)")
	var fr: Dictionary = espace.rangees_voix["fr"]
	var en: Dictionary = espace.rangees_voix["en"]
	var es: Dictionary = espace.rangees_voix["es"]
	verifier(fr["nom"].text == "Automatique (Thomas)", "français : automatique, avec le nom de la voix (%s)" % fr["nom"].text)
	verifier(not fr["avant"].disabled and not fr["apres"].disabled, "plusieurs voix françaises : on peut changer")
	verifier(en["avant"].disabled and en["apres"].disabled and not en["ecouter"].disabled, "une seule voix anglaise : rien à choisir, mais on l'écoute")
	verifier(es["nom"].text == "aucune sur l'appareil" and es["ecouter"].disabled, "pas de voix espagnole : dit, et pas d'écoute")
	for code in espace.rangees_voix:
		for cle in ["avant", "apres", "ecouter"]:
			var b: Button = espace.rangees_voix[code][cle]
			verifier(b.size.y >= 56 and b.size.x >= 64, "bouton %s/%s assez grand pour le doigt (%s)" % [code, cle, b.size])
	# Flèche suivante : Audrey, puis Thomas, puis Amélie, puis de nouveau automatique ; chaque choix est dit.
	var vus: Array = []
	for i in 4:
		fr["apres"].pressed.emit()
		vus.append(Voix.voix_choisie("fr"))
	verifier(vus == ["voix.fr.audrey", "voix.fr.thomas", "voix.fr.amelie", ""], "la flèche fait le tour des voix (%s)" % [vus])
	fr["avant"].pressed.emit()
	verifier(Voix.voix_choisie("fr") == "voix.fr.amelie" and fr["nom"].text == "Amélie (fr-CA)", "la flèche arrière revient (%s)" % fr["nom"].text)
	verifier(Voix.envoyes.back()["voix"] == "voix.fr.amelie", "changer de voix la fait entendre")
	# La vitesse, puis « Essayer la voix ».
	espace.curseur_debit.value = 1.2
	verifier_proche(Voix.debit(), 1.2, 0.001, "le curseur règle le débit")
	verifier(espace._etiquette_debit.text == "1,2 · un peu rapide", "le débit est écrit pour le parent (%s)" % espace._etiquette_debit.text)
	Voix.envoyes.clear()
	espace.bouton_essayer_voix.pressed.emit()
	verifier(Voix.envoyes.size() == 1 and Voix.envoyes[0]["texte"] == Voix.PHRASES_ESSAI["fr"] and Voix.envoyes[0]["voix"] == "voix.fr.amelie"
			and is_equal_approx(Voix.envoyes[0]["debit"], 1.2),
			"« Essayer la voix » dit une phrase avec la voix et le débit choisis (%s)" % [Voix.envoyes])
	en["ecouter"].pressed.emit()
	verifier(Voix.envoyes.back()["voix"] == "voix.en.daniel" and Voix.envoyes.back()["texte"] == Voix.PHRASES_ESSAI["en"], "« Écouter » de l'anglais")
	espace.fermer()
	var lu = SauvegardeScript.lire_fichier(_dossier + "sauvegarde.json")
	verifier(lu is Dictionary and is_equal_approx(float(lu["reglages"]["debit_voix"]), 1.2) and lu["reglages"]["voix"].get("fr") == "voix.fr.amelie"
			and int(lu["schema"]) == Sauvegarde.SCHEMA, "fermer l'espace enregistre le débit et la voix (même schéma)")
	espace.queue_free()
	await get_tree().process_frame
	_remettre()


func test_sans_voix_sur_l_appareil() -> void:
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	Voix.simuler([])
	var espace := EspaceParents.new()
	add_child(espace)
	espace.ouvrir()
	espace.afficher_panneau()
	await get_tree().process_frame
	verifier(espace.bouton_essayer_voix.disabled, "sans voix : « Essayer la voix » grisé")
	for code in espace.rangees_voix:
		verifier(espace.rangees_voix[code]["nom"].text == "aucune sur l'appareil", "sans voix : %s le dit" % code)
	espace.changer_voix("fr", 1)
	verifier(Voix.voix_choisie("fr") == "", "rien à choisir")
	espace.fermer()
	espace.queue_free()
	await get_tree().process_frame
	_remettre()
