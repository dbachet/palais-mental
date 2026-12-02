extends "res://tests/cas_de_test.gd"
## Listes saisies dans le jeu (étape 3) : stockage dans user://listes/, listes d'exemple au premier
## lancement, éditeur de l'espace parents, images, identifiants et cachettes stables. Aucun réseau.
## Chaque test a son propre dossier sous user://tests_listes/ (les vraies listes ne sont pas touchées).

const ListesScript := preload("res://scripts/autoload/listes.gd")
const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_listes/%d_%d/" % [Time.get_ticks_usec(), randi()]


## Une instance neuve de l'autoload, rangée dans le dossier du test.
func _listes(dossier_exemples := "res://donnees/listes_exemple/") -> Node:
	var listes: Node = ListesScript.new()
	listes.demarrage_auto = false
	listes.racine_listes = _dossier + "listes/"
	listes.fichier_progression = _dossier + "progression.json"
	listes.dossier_exemples = dossier_exemples
	listes.dossier_import = _dossier + "import/"
	# Sa propre sauvegarde (la progression y est rangée), dans le dossier du test.
	var sauvegarde: Node = SauvegardeScript.new()
	sauvegarde.demarrage_auto = false
	add_child(sauvegarde)
	sauvegarde.utiliser(_dossier + "sauvegarde.json")
	listes.sauvegarde = sauvegarde
	add_child(listes)
	listes.demarrer()
	return listes


func _sans_exemples() -> Node:
	DirAccess.make_dir_recursive_absolute(_dossier + "vide/")
	return _listes(_dossier + "vide/")


func _image_test(largeur: int, hauteur: int, chemin: String, transparente := false) -> void:
	var image := Image.create(largeur, hauteur, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 0.4, 0.3, 0.0 if transparente else 1.0))
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	image.save_png(chemin)


func test_premier_lancement_les_exemples() -> void:
	var listes := _listes()
	verifier(listes.pretes, "listes prêtes")
	for n in [1, 2, 3]:
		var l = listes.liste_de_maison(n)
		if verifier(l != null, "maison %d : une liste d'exemple" % n):
			verifier(l["origine"] == "exemple" and l["elements"].size() == l["items"].size(), "maison %d : exemple, un identifiant par élément" % n)
	verifier(listes.liste_de_maison(4) == null and listes.liste_de_maison(5) == null, "maisons 4 et 5 : pas de liste")
	var volcans = listes.liste_de_maison(1)
	verifier(volcans["nom"] == "Les volcans" and volcans["type"] == "revision", "maison 1 : Les volcans (révision)")
	var lecons: Array = volcans["items"].filter(func(it: Dictionary) -> bool: return it.get("kind") == "lecon")
	verifier(lecons.size() == 4 and volcans["items"].size() == 12, "4 leçons et 8 questions")
	verifier((volcans["images"][1] as String).begins_with(_dossier + "listes/1/images/") and ListesScript.charger_image(volcans["images"][1]) != null,
			"l'image d'exemple est copiée dans user://listes/1/images/ et se charge")
	var mots = listes.liste_de_maison(2)
	verifier(mots["type"] == "mots" and mots["items"].size() == 12 and mots["items"][9] == {"mot": "aujourd'hui"}, "12 mots invariables")
	var langue = listes.liste_de_maison(3)
	verifier(langue["langue_de"] == "en" and langue["langue_vers"] == "fr" and langue["items"].size() == 10
			and langue["items"][0] == {"de": "cat", "vers": "le chat"}, "10 animaux, de l'anglais vers le français")
	# Les parents suppriment un exemple : il ne revient pas au lancement suivant.
	listes.supprimer_liste(2)
	verifier(listes.liste_de_maison(2) == null, "liste supprimée")
	var relance := _listes()
	verifier(relance.liste_de_maison(2) == null and relance.liste_de_maison(1) != null, "relance : l'exemple supprimé ne revient pas")
	verifier(relance.liste_de_maison(1)["elements"] == volcans["elements"], "relance : mêmes identifiants et cachettes")


func test_enregistrer_et_relire() -> void:
	var listes := _sans_exemples()
	verifier(listes.liste_de_maison(1) == null, "sans exemples : rien")
	var erreurs: Array = listes.enregistrer_liste(4, {"nom": "  Fractions ", "type": "revision", "texte": "# Fraction\nUne part d'un tout.\n\n1/2 = un demi\n1/4 = un quart", "images": {}})
	verifier(erreurs.is_empty(), "liste enregistrée (%s)" % [erreurs])
	var l = listes.liste_de_maison(4)
	verifier(l != null and l["nom"] == "Fractions" and l["items"].size() == 3 and l["origine"] == "parents" and l["date"] != "", "liste relue")
	verifier(FileAccess.file_exists(_dossier + "listes/4/liste.json") and not FileAccess.file_exists(_dossier + "listes/4/liste.json.tmp"),
			"écrite dans user://listes/4/liste.json, de façon atomique")
	var relance := _sans_exemples()
	verifier(relance.liste_de_maison(4)["items"] == l["items"] and relance.liste_de_maison(4)["texte"] == l["texte"], "relue au lancement suivant, texte tel quel")


func test_texte_avec_erreurs_jamais_enregistre() -> void:
	var listes := _sans_exemples()
	var cas := [
		[{"nom": "", "type": "mots", "texte": "un, deux"}, "Il faut un nom pour la liste"],
		[{"nom": "Quiz", "type": "revision", "texte": "a = b = c"}, "Ligne 1 : plusieurs « = ». Sépare la question et la réponse par un seul « | »"],
		[{"nom": "Mots", "type": "mots", "texte": " , ,"}, "Aucun mot valide détecté"],
		[{"nom": "Anglais", "type": "langue", "langue_de": "en", "langue_vers": "en", "texte": "cat = chat"}, "Choisis deux langues différentes"],
		[{"nom": "Anglais", "type": "langue", "langue_de": "en", "langue_vers": "fr", "texte": "cat"}, "Ligne 1 : il manque le « = » entre la question et la réponse"],
		[{"nom": "Image", "type": "revision", "texte": "# T\n[📷 3]", "images": {}}, "Image 3 introuvable : ajoute-la avec « 📷 »"],
		[{"nom": "Vide", "type": "revision", "texte": ""}, "Rien de détecté"],
	]
	for c: Array in cas:
		var liste: Dictionary = c[0]
		liste.merge({"langue_de": "", "langue_vers": "", "images": {}})
		var erreurs: Array = listes.enregistrer_liste(1, liste)
		verifier(c[1] in erreurs, "« %s » : erreur « %s » (%s)" % [liste["texte"], c[1], erreurs])
		verifier(listes.liste_de_maison(1) == null, "« %s » : rien n'est enregistré" % liste["texte"])
	listes.enregistrer_liste(1, {"nom": "Bonne", "type": "mots", "texte": "un", "images": {}})
	listes.enregistrer_liste(1, {"nom": "Bonne", "type": "mots", "texte": ",,", "images": {}})
	verifier(listes.liste_de_maison(1)["items"] == [{"mot": "un"}], "une modification en erreur ne remplace pas la bonne liste")


func test_modification_garde_ids_et_cachettes() -> void:
	var listes := _sans_exemples()
	listes.enregistrer_liste(1, {"nom": "Quiz", "type": "revision", "images": {},
			"texte": "# Le magma\nRoche fondue.\n\nCapitale de la Frnace ? = Paris\nQuestion b = B\nQuestion c = C"})
	var avant: Array = listes.liste_de_maison(1)["elements"]
	verifier(avant.map(func(e: Dictionary) -> int: return e["cachette"]) == [0, 1, 2, 3], "rangées dans l'ordre du texte")
	verifier(avant.map(func(e: Dictionary) -> int: return e["id"]) == [1, 2, 3, 4], "identifiants 1 à 4")
	# Corrigée : une faute, un ordre changé, une question ajoutée au début, une supprimée.
	listes.enregistrer_liste(1, {"nom": "Quiz", "type": "revision", "images": {},
			"texte": "Question nouvelle = N\n\n# Le magma\nRoche fondue, très chaude.\n\nQuestion c = C\nCapitale de la France ? = Paris"})
	var apres: Array = listes.liste_de_maison(1)["elements"]
	verifier(apres[1]["id"] == 1 and apres[1]["cachette"] == 0, "leçon (même titre) : même id, même cachette")
	verifier(apres[2]["id"] == 4 and apres[2]["cachette"] == 3, "question déplacée : même id, même cachette")
	verifier(apres[3]["id"] == 2 and apres[3]["cachette"] == 1, "question corrigée (même réponse) : même id, même cachette")
	verifier(apres[0]["id"] == 5 and apres[0]["cachette"] == 2, "nouvelle question : nouvel id (5), cachette libérée (2)")
	# La boîte suit l'identifiant, et survit à la relance.
	listes.progression.donnees["maisons"]["1"]["elements"][1]["boite"] = 3
	listes.progression.sauvegarder()
	var relance := _sans_exemples()
	relance.enregistrer_liste(1, {"nom": "Quiz", "type": "revision", "images": {},
			"texte": relance.liste_de_maison(1)["texte"] + "\nQuestion d = D"})
	verifier(relance.liste_de_maison(1)["elements"][1]["boite"] == 3 and relance.liste_de_maison(1)["elements"][1]["id"] == 1, "la boîte reste attachée à la leçon")
	# Mots : même mot, même identifiant.
	relance.enregistrer_liste(2, {"nom": "Mots", "type": "mots", "texte": "pendant, depuis", "images": {}})
	relance.enregistrer_liste(2, {"nom": "Mots", "type": "mots", "texte": "jamais\ndepuis\npendant", "images": {}})
	var e: Array = relance.liste_de_maison(2)["elements"]
	verifier(e[1]["id"] == 2 and e[2]["id"] == 1 and e[0]["id"] == 3, "mots : identifiants suivis (%s)" % [e])
	verifier(e[1]["cachette"] == 1 and e[2]["cachette"] == 0, "mots : cachettes gardées")


func test_rangement_dans_les_cachettes() -> void:
	verifier(ProgressionListes.nombre_cachettes(1) == 12 and ProgressionListes.nombre_cachettes(12) == 12
			and ProgressionListes.nombre_cachettes(13) == 24 and ProgressionListes.nombre_cachettes(40) == 24, "12, puis 24 cachettes")
	var ids := range(1, 13)
	var places := ProgressionListes.ranger(ids, {}, 12)
	verifier(ids.all(func(k: int) -> bool: return places[k] == k - 1), "12 éléments : cachettes 0 à 11 dans l'ordre")
	var p13 := ProgressionListes.ranger(range(1, 14), places, 24)
	verifier(p13[13] == 12 and p13[1] == 0 and p13[12] == 11, "13e élément : la 2e pièce, les autres ne bougent pas")
	var p30 := ProgressionListes.ranger(range(1, 31), {}, 24)
	verifier(p30[25] == 0 and p30[30] == 5, "au-delà de 24 : partage, dans l'ordre")
	var p_moins := ProgressionListes.ranger(range(1, 25), p30, 24)
	var valeurs := {}
	for k in p_moins:
		valeurs[p_moins[k]] = true
	verifier(valeurs.size() == 24, "retour à 24 : chacun sa cachette")
	var p := ProgressionListes.ranger([1, 9, 2, 3], {1: 0, 2: 1, 3: 4}, 12)
	verifier(p[9] == 2, "élément inséré : cachette libre juste après son prédécesseur (%d)" % p[9])
	var anciens := [{"id": 1, "cle": {"de": "cat", "vers": "le chat"}}, {"id": 2, "cle": {"de": "dgo", "vers": "le chien"}}]
	var trouves := ProgressionListes.associer(anciens, [{"de": "dog", "vers": "le chien"}, {"de": "cat", "vers": "la chatte"}], "langue")
	verifier(trouves[0]["id"] == 2 and trouves[1]["id"] == 1, "langue : même traduction, sinon même mot montré")


func test_reduction_des_images() -> void:
	var grande := Image.create(4000, 3000, false, Image.FORMAT_RGB8)
	var r := StockageListes.reduire(grande)
	verifier(r.get_width() == 1600 and r.get_height() == 1200, "4000 × 3000 → 1600 × 1200 (%d × %d)" % [r.get_width(), r.get_height()])
	var haute := StockageListes.reduire(Image.create(900, 2000, false, Image.FORMAT_RGB8))
	verifier(haute.get_width() == 720 and haute.get_height() == 1600, "portrait : plus grand côté 1600")
	var petite := StockageListes.reduire(Image.create(300, 200, false, Image.FORMAT_RGB8))
	verifier(petite.get_width() == 300 and petite.get_height() == 200, "petite image : pas agrandie")
	var transparente := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	transparente.fill(Color(0, 0, 0, 0))
	verifier(StockageListes.reduire(transparente).get_pixel(5, 5).is_equal_approx(Color.WHITE), "fond blanc sous la transparence")
	# Import : un PNG de 3200 px devient un JPEG de 1600 px dans user://listes/<maison>/images/.
	var listes := _sans_exemples()
	_image_test(3200, 1000, _dossier + "import/photo.png")
	var f := FileAccess.open(_dossier + "import/notes.txt", FileAccess.WRITE)
	f.store_string("pas une image, mais assez long")
	f.close()
	f = FileAccess.open(_dossier + "import/abime.jpg", FileAccess.WRITE)
	f.store_string("pas une image, mais assez long")
	f.close()
	verifier(Array(listes.images_a_importer()) == [_dossier + "import/abime.jpg", _dossier + "import/photo.png"], "images à importer : seulement les images (par l'extension)")
	var chemin: String = listes.importer_image(2, _dossier + "import/photo.png")
	verifier(chemin.begins_with(_dossier + "listes/2/images/") and chemin.ends_with(".jpg"), "rangée dans les images de la maison 2 : %s" % chemin)
	var octets := FileAccess.get_file_as_bytes(chemin)
	verifier(octets.size() > 2 and octets[0] == 0xFF and octets[1] == 0xD8, "en JPEG")
	var relue := Image.load_from_file(chemin)
	verifier(relue != null and relue.get_width() == 1600 and relue.get_height() == 500, "réduite à 1600 px")
	verifier(listes.importer_image(2, _dossier + "import/abime.jpg") == "", "fichier illisible : refusé")


func test_editeur_de_l_espace_parents() -> void:
	var principal: Node = await charger_principal()
	var espace: EspaceParents = principal.get_node("EspaceParents")
	var village: Village = principal.get_node("Village")
	# On travaille sur une maison libre de la vraie liste du jeu, puis on la remet comme avant.
	var n := 5
	var avant = Listes.liste_de_maison(n)
	espace.ouvrir()
	espace.afficher_panneau()
	espace.modifier_maison(n)
	var editeur := espace.editeur
	verifier(editeur.visible and not espace.panneau.visible, "l'éditeur s'ouvre")
	editeur.choisir_type("revision")
	editeur.champ_nom.text = "Le Moyen Âge"
	editeur.zone.text = "# Les châteaux forts\nIls protègent le seigneur.\n\nQui vit au château ? = le seigneur = le roi"
	editeur.verifier()
	verifier(editeur.bouton_enregistrer.disabled and editeur.etiquette_erreurs.text.contains("Ligne 4 : plusieurs « = »"),
			"texte en erreur : erreur affichée, « Enregistrer » grisé")
	verifier(not editeur.enregistrer(), "texte en erreur : non enregistrable")
	verifier(editeur.apercu_entete.text == "Aperçu : 0 question · 1 leçon", "aperçu : %s" % editeur.apercu_entete.text)
	editeur.zone.text = "# Les châteaux forts\nIls protègent le seigneur.\n\nQui vit au château ? = le seigneur"
	editeur.verifier()
	verifier(not editeur.bouton_enregistrer.disabled and editeur.etiquette_erreurs.text == "", "texte correct : « Enregistrer » possible")
	# Une image depuis le dossier d'import, sur la leçon (bloc 0).
	_image_test(64, 48, ProjectSettings.globalize_path(Listes.dossier_import).path_join("test_editeur_%d.png" % Time.get_ticks_usec()))
	editeur.choisir_image(0)
	verifier(editeur.selecteur.visible and editeur.grille_images.get_child_count() >= 1, "sélecteur d'images avec vignettes")
	var source: String = Array(Listes.images_a_importer()).filter(func(c: String) -> bool: return c.get_file().begins_with("test_editeur_"))[0]
	verifier(editeur.image_choisie(source), "image choisie")
	verifier(editeur.zone.text.contains("Ils protègent le seigneur.\n[📷 1]"), "marqueur [📷 1] ajouté à la leçon")
	verifier(editeur.enregistrer(), "enregistrée")
	DirAccess.remove_absolute(source)
	var l = Listes.liste_de_maison(n)
	verifier(l != null and l["nom"] == "Le Moyen Âge" and l["items"].size() == 2 and l["images"].has(1), "la maison %d a sa liste, avec l'image" % n)
	verifier(village.maison(n).etiquette_nom.text == "Le Moyen Âge" and not village.maison(n).est_bientot(), "le village affiche la liste")
	verifier(espace.panneau.visible, "retour au panneau")
	# Suppression avec confirmation.
	espace.modifier_maison(n)
	editeur.supprimer()
	verifier(Listes.liste_de_maison(n) != null, "premier appui : rien n'est supprimé")
	editeur.supprimer()
	verifier(Listes.liste_de_maison(n) == null and village.maison(n).est_bientot(), "second appui : supprimée, la maison redevient « bientôt »")
	if avant != null:
		Listes.enregistrer_liste(n, avant)
	# Langue : ⇄ échange les langues et les lignes.
	espace.modifier_maison(4)
	editeur.choisir_type("langue")
	editeur.zone.text = "cat = le chat"
	editeur.echanger_langues()
	verifier(editeur.langue_de == "en" and editeur.langue_vers == "fr" and editeur.zone.text == "le chat = cat", "⇄ : langues et lignes échangées")
	editeur.copier_consigne()
	verifier(editeur.etiquette_message.text == "Consigne copiée ! Colle-la dans ton IA", "consigne copiée, sans emoji (%s)" % editeur.etiquette_message.text)
	editeur.annuler_edition()
	espace.fermer()
	verifier(not get_tree().paused, "fermé : le jeu repart")


func test_calcul_et_appui_long() -> void:
	var principal: Node = await charger_principal()
	var espace: EspaceParents = principal.get_node("EspaceParents")
	espace.ouvrir()
	verifier(get_tree().paused and espace.calcul.visible, "calcul affiché, jeu en pause")
	espace.question = Vector2i(7, 8)
	espace.taper("5")
	espace.taper("5")
	verifier(not espace.valider() and espace.calcul.visible and not espace.panneau.visible, "mauvaise réponse : nouvelle question")
	espace.question = Vector2i(7, 8)
	espace.saisie = ""
	espace.taper("5")
	espace.taper("6")
	verifier(espace.valider() and espace.panneau.visible, "7 × 8 = 56 : le panneau s'ouvre")
	verifier(espace.find_child("Maison1", true, false) is Button, "un bouton par maison")
	espace.fermer()
	verifier(not get_tree().paused and not espace.est_ouvert(), "fermé : le jeu repart")
	espace.bouton_secret.button_down.emit()
	espace._process(1.0)
	verifier(not espace.est_ouvert(), "1 s : pas encore")
	espace._process(1.1)
	verifier(espace.est_ouvert(), "2 s : l'espace s'ouvre")
	espace.fermer()
	espace.bouton_secret.button_down.emit()
	espace._process(1.5)
	espace.bouton_secret.button_up.emit()
	espace._process(1.0)
	verifier(not espace.est_ouvert(), "relâché avant 2 s : rien")
	# Le village affiche les listes avec leur pictogramme.
	var village: Village = principal.get_node("Village")
	for n in range(1, 6):
		var liste = Listes.liste_de_maison(n)
		var m := village.maison(n)
		verifier(m.est_bientot() == (liste == null), "maison %d : « bientôt » seulement sans liste" % n)
		if liste != null:
			verifier(m.etiquette_nom.text == liste["nom"] and m.picto.visible and m.picto.texture == Icones.texture(Icones.PAR_TYPE[liste["type"]]),
					"maison %d : nom et pictogramme de la liste" % n)
	var m1 := village.maison(1)
	m1.afficher_liste("Une liste au nom vraiment très très long pour un panneau", "mots")
	verifier(m1.etiquette_nom.font_size < MaisonExterieure.TAILLE_NOM, "nom long : plus petit")
	village.appliquer_listes()
