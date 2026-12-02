extends "res://tests/cas_de_test.gd"
## Le mode « Apprendre » (étape 4, d'abord « Découvrir ») : une partie automatique dans la maison 1 (Les volcans) trouve
## les 12 éléments (rayon, bouton « Regarder » et appel direct), vérifie que le monde est vraiment
## figé pendant chaque carte, la reprise, le compteur, les 3 étoiles données une seule fois, le sac,
## l'objet stable de chaque élément ; les cartes de chaque type ; les tableaux ; la Sauvegarde.
## Chaque test a son dossier sous user://tests_decouvrir/ : les vraies listes et la vraie sauvegarde
## ne sont pas touchées (les autoloads Listes et Sauvegarde y sont redirigés, puis remis).

var _dossier := ""


## Une sonde mise dans le monde : compte les pas de physique (elle se fige avec lui).
class Sonde:
	extends Node
	var pas := 0

	func _physics_process(_delta: float) -> void:
		pas += 1


func _init() -> void:
	_dossier = "user://tests_decouvrir/%d_%d/" % [Time.get_ticks_usec(), randi()]


func _rediriger() -> void:
	Listes.racine_listes = _dossier + "listes/"
	Listes.fichier_progression = _dossier + "progression.json"
	Listes.dossier_import = _dossier + "import/"
	# La Sauvegarde d'abord : Listes y range sa progression (et se relance quand elle est relue).
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")
	Listes.demarrer()


func _remettre() -> void:
	get_tree().paused = false
	Listes.racine_listes = "user://listes/"
	Listes.fichier_progression = ProgressionListes.CHEMIN_DEFAUT
	Listes.dossier_import = Listes.DOSSIER_IMPORT
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
	Listes.demarrer()


## Attend `n` images (de physique et d'affichage : plusieurs pas de physique peuvent tenir dans
## une seule image quand la machine est lente, et les boutons se mettent à jour à l'affichage).
func _attendre(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _sac_total() -> int:
	var total := 0
	for objet in Sauvegarde.donnees["sac"]:
		total += int(Sauvegarde.donnees["sac"][objet])
	return total


## Une carte est ouverte : le monde doit être figé (la joueuse ne bouge pas malgré le joystick
## simulé, la physique du monde ne tourne pas, joystick masqué), puis repartir à la fermeture.
func _verifier_figee(principal: Node, nom: String, verifier_reprise := false) -> void:
	var joueuse: Joueuse = principal.joueuse
	var sonde: Sonde = principal.interieur.get_node("Sonde")
	verifier(get_tree().paused, "%s : le monde est en pause" % nom)
	verifier(not principal.joystick.visible, "%s : le joystick est masqué" % nom)
	verifier(principal.carte.est_ouverte(), "%s : la carte est ouverte" % nom)
	var avant := joueuse.global_position
	var pas_avant := sonde.pas
	joueuse.simulation = true
	joueuse.entree_simulee = Vector2(0, -1)
	await _attendre(6)
	verifier(joueuse.global_position.is_equal_approx(avant), "%s : la joueuse ne bouge pas (%s → %s)" % [nom, avant, joueuse.global_position])
	verifier(sonde.pas == pas_avant, "%s : _physics_process du monde ne tourne pas (%d pas)" % [nom, sonde.pas - pas_avant])
	principal.carte.fermer()
	if principal.carte.est_ouverte():
		return  # l'écran de fin s'est ouvert à la place : la reprise est vérifiée après
	verifier(not get_tree().paused, "%s : fermer la carte relance le monde" % nom)
	verifier(principal.joystick.visible, "%s : le joystick revient" % nom)
	if verifier_reprise:
		await _attendre(10)
		verifier(sonde.pas > pas_avant, "%s : la physique repart" % nom)
		verifier(not joueuse.global_position.is_equal_approx(avant), "%s : la joueuse marche de nouveau" % nom)
	joueuse.simulation = false
	joueuse.entree_simulee = Vector2.ZERO
	joueuse.global_position = avant
	joueuse.velocity = Vector3.ZERO


func test_partie_decouvrir_maison_1() -> void:
	_rediriger()
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	var joueuse: Joueuse = principal.joueuse
	(principal.camera as CameraSuivi).recentrage_auto = false
	# Devant la porte de la maison 1 : « Entrer » ouvre le choix.
	var maison: MaisonExterieure = principal.village.maison(1)
	joueuse.global_position = maison.point_devant(1.0) + Vector3(0, 0.05, 0)
	await _attendre(2)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Entrer", "devant la porte : « Entrer » (%s, %s, pause %s, porte %d, joueuse %s)" % [
			principal.bouton_action.visible, principal.bouton_action.text, get_tree().paused, principal.porte_proche(), joueuse.global_position])
	principal.bouton_action.pressed.emit()
	var choix: ChoixPorte = principal.choix_porte
	verifier(choix.est_ouvert() and get_tree().paused, "le choix s'ouvre, monde figé")
	verifier(not choix.bouton_decouvrir.disabled and not choix.bouton_rappel.disabled and not choix.bouton_coffre.disabled,
			"les trois façons de jouer sont ouvertes")
	verifier(not choix.bouton_revoir.visible, "rien à revoir : pas de « M'interroger sur ceux-là »")
	choix.bouton_decouvrir.pressed.emit()
	await _attendre(3)
	verifier(principal.maison_actuelle == 1 and not get_tree().paused, "dans la maison 1, le monde tourne")
	var d: Decouvrir = principal.decouvrir
	if not verifier(d != null, "mode Apprendre"):
		_remettre()
		return
	verifier(d.total() == 12 and d.cachettes.size() == 12, "12 éléments sur 12 cachettes (%d, %d)" % [d.total(), d.cachettes.size()])
	verifier(principal.compteur_vus.visible and principal.compteur_vus.text == "Vus 0/12", "compteur « Vus 0/12 » (%s)" % principal.compteur_vus.text)
	verifier(principal.consigne.visible and principal.consigne.text == "Choisis un objet et tape dessus pour voir ce qui y est rangé.", "consigne d'Apprendre")
	verifier(choix.bouton_decouvrir.text == "Apprendre" and choix.bouton_rappel.text == "Interrogation", "noms de l'app web : Apprendre, Interrogation")
	var objets_vus := {}
	for k in d.cachettes.size():
		verifier(d.scintille(k), "cachette %d : l'objet scintille" % k)
		verifier(not (d.cachettes[k]["coche"] as Sprite3D).visible, "cachette %d : pas de coche" % k)
		objets_vus[d.cachettes[k]["objet"]] = true
	verifier(objets_vus.size() == 12, "12 objets différents dans la pièce")
	var sonde := Sonde.new()
	sonde.name = "Sonde"
	principal.interieur.add_child(sonde)
	var faits := {}
	# 1. Toucher un objet (rayon depuis la caméra).
	var camera: Camera3D = principal.camera.camera
	var par_rayon := -1
	for k in d.cachettes.size():
		var centre: Vector3 = d.cachettes[k]["centre"]
		if camera.is_position_in_frustum(centre):
			var ecran := camera.unproject_position(centre)
			if principal.toucher_ecran(ecran):
				par_rayon = k
				break
	if verifier(par_rayon >= 0 and principal.carte.est_ouverte(), "toucher un objet ouvre sa carte"):
		faits[par_rayon] = true
		await _verifier_figee(principal, "carte touchée", true)
	verifier(principal.compteur_vus.text == "Vus 1/12", "compteur « Vus 1/12 » (%s)" % principal.compteur_vus.text)
	# 2. S'approcher d'un objet : « Regarder ».
	var k_bouton := (par_rayon + 1) % 12
	var c: Dictionary = d.cachettes[k_bouton]
	var vers_centre := Vector3(-c["centre"].x, 0, -c["centre"].z).normalized()
	joueuse.global_position = Vector3(c["centre"].x, 0.05, c["centre"].z) + vers_centre * 0.4
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Regarder", "près d'un objet : « Regarder » (%s)" % principal.bouton_action.text)
	var cible: Dictionary = principal._cible
	principal.bouton_action.pressed.emit()
	if verifier(principal.carte.est_ouverte(), "« Regarder » ouvre la carte"):
		faits[int(cible["valeur"])] = true
		await _verifier_figee(principal, "carte du bouton")
	joueuse.global_position = principal.interieur.point_entree
	# 3. Les autres, par appel direct.
	for k in d.cachettes.size():
		if faits.has(k):
			continue
		var avant_sac := _sac_total()
		principal.regarder_cachette(k)
		faits[k] = true
		verifier(_sac_total() == avant_sac + 1, "cachette %d : l'objet trouvé va dans le sac" % k)
		verifier(not d.scintille(k) and (d.cachettes[k]["coche"] as Sprite3D).visible, "cachette %d : coche verte, plus de scintillement" % k)
		if faits.size() < 12:
			verifier(Sauvegarde.etoiles() == 0, "pas d'étoiles avant la fin")
		await _verifier_figee(principal, "carte %d" % k)
		if faits.size() < 12:
			verifier(principal.compteur_vus.text == "Vus %d/12" % faits.size(), "compteur « Vus %d/12 » (%s)" % [faits.size(), principal.compteur_vus.text])
	# Fin : l'écran « Bravo ! », +3 étoiles.
	verifier(principal.carte.est_ouverte() and principal.carte.type_carte == "bravo", "tout vu : l'écran de fin s'ouvre")
	verifier(get_tree().paused, "écran de fin : le monde est figé")
	verifier(Sauvegarde.etoiles() == Reglages.ETOILES_APPRENTISSAGE, "+3 étoiles (%d)" % Sauvegarde.etoiles())
	verifier(principal.carte.textes.has("Tu as vu 12 objets et ce qui y est rangé."), "« Tu as vu 12 objets »")
	principal.carte.fermer()
	verifier(not get_tree().paused and not principal.carte.est_ouverte(), "après la fin, on se promène de nouveau")
	verifier(principal.compteur_vus.text == "Vus 12/12", "compteur « Vus 12/12 »")
	verifier(_sac_total() == 12, "12 objets dans le sac (%d)" % _sac_total())
	for objet in objets_vus:
		verifier(Sauvegarde.quantite(objet) == 1, "le sac a « %s »" % objet)
	# Revoir un objet : ni étoiles ni objet de plus.
	principal.regarder_cachette(3)
	verifier(principal.carte.est_ouverte() and principal.carte.type_carte != "bravo", "on peut revoir un objet")
	principal.carte.fermer()
	verifier(not principal.carte.est_ouverte() and Sauvegarde.etoiles() == 3, "les étoiles ne sont données qu'une fois")
	verifier(_sac_total() == 12, "revoir ne remplit pas le sac")
	# Sortir, puis revenir : mêmes objets, nouvelle visite, rien de plus dans le sac.
	var objets_avant: Array[String] = d.objets.duplicate()
	await principal.sortir()
	await principal.entrer(1, "decouvrir")
	d = principal.decouvrir
	verifier(d.objets == objets_avant, "même élément, même objet d'une visite à l'autre")
	verifier(principal.compteur_vus.text == "Vus 0/12", "nouvelle visite : « Vus 0/12 »")
	principal.regarder_cachette(0)
	principal.carte.fermer()
	verifier(_sac_total() == 12 and Sauvegarde.etoiles() == 3, "déjà trouvé : rien de plus dans le sac")
	await principal.sortir()
	_remettre()


func test_pas_de_choix_sans_liste() -> void:
	_rediriger()
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	principal.demander_entree(4)
	await _attendre(3)
	verifier(not principal.choix_porte.est_ouvert() and principal.maison_actuelle == 4, "maison 4 sans liste : on entre directement")
	verifier(principal.decouvrir == null and not principal.compteur_vus.visible, "pas d'objets à trouver, pas de compteur")
	await principal.sortir()
	# « Pas maintenant » : on reste dehors, le monde repart.
	principal.demander_entree(3)
	verifier(principal.choix_porte.est_ouvert(), "maison 3 : le choix s'ouvre")
	principal.choix_porte.bouton_annuler.pressed.emit()
	await _attendre(2)
	verifier(principal.maison_actuelle == 0 and not get_tree().paused, "« Pas maintenant » : dehors, monde relancé")
	_remettre()


func test_rangement_et_objets_stables_apres_modification() -> void:
	_rediriger()
	var avant: Dictionary = Listes.liste_de_maison(1)
	var piece := Interieur.creer(1)
	add_child(piece)
	var d1 := Decouvrir.creer(piece, 1, avant)
	var par_cle := {}
	for i in avant["items"].size():
		par_cle[JSON.stringify(avant["elements"][i]["cle"])] = [avant["elements"][i]["id"], avant["elements"][i]["cachette"], d1.objets[i]]
	d1.free()
	# On corrige une réponse (même question : même élément), on retire une question, on en ajoute une.
	var texte: String = avant["texte"]
	texte = texte.replace("= la cheminée", "= la cheminée du volcan")
	texte = texte.replace("Une éruption où la lave coule est… = effusive\n", "")
	texte += "\nQue porte le vent après une éruption explosive ? = des cendres"
	var erreurs: Array = Listes.enregistrer_liste(1, {"nom": avant["nom"], "type": "revision", "texte": texte, "images": avant["images"]})
	verifier(erreurs.is_empty(), "liste modifiée enregistrée (%s)" % [erreurs])
	var apres: Dictionary = Listes.liste_de_maison(1)
	verifier(apres["items"].size() == 12, "toujours 12 éléments")
	var d2 := Decouvrir.creer(piece, 1, apres)
	var gardes := 0
	var objets := {}
	for i in apres["items"].size():
		var it: Dictionary = apres["items"][i]
		var e: Dictionary = apres["elements"][i]
		objets[d2.objets[i]] = true
		for cle in par_cle:
			var ancien: Array = par_cle[cle]
			if int(ancien[0]) == int(e["id"]):
				gardes += 1
				verifier(int(ancien[1]) == int(e["cachette"]), "« %s » garde sa cachette" % it.get("q", it.get("titre", "")))
				verifier(ancien[2] == d2.objets[i], "« %s » garde son objet" % it.get("q", it.get("titre", "")))
	verifier(gardes == 11, "11 éléments retrouvés (%d)" % gardes)
	verifier(objets.size() == 12, "le nouvel élément reçoit un objet que personne n'a dans la maison")
	var corrige: int = apres["items"].map(func(it: Dictionary) -> String: return str(it.get("a", ""))).find("la cheminée du volcan")
	verifier(corrige >= 0, "la réponse corrigée est là")
	d2.free()
	piece.free()
	# Sauvegarde relue : l'objet de chaque élément est le même après un « redémarrage ».
	var objets_sauves: Dictionary = Sauvegarde.donnees["objets"]["1"].duplicate()
	Sauvegarde.charger()
	verifier(Sauvegarde.donnees["objets"]["1"] == objets_sauves, "objets relus après redémarrage")
	_remettre()


func test_cartes_de_chaque_type() -> void:
	_rediriger()
	var carte := CarteDecouverte.new()
	add_child(carte)
	var fermetures := [0]
	carte.fermee.connect(func() -> void: fermetures[0] += 1)
	# Révision (maison 1) : questions et leçons.
	var volcans: Dictionary = Listes.liste_de_maison(1)
	for i in volcans["items"].size():
		var it: Dictionary = volcans["items"][i]
		carte.ouvrir_element(volcans, i, "sur le lit")
		verifier(carte.est_ouverte(), "élément %d : carte ouverte" % i)
		if it.get("kind") == "lecon":
			verifier(carte.type_carte == "lecon" and carte.textes.has(it["titre"]), "leçon « %s » : titre" % it["titre"])
			for p in str(it["texte"]).split("\n", false):
				verifier(carte.textes.has(p), "leçon : paragraphe « %s »" % p)
			if it.get("image") != null:
				var image := carte.find_child("ImageLecon", true, false) as TextureRect
				verifier(image != null and image.texture != null, "leçon : l'image est montrée")
				carte.zoomer_image_lecon()
				verifier(carte.vue_image.visible and not carte.image_agrandie, "un appui : l'image en grand")
				carte.basculer_zoom()
				verifier(carte.image_agrandie and carte.image_grande.zoom > 2.0, "un autre : agrandie")
				carte.fermer_vue_image()
				verifier(carte.est_ouverte() and not carte.vue_image.visible, "fermer l'image laisse la carte")
		else:
			verifier(carte.type_carte == "question" and carte.textes.has(it["q"]) and carte.textes.has("Réponse") and carte.textes.has(it["a"]),
					"question « %s » : question, « Réponse », réponse" % it["q"])
		carte.bouton_ecouter.pressed.emit()
		carte.bouton_fermer.pressed.emit()
	verifier(fermetures[0] == volcans["items"].size(), "chaque carte se ferme par « J'ai vu »")
	# Mots (maison 2) : animation des lettres.
	var mots: Dictionary = Listes.liste_de_maison(2)
	carte.ouvrir_element(mots, 9, "sur le frigo")
	verifier(carte.type_carte == "mot" and carte.animation != null and carte.animation.mot == "aujourd'hui", "carte du mot « aujourd'hui »")
	verifier(Voix.journal.back() == {"texte": "aujourd'hui", "langue": "fr-FR"}, "la voix lit d'abord le mot")
	verifier(carte.animation.lettres_actives() == 0 and not carte.animation.en_cours, "avant la voix, aucune lettre animée")
	await get_tree().create_timer(0.7).timeout
	verifier(carte.animation.en_cours, "après la voix (ici sans voix : 0,5 s), les lettres s'animent")
	var v := carte.animation.vitesse
	carte.animation.avancer(v * 2.0)
	verifier(carte.animation.lettres_actives() == 3, "toutes les %.1f s, une lettre de plus (%d)" % [v, carte.animation.lettres_actives()])
	verifier_proche(AnimationMot.echelle(0.15), 1.7, 0.05, "la lettre grandit avec un rebond")
	verifier_proche(AnimationMot.echelle(1.0), 1.6, 0.001, "puis reste agrandie (×1,6)")
	verifier(AnimationMot.couleur_lettre(1.0).is_equal_approx(StyleJeu.ROSE_VIF), "en rose vif")
	carte.appliquer_vitesse(0.8)
	verifier_proche(float(Sauvegarde.reglage("vitesse_lettres", 0)), 0.8, 0.001, "la vitesse est mémorisée")
	verifier_proche(carte.animation.vitesse, 0.8, 0.001, "et appliquée")
	carte.fermer()
	carte.ouvrir_element(mots, 0)
	verifier_proche(carte.animation.vitesse, 0.8, 0.001, "carte suivante : vitesse retrouvée")
	verifier_proche(carte.curseur.value, 0.8, 0.001, "curseur à 0,8")
	carte.fermer()
	# Langue (maison 3) : le mot montré dans sa langue, puis la traduction dans la langue à écrire.
	var langue: Dictionary = Listes.liste_de_maison(3)
	carte.ouvrir_element(langue, 0)
	verifier(carte.type_carte == "langue" and carte.textes.has("cat") and carte.textes.has("en français :") and carte.animation.mot == "le chat",
			"langue : « cat », « en français : », « le chat » animé")
	verifier(Voix.journal.back() == {"texte": "cat", "langue": "en-GB"}, "« cat » est dit en anglais")
	await get_tree().create_timer(0.7).timeout
	verifier(Voix.journal.back() == {"texte": "le chat", "langue": "fr-FR"}, "puis « le chat » en français")
	await get_tree().create_timer(0.7).timeout
	verifier(carte.animation.en_cours, "puis la traduction s'anime")
	carte.fermer()
	# Tableau : l'image en grand, zoomable, avec le titre ; « Fermer » ferme la carte.
	var texture := Listes.charger_image(volcans["images"][1])
	var avant: int = fermetures[0]
	carte.ouvrir_tableau(texture, "Qu'est-ce qu'un volcan ?")
	verifier(carte.type_carte == "tableau" and carte.vue_image.visible and carte.image_grande.texture == texture, "tableau en grand")
	carte.basculer_zoom()
	verifier(carte.image_agrandie, "tableau : zoom d'un appui")
	carte.fermer_vue_image()
	verifier(not carte.est_ouverte() and fermetures[0] == avant + 1, "tableau : « Fermer » ferme la carte")
	# Fin.
	carte.ouvrir_bravo(12, 3, 15)
	verifier(carte.type_carte == "bravo" and carte.textes.has("Bravo !") and carte.textes.has("+3 étoiles"), "écran de fin")
	carte.fermer()
	_remettre()


func test_tableaux() -> void:
	_rediriger()
	# Les places des tableaux : 6 par pièce, sur les murs, ni sur une fenêtre, ni sur la porte, ni
	# derrière un meuble haut, et on peut s'en approcher à pied.
	for n in range(1, 6):
		var piece := Interieur.creer(n)
		add_child(piece)
		verifier(piece.emplacements_tableaux.size() == 6, "maison %d : 6 places de tableaux" % n)
		var demi := Vector2(piece.taille.x, piece.taille.z) * 0.5
		var grille := GrilleNavigation.new(Rect2(-demi, demi * 2.0), piece.obstacles, 0.28, 0.25)
		var entree := Vector2(piece.point_entree.x, piece.point_entree.z)
		for i in piece.emplacements_tableaux.size():
			var e: Dictionary = piece.emplacements_tableaux[i]
			var nom := "maison %d, tableau %d (%s %.1f)" % [n, i, e["mur"], e["decalage"]]
			var long := piece.taille.x * 0.5 if e["mur"] in ["nord", "sud"] else piece.taille.z * 0.5
			verifier(absf(e["decalage"]) + Decouvrir.TABLEAU_MAX.x * 0.5 <= long - 0.15, "%s : sur le mur, loin du coin" % nom)
			for f: Dictionary in piece.fenetres:
				if f["mur"] == e["mur"]:
					verifier(absf(f["decalage"] - e["decalage"]) >= 0.62 + Decouvrir.TABLEAU_MAX.x * 0.5 + 0.05, "%s : pas sur une fenêtre" % nom)
			if e["mur"] == "sud":
				verifier(absf(e["decalage"]) >= 0.62 + Decouvrir.TABLEAU_MAX.x * 0.5 + 0.05, "%s : pas sur la porte" % nom)
			for j in i:
				var autre: Dictionary = piece.emplacements_tableaux[j]
				if autre["mur"] == e["mur"]:
					verifier(absf(autre["decalage"] - e["decalage"]) >= Decouvrir.TABLEAU_MAX.x + 0.1, "%s : ne touche pas un autre tableau" % nom)
			var base: Basis = e["base"]
			var bas := float(e["hauteur"]) - Decouvrir.TABLEAU_MAX.y * 0.5
			var zone := AABB(e["position"] + base * Vector3(-Decouvrir.TABLEAU_MAX.x * 0.5, -Decouvrir.TABLEAU_MAX.y * 0.5, 0), Vector3.ZERO)
			zone = zone.expand(e["position"] + base * Vector3(Decouvrir.TABLEAU_MAX.x * 0.5, Decouvrir.TABLEAU_MAX.y * 0.5, 0.6))
			for m in piece.meubles:
				var b: AABB = m["boite"]
				if b.end.y > bas:
					verifier(not zone.intersects(b), "%s : pas derrière le meuble haut %s" % [nom, m["id"]])
			var p: Vector3 = e["position"]
			verifier(_atteignable(grille, entree, Vector2(p.x, p.z), 1.3), "%s : on peut s'en approcher" % nom)
		piece.free()
	# Maison 1 : un tableau par image de leçon, près de la cachette de sa leçon.
	var volcans: Dictionary = Listes.liste_de_maison(1)
	var piece := Interieur.creer(1)
	add_child(piece)
	var d := Decouvrir.creer(piece, 1, volcans)
	piece.add_child(d)
	var images := 0
	for it: Dictionary in volcans["items"]:
		if it.get("kind") == "lecon" and it.get("image") != null:
			images += 1
	verifier(images >= 1 and d.tableaux.size() == images, "un tableau par image de leçon (%d / %d)" % [d.tableaux.size(), images])
	for t in d.tableaux:
		verifier(t["texture"] != null and (t["texture"] as Texture2D).get_width() <= 1024, "tableau : image chargée, 1024 px au plus")
		verifier(t["titre"] == volcans["items"][t["element"]]["titre"], "tableau : titre de sa leçon")
		var pres_de := d._position_element(t["element"])
		for e in piece.emplacements_tableaux:
			verifier((t["position"] as Vector3).distance_to(pres_de) <= (e["position"] as Vector3).distance_to(pres_de) + 0.001,
					"tableau : la place la plus proche de sa leçon")
		verifier(d.tableau_proche(t["position"]) >= 0, "tableau : « Regarder le tableau » quand on est devant")
	var demo := Decouvrir.creer(piece, 1, volcans, true)
	verifier(demo.tableaux.size() == 6, "démonstration : 6 tableaux")
	var places := {}
	for t in demo.tableaux:
		places[t["place"]] = true
	verifier(places.size() == 6, "6 places différentes")
	demo.free()
	piece.free()
	_remettre()


## Vrai si une case libre à moins de `portee` (à plat) de `cible` est reliée à `depart`.
func _atteignable(grille: GrilleNavigation, depart: Vector2, cible: Vector2, portee: float) -> bool:
	var pas := grille.pas
	var n := int(ceil(portee / pas))
	var meilleures: Array[Vector2] = []
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := cible + Vector2(i, j) * pas
			if p.distance_to(cible) <= portee and grille.est_libre(p):
				meilleures.append(p)
	meilleures.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(cible) < b.distance_to(cible))
	for p in meilleures.slice(0, 6):
		if not grille.chemin(depart, p).is_empty():
			return true
	return false


func test_sauvegarde_relue_apres_redemarrage() -> void:
	var chemin := _dossier + "sauvegarde.json"
	var s: Node = load("res://scripts/autoload/sauvegarde.gd").new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(s.etoiles() == 0 and s.donnees["schema"] == s.SCHEMA, "sauvegarde neuve : schéma actuel, 0 étoile")
	s.ajouter_etoiles(3)
	s.ajouter_au_sac("cupcake")
	s.ajouter_au_sac("cupcake")
	verifier(s.marquer_vu(1, 7) and not s.marquer_vu(1, 7), "marquer_vu : vrai la première fois seulement")
	var objets: Dictionary = s.objets_de(2, [1, 2, 3], ObjetsATrouver.catalogue())
	s.regler("vitesse_lettres", 0.7)
	s.decouverte_finie(1)
	verifier(FileAccess.file_exists(chemin) and not FileAccess.file_exists(chemin + ".tmp"), "écrite de façon atomique")
	# « Redémarrage » : une nouvelle instance relit le fichier.
	var relue: Node = load("res://scripts/autoload/sauvegarde.gd").new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(chemin)
	verifier(relue.etoiles() == 3 and relue.quantite("cupcake") == 2, "étoiles et sac relus")
	verifier(relue.deja_vu(1, 7) and not relue.deja_vu(1, 8), "éléments vus relus")
	verifier(relue.objets_de(2, [1, 2, 3], ObjetsATrouver.catalogue()) == objets, "objets des éléments relus")
	verifier_proche(float(relue.reglage("vitesse_lettres", 0)), 0.7, 0.001, "réglage relu")
	verifier(int(relue.donnees["decouvertes"]["1"]) == 1, "visites terminées relues")
	verifier(relue.donnees == s.donnees, "tout est relu à l'identique")
	# Objets : stables, différents dans une maison tant que le catalogue suffit.
	var dans_la_maison := {}
	for id in objets:
		dans_la_maison[objets[id]] = true
	verifier(dans_la_maison.size() == 3, "3 éléments, 3 objets différents")
	# Un fichier abîmé ne fait pas planter : la copie .1 est reprise, l'abîmé est gardé à côté
	# (le détail est dans tests/test_sauvegarde.gd).
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string("{ abîmé")
	f.close()
	relue.charger()
	verifier(relue.etoiles() == 3 and relue.origine == "copie 1" and FileAccess.file_exists(chemin + ".illisible"),
			"fichier abîmé : copie .1 reprise, l'abîmé gardé (%d, %s)" % [relue.etoiles(), relue.origine])
	s.free()
	relue.free()


func test_voix_sans_systeme_de_voix() -> void:
	# Dans le conteneur, pas de voix : rien n'est dit, pas d'erreur, et la suite continue.
	verifier(not Voix.disponible, "pas de voix ici (Linux sans PALAIS_VOIX)")
	verifier(Voix.voix_pour("fr-FR") == "", "aucune voix française")
	var fini := [false]
	Voix.dire_suite([["un", "fr-FR"], ["two", "en-GB"]], func() -> void: fini[0] = true)
	await get_tree().create_timer(1.3).timeout
	verifier(fini[0], "la suite se termine quand même")
	verifier(Array(Voix.phrases("Un volcan. Il crache !\nLa lave… coule")) == ["Un volcan.", "Il crache !.", "La lave…", "coule"],
			"lecture phrase par phrase comme lire() (%s)" % [Voix.phrases("Un volcan. Il crache !\nLa lave… coule")])
