extends "res://tests/cas_de_test.gd"
## Lot « Sac à dos, valise, cuisine et salle de bain » (demande de l'enfant) : les objets de Décorer de
## la cuisine, de la salle de bain et de la chambre (CatalogueDeco : onglets de Décorer, posés et
## sauvegardés, baignoire sur deux cases, au Magasin de meubles), leurs actions (se laver les mains,
## cuisiner, ouvrir le frigo, prendre un bain, une douche, tirer la chasse), et le sac à dos et la valise
## (Bagages, SuiteBagages, PanneauSac, ObjetsDehors) : prendre, mettre, sortir, laisser, capacité, et la
## conservation exacte des objets (jamais perdus, jamais doublés) à travers les sauvegardes et les lieux.
## La Sauvegarde est redirigée vers user://tests_sac_a_dos/… ; le temps de jeu ne tourne pas.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")

var _dossier := ""
var _chemin := ""


func _init() -> void:
	_dossier = "user://tests_sac_a_dos/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.set_process(false)
	_chemin = _dossier + "sauvegarde_%d.json" % randi()
	Sauvegarde.utiliser(_chemin)
	# Ma maison vide au départ (une sauvegarde neuve a sa bonbonnière depuis le schéma 12 : test_bonbonniere.gd).
	Sauvegarde.garder_placements([])


func _remettre() -> void:
	get_tree().paused = false
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _principal(numero := 6) -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	if numero != 0:
		await principal.entrer(numero)
	return principal


func _attendre(secondes: float) -> void:
	for i in int(round(secondes * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


## Pose la joueuse en `p` (repère de la maison ou du village), tournée vers `regard` (radians).
func _poser_joueuse(principal: Node, p: Vector3, regard := 0.0) -> void:
	var joueuse: Joueuse = principal.joueuse
	var repere: Node3D = principal.interieur if principal.interieur else principal.village
	joueuse.global_position = repere.to_global(p) + Vector3(0, 0.03, 0)
	joueuse.rotation.y = regard
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()


## Combien d'exemplaires de `cle` sont quelque part : posés, dans la réserve de Décorer, dans un sac,
## dehors. Doit toujours être le total.
func _partout(m: MaMaison, cle: String) -> int:
	return m.poses(cle) + m.disponibles(cle) + Bagages.hors_maison(cle)


# ---------------------------------------------------------------------------------------
# Les nouveaux objets de Décorer
# ---------------------------------------------------------------------------------------

func test_catalogue_cuisine_salle_de_bain() -> void:
	_rediriger()
	var ids := CatalogueDeco.catalogue()
	verifier(ids.size() >= 35, "au moins 35 nouveaux objets (%d)" % ids.size())
	var par_categorie := {}
	for id in ids:
		var cle := "deco:" + id
		verifier(Assembleur.modele_existe(MaMaison.chemin_modele(cle)), "modèle de %s" % cle)
		verifier(MaMaison.vignette(cle) != null, "vignette de %s" % cle)
		verifier(not MaMaison.nom(cle).contains(":") and MaMaison.nom(cle) != id, "nom lisible de %s" % cle)
		var c := CatalogueDeco.categorie(cle)
		verifier(CatalogueDeco.CATEGORIES.has(c), "%s dans un onglet connu (%s)" % [cle, c])
		par_categorie[c] = int(par_categorie.get(c, 0)) + 1
		verifier(MaMaison.toutes_les_cles().has(cle), "%s dans Décorer" % cle)
	verifier(int(par_categorie.get("cuisine", 0)) >= 15 and int(par_categorie.get("bain", 0)) >= 6,
			"une vraie cuisine et une vraie salle de bain (%s)" % [par_categorie])
	# Chaque clé de Décorer a un onglet, et chaque onglet a quelque chose.
	var onglets := {}
	for cle in MaMaison.toutes_les_cles():
		onglets[CatalogueDeco.categorie(cle)] = true
	for c: String in CatalogueDeco.CATEGORIES:
		verifier(onglets.has(c), "l'onglet « %s » n'est pas vide" % CatalogueDeco.CATEGORIES[c])
		verifier(MaMaison.vignette("x:" + str(CatalogueDeco.ICONES_CATEGORIES[c])) != null or
				MaMaison.vignette("deco:" + str(CatalogueDeco.ICONES_CATEGORIES[c])) != null, "icône de l'onglet %s" % c)
	# Gourmandises de la cuisine : petits objets qui se mangent ; la vaisselle se pose sur un meuble.
	verifier(MaMaison.est_petit("deco:pizza") and MaMaison.est_food("deco:pizza") and MaMaison.est_petit("deco:bowl"),
			"gourmandises et vaisselle : petits objets du Food Kit")
	verifier(MaMaison.est_support("deco:kitchenCabinet") and MaMaison.est_long("deco:bathtub")
			and not MaMaison.est_long("deco:shower"), "meubles de cuisine porteurs, baignoire longue")
	_remettre()


func test_onglets_de_decorer() -> void:
	_rediriger()
	var principal: Node = await _principal()
	principal.ouvrir_decoration()
	var d: Meubler = principal.meubler
	await get_tree().process_frame
	verifier(d.onglets.size() == CatalogueDeco.CATEGORIES.size(), "un onglet par catégorie (%d)" % d.onglets.size())
	for c: String in CatalogueDeco.CATEGORIES:
		(d.onglets[c] as Button).pressed.emit()
		await get_tree().process_frame
		verifier(d.categorie == c, "toucher l'onglet %s le montre" % c)
		var cles: Array = []
		for e: Dictionary in principal.ma_maison.inventaire(c):
			cles.append(e["cle"])
		verifier(not cles.is_empty() and cles.all(func(k: String) -> bool: return CatalogueDeco.categorie(k) == c),
				"l'onglet %s ne montre que ses objets (%d)" % [c, cles.size()])
	(d.onglets["bain"] as Button).pressed.emit()
	await get_tree().process_frame
	verifier(d.vignette_de("deco:bathtub") != null, "la baignoire est dans l'onglet Salle de bain")
	verifier(d.vignette_de("deco:kitchenStove") != null and d.categorie == "cuisine", "choisir un objet d'un autre onglet y passe")
	principal.free()
	_remettre()


func test_poser_et_relire_cuisine_et_bain() -> void:
	_rediriger()
	var principal: Node = await _principal()
	var m: MaMaison = principal.ma_maison
	# La cuisine au sud-ouest du séjour, la salle de bain au nord de la chambre.
	verifier(m.poser("deco:kitchenCabinet", Vector2i(0, 6), 1), "un meuble de cuisine")
	verifier(m.poser("deco:kitchenMicrowave", Vector2i(0, 6), 1), "un micro-ondes posé dessus")
	verifier(m.objets[1]["dessus"], "le micro-ondes est sur le meuble")
	verifier(m.poser("deco:pot", Vector2i(0, 6)) == false, "pas deux petits objets sur un meuble")
	verifier(m.poser("deco:kitchenStove", Vector2i(0, 5), 1), "une cuisinière")
	# La baignoire : deux cases dans sa longueur, dans la même pièce.
	verifier(m.place_libre("deco:bathtub", Vector2i(7, 0), -1, 0) == MaMaison.IMPOSSIBLE,
			"pas de baignoire à cheval sur deux pièces")
	verifier(m.poser("deco:bathtub", Vector2i(8, 0), 0), "une baignoire dans la chambre")
	var bain := m.objets.size() - 1
	verifier(m.objet_en(Vector2i(9, 0)) == bain and m.objet_en(Vector2i(8, 0)) == bain, "elle prend deux cases")
	verifier(not m.poser("deco:toilet", Vector2i(9, 0)), "rien sur sa deuxième case")
	verifier(m.poser("deco:toilet", Vector2i(10, 0)), "des toilettes à côté")
	var t := m.transformation_de(bain)
	var boite := t * Assembleur.boite_modele(MaMaison.chemin_modele("deco:bathtub"))
	verifier(boite.size.x > 1.1 and boite.size.x < 1.55, "baignoire longue de presque deux cases (%.2f m)" % boite.size.x)
	m.tourner(bain)
	verifier(int(m.objets[bain]["angle"]) != 0 and m.place_libre("deco:bathtub", m.objets[bain]["case"], bain) == MaMaison.SOL,
			"elle tourne là où sa deuxième case est libre")
	var avant: Array = m.objets.duplicate(true)
	await principal.sortir()
	# Relue depuis le fichier (comme à la relance du jeu).
	Sauvegarde.utiliser(_chemin)
	await principal.entrer(6)
	m = principal.ma_maison
	verifier(m.objets.size() == avant.size(), "tout est relu (%d / %d)" % [m.objets.size(), avant.size()])
	for k in mini(avant.size(), m.objets.size()):
		verifier(m.objets[k]["cle"] == avant[k]["cle"] and m.objets[k]["case"] == avant[k]["case"]
				and m.objets[k]["angle"] == avant[k]["angle"] and m.objets[k]["dessus"] == avant[k]["dessus"],
				"%s relu à sa place" % avant[k]["cle"])
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Les actions de la cuisine et de la salle de bain
# ---------------------------------------------------------------------------------------

func _maison_amenagee() -> Node:
	Sauvegarde.garder_placements([
		{"cle": "deco:kitchenFridge", "piece": 0, "case": [0, 4], "angle": 1, "dessus": false},
		{"cle": "deco:kitchenStove", "piece": 0, "case": [0, 5], "angle": 1, "dessus": false},
		{"cle": "deco:kitchenSink", "piece": 0, "case": [0, 6], "angle": 1, "dessus": false},
		{"cle": "deco:pizza", "piece": 0, "case": [2, 6], "angle": 0, "dessus": false},
		{"cle": "deco:bathtub", "piece": 1, "case": [0, 0], "angle": 0, "dessus": false},
		{"cle": "deco:bathroomSinkSquare", "piece": 1, "case": [2, 0], "angle": 0, "dessus": false},
		{"cle": "deco:toilet", "piece": 1, "case": [3, 0], "angle": 0, "dessus": false},
		{"cle": "deco:shower", "piece": 1, "case": [4, 0], "angle": 0, "dessus": false},
	])
	return await _principal()


func _element(actions: ActionsMaison, cle: String) -> int:
	for k in actions.elements.size():
		if str(actions.elements[k]["id"]).begins_with(cle + "@"):
			return k
	return -1


func test_actions_cuisine_et_salle_de_bain() -> void:
	_rediriger()
	var principal: Node = await _maison_amenagee()
	var a: ActionsMaison = principal.actions_maison
	var attendus := {"deco:kitchenSink": ["laver", "Se laver les mains"], "deco:bathroomSinkSquare": ["laver", "Se laver les mains"],
			"deco:kitchenStove": ["cuisiner", "Cuisiner"], "deco:kitchenFridge": ["frigo", "Ouvrir le frigo"],
			"deco:shower": ["douche", "Prendre une douche"], "deco:toilet": ["chasse", "Tirer la chasse"],
			"deco:bathtub": ["bain", "Prendre un bain"], "deco:pizza": ["manger", "Manger"]}
	for cle: String in attendus:
		var k := _element(a, cle)
		if not verifier(k >= 0, "%s est utilisable" % cle):
			continue
		verifier(a.elements[k]["action"] == attendus[cle][0] and a.libelle(k) == attendus[cle][1],
				"%s : « %s » (%s, « %s »)" % [cle, attendus[cle][1], a.elements[k]["action"], a.libelle(k)])
	# Chaque action d'un coup : son effet pendant, plus rien après ; elle est libre à la fin.
	for cle: String in ["deco:kitchenSink", "deco:kitchenStove", "deco:kitchenFridge", "deco:shower", "deco:toilet"]:
		var k := _element(a, cle)
		verifier(a.utiliser(k), "%s commence" % cle)
		await _attendre(1.0)
		var effets := a.get_children().filter(func(n: Node) -> bool: return n is EffetsMaison)
		match cle:
			"deco:kitchenSink":
				verifier(effets.any(func(n: EffetsMaison) -> bool: return n.genre == "eau"), "l'eau coule")
			"deco:kitchenStove":
				verifier(effets.any(func(n: EffetsMaison) -> bool: return n.genre == "vapeur") and a.get_node_or_null("Marmite") != null,
						"une marmite qui fume")
			"deco:shower":
				verifier(effets.any(func(n: EffetsMaison) -> bool: return n.genre == "douche"), "il pleut sous la douche")
				verifier(a.get_node_or_null("Cabine") != null, "la cabine est transparente pendant la douche")
			"deco:kitchenFridge":
				await _attendre(0.5)
				var sq: Skeleton3D = a._personnage().squelette
				verifier(sq.get_node_or_null("EnMain") != null, "une glace à l'eau dans sa main")
		verifier(principal.joueuse.occupee, "%s : occupée pendant l'action" % cle)
		await _attendre(4.5)
		verifier(a.action == "" and not principal.joueuse.occupee, "%s : finie, elle est libre" % cle)
		verifier(a.get_children().filter(func(n: Node) -> bool: return n is EffetsMaison).is_empty()
				and a.get_node_or_null("Marmite") == null and a.get_node_or_null("Cabine") == null,
				"%s : plus d'effet après" % cle)
	var douche: Dictionary = a.elements[_element(a, "deco:shower")]
	verifier(principal.ma_maison.caches.is_empty(), "la douche est remontrée")
	var pied := a.to_local(principal.joueuse.global_position)
	verifier(ActionsMaison.distance_a(douche, pied) > 0.05, "elle est ressortie de la douche")
	# Le bain : assise au fond, dans la mousse, « Sortir du bain ».
	var k_bain := _element(a, "deco:bathtub")
	verifier(a.utiliser(k_bain), "le bain commence")
	await _attendre(0.6)
	var mousse := a.get_children().filter(func(n: Node) -> bool: return n is EffetsMaison and n.genre == "mousse")
	verifier(mousse.size() == 1, "la baignoire est pleine de mousse")
	var cible := a.cible_proche(principal.joueuse.global_position)
	verifier(cible.get("texte", "") == "Sortir du bain" and int(cible.get("indice", 0)) == -1, "le bouton : « Sortir du bain »")
	var b: AABB = a.elements[k_bain]["boite"]
	var modele: Node3D = principal.joueuse.get_node("Modele")
	var hanches := modele.global_position.y + ActionsMaison.ASSISE["fesses"]
	verifier(hanches > b.position.y and hanches < b.end.y, "assise dans la baignoire, sous le bord (%.2f, %.2f..%.2f)" % [hanches, b.position.y, b.end.y])
	var p := a.to_local(principal.joueuse.global_position)
	verifier(b.grow(0.05).has_point(Vector3(p.x, b.get_center().y, p.z)), "au-dessus de la baignoire")
	a.terminer()
	await _attendre(0.8)
	verifier(a.action == "" and a.get_children().filter(func(n: Node) -> bool: return n is EffetsMaison).is_empty(),
			"sortie du bain : debout, plus de mousse")
	p = a.to_local(principal.joueuse.global_position)
	verifier(not b.has_point(Vector3(p.x, b.get_center().y, p.z)), "debout hors de la baignoire")
	# Figer le monde (Décorer) pendant le bain : tout s'arrête proprement.
	a.utiliser(k_bain)
	await _attendre(0.5)
	principal.figer(true)
	verifier(a.action == "" and modele.position == Vector3.ZERO, "figer : elle sort du bain")
	await get_tree().process_frame
	verifier(a.get_children().filter(func(n: Node) -> bool: return n is EffetsMaison).is_empty(), "figer : plus de mousse")
	principal.figer(false)
	principal.free()
	_remettre()


# ---------------------------------------------------------------------------------------
# Les règles des bagages
# ---------------------------------------------------------------------------------------

func test_regles_des_bagages() -> void:
	_rediriger()
	verifier(not Bagages.porte_un_bagage() and Bagages.pour_mettre() == "", "au départ : aucun bagage")
	verifier(not Bagages.mettre(Bagages.SAC, "objet:cupcake"), "rien dans un sac qu'elle ne porte pas")
	verifier(Bagages.porter(Bagages.SAC) and not Bagages.porter(Bagages.SAC), "elle prend le sac à dos, une fois")
	verifier(Bagages.porte(Bagages.SAC) and Bagages.possedes() == [Bagages.SAC], "il est à elle et sur elle")
	for i in 6:
		verifier(Bagages.pour_mettre() == Bagages.SAC and Bagages.mettre(Bagages.SAC, "objet:cupcake"), "objet %d dans le sac" % (i + 1))
	verifier(Bagages.place(Bagages.SAC) == 0 and Bagages.pour_mettre() == "", "6 au plus dans le sac à dos")
	verifier(not Bagages.mettre(Bagages.SAC, "objet:apple"), "le sac plein n'en prend plus")
	Bagages.porter(Bagages.VALISE)
	verifier(Bagages.portes() == [Bagages.SAC, Bagages.VALISE] and Bagages.pour_mettre() == Bagages.VALISE,
			"le sac plein : la valise prend la suite")
	for i in 12:
		Bagages.mettre(Bagages.VALISE, "deco:glass")
	verifier(Bagages.contenu(Bagages.VALISE).size() == 12 and not Bagages.mettre(Bagages.VALISE, "deco:glass"), "12 au plus dans la valise")
	verifier(Bagages.hors_maison("objet:cupcake") == 6 and Bagages.hors_maison("deco:glass") == 12, "on compte ce qui est dans les sacs")
	# Sortir puis remettre à sa place (pas de place pour le poser).
	var cle := Bagages.retirer(Bagages.SAC, 2)
	verifier(cle == "objet:cupcake" and Bagages.contenu(Bagages.SAC).size() == 5, "sortir un objet")
	Bagages.remettre(Bagages.SAC, 2, cle)
	verifier(Bagages.contenu(Bagages.SAC).size() == 6, "le remettre (pas de place pour le poser)")
	verifier(Bagages.retirer(Bagages.SAC, 9) == "", "rien au rang 9")
	# Dehors : posé, compté, repris à 5 cm près.
	verifier(Bagages.deposer("deco:pizza", Bagages.LIEU_VILLAGE, Vector2(1.5, 2.0), 0.3), "posé dehors")
	verifier(Bagages.hors_maison("deco:pizza") == 1 and Bagages.dehors().size() == 1, "compté dehors")
	verifier(Bagages.reprendre(Bagages.LIEU_VILLAGE, Vector2(1.6, 2.0)) == "", "pas repris de trop loin")
	verifier(Bagages.reprendre(Bagages.LIEU_VILLAGE, Vector2(1.52, 2.01)) == "deco:pizza" and Bagages.dehors().is_empty(), "repris")
	for i in Bagages.DEHORS_MAX:
		Bagages.deposer("objet:apple", Bagages.LIEU_VILLAGE, Vector2(i * 0.3, 0), 0.0)
	verifier(Bagages.dehors_plein() and not Bagages.deposer("objet:apple", Bagages.LIEU_VILLAGE, Vector2(-5, 0), 0.0),
			"%d objets dehors au plus" % Bagages.DEHORS_MAX)
	# Laisser à la maison : il garde ce qu'il contient.
	verifier(Bagages.laisser(Bagages.VALISE) and not Bagages.porte(Bagages.VALISE), "laisser la valise")
	verifier(Bagages.contenu(Bagages.VALISE).size() == 12 and Bagages.hors_maison("deco:glass") == 12, "elle garde son contenu")
	verifier(Bagages.porter(Bagages.VALISE) and Bagages.contenu(Bagages.VALISE).size() == 12, "reprise avec tout dedans")
	# Tout est relu du fichier à l'identique.
	var avant := Sauvegarde.bagages()
	Sauvegarde.utiliser(_chemin)
	verifier(Sauvegarde.bagages() == avant, "relu à l'identique")
	_remettre()


func test_migration_schema_9_vers_10() -> void:
	var chemin := _dossier + "schema9.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 9, "etoiles": 21, "sac": {"cupcake": 2},
			"magasin": {"pris": {"meuble:radio": 1}},
			"maison": {"objets": [{"cle": "objet:cupcake", "piece": 0, "case": [4, 4], "angle": 0, "dessus": false}]}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	verifier(SauvegardeScript.SCHEMA >= 10, "schéma actuel : 10 ou plus (11 depuis l'école)")
	verifier(s.schema_lu == 9 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 9 lu, migré au schéma actuel")
	verifier(s.bagages() == {"possedes": [], "portes": [], "contenus": {"sac_a_dos": [], "valise": []}, "dehors": []},
			"aucun bagage au départ")
	verifier(s.etoiles() == 21 and s.quantite("cupcake") == 2 and s.pris_au_magasin("meuble:radio") == 1
			and s.placements().size() == 2, "le reste est gardé (et la bonbonnière, schéma 12)")
	s.enregistrer()
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA and lu.has("bagages"), "écrit au schéma actuel")
	# Des données abîmées : nettoyées.
	var propre: Dictionary = SauvegardeScript.bagages_propres({"possedes": ["valise", "valise", "chapeau", 3],
			"portes": ["sac_a_dos", "valise"], "contenus": {"valise": ["objet:apple", 4, "sanscle", "deco:glass"],
			"sac_a_dos": "rien"}, "dehors": [{"cle": "objet:apple", "position": [1, 2]}, {"cle": "x"}, "n'importe quoi"]})
	verifier(propre["possedes"] == ["valise"] and propre["portes"] == ["valise"], "seulement de vrais bagages, portés s'ils sont à elle (%s)" % [propre])
	verifier(propre["contenus"] == {"sac_a_dos": [], "valise": ["objet:apple", "deco:glass"]}, "contenus propres (%s)" % [propre["contenus"]])
	verifier(propre["dehors"] == [{"cle": "objet:apple", "lieu": 0, "position": [1.0, 2.0], "angle": 0.0}], "dehors propre")
	var trop: Array = []
	for i in 20:
		trop.append("deco:glass")
	verifier(SauvegardeScript.bagages_propres({"contenus": {"sac_a_dos": trop}})["contenus"]["sac_a_dos"].size() == 6,
			"jamais plus que la place")
	verifier(SauvegardeScript.bagages_propres("n'importe quoi")["possedes"] == [], "pas un dictionnaire : vide")
	s.free()


# ---------------------------------------------------------------------------------------
# Dans le jeu : prendre, mettre, sortir, laisser ; rien ne se perd, rien ne se double
# ---------------------------------------------------------------------------------------

func test_coin_des_bagages_et_porter() -> void:
	_rediriger()
	var principal: Node = await _principal()
	var suite: SuiteBagages = principal.bagages
	verifier(suite.coin != Vector3.INF and suite.ma_maison == principal.ma_maison, "Ma maison a un coin des bagages")
	var coin: Node3D = principal.ma_maison.get_node_or_null("CoinBagages")
	verifier(coin != null and coin.get_node_or_null("SacAccroche") != null and coin.get_node_or_null("ValiseDebout") != null,
			"le sac à dos à sa patère, la valise dessous")
	verifier(not principal.bouton_sac.visible, "pas de « Mon sac » sans bagage")
	# Devant le coin : « Prendre le sac à dos », puis « Prendre la valise ».
	_poser_joueuse(principal, suite.coin + Vector3(-0.2, 0, 0.75), PI)
	await get_tree().physics_frame
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_action.visible and principal.bouton_action.text == "Prendre le sac à dos",
			"gros bouton : « Prendre le sac à dos » (« %s »)" % principal.bouton_action.text)
	principal._action()
	await get_tree().process_frame
	verifier(Bagages.porte(Bagages.SAC), "elle porte le sac à dos")
	var sq: Skeleton3D = principal.joueuse.get_node("Modele").personnage.squelette
	var attache := sq.get_node_or_null("SacADos") as BoneAttachment3D
	verifier(attache != null and attache.bone_name == "spine_03" and suite.sac != null and suite.sac.is_visible_in_tree(),
			"le sac est sur son dos (os spine_03)")
	if suite.sac:
		var dos: Vector3 = principal.joueuse.to_local(suite.sac.global_position)
		verifier(dos.z < -0.05 and dos.y > 0.4 and dos.y < 1.0, "dans son dos, à hauteur du dos (%s)" % dos)
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_action.text == "Prendre la valise", "puis « Prendre la valise »")
	principal._action()
	await _attendre(0.2)
	verifier(Bagages.porte(Bagages.VALISE) and suite.valise.visible, "la valise la suit")
	verifier(principal.ma_maison.get_node_or_null("CoinBagages/ValiseDebout") == null
			and principal.ma_maison.get_node_or_null("CoinBagages/SacAccroche") == null, "le coin est vide")
	verifier(principal.bouton_sac.visible, "« Mon sac » apparaît")
	# La valise roule derrière elle et ne la quitte pas.
	var joueuse: Joueuse = principal.joueuse
	_poser_joueuse(principal, Vector3(-1.0, 0, 1.0), PI)
	await _attendre(0.2)
	for i in 90:
		joueuse.velocity = Vector3(0, joueuse.velocity.y, -1.6)
		joueuse.rotation.y = PI
		await get_tree().physics_frame
	var ecart := Vector2(suite.valise.global_position.x - joueuse.global_position.x,
			suite.valise.global_position.z - joueuse.global_position.z)
	verifier(ecart.length() > 0.3 and ecart.length() < 0.9 and ecart.y > 0.2, "la valise roule derrière elle (%s)" % ecart)
	# Elle sort : la valise et le sac l'accompagnent ; ils se replacent près d'elle.
	await principal.sortir()
	await _attendre(0.1)
	verifier(Bagages.porte_un_bagage() and principal.bouton_sac.visible, "dehors aussi, avec ses bagages")
	verifier(suite.valise.global_position.distance_to(joueuse.global_position) < 1.2, "la valise est revenue près d'elle")
	principal.free()
	_remettre()


func test_mettre_sortir_et_conserver() -> void:
	_rediriger()
	Bagages.porter(Bagages.SAC)
	var principal: Node = await _principal()
	var m: MaMaison = principal.ma_maison
	var cle := "deco:cup-coffee"
	var total := m.total(cle)
	verifier(m.poser("deco:table", Vector2i(3, 4)) and m.poser(cle, Vector2i(3, 4)), "une tasse sur une table")
	verifier(_partout(m, cle) == total, "au départ, tout est compté (%d)" % total)
	# Près de la tasse : « Mettre dans le sac ».
	_poser_joueuse(principal, m.centre_case(Vector2i(3, 4)) + Vector3(0, 0, 0.75), PI)
	await get_tree().physics_frame
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_mettre.visible and principal.bouton_mettre.text == "Mettre dans le sac",
			"« Mettre dans le sac » près de la tasse")
	verifier(principal.objet_a_mettre().get("cle", "") == cle, "c'est la tasse qu'on met (pas la table)")
	principal.bouton_mettre.pressed.emit()
	verifier(Bagages.contenu(Bagages.SAC) == [cle] and m.poses(cle) == 0, "la tasse est dans le sac, plus sur la table")
	verifier(_partout(m, cle) == total and m.disponibles(cle) == total - 1, "ni perdue ni doublée (réserve : %d)" % m.disponibles(cle))
	var lu = SauvegardeScript.lire_fichier(_chemin)
	verifier(lu["bagages"]["contenus"]["sac_a_dos"] == [cle] and lu["maison"]["objets"].size() == 1, "écrit d'un coup : dans le sac, plus posée")
	# On ne met pas un meuble dans un sac.
	_poser_joueuse(principal, m.centre_case(Vector2i(3, 4)) + Vector3(0, 0, 0.75), PI)
	principal._mettre_a_jour_boutons(true)
	verifier(principal.objet_a_mettre().is_empty() and not principal.bouton_mettre.visible, "pas de table dans le sac")
	# Relance du jeu : la tasse est toujours dans le sac, toujours pas sur la table.
	await principal.sortir()
	Sauvegarde.utiliser(_chemin)
	await principal.entrer(6)
	m = principal.ma_maison
	verifier(Bagages.contenu(Bagages.SAC) == [cle] and m.poses(cle) == 0 and _partout(m, cle) == total, "relu : toujours dans le sac")
	# Une sauvegarde abîmée (la tasse posée ET dans le sac) : elle n'est posée qu'une fois au plus.
	var bruts := Sauvegarde.placements()
	for i in total:
		bruts.append({"cle": cle, "piece": 0, "case": [4, 3 + i], "angle": 0, "dessus": false})
	Sauvegarde.garder_placements(bruts)
	await principal.sortir()
	await principal.entrer(6)
	m = principal.ma_maison
	verifier(m.poses(cle) == total - 1 and _partout(m, cle) == total, "jamais doublée (%d posées)" % m.poses(cle))
	for i in range(m.objets.size() - 1, -1, -1):
		if m.objets[i]["cle"] == cle:
			m.ranger(i)
	# « Sortir » dans Ma maison : posée devant elle.
	_poser_joueuse(principal, Vector3(0.4, 0, 0.4), PI)
	await get_tree().physics_frame
	principal.ouvrir_sac()
	var panneau: PanneauSac = principal.panneau_sac
	verifier(panneau.visible and get_tree().paused and panneau.lieu == "maison", "« Mon sac » : le panneau, monde figé")
	verifier(panneau.bouton_sortir.visible and panneau.bouton_sortir.disabled, "« Sortir » attend qu'on choisisse")
	var b := panneau.case_objet(Bagages.SAC, 0)
	verifier(b != null and str(b.get_meta("cle")) == cle, "la tasse est dans la première case")
	b.pressed.emit()
	verifier(panneau.choix_rang == 0 and not panneau.bouton_sortir.disabled, "toucher la tasse la choisit")
	panneau.bouton_sortir.pressed.emit()
	verifier(not panneau.visible and not get_tree().paused, "le panneau se ferme")
	verifier(Bagages.contenu(Bagages.SAC).is_empty() and m.poses(cle) == 1 and _partout(m, cle) == total, "sortie : posée dans Ma maison")
	var o: Dictionary = m.objets[m.objets.size() - 1]
	var c := m.centre_case(o["case"])
	var pied := m.to_local(principal.joueuse.global_position)
	verifier(o["cle"] == cle and m.piece_de_case(o["case"]) == 0 and Vector2(c.x - pied.x, c.z - pied.z).length() < 1.7
			and o["case"] != m.case_de(pied), "devant elle, dans sa pièce (case %s)" % o["case"])
	verifier(m.caches.size() == 1, "cachée pendant qu'elle vole hors du sac")
	await _attendre(0.8)
	verifier(m.caches.is_empty(), "puis posée pour de bon")
	principal.free()
	_remettre()


func test_sortir_dehors_et_ailleurs() -> void:
	_rediriger()
	Bagages.porter(Bagages.SAC)
	Bagages.mettre(Bagages.SAC, "objet:cupcake")
	Bagages.mettre(Bagages.SAC, "deco:pizza")
	Bagages.mettre(Bagages.SAC, "offert:books")
	var principal: Node = await _principal(0)
	_poser_joueuse(principal, Vector3(0, 0, 6.0), 0.0)
	await get_tree().physics_frame
	verifier(principal.bouton_sac.visible, "« Mon sac » dans le village")
	principal.ouvrir_sac()
	verifier(principal.panneau_sac.lieu == "dehors" and principal.panneau_sac.bouton_sortir.visible, "dehors, on peut sortir")
	principal.panneau_sac.choisir(Bagages.SAC, 1)
	principal.panneau_sac.bouton_sortir.pressed.emit()
	verifier(Bagages.contenu(Bagages.SAC) == ["objet:cupcake", "offert:books"], "la pizza est sortie")
	var dehors := Bagages.dehors()
	verifier(dehors.size() == 1 and dehors[0]["cle"] == "deco:pizza", "posée dehors (sauvegardée)")
	var p := Vector2(float(dehors[0]["position"][0]), float(dehors[0]["position"][1]))
	verifier(p.distance_to(Vector2(0, 6.0)) > 0.3 and p.distance_to(Vector2(0, 6.6)) < 0.5, "devant elle (%s)" % p)
	await _attendre(0.8)
	var od: ObjetsDehors = principal.objets_dehors
	verifier(od.objets.size() == 1 and od.get_node_or_null("Objets") != null, "on la voit par terre")
	# Elle part et revient : la pizza est toujours là ; relance du jeu aussi.
	await principal.entrer(1)
	principal.ouvrir_sac()
	verifier(principal.panneau_sac.lieu == "" and not principal.panneau_sac.bouton_sortir.visible
			and principal.panneau_sac.boutons_laisser.is_empty(), "ailleurs : ni « Sortir » ni « Laisser à la maison »")
	verifier(not principal.sortir_du_sac(Bagages.SAC, 0) and Bagages.contenu(Bagages.SAC).size() == 2, "ailleurs, rien ne sort")
	principal.panneau_sac.fermer()
	await principal.sortir()
	principal.free()
	Sauvegarde.utiliser(_chemin)
	principal = await _principal(0)
	od = principal.objets_dehors
	verifier(od.objets.size() == 1 and Bagages.hors_maison("deco:pizza") == 1, "relu : la pizza est toujours dehors")
	# La remettre dans le sac.
	_poser_joueuse(principal, Vector3(p.x, 0, p.y - 0.6), 0.0)
	await get_tree().physics_frame
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_mettre.visible, "« Mettre dans le sac » près de la pizza")
	verifier(principal.mettre_dans_le_sac(), "remise dans le sac")
	verifier(Bagages.dehors().is_empty() and Bagages.contenu(Bagages.SAC).count("deco:pizza") == 1 and od.objets.is_empty(),
			"plus dehors, dans le sac (une seule)")
	principal.free()
	_remettre()


func test_laisser_a_la_maison_et_magasin() -> void:
	_rediriger()
	Bagages.porter(Bagages.SAC)
	Bagages.porter(Bagages.VALISE)
	Bagages.mettre(Bagages.SAC, "objet:apple")
	var principal: Node = await _principal()
	principal.ouvrir_sac()
	var panneau: PanneauSac = principal.panneau_sac
	verifier(panneau.boutons_laisser.size() == 2, "« Laisser à la maison » pour chaque bagage")
	(panneau.boutons_laisser[Bagages.VALISE] as Button).pressed.emit()
	verifier(not Bagages.porte(Bagages.VALISE) and panneau.visible and panneau.boutons_laisser.size() == 1, "la valise reste à la maison")
	(panneau.boutons_laisser[Bagages.SAC] as Button).pressed.emit()
	verifier(not Bagages.porte_un_bagage() and not panneau.visible and not get_tree().paused, "plus rien sur elle : le panneau se ferme")
	verifier(Bagages.contenu(Bagages.SAC) == ["objet:apple"], "le sac garde la pomme")
	await get_tree().process_frame
	verifier(not principal.bouton_sac.visible and principal.ma_maison.get_node_or_null("CoinBagages/SacAccroche") != null,
			"le sac est à sa patère, « Mon sac » disparaît")
	await principal.sortir()
	# Au Magasin de meubles : les bagages et l'annexe (cuisine, salle de bain).
	await principal.entrer(8)
	var mag: Boutique = principal.magasin
	var k := -1
	for i in mag.articles.size():
		if mag.articles[i]["cle"] == "bagage:sac_a_dos":
			k = i
	verifier(k >= 0 and mag.texte(k) == "Prendre le sac à dos", "le sac à dos est au magasin")
	verifier(principal.agir_magasin(k) and Bagages.porte(Bagages.SAC), "« Prendre » : elle le porte")
	verifier(Bagages.contenu(Bagages.SAC) == ["objet:apple"], "c'est le même sac (avec sa pomme)")
	verifier(not principal.agir_magasin(k) and mag.message_visible(), "le reprendre : « Tu l'as déjà sur toi ! »")
	verifier(principal.interieur.salles.size() == 2, "le magasin a une annexe")
	var dans_annexe := 0
	for a: Dictionary in mag.articles:
		# La bonbonnière (petit objet) est sur l'étal des petits objets de la grande pièce.
		if str(a["cle"]).begins_with("deco:") and a["cle"] != "deco:bonbonniere":
			verifier(principal.interieur.piece_de(a["position"]) == 1, "%s dans l'annexe" % a["cle"])
			dans_annexe += 1
	verifier(dans_annexe == CatalogueDeco.catalogue().size() - 1, "tous les nouveaux objets y sont (%d)" % dans_annexe)
	principal.free()
	_remettre()
