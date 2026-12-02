extends "res://tests/cas_de_test.gd"
## L'étape 7 : le jeu libre. Ma maison meublée (grille, poser, glisser, appui long pour ranger,
## placement sauvegardé et relu) et le temps de jeu du jour (5 min offertes, +5 min pour 5 étoiles,
## 20 min au plus, décompte seulement en jeu libre, nouveau jour, retour doux sur la place).
## La Sauvegarde est redirigée vers user://tests_jeu_libre/… ; l'horloge et le passage du temps de
## TempsJeu sont pilotés par le test (avancer()).

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const JOUR := "2026-12-02"

var _dossier := ""
var _jour := JOUR


func _init() -> void:
	_dossier = "user://tests_jeu_libre/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	_jour = JOUR
	TempsJeu.horloge = func() -> String: return _jour
	TempsJeu.set_process(false)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(_dossier + "sauvegarde.json")


func _remettre() -> void:
	get_tree().paused = false
	TempsJeu.horloge = Callable(TempsJeu, "_jour_systeme")
	TempsJeu.set_process(true)
	TempsJeu.au_premier_plan = true
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _principal_dans_ma_maison() -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	return principal


## Fait passer `s` secondes en jeu, avec un toucher juste avant (le temps compte).
func _jouer(s: float) -> void:
	TempsJeu.activite()
	TempsJeu.avancer(s)


# ---------------------------------------------------------------------------------------
# Ma maison meublée
# ---------------------------------------------------------------------------------------

func test_grille_et_inventaire() -> void:
	_rediriger()
	var principal: Node = await _principal_dans_ma_maison()
	var m: MaMaison = principal.ma_maison
	if not verifier(m != null and m.get_parent() == principal.interieur, "Ma maison meublée est construite dans la maison 6"):
		principal.free()
		_remettre()
		return
	verifier(m.colonnes == 8 and m.rangees == 8, "grille de 8 × 8 cases de 0,75 m (%d × %d)" % [m.colonnes, m.rangees])
	var utilisables := m.cases_utilisables()
	verifier(utilisables.size() >= 30, "au moins 30 cases où poser (%d)" % utilisables.size())
	var i := m.interieur
	# Jamais sur la porte, l'entrée, un meuble fixe, ni devant le miroir (place de l'atelier).
	verifier(not m.case_utilisable(m.case_de(i.point_entree)), "pas sur l'entrée")
	verifier(not m.case_utilisable(m.case_de(i.point_porte - Vector3(0, 0, 0.3))), "pas devant la porte")
	var devant_miroir := i.miroir + Basis(Vector3.UP, i.angle_miroir).z * 0.8
	verifier(not m.case_utilisable(m.case_de(devant_miroir)), "pas à la place de l'atelier")
	verifier(not m.case_utilisable(m.case_de((i.meuble("lit")["boite"] as AABB).get_center())), "pas sur le lit")
	# Les cases restent dans la pièce, et toutes sont atteignables à pied depuis l'entrée.
	var demi := Vector2(i.taille.x, i.taille.z) * 0.5
	var grille := GrilleNavigation.new(Rect2(-demi, demi * 2.0), i.obstacles, 0.28, 0.25)
	for c in utilisables:
		var p := m.centre_case(c)
		verifier(i.dans_la_piece(p, 0.3), "case %s dans la pièce" % c)
		verifier(not grille.chemin(Vector2(i.point_entree.x, i.point_entree.z), Vector2(p.x, p.z)).is_empty(),
				"case %s atteignable" % c)
	# L'inventaire : les 6 meubles offerts ; puis ce qu'elle a gagné.
	var inv := m.inventaire()
	verifier(inv.size() == 6 and inv.all(func(e: Dictionary) -> bool: return str(e["cle"]).begins_with("offert:")),
			"au départ : les 6 meubles offerts (%d)" % inv.size())
	for e in inv:
		verifier(ResourceLoader.exists(MaMaison.chemin_modele(e["cle"])), "modèle de %s" % e["cle"])
		verifier(MaMaison.vignette(e["cle"]) != null, "vignette de %s" % e["cle"])
		verifier(not str(e["nom"]).contains(":"), "nom lisible pour %s" % e["cle"])
	Sauvegarde.ajouter_meuble("radio")
	Sauvegarde.ajouter_au_sac("cupcake", 2)
	inv = m.inventaire()
	verifier(inv.size() == 8, "avec un meuble gagné et un objet trouvé : 8 (%d)" % inv.size())
	verifier(m.total("objet:cupcake") == 2 and m.total("meuble:radio") == 1, "quantités du sac et des meubles")
	for id: String in Recompenses.MEUBLES:
		verifier(MaMaison.vignette("meuble:" + id) != null, "vignette du meuble gagné %s" % id)
	for id: String in ObjetsATrouver.catalogue():
		verifier(MaMaison.vignette("objet:" + id) != null, "vignette de l'objet %s" % id)
	principal.free()
	_remettre()


func test_poser_glisser_ranger_au_doigt() -> void:
	_rediriger()
	Sauvegarde.ajouter_au_sac("cupcake", 2)
	var principal: Node = await _principal_dans_ma_maison()
	var m: MaMaison = principal.ma_maison
	var joueuse: Joueuse = principal.joueuse
	await get_tree().process_frame
	verifier(principal.bouton_decorer.visible, "bouton « Décorer » dans Ma maison")
	verifier(principal.bouton_decorer.size.y >= 64 and principal.bouton_decorer.size.x >= 64, "« Décorer » assez gros")
	principal.bouton_decorer.pressed.emit()
	var d: Meubler = principal.meubler
	verifier(d.est_ouvert() and get_tree().paused, "décorer : ouvert, monde figé")
	verifier(get_viewport().get_camera_3d() == d.camera, "caméra de haut")
	verifier(not joueuse.visible and not principal.joystick.visible, "joueuse et joystick cachés")
	await get_tree().process_frame
	var cases := m.cases_utilisables()
	var a: Vector2i = cases[0]
	var b: Vector2i = cases[cases.size() / 2]
	var cb: Vector2i = cases[cases.size() - 1]
	verifier(d.case_a_l_ecran(d.ecran_de_case(a)) == a and d.case_a_l_ecran(d.ecran_de_case(cb)) == cb,
			"le doigt sur une case vise cette case")
	# Toucher une case sans rien choisir : rien.
	d.appui(d.ecran_de_case(a))
	d.relacher(d.ecran_de_case(a))
	verifier(m.objets.is_empty(), "sans choix, rien n'est posé")
	# Taper pour poser (par l'écran, comme le doigt : souris imitée).
	d.choisir("objet:cupcake")
	verifier(d.choix == "objet:cupcake", "vignette choisie")
	await _clic(d.ecran_de_case(a))
	verifier(m.objets.size() == 1 and m.objet_en(a) == 0 and m.objets[0]["cle"] == "objet:cupcake", "toucher une case : posé")
	verifier(d.choix == "objet:cupcake" and m.disponibles("objet:cupcake") == 1, "encore un cupcake à poser")
	await _clic(d.ecran_de_case(b))
	verifier(m.objets.size() == 2 and d.choix == "", "le deuxième posé ; plus rien de choisi")
	d.choisir("objet:cupcake")
	verifier(d.choix == "", "on ne choisit pas ce qu'on n'a plus")
	verifier(d.vignette_de("objet:cupcake").disabled, "vignette grisée quand tout est posé")
	# Une case prise d'office : rien.
	d.choisir("offert:tableCoffee")
	var bloquee := m.case_de(m.interieur.point_entree)
	d.appui(d.ecran_de_case(bloquee))
	d.relacher(d.ecran_de_case(bloquee))
	verifier(m.objet_en(bloquee) < 0 and m.disponibles("offert:tableCoffee") == 1, "rien sur une case prise")
	# Glisser pour déplacer : l'objet suit le doigt, puis reste où on le lâche.
	d.appui(d.ecran_de_case(a))
	d.glisser(d.ecran_de_case(a) + Vector2(30, 0))
	d.glisser(d.ecran_de_case(cb))
	verifier(m.objet_en(a) == 0, "pendant le glissé, rien n'est encore écrit")
	d.relacher(d.ecran_de_case(cb))
	verifier(m.objet_en(cb) == 0 and m.objet_en(a) < 0, "glisser : déplacé")
	# Glisser sur une case occupée : il revient.
	d.appui(d.ecran_de_case(cb))
	d.glisser(d.ecran_de_case(b))
	d.relacher(d.ecran_de_case(b))
	verifier(m.objet_en(cb) == 0 and m.objet_en(b) == 1, "case occupée : il reste où il était")
	# Toucher un objet : un quart de tour.
	d.appui(d.ecran_de_case(cb))
	d.relacher(d.ecran_de_case(cb))
	verifier(int(m.objets[0]["angle"]) == 1, "toucher : un quart de tour")
	# Appui long : rangé.
	d.appui(d.ecran_de_case(cb))
	d.avancer(0.3)
	verifier(m.objets.size() == 2, "0,3 s : pas encore rangé")
	d.avancer(0.4)
	verifier(m.objets.size() == 1 and m.objet_en(cb) < 0, "appui long : rangé")
	verifier(m.disponibles("objet:cupcake") == 1 and not d.vignette_de("objet:cupcake").disabled, "il revient dans le panneau")
	d.relacher(d.ecran_de_case(cb))
	verifier(m.objets.size() == 1, "lever le doigt après : rien de plus")
	# Écrit tout de suite.
	verifier(Sauvegarde.placements().size() == 1, "sauvegardé tout de suite")
	verifier(m.surfaces() >= 1, "objet dessiné")
	# Le monde repart en fermant.
	d.bouton_fini.pressed.emit()
	await get_tree().process_frame
	verifier(not d.est_ouvert() and not get_tree().paused, "« J'ai fini » : le monde repart")
	verifier(joueuse.visible and get_viewport().get_camera_3d() == principal.camera.camera, "joueuse et caméra revenues")
	verifier(principal.interieur.get_node_or_null("MaMaison/Grille") == null, "grille cachée")
	principal.free()
	_remettre()


## Un toucher court au point d'interface `p`, envoyé à l'écran (souris imitée depuis le doigt).
func _clic(p: Vector2) -> void:
	for appuye in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appuye
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if appuye else 0
		e.device = InputEvent.DEVICE_ID_EMULATION
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
	await get_tree().process_frame


func test_placement_sauvegarde_et_relu_apres_relance() -> void:
	_rediriger()
	Sauvegarde.ajouter_meuble("radio")
	Sauvegarde.ajouter_au_sac("sundae")
	var principal: Node = await _principal_dans_ma_maison()
	var m: MaMaison = principal.ma_maison
	var cases := m.cases_utilisables()
	verifier(m.poser("meuble:radio", cases[3], 2), "radio posée")
	verifier(m.poser("objet:sundae", cases[10]), "coupe de glace posée")
	verifier(m.poser("offert:rugSquare", cases[20], 1), "tapis posé")
	verifier(not m.poser("meuble:radio", cases[4]), "pas deux radios quand on n'en a qu'une")
	verifier(not m.poser("meuble:lampSquareFloor", cases[5]), "pas un meuble qu'elle n'a pas")
	var attendu := m.objets.duplicate(true)
	principal.free()
	# Relance : la sauvegarde est relue depuis le fichier, puis Ma maison est reconstruite.
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(Sauvegarde.chemin)
	verifier(relue.placements().size() == 3, "3 objets dans le fichier")
	relue.free()
	Sauvegarde.utiliser(Sauvegarde.chemin)
	principal = await _principal_dans_ma_maison()
	m = principal.ma_maison
	verifier(m.objets == attendu, "mêmes objets, mêmes cases, mêmes angles après la relance")
	verifier(m.surfaces() == 2, "meubles et gourmandise dessinés (2 surfaces : %d)" % m.surfaces())
	principal.free()
	# Une entrée devenue impossible est oubliée : objet qu'elle n'a plus, case prise d'office.
	var bruts := Sauvegarde.placements()
	bruts.append({"cle": "meuble:speakerSmall", "case": [1, 1], "angle": 0})
	bruts.append({"cle": "offert:books", "case": [3, 7], "angle": 0})
	bruts.append({"cle": "offert:chairCushion", "case": [3, 7], "angle": 0})
	Sauvegarde.garder_placements(bruts)
	principal = await _principal_dans_ma_maison()
	m = principal.ma_maison
	verifier(m.objets == attendu, "les entrées impossibles sont oubliées")
	verifier(Sauvegarde.placements().size() == 3, "et la sauvegarde est nettoyée")
	principal.free()
	_remettre()


func test_migration_schema_3_vers_4() -> void:
	var chemin := _dossier + "schema3.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 3, "etoiles": 9, "sac": {"cupcake": 1}, "meubles": {"radio": 1},
			"garde_robe": {"achats": ["accessoire:sac"], "tenue": {"coiffure": "longs"}}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA == 4, "schéma actuel : 4")
	verifier(s.schema_lu == 3 and s.donnees["schema"] == 4, "schéma 3 lu, migré en 4")
	verifier(s.etoiles() == 9 and s.nombre_meubles("radio") == 1 and s.possede("accessoire:sac")
			and s.tenue()["coiffure"] == "longs", "le reste est gardé")
	verifier(s.placements().is_empty(), "rien de posé dans Ma maison")
	verifier(s.temps_jeu() == {"date": "", "utilise": 0.0, "achete": 0}, "temps de jeu : un jour neuf")
	s.garder_placements([{"cle": "meuble:radio", "case": [2, 1], "angle": 5}])
	s.free()
	var lu = SauvegardeScript.lire_fichier(chemin)
	var o: Dictionary = lu["maison"]["objets"][0]
	verifier(int(lu["schema"]) == 4 and int(o["case"][0]) == 2 and int(o["case"][1]) == 1 and int(o["angle"]) == 1,
			"écrite en schéma 4 (angle ramené de 0 à 3)")


# ---------------------------------------------------------------------------------------
# Le temps de jeu du jour
# ---------------------------------------------------------------------------------------

func test_temps_seulement_en_jeu_libre() -> void:
	_rediriger()
	verifier(TempsJeu.restant() == 300.0, "5 minutes offertes (%.1f)" % TempsJeu.restant())
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	# Dehors (promenade jusqu'aux maisons de révision) : rien ne compte.
	_jouer(20.0)
	verifier(TempsJeu.restant() == 300.0, "sur la place : le temps ne baisse pas")
	# Révision : Découvrir, Se rappeler (carte ouverte ou non), le coffre.
	for mode in ["decouvrir", "rappel", "coffre"]:
		await principal.entrer(1, mode)
		_jouer(30.0)
		verifier(TempsJeu.restant() == 300.0, "%s : le temps ne baisse pas" % mode)
		await principal.sortir()
	await principal.entrer(1, "rappel")
	principal.rappeler_cachette(0)
	verifier(get_tree().paused, "carte de rappel ouverte")
	_jouer(30.0)
	verifier(TempsJeu.restant() == 300.0, "carte de rappel : le temps ne baisse pas")
	principal.carte_rappel.fermer()
	await principal.sortir()
	# Ma maison, monde libre : il compte.
	await principal.entrer(6)
	_jouer(10.0)
	verifier_proche(TempsJeu.restant(), 290.0, 0.01, "Ma maison : 10 s de jeu")
	verifier(principal.bouton_temps.visible and principal.bouton_temps.text == "Encore 5 min", "temps discret en haut à gauche")
	# En pause : atelier, panneau du temps, espace parents, carte du monde figé.
	principal.ouvrir_atelier()
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 290.0, 0.01, "atelier : le temps ne baisse pas")
	principal.atelier.fermer()
	principal.bouton_temps.pressed.emit()
	verifier(principal.panneau_temps.visible and get_tree().paused, "panneau du temps (info), monde figé")
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 290.0, 0.01, "panneau du temps : pas de décompte")
	principal.panneau_temps.bouton_ok.pressed.emit()
	verifier(not get_tree().paused, "« Continuer » : le monde repart")
	principal.espace_parents.ouvrir()
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 290.0, 0.01, "espace parents : pas de décompte")
	principal.espace_parents.fermer()
	principal.figer(true)
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 290.0, 0.01, "monde figé : pas de décompte")
	principal.figer(false)
	# Décorer : c'est du jeu, le temps compte même si le monde est figé.
	principal.ouvrir_decoration()
	_jouer(10.0)
	verifier_proche(TempsJeu.restant(), 280.0, 0.01, "décorer : le temps compte")
	principal.meubler.fermer()
	# App en arrière-plan : rien.
	TempsJeu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 280.0, 0.01, "app en arrière-plan : pas de décompte")
	TempsJeu.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	# Plus d'une minute sans toucher l'écran : plus rien.
	TempsJeu.activite()
	for i in 70:
		TempsJeu.avancer(1.0)
	verifier_proche(TempsJeu.restant(), 220.0, 0.01, "sans toucher l'écran, le temps s'arrête après 60 s")
	_jouer(5.0)
	verifier_proche(TempsJeu.restant(), 215.0, 0.01, "un toucher : il repart")
	# Écrit dans la sauvegarde (toutes les 5 s et en sortant).
	await principal.sortir()
	verifier_proche(float(Sauvegarde.temps_jeu()["utilise"]), 85.0, 0.01, "temps joué écrit dans la sauvegarde")
	verifier(Sauvegarde.temps_jeu()["date"] == JOUR, "avec le jour")
	principal.free()
	_remettre()


func test_plafond_et_achat() -> void:
	_rediriger()
	verifier(not TempsJeu.acheter() and TempsJeu.achat_possible()["raison"] == "etoiles", "sans étoiles : pas d'achat")
	verifier(PanneauTemps.raison(TempsJeu.achat_possible()).contains("Il faut 5 étoiles"), "phrase de l'app web")
	Sauvegarde.ajouter_etoiles(23)
	for k in 3:
		verifier(TempsJeu.acheter(), "achat %d" % (k + 1))
	verifier(TempsJeu.minutes_du_jour() == 20 and TempsJeu.restant() == 1200.0, "20 minutes au plus (%d)" % TempsJeu.minutes_du_jour())
	verifier(Sauvegarde.etoiles() == 8, "15 étoiles dépensées (%d)" % Sauvegarde.etoiles())
	verifier(not TempsJeu.acheter() and TempsJeu.achat_possible()["raison"] == "max", "pas plus de 20 minutes")
	verifier(Sauvegarde.etoiles() == 8 and TempsJeu.minutes_du_jour() == 20, "rien de débité au-delà")
	verifier(PanneauTemps.raison(TempsJeu.achat_possible()).contains("À demain"), "« Tu as assez joué pour aujourd'hui »")
	# Le décompte ne dépasse jamais ce qu'il reste.
	var principal: Node = await _principal_dans_ma_maison()
	for i in 30:
		_jouer(50.0)
	verifier(TempsJeu.restant() == 0.0, "tout est joué")
	verifier(float(Sauvegarde.temps_jeu()["utilise"]) <= 1200.0, "jamais plus de 20 minutes comptées")
	principal.free()
	_remettre()


func test_nouveau_jour() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(10)
	var principal: Node = await _principal_dans_ma_maison()
	_jouer(4.0)
	_jouer(4.0)
	TempsJeu.acheter()
	verifier_proche(TempsJeu.restant(), 600.0 - 8.0, 0.01, "10 minutes, 8 s jouées")
	# Minuit passe.
	_jour = "2026-12-03"
	verifier(TempsJeu.restant() == 300.0 and TempsJeu.minutes_du_jour() == 5, "nouveau jour : 5 minutes offertes de nouveau")
	verifier(TempsJeu.achat_possible()["ok"], "on peut de nouveau acheter")
	_jouer(6.0)
	var t := Sauvegarde.temps_jeu()
	verifier(t["date"] == "2026-12-03" and is_equal_approx(float(t["utilise"]), 6.0) and int(t["achete"]) == 0,
			"le jour d'avant est oublié dans la sauvegarde (%s)" % str(t))
	principal.free()
	_remettre()


func test_fin_du_temps_retour_sur_la_place() -> void:
	_rediriger()
	Sauvegarde.ajouter_au_sac("cupcake")
	var principal: Node = await _principal_dans_ma_maison()
	_jouer(290.0)
	principal.ouvrir_decoration()
	principal.meubler.choisir("objet:cupcake")
	verifier(principal.meubler.est_ouvert(), "en train de décorer")
	var vu := []
	TempsJeu.temps_fini.connect(func() -> void: vu.append(true))
	_jouer(4.0)
	verifier(vu.is_empty() and not principal.panneau_temps.visible, "encore 6 s : rien")
	_jouer(10.0)
	verifier(vu.size() == 1, "temps fini : signalé une fois")
	verifier(TempsJeu.restant() == 0.0, "plus de temps")
	verifier(not principal.meubler.est_ouvert(), "la décoration se ferme")
	var panneau: PanneauTemps = principal.panneau_temps
	verifier(panneau.visible and panneau.mode == "fin" and get_tree().paused, "message doux, monde figé")
	verifier(Sons.dernier == "reveler", "un son doux (%s)" % Sons.dernier)
	verifier(not panneau.bouton_acheter.visible, "sans étoiles, pas d'achat proposé")
	verifier(panneau.bouton_ok.get_combined_minimum_size().y >= 64, "gros bouton")
	_jouer(10.0)
	verifier(vu.size() == 1, "signalé une seule fois")
	panneau.bouton_ok.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.maison_actuelle == 0 and not get_tree().paused, "retour dehors, monde libre")
	var p: Vector3 = principal.joueuse.global_position
	verifier(Vector2(p.x, p.z).distance_to(Vector2(principal.village.depart.x, principal.village.depart.z)) < 0.5,
			"sur la place du village")
	# Devant Ma maison, sans temps : le panneau, pas d'entrée.
	principal.demander_entree(6)
	verifier(principal.maison_actuelle == 0 and panneau.visible and panneau.mode == "ferme", "Ma maison se repose")
	verifier(panneau.bouton_atelier.visible, "l'atelier reste possible")
	# Les maisons de révision restent ouvertes.
	panneau.bouton_ok.pressed.emit()
	principal.demander_entree(1)
	verifier(principal.choix_porte.visible, "maison 1 : le choix s'ouvre")
	principal.choix_porte.choisi.emit("")
	# L'atelier seul : on entre, l'atelier s'ouvre, on ressort en le fermant ; le temps ne bouge pas.
	principal.demander_entree(6)
	panneau.bouton_atelier.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.maison_actuelle == 6 and principal.atelier.est_ouvert(), "l'atelier s'ouvre")
	_jouer(10.0)
	verifier(vu.size() == 1 and not panneau.visible, "à l'atelier, pas de message")
	principal.atelier.fermer()
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.maison_actuelle == 0, "fermer l'atelier : on ressort")
	# Avec des étoiles : +5 minutes et on entre.
	Sauvegarde.ajouter_etoiles(5)
	principal.demander_entree(6)
	verifier(panneau.bouton_acheter.visible, "+5 min proposé")
	panneau.bouton_acheter.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.maison_actuelle == 6 and TempsJeu.restant() == 300.0 and Sauvegarde.etoiles() == 0,
			"5 minutes de plus, on entre")
	_jouer(300.0)
	verifier(vu.size() == 2 and panneau.visible, "le nouvel épuisement est signalé")
	principal.free()
	_remettre()
