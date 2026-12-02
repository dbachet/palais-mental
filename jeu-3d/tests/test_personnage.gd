extends "res://tests/cas_de_test.gd"
## Personnage Quaternius : assemblage, animations, effet chibi, couleurs, repli.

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
	for nom in ["Tete", "Eyes", "Eyebrows", "Tenue_Body", "Tenue_Legs", "Tenue_Feet", "Tenue_Arms", "Cheveux"]:
		var maillage := p.squelette.get_node_or_null(nom) as MeshInstance3D
		if verifier(maillage != null, "maillage %s présent" % nom):
			verifier(maillage.get_node_or_null(maillage.skeleton) == p.squelette,
					"%s est skinné sur le squelette du corps" % nom)
			verifier(maillage.skin != null, "%s a son Skin" % nom)
	# Budget (PLAN §7) : moins de 40 000 triangles et 25 surfaces pour le personnage seul.
	var triangles := 0
	var surfaces := 0
	for enfant in p.squelette.get_children():
		if enfant is MeshInstance3D:
			triangles += MasqueCorps.nombre_triangles(enfant.mesh)
			surfaces += enfant.mesh.get_surface_count()
	verifier(triangles < 40000, "moins de 40 000 triangles (%d)" % triangles)
	verifier(surfaces <= 12, "au plus 12 surfaces, donc 12 appels de dessin hors ombres (%d)" % surfaces)


func test_corps_reduit_a_la_tete() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	var tete := p.squelette.get_node("Tete") as MeshInstance3D
	var n := MasqueCorps.nombre_triangles(tete.mesh)
	verifier(n > 1500 and n < 5000, "la tête garde 1 500 à 5 000 triangles des 12 812 du corps (%d)" % n)
	# Chaque sommet gardé suit surtout la tête ou le cou.
	var tableaux := tete.mesh.surface_get_arrays(0)
	var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
	var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
	var nb := (tableaux[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var par_sommet := os.size() / nb
	var hors_tete := 0
	for v in nb:
		var total := 0.0
		for k in par_sommet:
			if String(tete.skin.get_bind_name(os[v * par_sommet + k])) in MasqueCorps.OS_TETE:
				total += poids[v * par_sommet + k]
		if total < 0.5:
			hors_tete += 1
	# Un triangle est gardé si 2 sommets sur 3 suivent la tête : quelques sommets du bord en sortent.
	verifier(hors_tete < nb * 0.05, "presque tous les sommets suivent la tête ou le cou (%d sur %d)" % [hors_tete, nb])


func test_ressources_preparees_a_jour() -> void:
	# Les ressources de assets/quaternius/genere/ doivent correspondre à un nouveau calcul
	# (sinon : relancer outils/preparer_personnage.gd).
	var tete_enregistree := load(PersonnageQuaternius.TETE_RES) as Mesh
	var tete_calculee := PersonnageQuaternius.calculer_tete()
	verifier(MasqueCorps.nombre_triangles(tete_enregistree) == MasqueCorps.nombre_triangles(tete_calculee),
			"tete.res est à jour")
	var bras_enregistres := load(PersonnageQuaternius.BRAS_RES) as Mesh
	var bras_calcules := PersonnageQuaternius.calculer_bras_tenue()
	verifier(bras_enregistres.get_surface_count() == 2, "bras : deux surfaces (manches, mains)")
	for s in 2:
		verifier(bras_enregistres.surface_get_array_index_len(s) == bras_calcules.surface_get_array_index_len(s),
				"bras_peasant.res, surface %d, est à jour" % s)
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
	modele.definir_vitesse(0.95)
	verifier(p.animation_jouee() == "Walk" and modele.etat() == "marche", "0,95 m/s : Walk (%s)" % p.animation_jouee())
	# Le rythme suit la vitesse : pieds accordés au sol.
	verifier_proche(p.lecteur.speed_scale, 0.95 / p.vitesse_nominale("Walk"), 0.01, "rythme de la marche")
	modele.definir_vitesse(0.6)
	verifier(p.lecteur.speed_scale < 0.95 / p.vitesse_nominale("Walk"), "plus lent : rythme plus lent")
	modele.definir_vitesse(3.0)
	verifier(p.animation_jouee() == "Jog_Fwd" and modele.etat() == "course", "3 m/s : Jog_Fwd (%s)" % p.animation_jouee())
	verifier_proche(p.lecteur.speed_scale, 3.0 / p.vitesse_nominale("Jog_Fwd"), 0.01, "rythme de la course")
	verifier(p.lecteur.speed_scale > 0.8 and p.lecteur.speed_scale < 1.3,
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
	verifier_proche(echelle_tete.y, 1.35, 0.01, "tête × 1,35 par rapport au corps d'origine")
	var echelle_mollet := poses[sq.find_bone("calf_l")].basis.get_scale()
	verifier_proche(echelle_mollet.y, p.echelle_jambes, 0.01, "jambes raccourcies")
	var pieds := p.etendue_verticale("Tenue_Feet", poses)
	verifier_proche(pieds.x, modele.global_position.y, 0.03, "les pieds touchent le sol")
	var haut := maxf(p.etendue_verticale("Cheveux", poses).y, p.etendue_verticale("Tete", poses).y)
	verifier(haut > 1.0 and haut < 1.2, "environ 1,1 m de haut (%.3f m)" % haut)
	# En marchant aussi, l'effet reste (le modificateur passe après l'animation).
	modele.definir_vitesse(0.95)
	for i in 10:
		await get_tree().process_frame
	poses = await p.poses_finales()
	verifier_proche(poses[sq.find_bone("Head")].basis.get_scale().y, 1.35, 0.01, "tête × 1,35 en marchant")


func test_couleurs() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	for partie in ["cheveux", "haut", "manches", "bas", "chaussures", "mains", "peau"]:
		verifier(partie in p.parties(), "partie « %s » teintable" % partie)
	var menthe := Color(0.7, 1.0, 0.85)
	verifier(modele.definir_couleur("haut", menthe), "teindre le haut")
	var haut := p.squelette.get_node("Tenue_Body") as MeshInstance3D
	verifier(haut.get_surface_override_material(0).albedo_color == menthe, "le haut a la nouvelle couleur")
	var bas := p.squelette.get_node("Tenue_Legs") as MeshInstance3D
	verifier(bas.get_surface_override_material(0).albedo_color != menthe, "le bas n'a pas changé")
	var roux := Color(0.85, 0.45, 0.25)
	p.definir_couleur("cheveux", roux)
	for nom in ["Cheveux", "Eyebrows"]:
		var m := p.squelette.get_node(nom) as MeshInstance3D
		verifier(m.get_surface_override_material(0).albedo_color == roux, "%s prend la couleur des cheveux" % nom)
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
