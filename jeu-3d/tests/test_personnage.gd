extends "res://tests/cas_de_test.gd"
## Personnage Quaternius : assemblage, animations, effet chibi, couleurs, repli.
## (Garde-robe, accessoires, visage kawaii et budget de l'étape 6 : tests/test_garde_robe.gd.)

const ANIMATIONS_ATTENDUES := ["Idle", "Walk", "Jog_Fwd", "Interact", "PickUp_Table", "Dance"]


## Un ModelePersonnage dans l'arbre, avec son personnage Quaternius (null si l'assemblage a échoué).
func _nouveau_modele() -> ModelePersonnage:
	var modele := ModelePersonnage.new()
	add_child(modele)
	await get_tree().process_frame
	await get_tree().process_frame
	return modele


func test_assemblage_complet() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "le personnage Quaternius est assemblé"):
		return
	verifier(modele.get_node_or_null("Chibi") == null, "pas de joueuse temporaire en plus")
	var squelettes := p.find_children("*", "Skeleton3D", true, false)
	verifier(squelettes.size() == 1, "un seul Skeleton3D (%d)" % squelettes.size())
	verifier(p.squelette.find_bone("Head") != -1, "os Head présent")
	verifier(p.squelette.get_bone_count() == 65, "65 os (%d)" % p.squelette.get_bone_count())
	verifier(p.squelette.get_node_or_null("Eyes") == null and p.squelette.get_node_or_null("Eyebrows") == null,
			"yeux et sourcils d'origine retirés (le visage kawaii est dans la tête)")
	for nom in ["Tete", "Tenue_Haut", "Tenue_Bras", "Tenue_Bas", "Tenue_Pieds", "Cheveux"]:
		var maillage := p.squelette.get_node_or_null(nom) as MeshInstance3D
		if verifier(maillage != null, "maillage %s présent" % nom):
			verifier(maillage.get_node_or_null(maillage.skeleton) == p.squelette,
					"%s est skinné sur le squelette du corps" % nom)
			verifier(maillage.skin != null, "%s a son Skin" % nom)
	# Budget (étape 6) : au plus 45 000 triangles et 25 appels de dessin (surfaces + ombres).
	var m := p.mesures()
	verifier(m["triangles"] <= 45000, "au plus 45 000 triangles (%d)" % m["triangles"])
	verifier(m["surfaces"] + m["ombres"] <= 25, "au plus 25 appels de dessin, ombres comprises (%d + %d)" % [m["surfaces"], m["ombres"]])


## La grosse tête chibi (TeteChibi, lot 2) remplace le corps de base : une sphère déformée skinnée
## sur l'os Head, et un petit cou caché dans le col, skinné sur spine_03.
func test_corps_reduit_a_la_tete() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	var tete := p.squelette.get_node("Tete") as MeshInstance3D
	var n := MasqueCorps.nombre_triangles(tete.mesh)
	verifier(n > 3000 and n < 6000, "la tête construite a 3 000 à 6 000 triangles (%d)" % n)
	var tableaux := tete.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
	var nb := sommets.size()
	var par_sommet := os.size() / nb
	var mal_lies := 0
	var cou := 0
	for v in nb:
		var nom := String(tete.skin.get_bind_name(os[v * par_sommet]))
		if poids[v * par_sommet] < 0.999 or not nom in ["Head", "spine_03"]:
			mal_lies += 1
		elif nom == "spine_03":
			cou += 1
			if sommets[v].y > 1.565:
				mal_lies += 1
	verifier(mal_lies == 0, "chaque sommet suit l'os Head, ou spine_03 pour le cou caché sous la tête (%d)" % mal_lies)
	verifier(cou > 0 and cou < nb * 0.15, "un petit cou (%d sommets sur %d)" % [cou, nb])


func test_ressources_preparees_a_jour() -> void:
	# Les ressources de assets/quaternius/genere/ doivent correspondre à un nouveau calcul
	# (sinon : relancer outils/preparer_personnage.gd).
	var tete_enregistree := load(PersonnageQuaternius.TETE_RES) as Mesh
	var tete_calculee := PersonnageQuaternius.calculer_tete()
	verifier(MasqueCorps.nombre_triangles(tete_enregistree) == MasqueCorps.nombre_triangles(tete_calculee),
			"tete.res est à jour")
	# Le nombre de triangles ne suffit pas : un changement du lissage du visage le garde.
	var somme := func(m: Mesh) -> Vector3:
		var total := Vector3.ZERO
		for p in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			total += p
		return total
	verifier(somme.call(tete_enregistree).is_equal_approx(somme.call(tete_calculee)),
			"tete.res est à jour (positions des sommets)")
	for source: String in PersonnageQuaternius.SOURCES:
		for emplacement in ["haut", "bras", "bas", "chaussures"]:
			var chemin := PersonnageQuaternius.chemin_piece(emplacement, source)
			var enregistree := load(chemin) as Mesh
			var calculee := PersonnageQuaternius.calculer_piece(emplacement, source)
			if not verifier(enregistree != null, "%s existe" % chemin):
				continue
			verifier(enregistree.get_surface_count() == calculee.get_surface_count()
					and MasqueCorps.nombre_triangles(enregistree) == MasqueCorps.nombre_triangles(calculee),
					"%s est à jour" % chemin)
		verifier((load(PersonnageQuaternius.chemin_piece("bras", source)) as Mesh).get_surface_count() == 2,
				"bras (%s) : deux surfaces (manches, mains)" % source)
	var bibliotheque := load(PersonnageQuaternius.ANIMATIONS_RES) as AnimationLibrary
	for nom in ANIMATIONS_ATTENDUES:
		verifier(bibliotheque.has_animation(nom), "animations.res contient %s" % nom)


func test_animations_presentes() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	for nom in ANIMATIONS_ATTENDUES:
		verifier(p.lecteur.has_animation(nom), "animation %s présente" % nom)
	for nom in ["Idle", "Walk", "Jog_Fwd"]:
		verifier(p.lecteur.get_animation(nom).loop_mode == Animation.LOOP_LINEAR, "%s tourne en boucle" % nom)
	# Les pistes visent bien les os du squelette du corps.
	var anim := p.lecteur.get_animation("Walk")
	var racine := p.lecteur.get_node(p.lecteur.root_node)
	var chemin := anim.track_get_path(0)
	var cible := racine.get_node_or_null(NodePath(chemin.get_concatenated_names()))
	verifier(cible == p.squelette, "la piste %s vise le squelette du corps" % chemin)
	verifier(p.squelette.find_bone(chemin.get_concatenated_subnames()) != -1, "et un os existant")


func test_vitesse_change_animation() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	verifier(p.animation_jouee() == "Idle", "au départ : Idle (%s)" % p.animation_jouee())
	var joueuse := Joueuse.new()
	var marche := joueuse.vitesse_marche
	joueuse.free()
	modele.definir_vitesse(marche)
	verifier(p.animation_jouee() == "Walk" and modele.etat() == "marche", "%.2f m/s : Walk (%s)" % [marche, p.animation_jouee()])
	# Le rythme suit la vitesse : pieds accordés au sol (petits pas rapides de la vraie chibi).
	verifier_proche(p.lecteur.speed_scale, marche / p.vitesse_nominale("Walk"), 0.01, "rythme de la marche")
	verifier(p.lecteur.speed_scale < p.rythme_max and p.lecteur.speed_scale < 2.5,
			"la marche n'est pas un trottinement (%.2f)" % p.lecteur.speed_scale)
	modele.definir_vitesse(0.5)
	verifier(p.lecteur.speed_scale < marche / p.vitesse_nominale("Walk"), "plus lent : rythme plus lent")
	# Course : 3,7 m/s depuis la demande de l'enfant (« courir un peu plus vite », +23 %).
	modele.definir_vitesse(3.7)
	verifier(p.animation_jouee() == "Jog_Fwd" and modele.etat() == "course", "3,7 m/s : Jog_Fwd (%s)" % p.animation_jouee())
	verifier_proche(p.lecteur.speed_scale, 3.7 / p.vitesse_nominale("Jog_Fwd"), 0.01, "rythme de la course")
	verifier(p.lecteur.speed_scale > 1.5 and p.lecteur.speed_scale < 2.2 and p.lecteur.speed_scale < p.rythme_max,
			"la course de la joueuse est proche de la foulée de l'animation (%.2f)" % p.lecteur.speed_scale)
	# Hystérésis : un peu sous le seuil, on reste en course.
	modele.definir_vitesse(p.seuil_course - 0.05)
	verifier(p.animation_jouee() == "Jog_Fwd", "pas de va-et-vient près du seuil")
	modele.definir_vitesse(0.0)
	verifier(p.animation_jouee() == "Idle" and modele.etat() == "repos", "arrêt : Idle (%s)" % p.animation_jouee())
	verifier_proche(p.lecteur.speed_scale, 1.0, 0.001, "repos joué à vitesse normale")


func test_effet_chibi() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	var poses := await p.poses_finales()
	var sq := p.squelette
	var echelle_tete := poses[sq.find_bone("Head")].basis.get_scale()
	verifier_proche(echelle_tete.y, p.echelle_tete, 0.01, "tête × %.2f par rapport au corps d'origine" % p.echelle_tete)
	verifier(p.echelle_tete >= 1.45, "grosse tête kawaii (× %.2f)" % p.echelle_tete)
	var echelle_mollet := poses[sq.find_bone("calf_l")].basis.get_scale()
	verifier_proche(echelle_mollet.y, p.echelle_jambes, 0.01, "jambes raccourcies")
	var pieds := p.etendue_verticale("Tenue_Pieds", poses)
	verifier_proche(pieds.x, modele.global_position.y, 0.03, "les pieds touchent le sol")
	var tete := _etendue_tete(p, poses)
	var haut := maxf(p.etendue_verticale("Cheveux", poses).y, tete.y)
	verifier(haut > 0.85 and haut < 1.0, "vraie chibi : environ 0,9 m de haut (%.3f m)" % haut)
	# Environ 2,7 têtes (du sol au haut des cheveux ; la tête : du menton au haut des cheveux).
	var tetes := (haut - pieds.x) / (haut - tete.x)
	verifier(tetes > 2.4 and tetes < 3.0, "environ 2,7 têtes de haut (%.2f)" % tetes)
	# Le cou ne s'enfonce pas : le menton est au-dessus des épaules.
	var epaule := (sq.global_transform * poses[sq.find_bone("upperarm_l")]).origin.y
	verifier(tete.x > epaule - 0.02, "le menton n'est pas sous les épaules (%.3f m, épaules %.3f m)" % [tete.x, epaule])
	# En marchant aussi, l'effet reste (le modificateur passe après l'animation).
	modele.definir_vitesse(0.95)
	for i in 10:
		await get_tree().process_frame
	poses = await p.poses_finales()
	verifier_proche(poses[sq.find_bone("Head")].basis.get_scale().y, p.echelle_tete, 0.01, "grosse tête en marchant")


## Étendue verticale (monde) de la tête seule (sommets de l'os Head, sans le cou caché) : du menton
## au sommet du crâne.
func _etendue_tete(p: PersonnageQuaternius, poses: Array[Transform3D]) -> Vector2:
	var instance := p.squelette.get_node("Tete") as MeshInstance3D
	var a := instance.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var os: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var par := os.size() / sommets.size()
	var monde := p.squelette.global_transform
	var r := Vector2(INF, -INF)
	for v in sommets.size():
		var nom := instance.skin.get_bind_name(os[v * par])
		if nom != "Head":
			continue
		var q := monde * poses[p.squelette.find_bone(nom)] * instance.skin.get_bind_pose(os[v * par]) * sommets[v]
		r = Vector2(minf(r.x, q.y), maxf(r.y, q.y))
	return r


func test_couleurs() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	for partie in ["cheveux", "haut", "manches", "bas", "chaussures", "mains", "peau"]:
		verifier(partie in p.parties(), "partie « %s » teintable" % partie)
	var menthe := Color(0.7, 1.0, 0.85)
	verifier(modele.definir_couleur("haut", menthe), "teindre le haut")
	var haut := p.squelette.get_node("Tenue_Haut") as MeshInstance3D
	verifier(haut.get_surface_override_material(0).albedo_color == menthe, "le haut a la nouvelle couleur")
	var bas := p.squelette.get_node("Tenue_Bas") as MeshInstance3D
	verifier(bas.get_surface_override_material(0).albedo_color != menthe, "le bas n'a pas changé")
	var roux := Color(0.85, 0.45, 0.25)
	p.definir_couleur("cheveux", roux)
	var cheveux_avant := p.squelette.get_node("Cheveux") as MeshInstance3D
	verifier(cheveux_avant.get_surface_override_material(0).albedo_color == roux, "les cheveux prennent la couleur")
	var sourcils: Color = (p.materiau("peau") as ShaderMaterial).get_shader_parameter("couleur_sourcils")
	verifier(sourcils.is_equal_approx(roux.darkened(0.25)), "les sourcils (dessinés sur le visage) suivent les cheveux")
	# Changer de coiffure garde la couleur.
	verifier(p.definir_coiffure("longs"), "coiffure longue")
	await get_tree().process_frame
	var cheveux := p.squelette.get_node("Cheveux") as MeshInstance3D
	verifier(cheveux.get_surface_override_material(0).albedo_color == roux, "la nouvelle coiffure garde la couleur")
	verifier(p.squelette.find_children("Cheveux*", "MeshInstance3D", false, false).size() == 1, "une seule coiffure")


func test_repli_si_ressource_manquante() -> void:
	# Une ressource manquante : avertissement, et la joueuse temporaire en formes simples reste.
	var modele := ModelePersonnage.new()
	modele.utiliser_quaternius = false
	add_child(modele)
	verifier(modele.get_node_or_null("Chibi") != null, "joueuse temporaire affichée")
	verifier(not modele.charger_quaternius({"coiffure": "inexistante"}), "le chargement renvoie faux")
	verifier(modele.personnage == null, "pas de personnage à moitié assemblé")
	verifier(modele.get_node_or_null("Chibi") != null, "la joueuse temporaire reste affichée")
	modele.definir_vitesse(3.0)
	verifier(modele.etat() == "course", "elle répond encore à la vitesse")
