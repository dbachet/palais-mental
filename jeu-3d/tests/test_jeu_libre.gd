extends "res://tests/cas_de_test.gd"
## L'étape 7 : le jeu libre. Ma maison meublée (grille, poser, glisser, appui long pour ranger,
## placement sauvegardé et relu ; tout est gratuit depuis le 2 déc. 2026) et le temps de jeu du jour
## (15 min offertes, +5 min par séance terminée, 45 min au plus, décompte seulement en jeu libre,
## nouveau jour, retour doux sur la place).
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
	# Ma maison vide au départ (une sauvegarde neuve a sa bonbonnière depuis le schéma 12 : test_bonbonniere.gd).
	Sauvegarde.garder_placements([])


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
	verifier(m.nombre_pieces() == 2 and m.grilles[0] == Rect2i(0, 0, 8, 8) and m.grilles[1] == Rect2i(8, 0, 7, 8),
			"deux pièces : 8 × 8 cases, puis la chambre de 7 × 8 à côté (%s)" % [m.grilles])
	var utilisables := m.cases_utilisables()
	verifier(utilisables.size() >= 30, "au moins 30 cases où poser (%d)" % utilisables.size())
	var i := m.interieur
	# Jamais sur la porte, l'entrée, un meuble fixe, ni devant le miroir (place de l'atelier).
	verifier(not m.case_utilisable(m.case_de(i.point_entree)), "pas sur l'entrée")
	verifier(not m.case_utilisable(m.case_de(i.point_porte - Vector3(0, 0, 0.3))), "pas devant la porte")
	var devant_miroir := i.miroir + Basis(Vector3.UP, i.angle_miroir).z * 0.8
	verifier(not m.case_utilisable(m.case_de(devant_miroir)), "pas à la place de l'atelier")
	verifier(not m.case_utilisable(m.case_de((i.meuble("lit")["boite"] as AABB).get_center())), "pas sur le lit")
	# Les cases restent dans leur pièce, et toutes (chambre comprise, par le passage) sont
	# atteignables à pied depuis l'entrée.
	var grille := i.grille_navigation()
	for c in utilisables:
		var p := m.centre_case(c)
		verifier(i.dans_la_piece(p, 0.3) and i.piece_de(p) == m.piece_de_case(c), "case %s dans sa pièce" % c)
		verifier(not grille.chemin(Vector2(i.point_entree.x, i.point_entree.z), Vector2(p.x, p.z)).is_empty(),
				"case %s atteignable" % c)
	# L'inventaire : tout est gratuit (2 déc. 2026) : les 6 meubles de la maison, tous les autres
	# meubles et toutes les gourmandises, en EXEMPLAIRES_GRATUITS exemplaires.
	var inv := m.inventaire()
	# Lot « Sac à dos… » : plus les objets de la cuisine, de la salle de bain et de la chambre.
	var tout := 6 + Recompenses.MEUBLES.size() + ObjetsATrouver.catalogue().size() + CatalogueDeco.catalogue().size()
	verifier(inv.size() == tout and inv.slice(0, 6).all(func(e: Dictionary) -> bool: return str(e["cle"]).begins_with("offert:")),
			"au départ : tout, les 6 meubles de la maison d'abord (%d sur %d)" % [inv.size(), tout])
	verifier(inv.all(func(e: Dictionary) -> bool: return int(e["total"]) == Reglages.EXEMPLAIRES_GRATUITS and int(e["libres"]) == Reglages.EXEMPLAIRES_GRATUITS),
			"chacun en %d exemplaires, sans rien acheter" % Reglages.EXEMPLAIRES_GRATUITS)
	for e in inv:
		verifier(Assembleur.modele_existe(MaMaison.chemin_modele(e["cle"])), "modèle de %s" % e["cle"])
		verifier(MaMaison.vignette(e["cle"]) != null, "vignette de %s" % e["cle"])
		verifier(not str(e["nom"]).contains(":"), "nom lisible pour %s" % e["cle"])
	Sauvegarde.ajouter_meuble("radio")
	Sauvegarde.ajouter_au_sac("cupcake", 2)
	inv = m.inventaire()
	verifier(inv.size() == tout, "un meuble gagné et un objet trouvé ne changent pas la liste (%d)" % inv.size())
	var g := Reglages.EXEMPLAIRES_GRATUITS
	verifier(m.total("objet:cupcake") == g + 2 and m.total("meuble:radio") == g + 1, "ce qu'elle a gagné s'ajoute (récompense visible)")
	for id: String in Recompenses.MEUBLES:
		verifier(MaMaison.vignette("meuble:" + id) != null, "vignette du meuble gagné %s" % id)
	for id: String in ObjetsATrouver.catalogue():
		verifier(MaMaison.vignette("objet:" + id) != null, "vignette de l'objet %s" % id)
	principal.free()
	_remettre()


func test_poser_glisser_ranger_au_doigt() -> void:
	_rediriger()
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
	var cases := m.cases_utilisables(0)
	var a: Vector2i = cases[0]
	var b: Vector2i = cases[cases.size() / 2]
	var cb: Vector2i = cases[cases.size() - 1]
	var c3: Vector2i = cases[1]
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
	verifier(d.choix == "objet:cupcake" and m.disponibles("objet:cupcake") == 2, "encore deux cupcakes à poser (3, gratuits)")
	await _clic(d.ecran_de_case(b))
	verifier(m.objets.size() == 2 and d.choix == "objet:cupcake", "le deuxième posé, encore un")
	await _clic(d.ecran_de_case(c3))
	verifier(m.objets.size() == 3 and d.choix == "", "le troisième posé ; plus rien de choisi")
	d.choisir("objet:cupcake")
	verifier(d.choix == "", "on ne choisit pas ce qu'on n'a plus")
	verifier(d.vignette_de("objet:cupcake").disabled, "vignette grisée quand tout est posé")
	# Une case prise d'office : rien.
	d.choisir("offert:tableCoffee")
	var bloquee := m.case_de(m.interieur.point_entree)
	d.appui(d.ecran_de_case(bloquee))
	d.relacher(d.ecran_de_case(bloquee))
	verifier(m.objet_en(bloquee) < 0 and m.disponibles("offert:tableCoffee") == Reglages.EXEMPLAIRES_GRATUITS, "rien sur une case prise")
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
	verifier(m.objets.size() == 3, "0,3 s : pas encore rangé")
	d.avancer(0.4)
	verifier(m.objets.size() == 2 and m.objet_en(cb) < 0, "appui long : rangé")
	verifier(m.disponibles("objet:cupcake") == 1 and not d.vignette_de("objet:cupcake").disabled, "il revient dans le panneau")
	d.relacher(d.ecran_de_case(cb))
	verifier(m.objets.size() == 2, "lever le doigt après : rien de plus")
	# Écrit tout de suite.
	verifier(Sauvegarde.placements().size() == 2, "sauvegardé tout de suite")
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
	var cases := m.cases_utilisables(0)
	verifier(m.poser("meuble:radio", cases[3], 2), "radio posée")
	verifier(m.poser("objet:sundae", cases[10]), "coupe de glace posée")
	verifier(m.poser("offert:rugSquare", cases[20], 1), "tapis posé")
	# Tout est gratuit : 3 radios, plus celle gagnée ; pas une de plus.
	for k in Reglages.EXEMPLAIRES_GRATUITS:
		verifier(m.poser("meuble:radio", cases[4 + k]), "radio gratuite %d posée" % (k + 1))
	verifier(not m.poser("meuble:radio", cases[8]), "pas plus de radios qu'elle n'en a (%d)" % m.total("meuble:radio"))
	verifier(not m.poser("meuble:inconnu", cases[9]), "pas un meuble qui n'existe pas")
	var attendu := m.objets.duplicate(true)
	principal.free()
	# Relance : la sauvegarde est relue depuis le fichier, puis Ma maison est reconstruite.
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(Sauvegarde.chemin)
	verifier(relue.placements().size() == 3 + Reglages.EXEMPLAIRES_GRATUITS, "%d objets dans le fichier" % (3 + Reglages.EXEMPLAIRES_GRATUITS))
	relue.free()
	Sauvegarde.utiliser(Sauvegarde.chemin)
	principal = await _principal_dans_ma_maison()
	m = principal.ma_maison
	verifier(m.objets == attendu, "mêmes objets, mêmes cases, mêmes angles après la relance")
	# La gourmandise a ses couleurs dans les sommets (sans texture) : une seule surface pour tout.
	verifier(m.surfaces() == 1, "meubles et gourmandise dessinés (1 surface : %d)" % m.surfaces())
	principal.free()
	# Une entrée devenue impossible est oubliée : objet inconnu, case prise d'office.
	var bruts := Sauvegarde.placements()
	bruts.append({"cle": "meuble:inconnu", "case": [1, 1], "angle": 0})
	bruts.append({"cle": "offert:books", "case": [3, 7], "angle": 0})
	bruts.append({"cle": "offert:chairCushion", "case": [3, 7], "angle": 0})
	Sauvegarde.garder_placements(bruts)
	principal = await _principal_dans_ma_maison()
	m = principal.ma_maison
	verifier(m.objets == attendu, "les entrées impossibles sont oubliées")
	verifier(Sauvegarde.placements().size() == 3 + Reglages.EXEMPLAIRES_GRATUITS, "et la sauvegarde est nettoyée")
	principal.free()
	_remettre()


func test_migration_schema_3_vers_7() -> void:
	var chemin := _dossier + "schema3.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 3, "etoiles": 9, "sac": {"cupcake": 1}, "meubles": {"radio": 1},
			"garde_robe": {"achats": ["accessoire:sac"], "tenue": {"coiffure": "longs"}}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA >= 7, "schéma actuel : 7 ou plus (deuxième pièce de Ma maison, puis compagnons)")
	verifier(s.schema_lu == 3 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 3 lu, migré au schéma actuel")
	verifier(s.etoiles() == 9 and s.nombre_meubles("radio") == 1 and s.possede("accessoire:sac")
			and s.tenue()["coiffure"] == "longs", "le reste est gardé")
	verifier(s.placements() == [SauvegardeScript.BONBONNIERE_DEPART], "rien de posé dans Ma maison, sauf sa bonbonnière (schéma 12)")
	verifier(s.temps_jeu() == {"date": "", "utilise": 0.0, "gagne": 0}, "temps de jeu : un jour neuf")
	s.garder_placements([{"cle": "meuble:radio", "case": [2, 1], "angle": 5}])
	s.free()
	var lu = SauvegardeScript.lire_fichier(chemin)
	var o: Dictionary = lu["maison"]["objets"][0]
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and int(o["case"][0]) == 2 and int(o["case"][1]) == 1 and int(o["angle"]) == 1
			and o["dessus"] == false and int(o["piece"]) == 0, "écrite au schéma actuel (angle ramené de 0 à 3, au sol, grande pièce)")


func test_migration_schema_4_vers_7() -> void:
	var chemin := _dossier + "schema4.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 4, "etoiles": 3, "sac": {"cupcake": 1}, "meubles": {"sideTable": 1},
			"maison": {"objets": [{"cle": "meuble:sideTable", "case": [2, 3], "angle": 1},
					{"cle": "objet:cupcake", "case": [4, 3], "angle": 0}]},
			"temps_jeu": {"date": JOUR, "utilise": 60.0, "achete": 5}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(s.schema_lu == 4 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 4 lu, migré au schéma actuel")
	var p: Array = s.placements()
	verifier(p.size() == 3 and p.slice(0, 2).all(func(o: Dictionary) -> bool: return o["dessus"] == false), "tout ce qui était posé est au sol")
	verifier(p[2] == SauvegardeScript.BONBONNIERE_DEPART, "plus la bonbonnière sur sa table (schéma 12)")
	verifier(p[0]["cle"] == "meuble:sideTable" and p[0]["case"] == [2, 3] and p[0]["angle"] == 1, "rien d'autre ne change")
	verifier(s.temps_jeu()["gagne"] == 5 and not s.temps_jeu().has("achete") and s.etoiles() == 3,
			"temps de jeu (minutes achetées devenues gagnées) et étoiles gardés")
	s.free()


# ---------------------------------------------------------------------------------------
# Objets empilés (retour iPad) : un petit objet sur le dessus d'un meuble
# ---------------------------------------------------------------------------------------

func test_poser_sur_un_meuble_et_relire() -> void:
	_rediriger()
	Sauvegarde.ajouter_meuble("sideTable")
	Sauvegarde.ajouter_meuble("radio")
	Sauvegarde.ajouter_au_sac("cupcake", 2)
	Sauvegarde.ajouter_au_sac("sundae")
	var principal: Node = await _principal_dans_ma_maison()
	var m: MaMaison = principal.ma_maison
	var cases := m.cases_utilisables(0)
	var table: Vector2i = cases[12]
	var ailleurs: Vector2i = cases[30]
	verifier(MaMaison.est_support("offert:tableCoffee") and MaMaison.est_petit("objet:cupcake")
			and not MaMaison.est_petit("offert:loungeChairRelax"), "tables : supports ; gourmandises : petites")
	# Le dessus est calculé sur le modèle : le plateau, pas le sol ni le haut de la boîte.
	var h := m.hauteur_dessus_meuble("offert:tableCoffee")
	verifier(h > 0.12 and h < 0.6, "dessus de la table basse à %.2f m" % h)
	verifier(m.poser("offert:tableCoffee", table), "table posée")
	principal.ouvrir_decoration()
	var d: Meubler = principal.meubler
	await get_tree().process_frame
	# Une gourmandise choisie, puis le doigt sur la table : elle se pose dessus (pas de quart de tour).
	d.choisir("objet:cupcake")
	verifier(d.case_a_l_ecran(d.ecran_de_case(table)) == table, "le doigt sur le plateau vise la case de la table")
	await _clic(d.ecran_de_case(table))
	var g := m.objet_dessus(table)
	verifier(g >= 0 and m.objets[g]["cle"] == "objet:cupcake" and m.objet_en(table) == 0, "cupcake posé sur la table")
	verifier(int(m.objets[0]["angle"]) == 0, "la table n'a pas tourné")
	verifier(m.hauteur(g) > h, "le cupcake est au-dessus du plateau (%.2f m)" % m.hauteur(g))
	# Une seule place sur une table ; un grand meuble ne va pas dessus.
	verifier(m.place_libre("objet:cupcake", table) == MaMaison.IMPOSSIBLE, "plus de place sur cette table")
	verifier(m.place_libre("offert:loungeChairRelax", table) == MaMaison.IMPOSSIBLE, "pas de chaise longue sur la table")
	verifier(m.objet_touche(table) == g, "le doigt sur la table prend d'abord ce qui est dessus")
	# Le lit (meuble fixe) a un dessus : on peut y poser un petit objet.
	verifier(not m.dessus_fixes.is_empty(), "le lit a des places dessus (%d)" % m.dessus_fixes.size())
	var lit: Vector2i = m.dessus_fixes.keys()[0]
	verifier(not m.case_utilisable(lit) and m.poser("objet:sundae", lit), "coupe de glace posée sur le lit")
	verifier(m.objets[m.objet_dessus(lit)]["dessus"], "sur le lit, pas au sol")
	# Glisser un objet du dessus vers le sol, puis le remettre sur la table.
	verifier(m.deplacer(g, ailleurs) and not m.objets[g]["dessus"] and m.objet_en(ailleurs) == g, "du dessus vers le sol")
	verifier(m.deplacer(g, table) and m.objet_dessus(table) == g, "du sol vers le dessus")
	# Déplacer la table emporte le cupcake.
	var autre: Vector2i = cases[20]
	d.appui(d.ecran_de_case(table))
	d.relacher(d.ecran_de_case(table))
	verifier(int(m.objets[g]["angle"]) == 1 and int(m.objets[0]["angle"]) == 0, "toucher la table chargée : c'est le cupcake qui tourne")
	verifier(m.deplacer(0, autre) and m.objet_dessus(autre) == g and m.objet_dessus(table) < 0, "la table emporte le cupcake")
	verifier(m.poser("meuble:radio", table), "une radio là où était la table")
	var attendu := m.objets.duplicate(true)
	d.fermer()
	principal.free()
	# Relance : relu depuis le fichier, à l'identique (dessus compris).
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(Sauvegarde.chemin)
	var bruts: Array = relue.placements()
	verifier(bruts.size() == 4 and bruts.filter(func(o: Dictionary) -> bool: return o["dessus"]).size() == 2,
			"4 objets dans le fichier, dont 2 sur un meuble")
	relue.free()
	Sauvegarde.utiliser(Sauvegarde.chemin)
	principal = await _principal_dans_ma_maison()
	m = principal.ma_maison
	verifier(m.objets == attendu, "après la relance : mêmes objets, mêmes meubles dessous")
	verifier(m.surfaces() == 1, "toujours une seule surface pour tout (%d)" % m.surfaces())
	principal.free()
	# Un objet « dessus » sans meuble dessous est oublié à la relecture.
	var faux := Sauvegarde.placements()
	faux.append({"cle": "objet:cupcake", "case": [ailleurs.x, ailleurs.y], "angle": 0, "dessus": true})
	Sauvegarde.garder_placements(faux)
	principal = await _principal_dans_ma_maison()
	verifier(principal.ma_maison.objets == attendu, "un objet sur rien est oublié")
	principal.free()
	_remettre()


## Retour iPad « la TV ne peut pas se mettre sur table » : la télévision se pose au doigt sur une
## table basse, une table d'appoint ou une petite étagère (réduite, au-dessus du plateau, pas plus
## large que la case), et toujours au sol ; relue à l'identique après une relance.
func test_television_sur_une_table() -> void:
	_rediriger()
	Sauvegarde.ajouter_meuble("televisionVintage")
	Sauvegarde.ajouter_meuble("televisionVintage")
	Sauvegarde.ajouter_meuble("sideTable")
	Sauvegarde.ajouter_meuble("bookcaseOpenLow")
	var tele := "meuble:televisionVintage"
	verifier(MaMaison.est_petit(tele), "la télévision est un petit objet (elle va sur un meuble)")
	var principal: Node = await _principal_dans_ma_maison()
	var m: MaMaison = principal.ma_maison
	var cases := m.cases_utilisables(0)
	var supports := {"offert:tableCoffee": cases[12], "meuble:sideTable": cases[20], "meuble:bookcaseOpenLow": cases[28]}
	for cle: String in supports:
		verifier(m.poser(cle, supports[cle]), "%s posé" % cle)
	principal.ouvrir_decoration()
	var d: Meubler = principal.meubler
	await get_tree().process_frame
	# Au doigt : la télévision choisie, puis le doigt sur le plateau de la table basse.
	d.choisir(tele)
	var table: Vector2i = supports["offert:tableCoffee"]
	await _clic(d.ecran_de_case(table))
	var t := m.objet_dessus(table)
	verifier(t >= 0 and m.objets[t]["cle"] == tele and m.objets[t]["dessus"], "télévision posée sur la table basse")
	for cle: String in supports:
		var c: Vector2i = supports[cle]
		if cle != "offert:tableCoffee":
			verifier(m.place_libre(tele, c) == MaMaison.DESSUS and m.poser(tele, c), "télévision posée sur %s" % cle)
		var i := m.objet_dessus(c)
		if i < 0:
			continue
		# Au-dessus du plateau, pas plus large que la case, de la taille d'une petite télé.
		var boite: AABB = m.transformation_de(i) * Assembleur.boite_modele(MaMaison.chemin_modele(tele))
		var plateau := m.hauteur_dessus_meuble(cle)
		verifier(boite.position.y >= plateau and boite.position.y < plateau + 0.02, "%s : la télé est sur le plateau (%.2f, %.2f)" % [cle, boite.position.y, plateau])
		verifier(maxf(boite.size.x, boite.size.z) <= m.cote_case + 0.001 and boite.size.y > 0.15 and boite.size.y < 0.45,
				"%s : taille raisonnable (%.2f × %.2f m)" % [cle, maxf(boite.size.x, boite.size.z), boite.size.y])
	# Toujours au sol aussi (et plus grande qu'au-dessus d'un meuble).
	verifier(m.poses(tele) == 3, "trois télévisions sur trois meubles (%d)" % m.poses(tele))
	var sol: Vector2i = cases[36]
	verifier(m.place_libre(tele, sol) == MaMaison.SOL and m.poser(tele, sol), "télévision posée au sol")
	var au_sol: AABB = m.transformation_de(m.objet_en(sol)) * Assembleur.boite_modele(MaMaison.chemin_modele(tele))
	verifier(au_sol.position.y < 0.02 and au_sol.size.y > 0.3, "au sol, grande (%.2f m)" % au_sol.size.y)
	var attendu := m.objets.duplicate(true)
	d.fermer()
	principal.free()
	principal = await _principal_dans_ma_maison()
	verifier(principal.ma_maison.objets == attendu, "après la relance : les télévisions sur leurs meubles et au sol")
	principal.free()
	_remettre()


func test_ranger_le_meuble_du_dessous() -> void:
	_rediriger()
	Sauvegarde.ajouter_au_sac("cupcake")
	var principal: Node = await _principal_dans_ma_maison()
	var m: MaMaison = principal.ma_maison
	var table: Vector2i = m.cases_utilisables(0)[12]
	m.poser("offert:tableCoffee", table)
	m.poser("objet:cupcake", table)
	m.poser("offert:books", m.cases_utilisables(0)[3])
	verifier(m.objets.size() == 3 and m.porte_par(0) == 1, "la table porte le cupcake")
	principal.ouvrir_decoration()
	var d: Meubler = principal.meubler
	await get_tree().process_frame
	# L'appui long sur la table chargée range d'abord ce qui est dessus.
	d.appui(d.ecran_de_case(table))
	d.avancer(0.7)
	verifier(m.objets.size() == 2 and m.objet_en(table) == 0 and m.objet_dessus(table) < 0, "appui long : le cupcake est rangé")
	m.poser("objet:cupcake", table)
	# Ranger la table : ce qu'elle porte revient aussi dans la réserve.
	verifier(m.ranger(m.objet_en(table)) == "offert:tableCoffee", "table rangée")
	verifier(m.objets.size() == 1 and m.objets[0]["cle"] == "offert:books", "le cupcake est rangé avec elle")
	verifier(m.disponibles("objet:cupcake") == m.total("objet:cupcake") and m.disponibles("offert:tableCoffee") == Reglages.EXEMPLAIRES_GRATUITS,
			"les deux reviennent dans le panneau")
	verifier(Sauvegarde.placements().size() == 1, "écrit tout de suite")
	d.fermer()
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Défilement au doigt des listes (retour iPad)
# ---------------------------------------------------------------------------------------

## Le doigt, comme sur l'iPad : la souris imitée d'abord, puis l'événement tactile (index 0).
## `quoi` : "appui", "glisse" ou "lacher" ; `p` : point d'interface.
func _doigt(quoi: String, p: Vector2, relatif := Vector2.ZERO) -> void:
	var souris: InputEventMouse
	var tactile: InputEvent
	if quoi == "glisse":
		var mm := InputEventMouseMotion.new()
		mm.relative = relatif
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		souris = mm
		var g := InputEventScreenDrag.new()
		g.index = 0
		g.position = p
		g.relative = relatif
		tactile = g
	else:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = quoi == "appui"
		mb.button_mask = MOUSE_BUTTON_MASK_LEFT if mb.pressed else 0
		souris = mb
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = quoi == "appui"
		tactile = t
	souris.device = InputEvent.DEVICE_ID_EMULATION
	souris.position = p
	souris.global_position = p
	get_viewport().push_input(souris, true)
	get_viewport().push_input(tactile, true)


## Glisse le doigt de `depart` de `dy` (négatif : vers le haut) en 10 pas, une image par pas ;
## renvoie de combien la liste a défilé avant le lâcher, puis lâche.
func _glisser_liste(dt: DefilementTactile, depart: Vector2, dy: float) -> float:
	var barre := dt.conteneur.get_v_scroll_bar()
	var avant := barre.value
	_doigt("appui", depart)
	var p := depart
	for i in 10:
		p += Vector2(0, dy / 10.0)
		_doigt("glisse", p, Vector2(0, dy / 10.0))
		await get_tree().process_frame
	var defile := barre.value - avant
	_doigt("lacher", p)
	return defile


## Le bouton de la liste dont le centre est dans la partie visible, le plus bas possible.
func _bouton_visible(dt: DefilementTactile, bas := true) -> BaseButton:
	var zone := dt.conteneur.get_global_rect().grow(-20)
	var trouve: BaseButton = null
	for b in dt.conteneur.find_children("*", "BaseButton", true, false):
		var bouton := b as BaseButton
		if bouton.disabled or not zone.has_point(bouton.get_global_rect().get_center()):
			continue
		if trouve == null or (bouton.get_global_rect().position.y > trouve.get_global_rect().position.y) == bas:
			trouve = bouton
	return trouve


func test_defilement_au_doigt_decorer() -> void:
	_rediriger()
	for id: String in Recompenses.MEUBLES:
		Sauvegarde.ajouter_meuble(id)
	for id in ["cupcake", "sundae", "apple", "pineapple", "strawberry", "watermelon", "donut-sprinkles", "pancakes"]:
		Sauvegarde.ajouter_au_sac(id)
	var principal: Node = await _principal_dans_ma_maison()
	principal.ouvrir_decoration()
	var d: Meubler = principal.meubler
	# Lot « Sac à dos… » : la liste est rangée par onglets ; les gourmandises sont les plus nombreuses.
	d.montrer_categorie("miam")
	await get_tree().process_frame
	await get_tree().process_frame
	var dt := d.defilement_tactile
	var barre := dt.conteneur.get_v_scroll_bar()
	verifier(barre.size.x >= 24, "barre de défilement large (%.0f px)" % barre.size.x)
	verifier(barre.max_value - barre.page > 400, "la liste dépasse (%.0f px de plus)" % (barre.max_value - barre.page))
	# Glisser de 300 vers le haut en partant d'une vignette : la liste suit le doigt, rien n'est choisi.
	var b := _bouton_visible(dt)
	var depart := b.get_global_rect().get_center()
	var defile := await _glisser_liste(dt, depart, -300.0)
	verifier(absf(defile - 300.0) < 15.0, "glisser de 300 px fait défiler d'environ 300 px (%.0f)" % defile)
	await get_tree().process_frame
	verifier(d.choix == "", "le glissé ne choisit pas la vignette de départ")
	verifier(not b.is_pressed() if is_instance_valid(b) else true, "la vignette n'est plus enfoncée")
	# L'élan : la liste continue un peu après le lâcher, puis s'arrête.
	var au_lacher := barre.value
	for i in 3:
		await get_tree().process_frame
	verifier(barre.value > au_lacher, "élan : la liste continue après le lâcher (%.0f -> %.0f)" % [au_lacher, barre.value])
	# Un toucher pendant qu'elle file l'arrête sans rien choisir.
	var sous_le_doigt := dt.conteneur.get_global_rect().get_center()
	_doigt("appui", sous_le_doigt)
	await get_tree().process_frame
	_doigt("lacher", sous_le_doigt)
	await get_tree().process_frame
	verifier(dt.elan == 0.0 and d.choix == "", "toucher pendant l'élan : arrêt, rien de choisi")
	# Un toucher court sur une vignette : elle est choisie, la liste ne bouge pas.
	var v := _bouton_visible(dt, false)
	var cle: String = v.get_meta("cle", "")
	var position_liste := barre.value
	var centre := v.get_global_rect().get_center()
	_doigt("appui", centre)
	_doigt("glisse", centre + Vector2(3, 2), Vector2(3, 2))
	_doigt("lacher", centre + Vector2(3, 2))
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(d.choix == cle, "un toucher court choisit la vignette (%s)" % cle)
	verifier(absf(barre.value - position_liste) < 2.0, "et la liste reste où elle était (%.0f -> %.0f)" % [position_liste, barre.value])
	# Glisser vers le bas ramène la liste en haut, sans la dépasser.
	await _glisser_liste(dt, dt.conteneur.get_global_rect().get_center() + Vector2(0, -150), 300.0)
	await _glisser_liste(dt, dt.conteneur.get_global_rect().get_center() + Vector2(0, -150), 300.0)
	dt.elan = 0.0
	verifier(barre.value == 0.0, "en haut de la liste, elle s'arrête (%.0f)" % barre.value)
	d.fermer()
	principal.free()
	_remettre()


func test_defilement_au_doigt_atelier() -> void:
	_rediriger()
	var principal: Node = await _principal_dans_ma_maison()
	principal.ouvrir_atelier()
	var a: Atelier = principal.atelier
	a.montrer_onglet("maquillage")  # l'onglet le plus long (Visage)
	await get_tree().process_frame
	await get_tree().process_frame
	var dt: DefilementTactile = a.find_child("DefilementTactile", true, false)
	if not verifier(dt != null, "l'atelier a le défilement au doigt"):
		principal.free()
		_remettre()
		return
	var barre := dt.conteneur.get_v_scroll_bar()
	verifier(barre.size.x >= 24, "barre large (%.0f px)" % barre.size.x)
	var selection_avant := a.selection.duplicate()
	var b := _bouton_visible(dt)
	var defile := await _glisser_liste(dt, b.get_global_rect().get_center(), -300.0)
	await get_tree().process_frame
	verifier(absf(defile - 300.0) < 15.0, "atelier : glisser de 300 px fait défiler d'environ 300 px (%.0f)" % defile)
	verifier(a.selection == selection_avant, "atelier : le glissé n'essaie rien")
	dt.elan = 0.0
	var v := _bouton_visible(dt, false)
	var centre := v.get_global_rect().get_center()
	_doigt("appui", centre)
	_doigt("lacher", centre)
	await get_tree().process_frame
	verifier(a.selection != selection_avant and not a.selection.is_empty(), "atelier : un toucher court essaie la carte (%s)" % [a.selection])
	a.fermer()
	principal.free()
	_remettre()


## Retour iPad après l'étape 8 : à l'atelier, la fille est immobile et de face ; glisser le doigt
## sur elle (à gauche, hors du panneau) la fait tourner, avec un peu d'élan ; « De face » la remet
## de face ; la liste du panneau défile toujours au doigt sans la faire tourner.
func test_tourner_la_fille_au_doigt_atelier() -> void:
	_rediriger()
	var principal: Node = await _principal_dans_ma_maison()
	principal.ouvrir_atelier()
	var a: Atelier = principal.atelier
	a.montrer_onglet("maquillage")  # l'onglet le plus long (Visage)
	for i in 30:
		await get_tree().process_frame
	verifier(a.angle() == 0.0, "à l'ouverture : de face, immobile (%.3f rad après 30 images)" % a.angle())
	verifier(not a.bouton_face.visible, "« De face » caché quand elle est déjà de face")
	var ecran := get_viewport().get_visible_rect().size
	var panneau := a.get_node("Panneau") as Control
	var sur_elle := Vector2(panneau.get_global_rect().position.x * 0.3, ecran.y * 0.45)
	verifier(a.sur_zone_rotation(sur_elle), "la zone de la fille (à gauche) fait tourner")
	verifier(not a.sur_zone_rotation(panneau.get_global_rect().get_center()), "le panneau ne fait pas tourner")
	# Un toucher court sur elle ne la tourne pas.
	_doigt("appui", sur_elle)
	_doigt("glisse", sur_elle + Vector2(3, 1), Vector2(3, 1))
	_doigt("lacher", sur_elle + Vector2(3, 1))
	await get_tree().process_frame
	verifier(a.angle() == 0.0, "un toucher court ne la tourne pas")
	# Glisser lentement de 250 unités vers la droite (en s'arrêtant avant de lâcher) : elle tourne
	# d'environ 250 × RADIANS_PAR_UNITE, son devant vers la droite, et s'arrête (pas d'élan).
	var echelle := ecran.y / 820.0
	var p := sur_elle
	verifier(a.sur_zone_rotation(sur_elle + Vector2(250.0 * echelle, 0)), "le glissé reste sur la zone de la fille")
	_doigt("appui", p)
	for i in 10:
		p += Vector2(25.0 * echelle, 0)
		_doigt("glisse", p, Vector2(25.0 * echelle, 0))
		await get_tree().process_frame
	var attendu := 250.0 * Atelier.RADIANS_PAR_UNITE
	verifier(absf(a.angle() - attendu) < 0.05, "glisser de 250 la tourne de %.2f rad (%.2f)" % [attendu, a.angle()])
	var t0 := Time.get_ticks_msec()
	var images := 0
	while Time.get_ticks_msec() - t0 < 120 or images < 4:
		await get_tree().process_frame
		images += 1
	_doigt("lacher", p)
	var au_lacher := a.angle()
	for i in 5:
		await get_tree().process_frame
	verifier(absf(a.angle() - au_lacher) < 0.001, "doigt arrêté avant le lâcher : pas d'élan")
	verifier(a.bouton_face.visible, "tournée : « De face » apparaît")
	# Glisser vite vers la gauche et lâcher : un peu d'élan, qui s'éteint doucement.
	p = sur_elle + Vector2(100.0 * echelle, 0)
	verifier(a.sur_zone_rotation(p), "toujours sur la zone de la fille")
	_doigt("appui", p)
	for i in 6:
		p -= Vector2(25.0 * echelle, 0)
		_doigt("glisse", p, Vector2(-25.0 * echelle, 0))
		await get_tree().process_frame
	_doigt("lacher", p)
	var lache := a.angle()
	verifier(a.elan_rotation < 0.0, "élan vers la gauche au lâcher (%.2f rad/s)" % a.elan_rotation)
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(a.angle() < lache, "élan : elle continue un peu après le lâcher")
	var t1 := Time.get_ticks_msec()
	while a.elan_rotation != 0.0 and Time.get_ticks_msec() - t1 < 4000:
		await get_tree().process_frame
	verifier(a.elan_rotation == 0.0, "l'élan s'éteint de lui-même")
	var arretee := a.angle()
	for i in 10:
		await get_tree().process_frame
	verifier(a.angle() == arretee, "puis elle reste immobile")
	# Un glissé sur la liste du panneau la fait défiler, sans tourner la fille.
	var dt: DefilementTactile = a.find_child("DefilementTactile", true, false)
	var b := _bouton_visible(dt)
	var defile := await _glisser_liste(dt, b.get_global_rect().get_center(), -300.0)
	verifier(absf(defile - 300.0) < 15.0, "la liste défile toujours au doigt (%.0f)" % defile)
	verifier(a.angle() == arretee, "défiler la liste ne tourne pas la fille")
	# Un glissé horizontal sur le panneau ne la tourne pas non plus.
	dt.elan = 0.0
	var c := panneau.get_global_rect().get_center()
	_doigt("appui", c)
	for i in 5:
		_doigt("glisse", c + Vector2(30.0 * (i + 1), 0), Vector2(30, 0))
		await get_tree().process_frame
	_doigt("lacher", c + Vector2(150, 0))
	await get_tree().process_frame
	verifier(a.angle() == arretee, "glisser sur le panneau ne la tourne pas")
	# « De face » (un vrai toucher sur le bouton) : elle revient doucement de face, puis le bouton se cache.
	var bf := a.bouton_face.get_global_rect().get_center()
	verifier(not a.sur_zone_rotation(bf), "toucher « De face » ne fait pas tourner")
	_doigt("appui", bf)
	await get_tree().process_frame
	_doigt("lacher", bf)
	await get_tree().process_frame
	verifier(a.retour_face, "« De face » touché : retour doux")
	var t2 := Time.get_ticks_msec()
	while a.retour_face and Time.get_ticks_msec() - t2 < 3000:
		await get_tree().process_frame
	verifier(a.angle() == 0.0, "de nouveau de face (%.3f)" % a.angle())
	verifier(not a.bouton_face.visible, "« De face » se cache")
	# Fermer remet son orientation d'avant.
	a.tourner_de(1.0)
	a.fermer()
	verifier(principal.joueuse.get_node("Modele").rotation.y == 0.0, "fermer : le modèle reprend son orientation")
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Le temps de jeu du jour
# ---------------------------------------------------------------------------------------

func test_temps_seulement_en_jeu_libre() -> void:
	_rediriger()
	verifier(TempsJeu.restant() == 900.0, "15 minutes offertes (%.1f)" % TempsJeu.restant())
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	# Dehors (promenade jusqu'aux maisons de révision) : rien ne compte.
	_jouer(20.0)
	verifier(TempsJeu.restant() == 900.0, "sur la place : le temps ne baisse pas")
	# Révision : Apprendre, Interrogation (carte ouverte ou non), le coffre.
	for mode in ["decouvrir", "rappel", "coffre"]:
		await principal.entrer(1, mode)
		_jouer(30.0)
		verifier(TempsJeu.restant() == 900.0, "%s : le temps ne baisse pas" % mode)
		await principal.sortir()
	await principal.entrer(1, "rappel")
	principal.rappeler_cachette(0)
	verifier(get_tree().paused, "carte de rappel ouverte")
	_jouer(30.0)
	verifier(TempsJeu.restant() == 900.0, "carte de rappel : le temps ne baisse pas")
	principal.carte_rappel.fermer()
	await principal.sortir()
	# Ma maison, monde libre : il compte.
	await principal.entrer(6)
	_jouer(10.0)
	verifier_proche(TempsJeu.restant(), 890.0, 0.01, "Ma maison : 10 s de jeu")
	verifier(principal.bouton_temps.visible and principal.bouton_temps.text == "Encore 15 min", "temps discret en haut à gauche")
	# En pause : atelier, panneau du temps, espace parents, carte du monde figé.
	principal.ouvrir_atelier()
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 890.0, 0.01, "atelier : le temps ne baisse pas")
	principal.atelier.fermer()
	principal.bouton_temps.pressed.emit()
	verifier(principal.panneau_temps.visible and get_tree().paused, "panneau du temps (info), monde figé")
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 890.0, 0.01, "panneau du temps : pas de décompte")
	principal.panneau_temps.bouton_ok.pressed.emit()
	verifier(not get_tree().paused, "« Continuer » : le monde repart")
	principal.espace_parents.ouvrir()
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 890.0, 0.01, "espace parents : pas de décompte")
	principal.espace_parents.fermer()
	principal.figer(true)
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 890.0, 0.01, "monde figé : pas de décompte")
	principal.figer(false)
	# Décorer : c'est du jeu, le temps compte même si le monde est figé.
	principal.ouvrir_decoration()
	_jouer(10.0)
	verifier_proche(TempsJeu.restant(), 880.0, 0.01, "décorer : le temps compte")
	principal.meubler.fermer()
	# App en arrière-plan : rien.
	TempsJeu.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_jouer(30.0)
	verifier_proche(TempsJeu.restant(), 880.0, 0.01, "app en arrière-plan : pas de décompte")
	TempsJeu.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	# Plus d'une minute sans toucher l'écran : plus rien.
	TempsJeu.activite()
	for i in 70:
		TempsJeu.avancer(1.0)
	verifier_proche(TempsJeu.restant(), 820.0, 0.01, "sans toucher l'écran, le temps s'arrête après 60 s")
	_jouer(5.0)
	verifier_proche(TempsJeu.restant(), 815.0, 0.01, "un toucher : il repart")
	# Écrit dans la sauvegarde (toutes les 5 s et en sortant).
	await principal.sortir()
	verifier_proche(float(Sauvegarde.temps_jeu()["utilise"]), 85.0, 0.01, "temps joué écrit dans la sauvegarde")
	verifier(Sauvegarde.temps_jeu()["date"] == JOUR, "avec le jour")
	principal.free()
	_remettre()


## Règle de Damien (2 déc. 2026) : 15 minutes offertes, +5 par séance terminée, 45 par jour au plus
## (offertes comprises) ; plus aucun achat avec des étoiles.
func test_plafond_et_seances() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(23)
	verifier(TempsJeu.minutes_du_jour() == 15 and TempsJeu.restant() == 900.0, "15 minutes offertes")
	verifier(not TempsJeu.has_method("acheter") and not TempsJeu.has_method("achat_possible"), "plus d'achat de minutes")
	verifier(PanneauTemps.raison(TempsJeu.minutes_a_gagner()).contains("séance"), "le panneau propose une séance")
	for k in 6:
		verifier(TempsJeu.gagner_seance() == 5, "séance %d : +5 min" % (k + 1))
	verifier(TempsJeu.minutes_du_jour() == 45 and TempsJeu.restant() == 2700.0, "45 minutes au plus (%d)" % TempsJeu.minutes_du_jour())
	verifier(TempsJeu.gagner_seance() == 0 and TempsJeu.minutes_du_jour() == 45, "une séance de plus : rien au-delà de 45")
	verifier(TempsJeu.minutes_a_gagner() == 0, "plus rien à gagner aujourd'hui")
	verifier(Sauvegarde.etoiles() == 23, "aucune étoile dépensée (%d)" % Sauvegarde.etoiles())
	verifier(int(Sauvegarde.temps_jeu()["gagne"]) == 30 and Sauvegarde.temps_jeu()["date"] == JOUR, "30 minutes gagnées, écrites avec le jour")
	verifier(PanneauTemps.raison(0).contains("À demain"), "« Tu as assez joué pour aujourd'hui »")
	# Près du plafond : seulement ce qui manque (une ancienne sauvegarde avec 28 minutes gagnées).
	Sauvegarde.garder_temps_jeu({"date": JOUR, "utilise": 0.0, "gagne": 28})
	verifier(TempsJeu.minutes_a_gagner() == 2 and TempsJeu.gagner_seance() == 2 and TempsJeu.minutes_du_jour() == 45,
			"28 minutes gagnées : la séance n'en donne que 2")
	# Le décompte ne dépasse jamais ce qu'il reste.
	var principal: Node = await _principal_dans_ma_maison()
	for i in 60:
		_jouer(50.0)
	verifier(TempsJeu.restant() == 0.0, "tout est joué")
	verifier(float(Sauvegarde.temps_jeu()["utilise"]) <= 2700.0, "jamais plus de 45 minutes comptées")
	principal.free()
	_remettre()


func test_nouveau_jour() -> void:
	_rediriger()
	var principal: Node = await _principal_dans_ma_maison()
	_jouer(4.0)
	_jouer(4.0)
	verifier(TempsJeu.gagner_seance() == 5, "une séance")
	verifier_proche(TempsJeu.restant(), 1200.0 - 8.0, 0.01, "20 minutes, 8 s jouées")
	# Minuit passe.
	_jour = "2026-12-03"
	verifier(TempsJeu.restant() == 900.0 and TempsJeu.minutes_du_jour() == 15, "nouveau jour : 15 minutes offertes de nouveau")
	verifier(TempsJeu.minutes_a_gagner() == 5, "les séances donnent de nouveau du temps")
	_jouer(6.0)
	var t := Sauvegarde.temps_jeu()
	verifier(t["date"] == "2026-12-03" and is_equal_approx(float(t["utilise"]), 6.0) and int(t["gagne"]) == 0,
			"le jour d'avant est oublié dans la sauvegarde (%s)" % str(t))
	principal.free()
	_remettre()


func test_fin_du_temps_retour_sur_la_place() -> void:
	_rediriger()
	Sauvegarde.ajouter_au_sac("cupcake")
	var principal: Node = await _principal_dans_ma_maison()
	_jouer(890.0)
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
	verifier(not panneau.bouton_reviser.visible and panneau.find_child("Acheter", true, false) == null, "plus d'achat proposé")
	verifier(panneau._raison.text.contains("séance"), "il propose une séance pour 5 minutes de plus (%s)" % panneau._raison.text)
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
	verifier(panneau.bouton_reviser.visible and panneau.bouton_reviser.text == "Aller réviser", "« Aller réviser » proposé")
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
	# « Aller réviser » : sur la place ; une séance terminée donne 5 minutes, et on entre.
	principal.demander_entree(6)
	panneau.bouton_reviser.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.maison_actuelle == 0 and not panneau.visible and not get_tree().paused, "« Aller réviser » : sur la place")
	verifier(TempsJeu.gagner_seance() == 5, "une séance terminée : +5 min")
	principal.demander_entree(6)
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(principal.maison_actuelle == 6 and TempsJeu.restant() == 300.0 and Sauvegarde.etoiles() == 0,
			"5 minutes de plus, on entre (sans étoiles)")
	_jouer(300.0)
	verifier(vu.size() == 2 and panneau.visible, "le nouvel épuisement est signalé")
	principal.free()
	_remettre()
