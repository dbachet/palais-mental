extends "res://tests/cas_de_test.gd"
## Retour iPad (« ajouter animations pour manger, ou utiliser un objet » ; « changer forme de la
## tête ») : ActionsMaison dans Ma maison (gros bouton à 2 m, toucher l'objet, animation de chaque
## action, se lever, gourmandise qui revient, lampe), et les formes de tête de l'atelier (catalogue,
## sauvegardée et relue, tête pleine de dos pour chaque forme).
## La Sauvegarde est redirigée vers user://tests_actions_maison/… ; le temps de jeu ne tourne pas.

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
## Les objets essayés : clé d'inventaire (ou meuble fixe) -> [action, texte du bouton, animation].
const ATTENDUS := {
	"objet:cupcake": ["manger", "Manger", "Manger"],
	"offert:chairCushion": ["s_asseoir", "S'asseoir", "Sitting_Idle"],
	"fixe:lit": ["s_allonger", "S'allonger", "Idle"],
	"meuble:lampRoundTable": ["allumer", "Allumer", "Interact"],
	"offert:books": ["toucher", "Toucher", "Interact"],
}

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_actions_maison/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _rediriger() -> void:
	TempsJeu.set_process(false)
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())


func _remettre() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


## Ma maison, avec `cle` seul posé sur une case libre au milieu de la pièce (loin du lit, du
## miroir, de la lampe fixe et de la porte). « fixe:… » : rien n'est posé.
func _maison_avec(cle: String) -> Node:
	Sauvegarde.donnees["meubles"]["lampRoundTable"] = 1
	Sauvegarde.donnees["sac"]["cupcake"] = 2
	Sauvegarde.enregistrer()
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	if not cle.begins_with("fixe:"):
		var m: MaMaison = principal.ma_maison
		var meilleure := Vector2i(-1, -1)
		for c in m.cases_utilisables():
			if m.case_libre(c) and (meilleure.x < 0 or m.centre_case(c).distance_to(Vector3(0.4, 0, 0.4))
					< m.centre_case(meilleure).distance_to(Vector3(0.4, 0, 0.4))):
				meilleure = c
		verifier(m.poser(cle, meilleure), "%s posé en %s" % [cle, meilleure])
	return principal


## L'élément d'ActionsMaison de `cle` (« fixe:id » ou clé d'inventaire), ou -1.
func _element(actions: ActionsMaison, cle: String) -> int:
	for k in actions.elements.size():
		var id: String = actions.elements[k]["id"]
		if id == cle or id.begins_with(cle + "@"):
			return k
	return -1


## Pose la joueuse à `ecart` m du bord de l'élément `k`, du côté du milieu de la pièce (loin de la
## porte), tournée vers lui.
func _approcher(principal: Node, k: int, ecart: float) -> void:
	var actions: ActionsMaison = principal.actions_maison
	var b: AABB = actions.elements[k]["boite"]
	var devant := Vector3(-0.3, 0, -1.2) - Vector3(b.get_center().x, 0, b.get_center().z)
	devant = devant.normalized() if devant.length() > 0.3 else Vector3.FORWARD
	var rayon := 1.0 / maxf(absf(devant.x) / maxf(b.size.x * 0.5, 0.01), absf(devant.z) / maxf(b.size.z * 0.5, 0.01))
	var joueuse: Joueuse = principal.joueuse
	joueuse.global_position = actions.to_global(Vector3(b.get_center().x, 0.02, b.get_center().z) + devant * (rayon + ecart))
	joueuse.rotation.y = atan2(-devant.x, -devant.z)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	principal.camera.placer_immediatement()
	await get_tree().physics_frame
	await get_tree().process_frame


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


func _personnage(principal: Node) -> PersonnageQuaternius:
	return (principal.joueuse.get_node("Modele") as ModelePersonnage).personnage


# ---------------------------------------------------------------------------------------
# Le gros bouton et l'animation de chaque action
# ---------------------------------------------------------------------------------------

func test_bouton_et_animation_de_chaque_action() -> void:
	for cle: String in ATTENDUS:
		_rediriger()
		Engine.time_scale = 2.0
		var principal: Node = await _maison_avec(cle)
		var actions: ActionsMaison = principal.actions_maison
		var attendu: Array = ATTENDUS[cle]
		var k := _element(actions, cle)
		if not verifier(actions != null and k >= 0, "%s : on peut s'en servir" % cle):
			principal.free()
			_remettre()
			continue
		verifier(actions.elements[k]["action"] == attendu[0], "%s : action « %s »" % [cle, attendu[0]])
		# Loin (2,4 m) : pas de bouton pour lui ; à 1,5 m : le gros bouton propose l'action.
		await _approcher(principal, k, 2.4)
		verifier(principal._cible.get("valeur", -2) != k or principal._cible.get("type", "") != "utiliser",
				"%s : pas de bouton à 2,4 m" % cle)
		await _approcher(principal, k, 1.5)
		var bouton: Button = principal.bouton_action
		verifier(bouton.visible and bouton.text == attendu[1], "%s : « %s » à 1,5 m (%s, %s)" % [cle, attendu[1], bouton.visible, bouton.text])
		var croc_avant := int(Sons.joues.get("croquer", 0))
		bouton.pressed.emit()
		verifier(principal.joueuse.occupee, "%s : la joueuse est occupée" % cle)
		await _attendre(0.9)
		var p := _personnage(principal)
		verifier(p.animation_jouee() == attendu[2], "%s : animation %s (%s)" % [cle, attendu[2], p.animation_jouee()])
		match attendu[0]:
			"manger":
				var id: String = actions.elements[k]["id"]
				verifier(principal.ma_maison.caches.has(id), "la gourmandise a quitté sa place")
				verifier(p.squelette.get_node_or_null("EnMain") != null, "elle est dans sa main")
				verifier(not bouton.visible, "pas de bouton pendant qu'elle mange")
				await _attendre(2.4)
				verifier(int(Sons.joues.get("croquer", 0)) - croc_avant == 3, "trois petits « croc »")
				verifier(not principal.joueuse.occupee, "fini : elle peut bouger")
				await _attendre(1.5)
				verifier(principal.ma_maison.caches.is_empty(), "la gourmandise est revenue à sa place")
				verifier(Sauvegarde.quantite("cupcake") == 2 and Sauvegarde.placements().size() == 1,
						"rien n'est perdu (sac et maison inchangés)")
			"s_asseoir", "s_allonger":
				verifier(bouton.visible and bouton.text == "Se lever", "« Se lever » (%s)" % bouton.text)
				var modele := principal.joueuse.get_node("Modele") as Node3D
				if attendu[0] == "s_asseoir":
					verifier(modele.position.y > 0.1, "assise sur le siège (%.2f m)" % modele.position.y)
				else:
					verifier_proche(modele.rotation.x, -PI * 0.5, 0.05, "couchée sur le dos")
					verifier(modele.position.y > 0.25, "sur le lit (%.2f m)" % modele.position.y)
				verifier(not principal.joueuse.sauter(), "pas de saut assise ou allongée")
				await _attendre(0.6)
				verifier(not principal.joueuse.occupee and modele.position.is_zero_approx() and is_zero_approx(modele.rotation.x),
						"« Sauter » la fait se lever")
				var b: AABB = actions.elements[k]["boite"]
				var pied := actions.to_local(principal.joueuse.global_position)
				verifier(not (pied.x > b.position.x + 0.05 and pied.x < b.end.x - 0.05 and pied.z > b.position.z + 0.05
						and pied.z < b.end.z - 0.05), "debout à côté du meuble, pas dedans")
			"allumer":
				var id: String = actions.elements[k]["id"]
				verifier(actions.lampe_allumee(id), "la lampe est allumée")
				var lumiere := actions.lampes.get(id) as OmniLight3D
				verifier(lumiere != null and lumiere.is_inside_tree() and lumiere.light_energy > 0.5, "une lumière s'allume")
				verifier(int(Sons.joues.get("lampe", 0)) >= 1, "petit son de la lampe")
				await _attendre(0.8)
				verifier(not principal.joueuse.occupee, "fini : elle peut bouger")
				await get_tree().process_frame
				verifier(bouton.text == "Éteindre", "le bouton propose d'éteindre (%s)" % bouton.text)
				bouton.pressed.emit()
				await _attendre(1.6)
				verifier(not actions.lampe_allumee(id), "éteinte")
			"toucher":
				await _attendre(0.8)
				verifier(not principal.joueuse.occupee, "fini : elle peut bouger")
		principal.free()
		_remettre()


## Se lever au joystick ; décorer pendant qu'elle est assise ; toucher l'objet à l'écran.
func test_joystick_decorer_et_toucher() -> void:
	_rediriger()
	Engine.time_scale = 2.0
	var principal: Node = await _maison_avec("offert:chairCushion")
	var actions: ActionsMaison = principal.actions_maison
	var joueuse: Joueuse = principal.joueuse
	var k := _element(actions, "offert:chairCushion")
	await _approcher(principal, k, 1.0)
	actions.utiliser(k)
	await _attendre(0.5)
	verifier(actions.action == "s_asseoir" and joueuse.occupee, "assise")
	joueuse.simulation = true
	joueuse.entree_simulee = Vector2(0, -1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	joueuse.entree_simulee = Vector2.ZERO
	await _attendre(0.5)
	verifier(not joueuse.occupee and actions.action == "", "le joystick la fait se lever")
	var avant := joueuse.global_position
	joueuse.entree_simulee = Vector2(0, -1)
	await _attendre(0.4)
	joueuse.entree_simulee = Vector2.ZERO
	verifier(joueuse.global_position.distance_to(avant) > 0.1, "puis elle marche")
	joueuse.simulation = false
	# Décorer pendant qu'elle est assise : l'action s'arrête, la décoration s'ouvre normalement.
	await _approcher(principal, k, 1.0)
	actions.utiliser(k)
	await _attendre(0.5)
	principal.ouvrir_decoration()
	verifier(principal.meubler.est_ouvert(), "« Décorer » s'ouvre")
	verifier(not joueuse.occupee and actions.action == "", "et elle n'est plus assise")
	verifier((joueuse.get_node("Modele") as Node3D).position.is_zero_approx(), "son modèle est revenu à sa place")
	principal.meubler.fermer()
	await get_tree().process_frame
	verifier(not get_tree().paused, "monde relancé après la décoration")
	# Toucher l'objet à l'écran : elle s'assied.
	await _approcher(principal, k, 1.6)
	await _attendre(0.2)
	var b: AABB = actions.elements[k]["boite"]
	var ecran: Vector2 = principal.camera.camera.unproject_position(actions.to_global(b.get_center()))
	var choisie: Dictionary = principal.cible_au_toucher(ecran)
	verifier(choisie.get("type", "") == "utiliser" and choisie.get("indice", -1) == k, "le doigt vise la chaise (%s)" % choisie)
	verifier(principal.toucher_ecran(ecran), "toucher la chaise fait quelque chose")
	verifier(actions.action == "s_asseoir", "toucher la chaise : elle s'assied")
	# Sortir de la maison pendant qu'elle est assise : elle est libre dehors.
	await principal.sortir()
	verifier(not joueuse.occupee and (joueuse.get_node("Modele") as Node3D).position.is_zero_approx(), "dehors, libre et debout")
	principal.free()
	_remettre()


## L'animation Manger amène la main devant la bouche de la grosse tête à chaque bouchée.
func test_animation_manger_main_a_la_bouche() -> void:
	var bibliotheque := load(PersonnageQuaternius.ANIMATIONS_RES) as AnimationLibrary
	if not verifier(bibliotheque.has_animation(AnimationManger.NOM), "animations.res contient Manger"):
		return
	var anim := bibliotheque.get_animation(AnimationManger.NOM)
	verifier(anim.loop_mode == Animation.LOOP_NONE and is_equal_approx(anim.length, AnimationManger.DUREE), "Manger : 2,5 s, une fois")
	var corps := (load(PersonnageQuaternius.CORPS) as PackedScene).instantiate()
	var sq := corps.get_node("Armature/Skeleton3D") as Skeleton3D
	var skin := (sq.get_node("Superhero_Female") as MeshInstance3D).skin
	var main := sq.find_bone("hand_r")
	for t in AnimationManger.BOUCHEES:
		var poses := AnimationManger.poses_globales(sq, anim, t)
		var bouche := AnimationManger.bouche_posee(sq, skin, poses)
		var d := poses[main].origin.distance_to(bouche)
		verifier(d < 0.16, "bouchée à %.2f s : le poignet est près de la bouche (%.3f m)" % [t, d])
	var repos := AnimationManger.poses_globales(sq, anim, 0.0)
	verifier(repos[main].origin.distance_to(AnimationManger.bouche_posee(sq, skin, repos)) > 0.4, "au début, le bras est en bas")
	corps.free()


# ---------------------------------------------------------------------------------------
# Formes de tête
# ---------------------------------------------------------------------------------------

func test_formes_de_tete_au_catalogue() -> void:
	var formes := GardeRobe.liste("tete")
	verifier(formes.size() >= 3 and formes.size() <= 4, "3 ou 4 formes de tête (%d)" % formes.size())
	for e: Dictionary in formes:
		verifier(PersonnageQuaternius.FORMES_TETE.has(str(e["id"])), "forme %s connue du personnage" % e["id"])
	verifier(GardeRobe.possede("tete", "ronde") or GardeRobe.prix("tete", "ronde") == 0, "la tête ronde (d'origine) est gratuite")
	var payantes := formes.filter(func(e: Dictionary) -> bool: return int(e["prix"]) > 0)
	verifier(not payantes.is_empty(), "des formes à acheter en étoiles")
	verifier(GardeRobe.tenue_defaut()["tete"] == "ronde", "tenue de départ : tête ronde")
	var ancienne := GardeRobe.tenue_defaut()
	ancienne.erase("tete")
	verifier(GardeRobe.tenue_propre(ancienne)["tete"] == "ronde", "une tenue d'avant les formes garde la tête ronde")
	var coeur := load(PersonnageQuaternius.TETE_COEUR_RES) as Mesh
	var calculee := PersonnageQuaternius.calculer_tete(true)
	var somme := func(m: Mesh) -> Vector3:
		var total := Vector3.ZERO
		for p in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			total += p
		return total
	verifier(coeur != null and somme.call(coeur).is_equal_approx(somme.call(calculee)), "tete_coeur.res est à jour")


func test_forme_de_tete_sauvegardee_et_relue() -> void:
	_rediriger()
	Sauvegarde.ajouter_etoiles(20)
	verifier(GardeRobe.acheter("tete", "coeur"), "la tête en cœur s'achète")
	var t := GardeRobe.tenue_portee()
	t["tete"] = "coeur"
	Sauvegarde.garder_tenue(GardeRobe.tenue_propre(t))
	var chemin := Sauvegarde.chemin
	var relue: Node = SauvegardeScript.new()
	relue.demarrage_auto = false
	add_child(relue)
	relue.utiliser(chemin)
	verifier(GardeRobe.tenue_propre(relue.tenue())["tete"] == "coeur", "la forme de tête est écrite et relue")
	verifier(int(relue.donnees["schema"]) == SauvegardeScript.SCHEMA, "même schéma de sauvegarde")
	relue.free()
	Sauvegarde.utiliser(chemin)
	var modele := ModelePersonnage.new()
	add_child(modele)
	await get_tree().process_frame
	var p := modele.personnage
	if verifier(p != null, "personnage assemblé"):
		verifier(p.forme_tete == "coeur", "le personnage porte la tête en cœur")
		var tete := p.squelette.get_node("Tete") as MeshInstance3D
		verifier(tete.mesh.resource_path == PersonnageQuaternius.TETE_COEUR_RES, "maillage de la tête en cœur")
		GardeRobe.appliquer(p, GardeRobe.avec_tenue_complete(GardeRobe.tenue_portee(), "village").merged({"tete": "petite"}, true))
		verifier(p.forme_tete == "petite" and p.modificateur.forme_tete.is_equal_approx(PersonnageQuaternius.FORMES_TETE["petite"]["echelle"]),
				"essayer la petite tête : l'os de la tête rapetisse")
		verifier(tete.mesh.resource_path == PersonnageQuaternius.TETE_RES, "et reprend le maillage rond")
	modele.free()
	_remettre()


## Pour chaque forme : aucun sommet de l'arrière de la tête ne porte le visage, l'arrière du crâne
## reste à sa place dans le maillage, et, posée sur le personnage (échelle de l'os comprise), la
## tête reste profonde : de dos, elle est pleine.
func test_tete_pleine_de_dos_pour_chaque_forme() -> void:
	var ronde := load(PersonnageQuaternius.TETE_RES) as Mesh
	var arriere_rond := _arriere_du_crane(ronde.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var modele := ModelePersonnage.new()
	modele.porter_tenue_gardee = false
	add_child(modele)
	await get_tree().process_frame
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		modele.free()
		return
	var profondeur_ronde := 0.0
	for forme: String in PersonnageQuaternius.FORMES_TETE:
		var maillage := load(PersonnageQuaternius.FORMES_TETE[forme]["maillage"]) as Mesh
		var a := maillage.surface_get_arrays(0)
		var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var visage_derriere := 0
		for v in sommets.size():
			var dedans := uv2[v].x >= 0.0 and uv2[v].x <= 1.0 and uv2[v].y >= 0.0 and uv2[v].y <= 1.0
			if dedans and (normales[v].z < 0.0 or sommets[v].z < -0.06):
				visage_derriere += 1
		verifier(visage_derriere == 0, "%s : aucun sommet de l'arrière ne porte le visage (%d)" % [forme, visage_derriere])
		verifier_proche(_arriere_du_crane(sommets), arriere_rond, 0.001, "%s : l'arrière du crâne est à sa place" % forme)
		p.definir_forme_tete(forme)
		await get_tree().process_frame
		var profondeur := await _profondeur_tete(p)
		if forme == "ronde":
			profondeur_ronde = profondeur
		var z: float = PersonnageQuaternius.FORMES_TETE[forme]["echelle"].z
		verifier(profondeur > profondeur_ronde * z * 0.97 and profondeur > 0.1,
				"%s : la tête posée reste profonde (%.3f m, ronde %.3f m)" % [forme, profondeur, profondeur_ronde])
	modele.free()


## Le z le plus en arrière de la tête dans la zone du visage (x, y), repère du modèle adulte.
func _arriere_du_crane(sommets: PackedVector3Array) -> float:
	var z_min := INF
	for s in sommets:
		if absf(s.x) < 0.05 and s.y > 1.56 and s.y < 1.68:
			z_min = minf(z_min, s.z)
	return z_min


## Profondeur (m, monde) de la tête affichée, du bout du nez dessiné à l'arrière du crâne, sur la
## ligne des yeux : skinning sur le processeur avec les poses finales (effet chibi compris).
func _profondeur_tete(p: PersonnageQuaternius) -> float:
	var poses := await p.poses_finales()
	var instance := p.squelette.get_node("Tete") as MeshInstance3D
	var a := instance.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var os: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var par := os.size() / sommets.size()
	var matrices: Array[Transform3D] = []
	for i in instance.skin.get_bind_count():
		matrices.append(poses[p.squelette.find_bone(instance.skin.get_bind_name(i))] * instance.skin.get_bind_pose(i))
	var z_min := INF
	var z_max := -INF
	for v in sommets.size():
		var s := sommets[v]
		if absf(s.x) > 0.03 or absf(s.y - 1.63) > 0.02:
			continue
		var q := Vector3.ZERO
		for k in par:
			var w := poids[v * par + k]
			if w > 0.0:
				q += matrices[os[v * par + k]] * s * w
		z_min = minf(z_min, q.z)
		z_max = maxf(z_max, q.z)
	return (z_max - z_min) * p.scale.z


## L'atelier : l'onglet « Visage » montre les formes ; essayer, acheter, garder.
func test_atelier_formes_de_tete() -> void:
	_rediriger()
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	principal.ouvrir_atelier()
	var atelier: Atelier = principal.atelier
	if not verifier(atelier.est_ouvert(), "l'atelier s'ouvre"):
		principal.free()
		_remettre()
		return
	atelier.tourner = false
	verifier((atelier.find_child("Onglet_maquillage", true, false) as Button).text == "Visage", "onglet « Visage »")
	atelier.montrer_onglet("maquillage")
	for e: Dictionary in GardeRobe.liste("tete"):
		verifier(atelier.find_child("Carte_tete_%s" % e["id"], true, false) != null, "vignette de la forme %s" % e["id"])
	atelier.choisir("tete", "ovale")
	var p := _personnage(principal)
	verifier(p.forme_tete == "ovale", "essai immédiat de la forme ovale")
	atelier.choisir("tete", "coeur")
	verifier(p.forme_tete == "coeur", "essai de la forme en cœur")
	verifier(not atelier.garder(), "pas de tenue gardée sans avoir acheté la forme en cœur")
	Sauvegarde.ajouter_etoiles(GardeRobe.prix("tete", "coeur"))
	atelier.demander_achat()
	atelier.confirmer_achat()
	verifier(GardeRobe.possede("tete", "coeur") and Sauvegarde.etoiles() == 0, "forme en cœur achetée")
	verifier(atelier.garder(), "tenue gardée")
	verifier(GardeRobe.tenue_portee()["tete"] == "coeur", "la forme est gardée avec la tenue")
	atelier.fermer()
	verifier(p.forme_tete == "coeur", "elle garde sa tête en cœur après l'atelier")
	principal.free()
	_remettre()
	# Les sons de l'achat ne doivent pas jouer encore à la sortie du lanceur.
	Sons.arreter()
	await _attendre(0.2)
