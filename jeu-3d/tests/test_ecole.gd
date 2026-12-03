extends "res://tests/cas_de_test.gd"
## Lot 12 de la feuille de route 2 : l'école (maison 11) et l'enquête « Le mystère de la mascotte ».
## L'école dans le village (chemin, panneau, clocheton, la nuit), la classe (tableau, panier, maîtresse,
## élèves), une enquête avec chaque sorte de liste (révision, mots, langue), jusqu'au bout avec des
## réponses justes et fausses (étoiles, +5 min, badge), une autre enquête ensuite (d'autres lieux, une
## autre histoire), jamais bloquée (« Pas maintenant », sans liste, « Plus tard », sortir, une autre
## maison, « Arrêter l'enquête »), la sauvegarde (schéma 11).
## Listes et Sauvegarde sont redirigées vers user://tests_ecole/… ; l'horloge de TempsJeu est fixée.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-03"

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_ecole/%d_%d/" % [Time.get_ticks_usec(), randi()]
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


func _principal() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	(principal.camera as CameraSuivi).recentrage_auto = false
	return principal


func _attendre(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


## La joueuse à `recul` m de `point` (monde), tournée vers lui : du côté du milieu de la pièce (dedans),
## ou de la place (dehors).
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


## Dans la classe, devant la maîtresse : « Parler à la maîtresse », les phrases (« Suite »), puis le
## choix de la liste.
func _jusqu_au_choix(principal: Node) -> CarteEnquete:
	if principal.maison_actuelle != Enquete.NUMERO_ECOLE:
		if principal.maison_actuelle != 0:
			await principal.sortir()
		await principal.entrer(Enquete.NUMERO_ECOLE)
	await _devant(principal, principal.ecole.point_maitresse(), 1.6)
	var cible: Dictionary = principal.cible_proche()
	verifier(cible.get("type") == "ecole" and cible.get("texte") == "Parler à la maîtresse", "devant elle : « Parler à la maîtresse » (%s)" % [cible])
	principal.bouton_action.pressed.emit()
	var c: CarteEnquete = principal.carte_enquete
	verifier(c.page == "intro" and get_tree().paused, "elle explique, le monde figé")
	var garde := 0
	while c.page == "intro" and garde < 6:
		garde += 1
		verifier(c.boutons.size() == 2 and c.bouton("Suite") != null and c.bouton("Ecouter") != null, "une phrase à la fois : « Écouter », « Suite »")
		c.bouton("Suite").pressed.emit()
	verifier(garde >= 2 and garde <= 3, "deux ou trois phrases (%d)" % garde)
	verifier(c.page == "choix", "puis le choix de la liste")
	return c


## Commence une enquête avec la liste de la maison `n`.
func _commencer(principal: Node, n: int) -> void:
	var c := await _jusqu_au_choix(principal)
	var b := c.bouton_liste(n)
	if not verifier(b != null, "un gros bouton pour la liste de la maison %d" % n):
		return
	b.pressed.emit()
	await _attendre(2)
	verifier(principal.enquete.etat == "en_cours" and not get_tree().paused and not c.est_ouverte(), "l'enquête commence, le monde repart")


## Va jusqu'à l'indice en cours (sortir, entrer à l'école) et se met devant.
func _aller_a_l_indice(principal: Node) -> void:
	var l: Dictionary = principal.enquete.lieu_actuel()
	var lieu := int(l["lieu"])
	if principal.maison_actuelle != lieu:
		if principal.maison_actuelle != 0:
			await principal.sortir()
		if lieu != 0:
			await principal.entrer(lieu)
		await _attendre(1)
	verifier(principal.enquete.point_repere() != Vector3.INF, "l'indice %s brille (%s)" % [l["id"], l["nom"]])
	await _devant(principal, principal.enquete.point_repere())


## Répond à la question ouverte, comme elle le ferait (dictée au clavier, ou « Je savais » / « À revoir »).
func _repondre(principal: Node, juste: bool) -> void:
	var cr: CarteRappel = principal.carte_rappel
	if cr.en_dictee:
		var attendu := ReglesRappel.lettres_attendues(cr.cases.mot, cr.cases.motif)
		cr.taper(attendu if juste else ("x" if not attendu.begins_with("x") else "y") + attendu.substr(1))
		cr.valider()
		verifier(cr.revele and cr.juste == juste, "dictée : %s" % ("juste" if juste else "faux"))
		if not juste:
			verifier(cr.cases.etat == "faux" and cr.textes.has("Regarde bien comment il s'écrit :"), "faux : le mot juste est montré")
		cr.bouton_continuer.pressed.emit()
	else:
		cr.reveler()
		cr.bouton_pour(1.0 if juste else 0.0).pressed.emit()


## Trouve l'indice en cours (« Regarder l'indice »), répond, puis « Continuer ».
func _trouver_indice(principal: Node, juste: bool) -> Dictionary:
	var e: Enquete = principal.enquete
	var etape := e.etape
	await _aller_a_l_indice(principal)
	var cible: Dictionary = principal.cible_proche()
	if not verifier(cible.get("type") == "enquete" and cible.get("texte") == "Regarder l'indice",
			"indice %d : « Regarder l'indice » (%s, %s)" % [etape + 1, cible, e.lieu_actuel().get("id")]):
		principal.regarder_indice()
	else:
		principal.bouton_action.pressed.emit()
	var cr: CarteRappel = principal.carte_rappel
	verifier(cr.est_ouverte() and get_tree().paused, "indice %d : la question de la liste, monde figé" % (etape + 1))
	verifier(cr._lieu.text == "Indice %d sur %d" % [etape + 1, e.nombre_indices()], "« Indice %d sur %d » (%s)" % [etape + 1, e.nombre_indices(), cr._lieu.text])
	var vers := str(e.lieux[etape + 1]["vers"])
	await _repondre(principal, juste)
	var c: CarteEnquete = principal.carte_enquete
	verifier(c.page == "indice" and get_tree().paused and e.etape == etape + 1, "indice %d : le dessin et la phrase" % (etape + 1))
	verifier(c.texte.contains(vers) and c.find_children("Dessin", "", true, false).size() == 1, "la phrase mène au suivant (%s)" % c.texte)
	var r := e.dernier_indice.duplicate()
	c.bouton("Continuer").pressed.emit()
	await _attendre(1)
	verifier(not get_tree().paused and not c.est_ouverte(), "« Continuer » : le monde repart")
	return r


# ---------------------------------------------------------------------------------------

func test_l_ecole_dans_le_village() -> void:
	_rediriger()
	var principal := await _principal()
	var village: Village = principal.village
	var ecole: MaisonExterieure = village.maison(Enquete.NUMERO_ECOLE)
	if not verifier(ecole != null, "l'école est dans le village"):
		_remettre()
		return
	verifier(ecole.ecole and ecole.nom == "École" and not ecole.est_bientot(), "« École », ouverte (pas « Bientôt »)")
	var panneau := village.find_child("PanneauEcole", true, false) as Label3D
	verifier(panneau != null and panneau.text == "École", "un panneau « École » au bord du chemin")
	# Un chemin y mène (de la place jusqu'à sa porte).
	var porte := Vector2(ecole.point_porte().x, ecole.point_porte().z)
	var sur_chemin := false
	for trace: Array in village._traces:
		for i in trace.size() - 1:
			if porte.distance_to(Geometry2D.get_closest_point_to_segment(porte, trace[i], trace[i + 1])) < 4.0:
				sur_chemin = true
	verifier(sur_chemin, "un chemin mène à la porte")
	# Par la porte : on entre tout de suite (pas de choix de liste), de jour comme de nuit.
	for nuit in [false, true]:
		if village.cycle:
			village.cycle.regler(nuit, true)
		principal.joueuse.global_position = ecole.point_devant(1.0) + Vector3(0, 0.05, 0)
		await _attendre(2)
		verifier(principal.cible_proche().get("type") == "porte", "%s : la porte de l'école" % ("nuit" if nuit else "jour"))
		principal.bouton_action.pressed.emit()
		await _attendre(3)
		verifier(principal.maison_actuelle == Enquete.NUMERO_ECOLE and not principal.choix_porte.est_ouvert(), "%s : dans la classe" % ("nuit" if nuit else "jour"))
		await principal.sortir()
		await _attendre(2)
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_la_classe() -> void:
	_rediriger()
	var principal := await _principal()
	await principal.entrer(Enquete.NUMERO_ECOLE)
	await _attendre(2)
	var ecole: Ecole = principal.ecole
	if not verifier(ecole != null, "la classe est construite"):
		_remettre()
		return
	verifier(ecole.craie.text.contains(Ecole.TEXTE_TABLEAU), "le tableau, écrit à la craie (%s)" % ecole.craie.text)
	verifier(ecole.maitresse != null and ecole.maitresse.visible, "la maîtresse")
	verifier(ecole.eleves.size() == 3, "trois élèves assis")
	verifier(ecole.noisette == null or not ecole.noisette.visible, "le panier de Noisette est vide")
	# Hors de l'école, pas de maîtresse.
	await principal.sortir()
	verifier(principal.ecole == null, "dehors : plus de classe")
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_une_enquete_avec_chaque_sorte_de_liste() -> void:
	_rediriger()
	for n in [1, 2, 3]:
		Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % n)
		var principal := await _principal()
		await _commencer(principal, n)
		var e: Enquete = principal.enquete
		var type := str(e.liste.get("type", ""))
		verifier(type == ["revision", "mots", "langue"][n - 1], "maison %d : une liste « %s »" % [n, type])
		verifier(e.lieux.size() == e.nombre_indices() + 1 and e.nombre_indices() >= 3 and e.nombre_indices() <= 5,
				"3 à 5 indices, puis Noisette (%d)" % e.lieux.size())
		verifier(int(e.lieux[0]["lieu"]) == Enquete.NUMERO_ECOLE and str(e.lieux[0]["id"]) == "panier", "le premier indice : au panier, dans la classe")
		verifier(principal.ecole.craie.text.contains(Ecole.TEXTE_TABLEAU_ENQUETE), "le tableau : « Où est Noisette ? »")
		verifier(principal.panneau_enquete.visible and principal.panneau_enquete.ronds.size() == e.nombre_indices() + 1, "le guide en haut, un rond par indice et Noisette")
		await _trouver_indice(principal, true)
		verifier(principal.carte_rappel.en_dictee == (n != 1), "maison %d : %s" % [n, "dictée" if n != 1 else "« Je savais » / « À revoir »"])
		principal.queue_free()
		await _attendre(1)
	_remettre()


func test_l_enquete_jusqu_au_bout() -> void:
	_rediriger()
	var principal := await _principal()
	await _commencer(principal, 2)
	var e: Enquete = principal.enquete
	var etoiles := Sauvegarde.etoiles()
	var gagnees := 0
	var gagne := int(TempsJeu.etat()["gagne"])
	for k in e.nombre_indices():
		var juste := k != 1
		var r := await _trouver_indice(principal, juste)
		verifier(bool(r.get("juste")) == juste, "indice %d : %s" % [k + 1, "juste" if juste else "faux, et on avance quand même"])
		if not juste:
			verifier(int(r.get("etoiles", -1)) == 0, "faux : pas d'étoile")
		else:
			verifier(int(r.get("etoiles", 0)) >= 1, "juste : des étoiles (comme en Interrogation)")
		gagnees += int(r.get("etoiles", 0))
		if k < e.nombre_indices() - 1:
			verifier(principal.panneau_enquete.visible and principal.panneau_enquete.nom_lieu.text != "", "le guide montre où aller (%s)" % principal.panneau_enquete.nom_lieu.text)
	verifier(Sauvegarde.etoiles() == etoiles + gagnees and e.justes == e.nombre_indices() - 1 and e.reponses == e.nombre_indices(),
			"les étoiles des mots justes, données tout de suite (%d)" % gagnees)
	# Noisette endormie : « Réveiller Noisette ».
	verifier(e.a_noisette(), "tous les indices trouvés : Noisette")
	await _aller_a_l_indice(principal)
	verifier(e.mascotte != null and e.mascotte.visible, "Noisette dort là")
	var cible: Dictionary = principal.cible_proche()
	verifier(cible.get("type") == "enquete" and cible.get("texte") == "Réveiller Noisette", "« Réveiller Noisette » (%s)" % [cible])
	principal.bouton_action.pressed.emit()
	await _attendre(12)
	# Ramenée à l'école : Noisette dans son panier, la maîtresse remercie, la fin.
	var c: CarteEnquete = principal.carte_enquete
	verifier(principal.maison_actuelle == Enquete.NUMERO_ECOLE and principal.ecole != null, "de retour dans la classe")
	verifier(principal.ecole.noisette != null and principal.ecole.noisette.visible, "Noisette dans son panier")
	verifier(principal.ecole.maitresse.bulle.visible, "la maîtresse remercie")
	verifier(c.page == "fin" and c.texte.contains("Bravo, détective !"), "« Bravo, détective ! » (%s)" % c.texte)
	verifier(c.texte.contains("+%d min de jeu" % Reglages.TEMPS_JEU_SEANCE_MINUTES) and int(TempsJeu.etat()["gagne"]) == gagne + Reglages.TEMPS_JEU_SEANCE_MINUTES,
			"+%d min de jeu (%s)" % [Reglages.TEMPS_JEU_SEANCE_MINUTES, c.texte])
	verifier(c.texte.contains("Badge de détective") and Sauvegarde.a_le_badge(), "le badge, la première fois")
	verifier(Sauvegarde.enquetes()["finies"] == 1, "une enquête finie, enregistrée")
	verifier(e.etat == "" and not principal.panneau_enquete.visible, "l'enquête est finie, le guide disparaît")
	c.bouton("Merci").pressed.emit()
	await _attendre(2)
	verifier(not get_tree().paused and not c.est_ouverte(), "« Merci ! » : le monde repart")
	# La deuxième fois : plus de badge à gagner.
	verifier(principal.parler_maitresse() and c.page == "intro", "on peut rejouer")
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_une_revision_donne_les_etoiles_d_une_interrogation() -> void:
	_rediriger()
	var principal := await _principal()
	await _commencer(principal, 1)
	var e: Enquete = principal.enquete
	for k in e.nombre_indices():
		await _trouver_indice(principal, k % 2 == 0)
	var etoiles := Sauvegarde.etoiles()
	await _aller_a_l_indice(principal)
	principal.regarder_indice()
	await _attendre(12)
	var c: CarteEnquete = principal.carte_enquete
	verifier(c.page == "fin", "la fin")
	verifier(Sauvegarde.etoiles() >= etoiles + Reglages.ETOILES_SESSION_RAPPEL, "révision : les étoiles d'une Interrogation (+%d)" % Reglages.ETOILES_SESSION_RAPPEL)
	verifier(c.texte.contains("+%d étoile" % Reglages.ETOILES_SESSION_RAPPEL), "les étoiles affichées (%s)" % c.texte)
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_une_autre_enquete_change_de_lieux_et_d_histoire() -> void:
	_rediriger()
	var e := Enquete.new()
	add_child(e)
	var avant_lieux: Array = []
	var avant_histoire := ""
	var differents := 0
	for tour in 8:
		e.choisir_histoire()
		verifier(e.commencer(1 + tour % 3, Vector2(0.45, -2.95)), "tour %d : l'enquête commence" % tour)
		var ids: Array = []
		for l in e.lieux:
			if int(l["lieu"]) == 0 and not str(l["id"]).begins_with("histoire:"):
				ids.append(str(l["id"]))
		var histoire := str(e.histoire["id"])
		verifier(ids.size() == e.nombre_indices() - 1, "des lieux dans le village (%s)" % [ids])
		if tour > 0:
			verifier(histoire != avant_histoire, "tour %d : une autre histoire (%s après %s)" % [tour, histoire, avant_histoire])
			var communs := ids.filter(func(i: String) -> bool: return avant_lieux.has(i))
			verifier(communs.is_empty(), "tour %d : d'autres lieux (%s après %s)" % [tour, ids, avant_lieux])
			if ids != avant_lieux:
				differents += 1
		# Jusqu'au bout, sans la scène principale.
		while not e.a_noisette():
			e.ouvrir_question()
			e.repondre(1.0 if tour % 2 == 0 else 0.0)
		e.retrouver()
		e.terminer()
		avant_lieux = ids
		avant_histoire = histoire
	verifier(Sauvegarde.enquetes()["finies"] == 8, "8 enquêtes finies")
	e.queue_free()
	_remettre()


func test_les_lieux_sont_libres() -> void:
	_rediriger()
	var principal := await _principal()
	var village: Village = principal.village
	var e: Enquete = principal.enquete
	var tous: Array = e.lieux_possibles.duplicate()
	tous.append_array(e.histoires)
	verifier(e.lieux_possibles.size() >= 8 and e.histoires.size() >= 2, "assez de lieux (%d) et d'histoires (%d)" % [e.lieux_possibles.size(), e.histoires.size()])
	for l: Dictionary in tous:
		var p: Vector2 = l["position"]
		verifier(absf(p.x) < 27.0 and absf(p.y) < 27.0, "%s : dans le village" % l["id"])
		verifier(p.distance_to(village._mare_centre) > village._mare_rayon + 0.4, "%s : pas dans la mare" % l["id"])
		var dedans := ""
		for o in village.obstacles:
			if GrilleNavigation.dans_obstacle(o, p, 0.25):
				dedans = str(o)
		verifier(dedans == "", "%s : rien dessus (%s)" % [l["id"], dedans])
		verifier(str(l.get("nom", "")) != "" and str(l.get("vers", "")) != "", "%s : un nom court et une phrase" % l["id"])
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_jamais_bloquee() -> void:
	_rediriger()
	var principal := await _principal()
	var c: CarteEnquete = principal.carte_enquete
	var e: Enquete = principal.enquete
	# « Pas maintenant ».
	await _jusqu_au_choix(principal)
	c.bouton("PasMaintenant").pressed.emit()
	await _attendre(1)
	verifier(not get_tree().paused and not c.est_ouverte() and e.etat == "", "« Pas maintenant » : rien ne commence, le monde repart")
	# L'enquête commence ; « Plus tard » devant la question : l'indice attend.
	await _commencer(principal, 2)
	await _aller_a_l_indice(principal)
	principal.regarder_indice()
	verifier(principal.carte_rappel.est_ouverte(), "la question s'ouvre")
	principal.carte_rappel.bouton_plus_tard.pressed.emit()
	await _attendre(1)
	verifier(not get_tree().paused and e.question_ouverte == -1 and e.etape == 0, "« Plus tard » : le monde repart, l'indice attend")
	verifier(principal.regarder_indice(), "on peut y revenir")
	await _repondre(principal, true)
	c.bouton("Continuer").pressed.emit()
	await _attendre(1)
	# Sortir : le guide montre le prochain lieu ; dans une autre maison : « Dehors ».
	await principal.sortir()
	await _attendre(2)
	verifier(principal.panneau_enquete.visible and principal.panneau_enquete.nom_lieu.text == str(e.lieu_actuel()["nom"]),
			"dehors : le guide montre « %s » (%s)" % [e.lieu_actuel()["nom"], principal.panneau_enquete.nom_lieu.text])
	verifier(e.point_repere() != Vector3.INF, "l'indice brille dehors")
	await principal.entrer(1)
	await _attendre(2)
	verifier(principal.panneau_enquete.visible and principal.panneau_enquete.nom_lieu.text == "Dehors" and e.point_repere() == Vector3.INF,
			"dans une autre maison : « Dehors » (%s)" % principal.panneau_enquete.nom_lieu.text)
	await principal.sortir()
	# Retour à l'école : la maîtresse rappelle où aller ; « Continuer l'enquête ».
	await principal.entrer(Enquete.NUMERO_ECOLE)
	await _attendre(2)
	verifier(principal.panneau_enquete.nom_lieu.text == "Dehors", "dans la classe, l'indice est dehors : « Dehors »")
	await _devant(principal, principal.ecole.point_maitresse(), 1.6)
	verifier(principal.parler_maitresse() and c.page == "rappel" and c.texte.contains(str(e.lieu_actuel()["vers"])), "elle rappelle où aller (%s)" % c.texte)
	c.bouton("Continuer").pressed.emit()
	await _attendre(1)
	verifier(not get_tree().paused and e.etat == "en_cours", "« Continuer l'enquête »")
	# « Arrêter l'enquête » : tout s'arrête, rien n'est perdu.
	var etoiles := Sauvegarde.etoiles()
	principal.parler_maitresse()
	c.bouton("Arreter").pressed.emit()
	await _attendre(1)
	verifier(not get_tree().paused and e.etat == "" and not principal.panneau_enquete.visible and e.point_repere() == Vector3.INF,
			"« Arrêter l'enquête » : plus de guide ni d'indice, le monde repart")
	verifier(Sauvegarde.etoiles() == etoiles and principal.ecole.craie.text.contains(Ecole.TEXTE_TABLEAU), "les étoiles restent, le tableau redevient « Bonjour »")
	# On peut en recommencer une.
	await _commencer(principal, 3)
	verifier(e.etat == "en_cours", "une nouvelle enquête")
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_sans_liste() -> void:
	_rediriger()
	for n in range(Reglages.MAISON_MIN, Reglages.MAISON_MAX + 1):
		if Listes.liste_de_maison(n) != null:
			Listes.supprimer_liste(n)
	var principal := await _principal()
	var c := await _jusqu_au_choix(principal)
	verifier(c.bouton_liste(1) == null and c.bouton("Daccord") != null and c.texte.contains("parent"), "sans liste : demander à un parent (%s)" % c.texte)
	c.bouton("Daccord").pressed.emit()
	await _attendre(1)
	verifier(not get_tree().paused and principal.enquete.etat == "", "« D'accord » : le monde repart")
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_les_boutons_sont_gros_et_sans_long_texte() -> void:
	_rediriger()
	var principal := await _principal()
	var c := await _jusqu_au_choix(principal)
	await _attendre(1)
	for b: Button in c.boutons:
		verifier(b.size.y >= 90.0, "« %s » : un gros bouton (%.0f px)" % [b.text, b.size.y])
	verifier(c.bouton_liste(1) != null and c.bouton_liste(2) != null and c.bouton_liste(3) != null, "un bouton par liste")
	c.bouton("PasMaintenant").pressed.emit()
	principal.queue_free()
	await _attendre(1)
	_remettre()


func test_sauvegarde_schema_11() -> void:
	var chemin := _dossier + "schema10.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 10, "etoiles": 12, "sac": {"cupcake": 1}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA >= 11, "schéma 11 ou plus (12 depuis la bonbonnière)")
	verifier(s.schema_lu == 10 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 10 lu, migré")
	verifier(s.enquetes() == {"finies": 0, "derniers_lieux": []} and not s.a_le_badge(), "aucune enquête, pas de badge")
	verifier(s.etoiles() == 12 and s.quantite("cupcake") == 1, "le reste est gardé")
	s.finir_enquete(["mare", "aire", "mare", "histoire:bac"])
	verifier(s.a_le_badge() and s.enquetes() == {"finies": 1, "derniers_lieux": ["mare", "aire", "histoire:bac"]}, "une enquête finie (%s)" % [s.enquetes()])
	s.enregistrer()
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and lu["enquetes"]["finies"] == 1, "écrit au schéma actuel")
	verifier(SauvegardeScript.enquetes_propres({"finies": -3, "derniers_lieux": [1, "mare", "mare"]}) == {"finies": 0, "derniers_lieux": ["mare"]},
			"des données abîmées : nettoyées")
	verifier(SauvegardeScript.enquetes_propres("n'importe quoi") == {"finies": 0, "derniers_lieux": []}, "rien de lisible : vide")
	s.queue_free()
