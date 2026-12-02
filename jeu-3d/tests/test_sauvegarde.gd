extends "res://tests/cas_de_test.gd"
## La sauvegarde robuste (étape 5) : copies tournantes (.1 .2 .3), écriture atomique (temporaire
## puis renommage), coupure en pleine écriture puis relecture sans perte, fichier principal abîmé
## ou tronqué -> copie .1 (puis .2), migration du schéma 1 et de user://progression_listes.json.
## Chaque test a son dossier sous user://tests_sauvegarde/.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const ListesScript := preload("res://scripts/autoload/listes.gd")

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_sauvegarde/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _sauvegarde(nom := "sauvegarde.json") -> Node:
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(_dossier + nom)
	return s


func _etoiles_de(fichier: String) -> int:
	var lu = SauvegardeScript.lire_fichier(fichier)
	return int(lu["etoiles"]) if lu is Dictionary else -1


func test_copies_tournantes() -> void:
	var s := _sauvegarde()
	var chemin: String = s.chemin
	for n in range(1, 6):
		s.ajouter_etoiles(1)
	verifier(_etoiles_de(chemin) == 5, "principal : 5 étoiles")
	verifier(_etoiles_de(chemin + ".1") == 4 and _etoiles_de(chemin + ".2") == 3 and _etoiles_de(chemin + ".3") == 2,
			"copies .1 .2 .3 : les trois états d'avant (%d, %d, %d)" % [_etoiles_de(chemin + ".1"), _etoiles_de(chemin + ".2"), _etoiles_de(chemin + ".3")])
	verifier(not FileAccess.file_exists(chemin + ".4"), "pas plus de 3 copies")
	verifier(not FileAccess.file_exists(chemin + ".tmp"), "pas de fichier temporaire qui traîne")
	s.free()


func test_coupure_en_pleine_ecriture() -> void:
	var s := _sauvegarde()
	s.ajouter_etoiles(7)
	s.ajouter_au_sac("cupcake")
	# Coupure : le fichier temporaire est écrit, mais le renommage n'a pas lieu.
	s.couper_avant_renommage = true
	s.ajouter_etoiles(100)
	verifier(FileAccess.file_exists(s.chemin + ".tmp"), "le fichier temporaire existe (écriture coupée)")
	# Une coupure pendant l'écriture même du temporaire : un fichier à moitié écrit.
	var f := FileAccess.open(s.chemin + ".tmp", FileAccess.WRITE)
	f.store_string('{"schema": 2, "etoiles": 10')
	f.close()
	# « Redémarrage » : rien n'est perdu de ce qui était enregistré avant la coupure.
	var relue := _sauvegarde()
	verifier(relue.origine == "principal" and relue.etoiles() == 7 and relue.quantite("cupcake") == 1,
			"relue sans perte : 7 étoiles, le cupcake (%s, %d)" % [relue.origine, relue.etoiles()])
	# L'écriture suivante remplace le temporaire abîmé.
	relue.ajouter_etoiles(1)
	verifier(_etoiles_de(relue.chemin) == 8 and not FileAccess.file_exists(relue.chemin + ".tmp"), "l'écriture suivante repart proprement")
	s.free()
	relue.free()


func test_principal_abime_copie_1() -> void:
	var s := _sauvegarde()
	s.ajouter_etoiles(3)
	s.ajouter_etoiles(4)
	var chemin: String = s.chemin
	# Fichier principal tronqué (coupure au milieu d'une copie à la main, disque plein…).
	var octets := FileAccess.get_file_as_bytes(chemin)
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_buffer(octets.slice(0, octets.size() / 2))
	f.close()
	var relue := _sauvegarde()
	verifier(relue.origine == "copie 1" and relue.etoiles() == 3, "principal tronqué : la copie .1 (%s, %d)" % [relue.origine, relue.etoiles()])
	verifier(FileAccess.file_exists(chemin + ".illisible"), "le fichier abîmé est gardé à côté")
	verifier(_etoiles_de(chemin) == 3, "la copie reprise redevient le fichier principal")
	verifier(_etoiles_de(chemin + ".1") == 3, "la copie .1 n'a pas été remplacée par le fichier abîmé")
	# Principal et .1 abîmés : la .2.
	relue.ajouter_etoiles(1)
	relue.ajouter_etoiles(1)
	for fichier in [chemin, chemin + ".1"]:
		var g := FileAccess.open(fichier, FileAccess.WRITE)
		g.store_string("pas du json")
		g.close()
	var encore := _sauvegarde()
	verifier(encore.origine == "copie 2" and encore.etoiles() == _etoiles_de(chemin + ".2"), "principal et .1 abîmés : la .2 (%s)" % encore.origine)
	# Tout est abîmé : on repart de zéro, sans planter.
	for fichier in [chemin, chemin + ".1", chemin + ".2", chemin + ".3"]:
		var g := FileAccess.open(fichier, FileAccess.WRITE)
		g.store_string("[]")
		g.close()
	var vide := _sauvegarde()
	verifier(vide.origine == "neuf" and vide.etoiles() == 0, "tout abîmé : sauvegarde neuve")
	s.free()
	relue.free()
	encore.free()
	vide.free()


func test_migration_schema_1_vers_2() -> void:
	# Une sauvegarde de l'étape 4 (schéma 1) et la progression de l'étape 3, à côté.
	var schema_1 := {"schema": 1, "etoiles": 12, "sac": {"cupcake": 2}, "vus": {"1": [1, 2]}, "objets": {"1": {"1": "apple"}},
			"decouvertes": {"1": 1}, "reglages": {"vitesse_lettres": 0.8}}
	var f := FileAccess.open(_dossier + "sauvegarde.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(schema_1))
	f.close()
	var ancienne := ProgressionListes.new(_dossier + "progression.json")
	var texte := FileAccess.get_file_as_string("res://donnees/listes_exemple/1-Les volcans.revision.txt")
	ancienne.mettre_a_jour(1, "revision", FormatRevision.analyser(texte)["items"])
	ancienne.donnees["maisons"]["1"]["elements"][3]["boite"] = 3
	ancienne.donnees["maisons"]["1"]["elements"][5]["boite"] = 1
	ancienne.donnees["maisons"]["1"].erase("niveau")
	ancienne.donnees["maisons"]["1"].erase("ninja")
	ancienne.sauvegarder()
	var s := _sauvegarde()
	verifier(s.schema_lu == 1 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 1 lu, migré au schéma actuel")
	verifier(s.etoiles() == 12 and s.quantite("cupcake") == 2 and s.deja_vu(1, 2) and s.donnees["objets"]["1"]["1"] == "apple",
			"les gains du schéma 1 sont gardés")
	verifier(s.donnees["meubles"] == {} and s.donnees["coffres_rares"] == 0 and s.donnees["rappels"] == {}, "clés nouvelles ajoutées")
	# L'autoload Listes reprend la progression de l'étape 3 dans la sauvegarde.
	var listes: Node = ListesScript.new()
	listes.demarrage_auto = false
	listes.racine_listes = _dossier + "listes/"
	listes.fichier_progression = _dossier + "progression.json"
	listes.dossier_import = _dossier + "import/"
	listes.sauvegarde = s
	add_child(listes)
	listes.demarrer()
	verifier(s.donnees["listes"].has("1"), "la progression est dans la sauvegarde")
	var e: Array = listes.liste_de_maison(1)["elements"]
	verifier(e[3]["boite"] == 3 and e[5]["boite"] == 1 and e[0]["id"] == 1, "les boîtes et identifiants sont repris")
	verifier(listes.niveau(1) == 0 and not listes.est_ninja(1) and listes.a_revoir(1) == [6], "niveau 0, à revoir : l'élément 6")
	verifier(not FileAccess.file_exists(_dossier + "progression.json") and FileAccess.file_exists(_dossier + "progression.json.migre"),
			"l'ancien fichier est renommé en .migre")
	# Relu après redémarrage : schéma 2, tout est là.
	var lu = SauvegardeScript.lire_fichier(_dossier + "sauvegarde.json")
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and lu["listes"]["1"]["elements"][3]["boite"] == 3, "écrit au schéma actuel avec la progression")
	# Une modification de progression est écrite tout de suite.
	listes.regler_boite(1, 1, 2)
	listes.regler_niveau(1, 1)
	var relu = SauvegardeScript.lire_fichier(_dossier + "sauvegarde.json")
	verifier(relu["listes"]["1"]["elements"][0]["boite"] == 2 and relu["listes"]["1"]["niveau"] == 1, "boîte et niveau écrits tout de suite")
	listes.free()
	s.free()


func test_recompenses_meuble_et_coffre_rare() -> void:
	var s := _sauvegarde()
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	var vus := {}
	for i in Recompenses.MEUBLES.size():
		var m: String = s.gagner_meuble_niveau(alea)
		verifier(Recompenses.MEUBLES.has(m) and ResourceLoader.exists("res://assets/kenney/furniture-kit/%s.glb" % m), "meuble du Furniture Kit (%s)" % m)
		vus[m] = true
	verifier(vus.size() == Recompenses.MEUBLES.size(), "un meuble qu'elle n'a pas encore, tant qu'il en reste")
	var c: Dictionary = s.ouvrir_coffre_rare(alea)
	verifier(c["etoiles"] == 10 and s.etoiles() == 10 and Recompenses.OBJETS_RARES.has(c["objet"]) and s.quantite(c["objet"]) == 1,
			"coffre rare : 10 étoiles et un objet rare du Food Kit")
	for o in Recompenses.OBJETS_RARES:
		verifier(ObjetsATrouver.NOMS.has(o), "objet rare connu (%s)" % o)
	s.free()
