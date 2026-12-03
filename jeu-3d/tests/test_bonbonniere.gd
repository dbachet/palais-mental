extends "res://tests/cas_de_test.gd"
## Demande du parent (3 déc. 2026) : « être capable de mettre la bonbonnière dans la valise ». La
## bonbonnière de Ma maison est un objet de Décorer (« deco:bonbonniere ») : posée au départ sur sa petite
## table (sauvegarde neuve et migration du schéma 11), « Prendre un bonbon » là où elle est, « Mettre dans
## la valise », sortie dans le village (où l'on prend encore un bonbon) et dans Ma maison, jamais perdue ni
## doublée, relue après une relance. Les bonbonnières des maisons de révision et des magasins restent fixes.
## La Sauvegarde est redirigée vers user://tests_bonbonniere/… ; le temps de jeu ne tourne pas.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const CLE := "deco:bonbonniere"

var _dossier := ""
var _chemin := ""


func _init() -> void:
	_dossier = "user://tests_bonbonniere/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.set_process(false)
	_chemin = _dossier + "sauvegarde_%d.json" % randi()
	Sauvegarde.utiliser(_chemin)


func _remettre() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


func _principal(numero := 6) -> Node:
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	if numero != 0:
		await principal.entrer(numero)
	return principal


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


## Pose la joueuse à 0,6 m du bord de la boîte `b` (repère de `repere`), du côté `cote`, tournée vers elle.
func _devant(principal: Node, repere: Node3D, b: AABB, cote: Vector3) -> void:
	cote = Vector3(cote.x, 0, cote.z).normalized()
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	var joueuse: Joueuse = principal.joueuse
	var p := centre + cote * (maxf(b.size.x, b.size.z) * 0.5 + 0.6)
	joueuse.global_position = repere.to_global(Vector3(p.x, b.position.y, p.z)) + Vector3(0, 0.03, 0)
	joueuse.rotation.y = atan2(-cote.x, -cote.z)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame
	principal._mettre_a_jour_boutons(true)


## L'élément « bonbon » des actions `a` (-1 s'il n'y en a pas).
func _bonbon(a: ActionsMaison) -> int:
	if a == null:
		return -1
	for k in a.elements.size():
		if a.elements[k]["action"] == "bonbon":
			return k
	return -1


## « Prendre un bonbon » avec le gros bouton : le bocal reste, un bonbon est mangé, rien n'est écrit.
func _prendre_un_bonbon(principal: Node, ou: String) -> void:
	var actions: ActionsMaison = principal.actions_en_cours()
	var bouton: Button = principal.bouton_action
	verifier(bouton.visible and bouton.text == "Prendre un bonbon", "%s : « Prendre un bonbon » (%s)" % [ou, bouton.text])
	var avant := JSON.stringify(Sauvegarde.donnees)
	var sons := int(Sons.joues.get("bonbon", 0))
	var pris := actions.bonbons_pris
	bouton.pressed.emit()
	verifier(principal.joueuse.occupee, "%s : elle prend un bonbon" % ou)
	await _attendre(0.9)
	var p := (principal.joueuse.get_node("Modele") as ModelePersonnage).personnage
	verifier(int(Sons.joues.get("bonbon", 0)) == sons + 1 and p.animation_jouee() == AnimationManger.NOM,
			"%s : le « tinc » et l'animation Manger (%s)" % [ou, p.animation_jouee()])
	verifier(p.squelette.get_node_or_null("EnMain") != null, "%s : le bonbon est dans sa main" % ou)
	await _attendre(AnimationManger.DUREE + 0.3)
	verifier(not principal.joueuse.occupee and actions.bonbons_pris == pris + 1, "%s : bonbon mangé, elle est libre" % ou)
	verifier(JSON.stringify(Sauvegarde.donnees) == avant, "%s : rien n'est écrit" % ou)


## Partout où elle peut être (posée, réserve de Décorer, sacs, dehors) : toujours le total.
func _partout(m: MaMaison) -> int:
	return m.poses(CLE) + m.disponibles(CLE) + Bagages.hors_maison(CLE)


# ---------------------------------------------------------------------------------------

func test_catalogue_et_modele() -> void:
	verifier(CatalogueDeco.connu("bonbonniere") and CatalogueDeco.categorie(CLE) == "petits", "un petit objet de Décorer")
	verifier(MaMaison.est_petit(CLE) and not MaMaison.est_food(CLE), "petit (sur un meuble, dans un sac), pas une gourmandise")
	verifier(MaMaison.chemin_modele(CLE) == Bonbonniere.MODELE and Assembleur.modele_existe(Bonbonniere.MODELE), "modèle fait par code")
	verifier(MaMaison.nom(CLE) == "une bonbonnière" and MaMaison.vignette(CLE) != null, "nom et vignette")
	var boite := Assembleur.boite_modele(Bonbonniere.MODELE)
	verifier_proche(boite.size.y, Bonbonniere.HAUTEUR * Bonbonniere.ECHELLE_MODELE, 0.01, "modèle réduit (%.3f m)" % boite.size.y)
	# Fusionnée : les bonbons gardent leurs couleurs, le verre reste transparent (un lot à part).
	var a := Assembleur.new()
	a.ajouter_modele(Bonbonniere.MODELE, Transform3D.IDENTITY)
	var maillage := a.construire()
	verifier(maillage.get_surface_count() == 2, "deux lots : couleurs et verre (%d)" % maillage.get_surface_count())
	var verre := maillage.surface_get_material(maillage.get_surface_count() - 1) as BaseMaterial3D
	verifier(verre != null and verre.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "le verre est transparent")
	var couleurs: PackedColorArray = maillage.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var teintes := {}
	for c in couleurs:
		teintes[c.to_html()] = true
	verifier(teintes.size() >= 6, "les bonbons gardent leurs couleurs (%d teintes)" % teintes.size())
	verifier(Bagages.pour_mettre(CLE) == "", "sans bagage, nulle part où la mettre")


func test_depart_et_migration_du_schema_11() -> void:
	verifier(SauvegardeScript.SCHEMA >= 12, "schéma 12 ou plus")
	verifier(SauvegardeScript.vide()["maison"]["objets"] == [SauvegardeScript.BONBONNIERE_DEPART], "une sauvegarde neuve a sa bonbonnière")
	var chemin := _dossier + "schema11.json"
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 11, "etoiles": 8, "sac": {"cupcake": 1},
			"maison": {"objets": [{"cle": "offert:books", "piece": 0, "case": [2, 2], "angle": 0, "dessus": false}]},
			"enquetes": {"finies": 1, "derniers_lieux": ["mare"]}}))
	f.close()
	var s: Node = SauvegardeScript.new()
	s.demarrage_auto = false
	add_child(s)
	s.utiliser(chemin)
	var p: Array = s.placements()
	verifier(s.schema_lu == 11 and s.donnees["schema"] == SauvegardeScript.SCHEMA, "schéma 11 lu, migré au schéma actuel")
	verifier(p.size() == 2 and p[0]["cle"] == "offert:books" and p[1] == SauvegardeScript.BONBONNIERE_DEPART,
			"ce qui était posé reste, la bonbonnière est ajoutée (%s)" % [p])
	verifier(s.etoiles() == 8 and s.enquetes()["finies"] == 1, "le reste est gardé")
	s.enregistrer()
	s.utiliser(chemin)
	verifier(s.placements().size() == 2, "relue au schéma 12 : pas ajoutée deux fois")
	s.free()
	# Dans le jeu : sur la petite table du mur est, à la place de l'ancienne ; plus de bonbonnière fixe.
	TempsJeu.set_process(false)
	Sauvegarde.utiliser(chemin)
	var principal: Node = await _principal()
	var m: MaMaison = principal.ma_maison
	var i := -1
	for k in m.objets.size():
		if m.objets[k]["cle"] == CLE:
			i = k
	verifier(principal.interieur.bonbonniere.is_empty() and principal.interieur.find_child("Bonbonniere", true, false) == null,
			"plus de bonbonnière fixe dans Ma maison")
	if verifier(i >= 0 and m.objets[i]["dessus"] and m.objets[i]["case"] == Vector2i(7, 5), "posée sur la table (case 7, 5)"):
		var table: Dictionary = {}
		for meuble: Dictionary in principal.interieur.meubles:
			if meuble["id"] == "table_bonbons":
				table = meuble
		var boite := m.transformation_de(i) * Assembleur.boite_modele(Bonbonniere.MODELE)
		var support: AABB = table["boite"]
		verifier_proche(boite.position.y, support.end.y, 0.05, "au ras du dessus de la table")
		verifier(support.has_point(Vector3(boite.get_center().x, support.get_center().y, boite.get_center().z)), "au-dessus de la table")
		verifier(boite.size.y > 0.2 and boite.size.y < 0.3, "de la taille de celles des maisons (%.2f m)" % boite.size.y)
		verifier(_partout(m) == Reglages.EXEMPLAIRES_GRATUITS, "comptée une fois")
	verifier(m.surfaces() == 2, "objets posés : couleurs (livres, bonbons) et verre (%d surfaces)" % m.surfaces())
	principal.free()
	_remettre()


func test_bonbon_puis_dans_la_valise() -> void:
	_rediriger()
	Engine.time_scale = 2.0
	Bagages.porter(Bagages.SAC)
	Bagages.porter(Bagages.VALISE)
	var principal: Node = await _principal()
	var m: MaMaison = principal.ma_maison
	var total := m.total(CLE)
	var actions: ActionsMaison = principal.actions_maison
	var k := _bonbon(actions)
	if not verifier(k >= 0 and actions.elements[k].has("support"), "Ma maison : une bonbonnière à utiliser, sur sa table"):
		principal.free()
		_remettre()
		return
	# Devant la table (côté ouest, dans la pièce).
	await _devant(principal, actions, actions.elements[k]["support"], Vector3.LEFT)
	await _prendre_un_bonbon(principal, "sur sa table")
	var place: Vector3 = principal.ma_maison.to_local(principal.joueuse.global_position)
	verifier(place.x < 2.3, "elle se place devant la table, pas dedans (x = %.2f)" % place.x)
	# « Mettre dans la valise » (le sac à dos a pourtant de la place : la bonbonnière va dans la valise).
	principal._mettre_a_jour_boutons(true)
	verifier(principal.bouton_mettre.visible and principal.bouton_mettre.text == "Mettre dans la valise",
			"« Mettre dans la valise » (%s)" % principal.bouton_mettre.text)
	principal.bouton_mettre.pressed.emit()
	verifier(Bagages.contenu(Bagages.VALISE) == [CLE] and Bagages.contenu(Bagages.SAC).is_empty() and m.poses(CLE) == 0,
			"dans la valise, plus sur la table")
	verifier(_partout(m) == total and m.disponibles(CLE) == total - 1, "ni perdue ni doublée")
	verifier(_bonbon(actions) < 0, "plus de bonbon à prendre ici")
	await _attendre(0.6)
	# Relance : toujours dans la valise.
	await principal.sortir()
	principal.free()
	Sauvegarde.utiliser(_chemin)
	principal = await _principal()
	m = principal.ma_maison
	verifier(Bagages.contenu(Bagages.VALISE) == [CLE] and m.poses(CLE) == 0 and _partout(m) == total, "relu : dans la valise")
	# Seulement le sac à dos : elle y va aussi.
	Bagages.laisser(Bagages.VALISE)
	verifier(m.poser(CLE, Vector2i(2, 2)), "une autre bonbonnière posée au sol")
	await _devant(principal, principal.actions_maison, m.transformation_de(m.objets.size() - 1) * Assembleur.boite_modele(Bonbonniere.MODELE), Vector3.BACK)
	verifier(principal.bouton_mettre.visible and principal.bouton_mettre.text == "Mettre dans le sac", "sans la valise : « Mettre dans le sac »")
	verifier(principal.mettre_dans_le_sac() and Bagages.contenu(Bagages.SAC) == [CLE], "dans le sac à dos")
	verifier(_partout(m) == total and m.disponibles(CLE) == total - 2, "toujours le compte (%d)" % _partout(m))
	principal.free()
	_remettre()


func test_sortir_dans_le_village_et_dans_ma_maison() -> void:
	_rediriger()
	Engine.time_scale = 2.0
	Sauvegarde.garder_placements([])
	Bagages.porter(Bagages.VALISE)
	Bagages.mettre(Bagages.VALISE, CLE)
	var principal: Node = await _principal(0)
	var joueuse: Joueuse = principal.joueuse
	joueuse.global_position = principal.village.to_global(Vector3(0, 0.03, 6.0))
	joueuse.rotation.y = 0.0
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	principal.ouvrir_sac()
	principal.panneau_sac.choisir(Bagages.VALISE, 0)
	principal.panneau_sac.bouton_sortir.pressed.emit()
	verifier(Bagages.contenu(Bagages.VALISE).is_empty() and Bagages.dehors().size() == 1 and Bagages.dehors()[0]["cle"] == CLE,
			"sortie dans le village")
	await _attendre(0.8)
	var od: ObjetsDehors = principal.objets_dehors
	var actions: ActionsMaison = principal.actions_village
	var k := _bonbon(actions)
	if not verifier(od.objets.size() == 1 and k >= 0, "par terre, et on peut y prendre un bonbon"):
		principal.free()
		_remettre()
		return
	verifier(od.get_node("Objets").mesh.get_surface_count() == 2, "dehors : couleurs et verre")
	await _devant(principal, actions, actions.elements[k]["boite"], Vector3.BACK)
	verifier(principal.bouton_mettre.visible and principal.bouton_mettre.text == "Remettre dans la valise", "« Remettre dans la valise » dehors")
	await _prendre_un_bonbon(principal, "dans le village")
	# Relance : toujours dehors, toujours un bonbon à prendre.
	principal.free()
	Sauvegarde.utiliser(_chemin)
	principal = await _principal(0)
	actions = principal.actions_village
	k = _bonbon(actions)
	verifier(principal.objets_dehors.objets.size() == 1 and k >= 0 and Bagages.hors_maison(CLE) == 1, "relu : dehors, bonbons compris")
	# La remettre dans la valise, puis la sortir dans la chambre de Ma maison.
	await _devant(principal, actions, actions.elements[k]["boite"], Vector3.BACK)
	verifier(principal.mettre_dans_le_sac() and Bagages.contenu(Bagages.VALISE) == [CLE] and Bagages.dehors().is_empty(), "remise dans la valise")
	verifier(_bonbon(actions) < 0, "plus de bonbon dehors")
	await principal.entrer(6)
	var m: MaMaison = principal.ma_maison
	joueuse = principal.joueuse
	joueuse.global_position = principal.interieur.to_global(Vector3(5.6, 0.03, 0.6))
	joueuse.rotation.y = PI
	joueuse.reset_physics_interpolation()
	await get_tree().physics_frame
	verifier(principal.sortir_du_sac(Bagages.VALISE, 0), "sortie dans Ma maison")
	verifier(m.poses(CLE) == 1 and m.piece_de_case(m.objets[m.objets.size() - 1]["case"]) == 1 and _partout(m) == m.total(CLE),
			"posée dans la chambre, comptée une fois")
	await _attendre(0.8)
	actions = principal.actions_maison
	k = _bonbon(actions)
	if verifier(k >= 0, "un bonbon à prendre à sa nouvelle place"):
		await _devant(principal, actions, actions.elements[k]["boite"], Vector3.FORWARD)
		await _prendre_un_bonbon(principal, "dans la chambre")
	principal.free()
	_remettre()


func test_magasin_et_maisons_de_revision() -> void:
	_rediriger()
	var principal: Node = await _principal(8)
	var mag: Boutique = principal.magasin
	var articles := mag.articles.filter(func(a: Dictionary) -> bool: return a["cle"] == CLE)
	verifier(articles.size() == 1 and principal.interieur.piece_de(articles[0]["position"]) == 0,
			"au Magasin de meubles, sur l'étal des petits objets")
	verifier(not principal.interieur.bonbonniere.is_empty(), "la bonbonnière du comptoir reste")
	await principal.sortir()
	await principal.entrer(2)
	verifier(not principal.interieur.bonbonniere.is_empty() and principal.objet_a_mettre().is_empty(),
			"maison 2 : bonbonnière fixe, jamais dans un sac")
	principal.free()
	_remettre()
