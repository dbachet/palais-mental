extends "res://tests/cas_de_test.gd"
## Retours iPad après l'étape 8 (suite) :
## 1. « Couper le son dans la langue de départ » : chaque liste de langue a le réglage « Dire aussi
##    le mot en <langue montrée> » (case de l'éditeur, vrai par défaut, gardé dans liste.json sans
##    rien casser des anciennes listes) ; décoché, la voix ne dit plus le mot montré (Apprendre,
##    Interrogation, coffre) mais dit toujours la traduction, et le texte reste affiché.
## 2. « Sur une chaise face au mur, en se levant, elle traverse le mur » : une chaise posée face à
##    chaque mur de Ma maison ; s'asseoir puis se lever (bouton, joystick, « Sauter ») : elle reste
##    dans la pièce, au sol, sans toucher de collision. Même chose pour le lit.
## Listes et Sauvegarde redirigées vers user://tests_retours_ipad/… ; voix inventées (Voix.simuler).

const VOIX := [
	{"id": "voix.fr.thomas", "name": "Thomas", "language": "fr-FR"},
	{"id": "voix.en.daniel", "name": "Daniel", "language": "en-GB"},
]

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_retours_ipad/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.set_process(false)
	Listes.racine_listes = _dossier + "listes/"
	Listes.fichier_progression = _dossier + "progression.json"
	Listes.dossier_import = _dossier + "import/"
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())
	Listes.demarrer()
	Voix.simuler(VOIX)


func _remettre() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Voix.arreter()
	Voix.simuler([])
	TempsJeu.set_process(true)
	Listes.racine_listes = "user://listes/"
	Listes.fichier_progression = ProgressionListes.CHEMIN_DEFAUT
	Listes.dossier_import = Listes.DOSSIER_IMPORT
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
	Listes.demarrer()


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


## Coupe (ou remet) la voix de la langue de départ de la liste de la maison `n`, comme l'éditeur.
func _regler_dire_langue_de(n: int, oui: bool) -> Dictionary:
	var l: Dictionary = Listes.liste_de_maison(n)
	var a_garder := {"nom": l["nom"], "type": l["type"], "langue_de": l["langue_de"], "langue_vers": l["langue_vers"],
			"texte": l["texte"], "images": l["images"], "origine": l["origine"], "dire_langue_de": oui}
	verifier(Listes.enregistrer_liste(n, a_garder).is_empty(), "liste de la maison %d enregistrée" % n)
	return Listes.liste_de_maison(n)


# ---------------------------------------------------------------------------------------
# 1. La voix de la langue de départ
# ---------------------------------------------------------------------------------------

func test_reglage_garde_avec_la_liste() -> void:
	var stockage := StockageListes.new(_dossier + "stockage/")
	var liste := {"nom": "Animaux", "type": "langue", "langue_de": "fr", "langue_vers": "en", "texte": "le chat = cat", "images": {}}
	verifier(stockage.ecrire(4, liste), "liste écrite sans le réglage")
	verifier(stockage.lire(4)["dire_langue_de"] == true, "sans réglage : la langue de départ est dite (comme avant)")
	liste["dire_langue_de"] = false
	stockage.ecrire(4, liste)
	verifier(stockage.lire(4)["dire_langue_de"] == false, "décoché : gardé dans liste.json")
	# Une liste écrite avant ce réglage (pas de clé) : rien ne change pour elle.
	var ancienne := {"nom": "Vieux", "type": "langue", "langue_de": "en", "langue_vers": "fr", "texte": "cat = le chat",
			"images": {}, "date": "2026-12-01T10:00:00", "origine": "parents"}
	DirAccess.make_dir_recursive_absolute(stockage.dossier_maison(5))
	var f := FileAccess.open(stockage.dossier_maison(5) + "liste.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(ancienne))
	f.close()
	verifier(stockage.lire(5)["dire_langue_de"] == true, "ancienne liste.json : la langue de départ reste dite")
	verifier(FormatLangue.dire_langue_de({}) and not FormatLangue.dire_langue_de({"dire_langue_de": false}), "FormatLangue.dire_langue_de()")
	# Par Listes : enregistré avec la liste, relu après un redémarrage.
	_rediriger()
	verifier(FormatLangue.dire_langue_de(Listes.liste_de_maison(3)), "liste d'exemple : la langue de départ est dite")
	var l := _regler_dire_langue_de(3, false)
	verifier(not FormatLangue.dire_langue_de(l) and l["items"].size() > 4, "maison 3 : réglage coupé, mots intacts")
	Listes.demarrer()
	verifier(not FormatLangue.dire_langue_de(Listes.liste_de_maison(3)), "relu après un redémarrage")
	_remettre()


func test_case_dans_l_editeur_de_liste() -> void:
	_rediriger()
	var principal: Node = await charger_principal()
	var espace: EspaceParents = principal.get_node("EspaceParents")
	espace.ouvrir()
	espace.afficher_panneau()
	espace.modifier_maison(3)
	await get_tree().process_frame
	var editeur: EditeurListe = espace.editeur
	var cases := editeur.case_dire_de
	verifier(cases.visible and cases.is_visible_in_tree(), "liste de langue : la case est montrée")
	verifier(cases.text == "Dire aussi le mot en anglais", "texte avec la langue montrée (%s)" % cases.text)
	verifier(cases.button_pressed, "cochée par défaut (comportement d'avant)")
	verifier(cases.size.y >= 56, "assez haute pour le doigt (%d px)" % cases.size.y)
	editeur.echanger_langues()
	verifier(cases.text == "Dire aussi le mot en français", "langues échangées : « en français » (%s)" % cases.text)
	editeur.echanger_langues()
	cases.button_pressed = false
	verifier(editeur.liste_saisie()["dire_langue_de"] == false, "décochée : dans la liste saisie")
	verifier(editeur.enregistrer(), "enregistrée")
	verifier(not FormatLangue.dire_langue_de(Listes.liste_de_maison(3)), "le réglage est gardé avec la liste")
	espace.ouvrir()
	espace.afficher_panneau()
	espace.modifier_maison(3)
	await get_tree().process_frame
	verifier(not editeur.case_dire_de.button_pressed, "rouverte : la case est décochée")
	editeur.choisir_type("mots")
	verifier(not editeur.case_dire_de.visible, "liste de mots : pas de case")
	editeur.annuler_edition()
	espace.modifier_maison(1)
	await get_tree().process_frame
	verifier(not editeur.case_dire_de.visible and editeur.liste_saisie()["dire_langue_de"] == true, "révision : pas de case")
	editeur.annuler_edition()
	principal.free()
	_remettre()


func test_voix_sans_la_langue_de_depart() -> void:
	_rediriger()
	# Apprendre : réglage par défaut, le mot montré puis la traduction ; coupé, la traduction seule.
	var carte := CarteDecouverte.new()
	add_child(carte)
	var l: Dictionary = Listes.liste_de_maison(3)
	Voix.journal.clear()
	carte.ouvrir_element(l, 0)
	await _attendre(0.2)
	verifier(Voix.journal.size() == 2 and Voix.journal[0] == {"texte": "cat", "langue": "en-GB"}, "par défaut : « cat » dit en anglais (%s)" % [Voix.journal])
	carte.fermer()
	l = _regler_dire_langue_de(3, false)
	Voix.journal.clear()
	carte.ouvrir_element(l, 0)
	verifier(carte.textes.has("cat") and carte.textes.has("en français :"), "le mot montré reste affiché")
	await _attendre(0.2)
	verifier(Voix.journal == [{"texte": "le chat", "langue": "fr-FR"}], "coupé : seule la traduction est dite (%s)" % [Voix.journal])
	await _attendre(0.3)
	verifier(carte.animation.en_cours, "puis la traduction s'anime")
	Voix.journal.clear()
	carte.bouton_ecouter.pressed.emit()
	verifier(Voix.journal == [{"texte": "le chat", "langue": "fr-FR"}], "« Écouter » : la traduction seule (%s)" % [Voix.journal])
	carte.fermer()
	carte.free()
	# Interrogation (dictée) : le mot montré n'est pas dit, « Réécouter » est caché ; le mot juste
	# après une erreur est dit dans la langue apprise.
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	var rappel: CarteRappel = principal.carte_rappel
	var alea := RandomNumberGenerator.new()
	alea.seed = 3
	var it: Dictionary = l["items"][1]
	var motif := ReglesRappel.motif_mot(str(it["vers"]), 0, 10, alea)
	Voix.journal.clear()
	rappel.ouvrir_rappel(l, 1, "sur le lit", 0, motif)
	verifier(rappel.en_dictee and rappel.textes.has(it["de"]), "dictée : le mot montré est affiché")
	await _attendre(0.2)
	verifier(Voix.journal.is_empty(), "dictée : le mot de départ n'est pas dit (%s)" % [Voix.journal])
	verifier(not rappel.bouton_ecouter.visible, "« Réécouter » caché (rien à réécouter)")
	rappel.taper("xx")
	rappel.valider()
	verifier(not rappel.juste and Voix.journal.back() == {"texte": it["vers"], "langue": "fr-FR"},
			"faux : le mot juste est dit en français (%s)" % [Voix.journal])
	verifier(not Voix.journal.any(func(e: Dictionary) -> bool: return e["langue"] == "en-GB"), "jamais d'anglais")
	verifier(rappel.bouton_ecouter.visible, "puis on peut réécouter le mot juste")
	rappel.fermer()
	# Réglage par défaut : la dictée dit le mot de départ (comme avant).
	var l2 := _regler_dire_langue_de(3, true)
	Voix.journal.clear()
	rappel.ouvrir_rappel(l2, 1, "sur le lit", 0, motif)
	verifier(Voix.journal == [{"texte": it["de"], "langue": "en-GB"}] and rappel.bouton_ecouter.visible, "par défaut : le mot de départ est dit")
	rappel.fermer()
	# Le coffre (QCM) : la question n'est pas lue si la langue de départ est coupée.
	l = _regler_dire_langue_de(3, false)
	var jeu: JeuCoffre = principal.jeu_coffre
	jeu.ouvrir(3, l)
	jeu.commencer("qcm", 4)
	verifier(jeu.ecran == "qcm" and not jeu.bouton_ecouter.visible, "QCM : pas de « Écouter » pour la question")
	Voix.journal.clear()
	jeu.ecouter()
	verifier(Voix.journal.is_empty(), "QCM : la question n'est pas dite")
	jeu.fermer()
	jeu.ouvrir(3, _regler_dire_langue_de(3, true))
	jeu.commencer("qcm", 4)
	verifier(jeu.bouton_ecouter.visible, "QCM par défaut : « Écouter »")
	jeu.ecouter()
	verifier(Voix.journal.back()["langue"] == "en-GB", "QCM par défaut : la question est dite en anglais")
	jeu.fermer()
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# 2. Se lever d'une chaise face au mur, ou du lit
# ---------------------------------------------------------------------------------------

## Ma maison, sans rien de posé.
func _ma_maison() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	return principal


## La case libre la plus proche du mur `normale` (direction vers le mur, repère de la pièce).
func _case_contre_le_mur(m: MaMaison, normale: Vector3) -> Vector2i:
	var demi := Vector3(m.interieur.taille.x, 0, m.interieur.taille.z) * 0.5
	var meilleure := Vector2i(-1, -1)
	var ecart_min := INF
	for c in m.cases_utilisables(0):
		if not m.case_libre(c):
			continue
		var p := m.centre_case(c)
		var ecart := absf(demi.dot(normale.abs())) - p.dot(normale)
		# Pas dans un coin : bien en face du mur.
		var travers := absf(p.dot(Vector3(normale.z, 0, -normale.x)))
		ecart += travers * 0.05
		if ecart < ecart_min:
			ecart_min = ecart
			meilleure = c
	return meilleure


## Dans la pièce, à plat (à quelques millimètres près, elle peut être juste sous y = 0).
func _dans_la_piece(interieur: Interieur, local: Vector3, marge: float) -> bool:
	return interieur.dans_la_piece(Vector3(local.x, maxf(local.y, 0.0), local.z), marge)


## Vrai si la capsule de la joueuse, là où elle est, ne touche ni mur ni meuble.
func _sans_chevauchement(joueuse: Joueuse) -> bool:
	var forme := joueuse.get_node("Forme") as CollisionShape3D
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = forme.shape
	requete.collision_mask = joueuse.collision_mask
	requete.exclude = [joueuse.get_rid()]
	requete.transform = forme.global_transform.translated(Vector3(0, 0.03, 0))
	return joueuse.get_world_3d().direct_space_state.intersect_shape(requete, 1).is_empty()


## Vérifie qu'elle est debout dans la pièce, au sol, sans chevaucher de collision, puis qu'elle
## marche vers le mur sans le traverser.
func _verifier_debout(principal: Node, nom: String, vers_mur: Vector3) -> void:
	var joueuse: Joueuse = principal.joueuse
	var interieur: Interieur = principal.interieur
	verifier(not joueuse.occupee and principal.actions_maison.action == "", "%s : debout et libre" % nom)
	var local := interieur.to_local(joueuse.global_position)
	verifier(_dans_la_piece(interieur, local, 0.2), "%s : dans la pièce (%s)" % [nom, local])
	verifier(_sans_chevauchement(joueuse), "%s : ne touche ni mur ni meuble (%s)" % [nom, local])
	await simuler(joueuse, 0.5)
	local = interieur.to_local(joueuse.global_position)
	verifier(joueuse.is_on_floor() and absf(local.y) < 0.06, "%s : au sol (y = %.3f)" % [nom, local.y])
	verifier(_dans_la_piece(interieur, local, 0.2), "%s : toujours dans la pièce après un instant (%s)" % [nom, local])
	# Elle marche droit vers le mur : il l'arrête.
	(principal.camera as CameraSuivi).recentrage_auto = false
	var vers_mur_monde := (interieur.global_basis * vers_mur).normalized()
	var entree := Vector2.ZERO
	for e: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if CameraSuivi.direction_depuis_lacet(e, joueuse.lacet_camera()).dot(vers_mur_monde) > \
				CameraSuivi.direction_depuis_lacet(entree, joueuse.lacet_camera()).dot(vers_mur_monde):
			entree = e
	joueuse.simulation = true
	joueuse.entree_simulee = entree
	await simuler(joueuse, 1.5)
	joueuse.entree_simulee = Vector2.ZERO
	joueuse.simulation = false
	local = interieur.to_local(joueuse.global_position)
	verifier(_dans_la_piece(interieur, local, 0.15) and local.y > -0.1, "%s : le mur l'arrête (%s)" % [nom, local])


func test_se_lever_d_une_chaise_face_au_mur() -> void:
	var murs := {"bouton": Vector3.BACK, "joystick": Vector3.RIGHT, "saut": Vector3.LEFT, "bouton (mur du fond)": Vector3.FORWARD}
	for comment: String in murs:
		_rediriger()
		Engine.time_scale = 2.0
		var principal: Node = await _ma_maison()
		var m: MaMaison = principal.ma_maison
		var normale: Vector3 = murs[comment]
		var c := _case_contre_le_mur(m, normale)
		if not verifier(c.x >= 0, "%s : une case libre contre le mur" % comment):
			principal.free()
			_remettre()
			continue
		# Le quart de tour qui tourne la chaise face au mur (son devant vers le mur).
		var meilleur := 0
		for a in 4:
			var t := m.transformation("offert:chairCushion", c, a)
			if t.basis.z.normalized().dot(normale) > m.transformation("offert:chairCushion", c, meilleur).basis.z.normalized().dot(normale):
				meilleur = a
		verifier(m.poser("offert:chairCushion", c, meilleur), "%s : chaise posée face au mur en %s" % [comment, c])
		var actions: ActionsMaison = principal.actions_maison
		var k := -1
		for i in actions.elements.size():
			if str(actions.elements[i]["id"]).begins_with("offert:chairCushion"):
				k = i
		if not verifier(k >= 0 and (actions.elements[k]["devant"] as Vector3).dot(normale) > 0.9, "%s : la chaise regarde le mur" % comment):
			principal.free()
			_remettre()
			continue
		var b: AABB = actions.elements[k]["boite"]
		var demi := Vector3(principal.interieur.taille.x, 0, principal.interieur.taille.z) * 0.5
		var jusqu_au_mur := absf(demi.dot(normale.abs())) - b.get_center().dot(normale)
		verifier(jusqu_au_mur < 1.0, "%s : la chaise est contre le mur (%.2f m)" % [comment, jusqu_au_mur])
		# L'ancienne place pour se lever (devant le siège, à 0,63 m) serait dans le mur ou derrière.
		verifier(jusqu_au_mur < ActionsMaison.ASSISE["recul"] + 0.4 + 0.25, "%s : devant le siège, pas de place (%.2f m)" % [comment, jusqu_au_mur])
		# Elle s'approche (du côté de la pièce) et s'assied.
		var joueuse: Joueuse = principal.joueuse
		joueuse.global_position = actions.to_global(Vector3(b.get_center().x, 0.02, b.get_center().z) - normale * 1.1)
		joueuse.reset_physics_interpolation()
		await get_tree().physics_frame
		verifier(actions.utiliser(k), "%s : elle s'assied" % comment)
		await _attendre(0.5)
		verifier(actions.action == "s_asseoir" and joueuse.occupee, "%s : assise" % comment)
		match comment:
			"joystick":
				joueuse.simulation = true
				joueuse.entree_simulee = Vector2(0, -1)
				await get_tree().physics_frame
				await get_tree().physics_frame
				joueuse.entree_simulee = Vector2.ZERO
				joueuse.simulation = false
			"saut":
				verifier(not joueuse.sauter(), "« Sauter » ne la fait pas sauter assise")
			_:
				await get_tree().process_frame
				verifier(principal.bouton_action.text == "Se lever", "%s : « Se lever »" % comment)
				principal.bouton_action.pressed.emit()
		await _attendre(0.5)
		var place := actions.to_local(joueuse.global_position)
		verifier((place - b.get_center()).dot(normale) < 0.3, "%s : relevée côté pièce, pas côté mur (%s)" % [comment, place])
		await _verifier_debout(principal, "chaise, " + comment, normale)
		principal.free()
		_remettre()


func test_se_lever_du_lit_et_decorer_pendant() -> void:
	_rediriger()
	Engine.time_scale = 2.0
	var principal: Node = await _ma_maison()
	var actions: ActionsMaison = principal.actions_maison
	var joueuse: Joueuse = principal.joueuse
	var k := -1
	for i in actions.elements.size():
		if actions.elements[i]["action"] == "s_allonger":
			k = i
	if not verifier(k >= 0, "un lit dans Ma maison"):
		principal.free()
		_remettre()
		return
	var b: AABB = actions.elements[k]["boite"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	# Elle vient du côté de la pièce le plus ouvert (vers le centre).
	var vers := (Vector3.ZERO - centre)
	vers.y = 0.0
	vers = vers.normalized()
	joueuse.global_position = actions.to_global(centre + vers * (maxf(b.size.x, b.size.z) * 0.5 + 0.6) + Vector3(0, 0.02, 0))
	joueuse.reset_physics_interpolation()
	await get_tree().physics_frame
	verifier(actions.utiliser(k), "elle s'allonge")
	await _attendre(0.5)
	# Chaque place proposée pour se lever est vérifiée ; la première libre est prise.
	var places := actions.places_pour_se_lever()
	verifier(places.size() >= 4, "plusieurs places pour se lever du lit (%d)" % places.size())
	var debout := actions.place_debout()
	verifier(actions.place_libre(debout, false), "la place choisie est libre (%s)" % debout)
	principal.bouton_action.pressed.emit()
	await _attendre(0.5)
	await _verifier_debout(principal, "lit", -vers)
	# Allongée puis « Décorer » (arrêt immédiat) : elle est aussi posée sur une place libre.
	joueuse.global_position = actions.to_global(centre + vers * (maxf(b.size.x, b.size.z) * 0.5 + 0.6) + Vector3(0, 0.02, 0))
	joueuse.reset_physics_interpolation()
	await get_tree().physics_frame
	actions.utiliser(k)
	await _attendre(0.5)
	principal.ouvrir_decoration()
	verifier(not joueuse.occupee, "Décorer : elle n'est plus allongée")
	var local := actions.to_local(joueuse.global_position)
	verifier(_dans_la_piece(principal.interieur, local, 0.2) and _sans_chevauchement(joueuse), "Décorer : posée dans la pièce, sans chevauchement (%s)" % local)
	principal.meubler.fermer()
	await get_tree().process_frame
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# 3. L'image d'une leçon en Interrogation
# ---------------------------------------------------------------------------------------

func test_image_de_la_lecon_en_interrogation() -> void:
	_rediriger()
	var principal: Node = await charger_principal()
	var carte: CarteRappel = principal.carte_rappel
	var l: Dictionary = Listes.liste_de_maison(1)
	var avec_image := -1
	var sans_image := -1
	for i in l["items"].size():
		var it: Dictionary = l["items"][i]
		if it.get("kind") != "lecon":
			continue
		if it.get("image") != null and avec_image < 0:
			avec_image = i
		elif it.get("image") == null and sans_image < 0:
			sans_image = i
	if not verifier(avec_image >= 0 and sans_image >= 0, "Les volcans : une leçon avec image et une sans"):
		principal.free()
		_remettre()
		return
	for niveau in [0, 1, ReglesRappel.NINJA_REVISION]:
		carte.ouvrir_rappel(l, avec_image, "sur le lit", niveau)
		var image := carte.find_child("ImageLecon", true, false) as TextureRect
		verifier(image != null and image.texture != null, "niveau %d : l'image est montrée dès le début" % niveau)
		var k := Array(carte.textes).find(CarteRappel.QUESTION_IMAGE)
		verifier(k == 0, "niveau %d : « Sais-tu expliquer cette image ? » en premier (%s)" % [niveau, carte.textes])
		if image:
			verifier(image.get_index() == 1, "niveau %d : l'image sous la consigne, au-dessus des indices" % niveau)
		verifier(not carte.textes.has("Qu'est-ce qui est rangé ici ?"), "niveau %d : pas de seconde question" % niveau)
		verifier(carte.textes.has("Raconte ce que tu sais, à voix haute ou dans ta tête."), "niveau %d : consigne habituelle" % niveau)
		carte.zoomer_image_lecon()
		verifier(carte.vue_image.visible, "niveau %d : un appui l'ouvre en grand" % niveau)
		carte.fermer_vue_image()
		verifier(carte.est_ouverte() and not carte.vue_image.visible, "fermer l'image laisse la carte")
		carte.reveler()
		verifier(carte.find_child("ImageLecon", true, false) != null, "le cours garde l'image")
		verifier(carte.textes.has("Savais-tu expliquer l'image ?"), "« Savais-tu expliquer l'image ? »")
		verifier(carte.boutons_verdict.size() == 3 and carte.bouton_pour(0.0).text == "Je ne savais pas"
				and carte.bouton_pour(0.5).text == "Un peu" and carte.bouton_pour(1.0).text == "Je savais",
				"verdicts de l'image : 0, ½, 1")
		await get_tree().process_frame
		var largeur := carte.boutons_verdict[0].get_parent().get_parent() as Control
		var ecran := carte.boutons_verdict[0].get_viewport_rect()
		verifier(carte.boutons_verdict.all(func(v: Button) -> bool: return ecran.encloses(v.get_global_rect())),
				"les boutons de verdict tiennent dans l'écran (%s)" % [largeur.get_global_rect()])
		var recus: Array = []
		carte.verdict_donne.connect(func(p: float) -> void: recus.append(p), CONNECT_ONE_SHOT)
		carte.bouton_pour(0.5).pressed.emit()
		verifier(recus == [0.5], "« Un peu » : ½ point (%s)" % [recus])
	# Leçon sans image : inchangée.
	carte.ouvrir_rappel(l, sans_image, "sur le lit", 0)
	verifier(carte.find_child("ImageLecon", true, false) == null and not carte.textes.has(CarteRappel.QUESTION_IMAGE), "sans image : pas d'image ni de consigne")
	carte.reveler()
	verifier(carte.bouton_pour(0.0).text == "Presque rien" and carte.bouton_pour(1.0).text == "L'essentiel", "sans image : verdicts habituels")
	carte.donner_verdict(1.0)
	principal.free()
	_remettre()
