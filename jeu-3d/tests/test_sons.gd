extends "res://tests/cas_de_test.gd"
## Les sons doux (retour de Damien du 2 déc. 2026) : chaque son synthétisé existe et se charge,
## plus aucune trace des sons Kenney, le réglage « bruits de pas » désactivé coupe les pas, et les
## réglages (volume, pas) sont enregistrés puis relus. Chaque test a sa propre sauvegarde.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_sons/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _utiliser_sauvegarde_de_test() -> void:
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")


func _remettre_sauvegarde() -> void:
	Sons.arreter()
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func test_chaque_son_existe_et_se_charge() -> void:
	var noms := Sons.tous_les_noms()
	verifier(noms.size() == 39, "31 sons (dont le « hop » du saut, le « croc », la lampe, les minutes, le bonbon, le « plouf » de la mare, les 5 sons doux des animaux, les 4 de la nuit : rire, coucou, nuit, matin, le « boing » du ballon de la piscine, le feu de camp : « feu » et son crépitement, et le sifflement de la marmotte) et 8 bruits de pas (%d)" % noms.size())
	for nom in noms:
		var chemin := Sons.DOSSIER + nom + ".wav"
		if not verifier(ResourceLoader.exists(chemin), "%s existe" % chemin):
			continue
		var son := load(chemin) as AudioStreamWAV
		if not verifier(son != null, "%s se charge (AudioStreamWAV)" % nom):
			continue
		var duree := son.get_length()
		var maxi := 2.5 if nom == "niveau" else 1.0
		verifier(duree > 0.05 and duree <= maxi + 0.001, "%s : durée %.2f s (≤ %.1f s)" % [nom, duree, maxi])
		verifier(son.mix_rate == 44100 and not son.stereo, "%s : 44,1 kHz mono" % nom)
		verifier(son.loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s : ne boucle pas" % nom)
		verifier(Sons.flux(nom) != null, "Sons.flux(%s)" % nom)


func test_aucune_trace_des_sons_kenney() -> void:
	var interdits := [".ogg", "interface-sounds", "impact-sounds", "music-jingles"]
	var fichiers: PackedStringArray = ["res://project.godot"]
	for dossier in ["res://scripts", "res://scenes", "res://donnees"]:
		fichiers.append_array(_fichiers(dossier, ["gd", "tscn", "tres", "cfg"]))
	verifier(fichiers.size() > 20, "des fichiers à lire (%d)" % fichiers.size())
	for f in fichiers:
		var texte := FileAccess.get_file_as_string(f)
		for mot in interdits:
			verifier(not texte.contains(mot), "%s ne cite plus « %s »" % [f, mot])
		if not f.ends_with("autoload/sons.gd"):
			verifier(not texte.contains("AudioStreamPlayer"), "%s : les sons passent par l'autoload Sons" % f)
	var audio := _fichiers("res://assets", ["ogg", "mp3"])
	verifier(audio.is_empty(), "plus aucun .ogg ni .mp3 dans assets/ (%s)" % ", ".join(audio))
	verifier(not DirAccess.dir_exists_absolute("res://assets/kenney/interface-sounds")
			and not DirAccess.dir_exists_absolute("res://assets/kenney/impact-sounds"), "dossiers des sons Kenney retirés")


func test_jouer_et_volume() -> void:
	_utiliser_sauvegarde_de_test()
	verifier_proche(Sons.volume(), Sauvegarde.VOLUME_SONS_DEFAUT, 0.001, "volume par défaut")
	var avant := int(Sons.joues.get("juste", 0))
	verifier(Sons.jouer("juste"), "jouer(« juste »)")
	verifier(int(Sons.joues.get("juste", 0)) == avant + 1 and Sons.dernier == "juste", "le son est compté")
	Sons.regler_volume(0.5)
	verifier(Sons.jouer("carte"), "jouer(« carte »)")
	var lecteur := _lecteur_de("carte")
	verifier(lecteur != null and is_equal_approx(lecteur.volume_db, linear_to_db(0.5)),
			"le volume général s'applique (%.2f dB)" % (lecteur.volume_db if lecteur else 0.0))
	verifier(lecteur != null and lecteur.process_mode == Node.PROCESS_MODE_INHERIT and Sons.process_mode == Node.PROCESS_MODE_ALWAYS,
			"les sons jouent même quand le monde est figé")
	_remettre_sauvegarde()


func test_bouton_se_tait_si_un_autre_son_part() -> void:
	var simple := StyleJeu.bouton("Continuer")
	var avec_son := StyleJeu.bouton("Je savais")
	avec_son.pressed.connect(func() -> void: Sons.jouer("juste"))
	add_child(simple)
	add_child(avec_son)
	var avant := int(Sons.joues.get("bouton", 0))
	simple.pressed.emit()
	await get_tree().process_frame
	verifier(int(Sons.joues.get("bouton", 0)) == avant + 1, "un bouton fait un petit « tok »")
	avant = int(Sons.joues.get("bouton", 0))
	var justes := int(Sons.joues.get("juste", 0))
	avec_son.pressed.emit()
	await get_tree().process_frame
	verifier(int(Sons.joues.get("bouton", 0)) == avant, "pas de « tok » quand le bouton lance son propre son")
	verifier(int(Sons.joues.get("juste", 0)) == justes + 1, "le son du bouton est joué")
	Sons.arreter()


func test_pas_desactives_coupent_les_pas() -> void:
	_utiliser_sauvegarde_de_test()
	verifier(not Sons.bruits_pas(), "bruits de pas désactivés par défaut")
	var pas := SonsPas.new()
	add_child(pas)
	var avant := int(Sons.joues.get("pas_herbe", 0))
	pas.jouer_pas()
	pas.jouer_pas()
	verifier(pas.pas_joues == 2 and pas.pas_sonnes == 0, "désactivés : les pas sont faits mais ne sonnent pas (%d)" % pas.pas_sonnes)
	verifier(int(Sons.joues.get("pas_herbe", 0)) == avant, "désactivés : aucun son de pas")
	verifier(not Sons.jouer_pas("bois"), "désactivés : jouer_pas() refuse")
	Sons.regler_bruits_pas(true)
	pas.surface = "bois"
	pas.jouer_pas()
	verifier(pas.pas_sonnes == 1 and Sons.dernier == "pas_bois", "activés : le pas sonne, sur le bois")
	Sons.regler_bruits_pas(false)
	pas.jouer_pas()
	verifier(pas.pas_sonnes == 1, "désactivés de nouveau : silence")
	pas.queue_free()
	_remettre_sauvegarde()


func test_reglages_enregistres_et_relus() -> void:
	_utiliser_sauvegarde_de_test()
	Sons.regler_volume(0.35)
	Sons.regler_bruits_pas(true)
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(_dossier + "sauvegarde.json")
	verifier_proche(float(relue.reglage("volume_sons", -1.0)), 0.35, 0.001, "volume relu")
	verifier(relue.reglage("bruits_pas", false) == true, "bruits de pas relus")
	relue.free()
	# Une sauvegarde d'avant (schéma 2 sans ces clés) : les valeurs par défaut, le reste gardé.
	var ancien := _dossier + "ancienne.json"
	var f := FileAccess.open(ancien, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 2, "etoiles": 12, "reglages": {"vitesse_lettres": 0.8}}))
	f.close()
	Sauvegarde.utiliser(ancien)
	verifier(Sauvegarde.etoiles() == 12 and is_equal_approx(float(Sauvegarde.reglage("vitesse_lettres", 0.0)), 0.8),
			"ancienne sauvegarde : étoiles et vitesse gardées")
	verifier_proche(Sons.volume(), Sauvegarde.VOLUME_SONS_DEFAUT, 0.001, "ancienne sauvegarde : volume par défaut")
	verifier(not Sons.bruits_pas(), "ancienne sauvegarde : pas désactivés")
	verifier(Sauvegarde.donnees["reglages"].has("volume_sons") and Sauvegarde.donnees["reglages"].has("bruits_pas"),
			"les clés manquantes sont ajoutées")
	_remettre_sauvegarde()


func test_reglages_dans_l_espace_parents() -> void:
	_utiliser_sauvegarde_de_test()
	var espace := EspaceParents.new()
	add_child(espace)
	espace.ouvrir()
	espace.afficher_panneau()
	await get_tree().process_frame
	verifier(espace.curseur_volume.is_visible_in_tree(), "le curseur de volume est visible")
	verifier_proche(espace.curseur_volume.value, Sauvegarde.VOLUME_SONS_DEFAUT, 0.001, "le curseur montre le volume")
	verifier(espace.bouton_pas_non.button_pressed and not espace.bouton_pas_oui.button_pressed, "bruits de pas : « Non » choisi")
	espace.curseur_volume.value = 0.4
	verifier_proche(Sons.volume(), 0.4, 0.001, "le curseur règle le volume")
	espace.bouton_pas_oui.button_pressed = true
	verifier(Sons.bruits_pas() and not espace.bouton_pas_non.button_pressed, "« Oui » active les bruits de pas")
	espace.fermer()
	var lu = SauvegardeScript.lire_fichier(_dossier + "sauvegarde.json")
	verifier(lu is Dictionary and is_equal_approx(float(lu["reglages"]["volume_sons"]), 0.4) and lu["reglages"]["bruits_pas"] == true,
			"fermer l'espace enregistre les réglages")
	espace.queue_free()
	await get_tree().process_frame
	_remettre_sauvegarde()


func _lecteur_de(nom: String) -> AudioStreamPlayer:
	for l in Sons.get_children():
		if l is AudioStreamPlayer and l.stream == Sons.flux(nom):
			return l
	return null


## Les fichiers de `dossier` (récursif) dont l'extension est dans `extensions`.
func _fichiers(dossier: String, extensions: Array) -> PackedStringArray:
	var trouves: PackedStringArray = []
	for f in DirAccess.get_files_at(dossier):
		if extensions.has(f.get_extension()):
			trouves.append(dossier.path_join(f))
	for d in DirAccess.get_directories_at(dossier):
		trouves.append_array(_fichiers(dossier.path_join(d), extensions))
	return trouves


## Retour iPad après l'étape 8 (« le premier kling a buggé, saccadé et lent ») : tous les sons
## sont chargés dès le démarrage et les lecteurs réchauffés sans bruit ; les WAV sont importés
## sans compression (pas de décodage pendant le mélange).
func test_sons_precharges_rechauffes_et_non_compresses() -> void:
	verifier(Sons.precharges, "les sons sont chargés au démarrage")
	for nom in Sons.tous_les_noms():
		verifier(Sons._flux.has(nom) and Sons._flux[nom] != null, "%s : déjà chargé" % nom)
		var import := ConfigFile.new()
		verifier(import.load(Sons.DOSSIER + nom + ".wav.import") == OK, "%s.wav.import lisible" % nom)
		verifier(int(import.get_value("params", "compress/mode", -1)) == 0, "%s : importé sans compression (PCM)" % nom)
	# Le réchauffage passe par les lecteurs, à -80 dB, sans compter de son.
	var avant := Sons.joues.duplicate()
	Sons._rechauffer()
	var lecteurs := Sons.find_children("Lecteur*", "AudioStreamPlayer", false, false)
	verifier(lecteurs.size() == Sons.LECTEURS, "%d lecteurs" % Sons.LECTEURS)
	for l: AudioStreamPlayer in lecteurs:
		verifier(l.stream != null and l.volume_db <= -60.0, "%s réchauffé sans bruit (%.0f dB)" % [l.name, l.volume_db])
	verifier(Sons.joues == avant, "le réchauffage ne compte aucun son")
	# Le vrai son suivant reprend le volume normal.
	verifier(Sons.jouer("carte"), "jouer(« carte ») après le réchauffage")
	var l0: AudioStreamPlayer = lecteurs[(Sons._suivant - 1 + lecteurs.size()) % lecteurs.size()]
	verifier_proche(l0.volume_db, Sons._db(Sons.volume()), 0.01, "volume normal pour un vrai son")
	Sons.arreter()


## La voix ne démarre jamais dans la même image qu'un son : juste après le « kling » de la carte,
## l'énoncé attend Sons.ECART_VOIX ; plus tard, il part tout de suite. Le réchauffage du moteur de
## la voix ne fait rien avec des voix inventées (tests).
func test_voix_decalee_apres_un_son() -> void:
	verifier_proche(Voix.attente_avant_parole(0.0), Sons.ECART_VOIX, 0.0001, "son à l'instant : la voix attend")
	verifier(Voix.attente_avant_parole(1.0) == 0.0, "son lointain : pas d'attente")
	verifier(Voix.attente_avant_parole(INF) == 0.0, "aucun son : pas d'attente")
	Voix.simuler([{"id": "voix.fr.thomas", "name": "Thomas", "language": "fr-FR"}])
	Sons.jouer("carte")
	Voix.dire("chat", "fr-FR")
	verifier(Voix.envoyes.back()["texte"] == "chat" and Voix.derniere_attente > Sons.ECART_VOIX - 0.05,
			"dit juste après le son : attente de %.2f s" % Voix.derniere_attente)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(Sons.ECART_VOIX * 1000.0) + 30:
		await get_tree().process_frame
	Voix.dire("chien", "fr-FR")
	verifier(Voix.envoyes.back()["texte"] == "chien" and Voix.derniere_attente == 0.0, "plus tard : la voix part tout de suite")
	Voix.prechauffer()
	verifier(not Voix.prechauffee, "voix inventées : pas de réchauffage")
	Voix.arreter()
	Voix.simuler([])
	Sons.arreter()
