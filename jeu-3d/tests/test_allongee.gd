extends "res://tests/cas_de_test.gd"
## Retour iPad « quand on s'allonge, les jambes passent à travers le lit ou le transat » :
## allongée (PoseAllongee, ActionsMaison.pose_allongee()) sur le lit de Ma maison et sur les 3
## transats du village, le corps repose juste au-dessus du dessus réel du meuble.
## Les poses des os sont lues juste après les modificateurs du squelette (skeleton_updated) ; le
## dessus réel du lit est relu ici sur les triangles de son modèle (indépendamment du jeu), celui
## du transat vient de sa géométrie (Village.profil_transat()).

## Os vérifiés : bassin, genoux, chevilles (au-dessus du matelas de 0 à 8 cm), puis la tête.
const OS_CORPS: PackedStringArray = ["pelvis", "calf_l", "calf_r", "foot_l", "foot_r"]
const MARGE_MAX := 0.08
## Un sommet du corps peut s'enfoncer de si peu (m) dans un matelas ou un oreiller (moelleux).
const ENFONCEMENT := 0.003


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


## Le dessus réel de l'élément `e` à la verticale de `p` (repère des actions).
func _dessus(principal: Node, e: Dictionary, p: Vector3) -> float:
	var b: AABB = e["boite"]
	if e["modele"] == "transat":
		return ActionsMaison.hauteur_profil(e, (p - b.get_center()).dot(e["tete"]))
	var interieur: Interieur = principal.interieur
	# Le modèle du lit tel que la pièce l'a posé (dans la grande pièce ou dans la chambre).
	for m: Dictionary in interieur.meubles:
		if "fixe:" + str(m["id"]) == e["id"]:
			var chemin := Interieur.DOSSIER_MEUBLES + str(m["modele"]) + ".glb"
			var t: Transform3D = m["modele_transformation"]
			var l := t.affine_inverse() * p
			var d := MaMaison.dessus_local(chemin, l.x, l.z)
			return (t * Vector3(l.x, d.x, l.z)).y if not is_nan(d.x) else 0.0
	return 0.0


## Les poses globales des os, telles qu'affichées (après ModificateurChibi et PoseAllongee).
func _poses(sq: Skeleton3D) -> Array:
	var poses := []
	sq.skeleton_updated.connect(func() -> void:
		if poses.is_empty():
			for i in sq.get_bone_count():
				poses.append(sq.get_bone_global_pose(i)), CONNECT_ONE_SHOT)
	for k in 30:
		if not poses.is_empty():
			break
		await get_tree().process_frame
	return poses


## Les sommets skinnés (un sur deux) des pièces visibles, repère du monde : [position, os principal].
func _sommets(sq: Skeleton3D, poses: Array) -> Array:
	var liste := []
	for mi in sq.get_children():
		if not mi is MeshInstance3D or not mi.visible or mi.mesh == null or mi.skin == null:
			continue
		var skin: Skin = mi.skin
		var os_de := PackedInt32Array()
		for i in skin.get_bind_count():
			var o := skin.get_bind_bone(i)
			os_de.append(o if o != -1 else sq.find_bone(skin.get_bind_name(i)))
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null or v.is_empty():
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var n := bo.size() / v.size()
			for j in range(0, v.size(), 2):
				var p := Vector3.ZERO
				var os_principal := -1
				var poids_max := 0.0
				for q in n:
					var poids := w[j * n + q]
					if poids <= 0.0:
						continue
					var lien := bo[j * n + q]
					p += poids * ((poses[os_de[lien]] as Transform3D) * skin.get_bind_pose(lien) * v[j])
					if poids > poids_max:
						poids_max = poids
						os_principal = os_de[lien]
				liste.append([sq.global_transform * p, os_principal])
	return liste


func _verifier_allongee(principal: Node, actions: ActionsMaison, k: int) -> void:
	var e: Dictionary = actions.elements[k]
	var nom := str(e["id"])
	var b: AABB = e["boite"]
	var joueuse: Joueuse = principal.joueuse
	var devant: Vector3 = e["devant"]
	joueuse.global_position = actions.to_global(Vector3(b.get_center().x, 0.0, b.get_center().z)
			+ devant * (maxf(b.size.x, b.size.z) * 0.5 + 0.6) + Vector3(0, 0.02, 0))
	joueuse.reset_physics_interpolation()
	await get_tree().physics_frame
	verifier(actions.utiliser(k), "%s : elle s'allonge" % nom)
	await _attendre(1.0)
	var modele := joueuse.get_node("Modele") as Node3D
	verifier_proche(modele.rotation.x, -PI * 0.5, 0.02, "%s : couchée sur le dos" % nom)
	var personnage := (modele as ModelePersonnage).personnage
	var sq := personnage.squelette
	verifier(personnage.pose_allongee.active and personnage.pose_allongee.influence > 0.99, "%s : pose couchée" % nom)
	var poses := await _poses(sq)
	if not verifier(poses.size() == sq.get_bone_count(), "%s : poses du squelette lues" % nom):
		return
	var pose := ActionsMaison.pose_allongee(e)
	print("    %s : haut du corps relevé de %.2f rad, soulevée de %.3f m" % [nom, pose["relever"], pose["soulever"]])
	var a_os := func(nom_os: String) -> Vector3:
		return actions.to_local(sq.global_transform * (poses[sq.find_bone(nom_os)] as Transform3D).origin)
	# Bassin, genoux, chevilles : juste au-dessus du matelas (0 à 8 cm), dans l'emprise du meuble.
	# Le matelas sous le corps (pose_allongee : sa partie la plus haute sous elle, ex. le drap
	# replié du lit, 1,7 cm au-dessus de la couverture) ne dépasse le dessus réel que d'un rien.
	var matelas: float = pose["dessus"]
	# Lot 3 : allongée sur sa jupe ou sa robe, elle est soulevée de l'épaisseur du tissu.
	var marge_max := MARGE_MAX + personnage.epaisseur_dessous()
	for nom_os in OS_CORPS:
		var p: Vector3 = a_os.call(nom_os)
		var dessous := _dessus(principal, e, p)
		var h := p.y - matelas
		verifier(p.y > dessous and h > 0.0 and h <= marge_max, "%s : %s à %.3f m au-dessus du matelas (0 à %.2f)" % [nom, nom_os, h, marge_max])
		verifier(matelas >= dessous - 0.001 and matelas - dessous <= 0.02, "%s : matelas réel sous %s (%.3f, %.3f)" % [nom, nom_os, matelas, dessous])
		verifier(ActionsMaison.distance_a(e, p) < 0.001, "%s : %s dans l'emprise du meuble" % [nom, nom_os])
	# Jambes tendues à plat, parallèles : genoux et chevilles à la même hauteur des deux côtés.
	for paire in [["calf_l", "calf_r"], ["foot_l", "foot_r"]]:
		verifier_proche((a_os.call(paire[0]) as Vector3).y, (a_os.call(paire[1]) as Vector3).y, 0.01,
				"%s : %s et %s à la même hauteur" % [nom, paire[0], paire[1]])
	var bassin: Vector3 = a_os.call("pelvis")
	var cheville: Vector3 = a_os.call("foot_l")
	verifier(absf(bassin.y - cheville.y) < 0.05, "%s : jambes à plat (bassin %.3f, cheville %.3f)" % [nom, bassin.y, cheville.y])
	# La tête : au-dessus de l'oreiller, dans l'emprise, et posée dessus.
	var tete: Vector3 = a_os.call("Head")
	verifier(tete.y > _dessus(principal, e, tete), "%s : tête au-dessus de l'oreiller" % nom)
	verifier(ActionsMaison.distance_a(e, tete) < 0.001, "%s : tête dans l'emprise du meuble" % nom)
	verifier(_dessus(principal, e, tete) > float(pose["dessus"]) + 0.003, "%s : la tête est sur l'oreiller" % nom)
	# Tout le corps (peau, habits, cheveux) : rien sous le dessus du meuble, et il le touche presque ;
	# l'arrière de la tête est de 0 à 8 cm au-dessus de l'oreiller.
	var os_tete := sq.find_bone("Head")
	var plus_bas := INF
	var plus_bas_tete := INF
	for sommet: Array in _sommets(sq, poses):
		var p := actions.to_local(sommet[0])
		var h := p.y - _dessus(principal, e, p)
		plus_bas = minf(plus_bas, h)
		if sommet[1] == os_tete:
			plus_bas_tete = minf(plus_bas_tete, h)
	verifier(plus_bas > -ENFONCEMENT, "%s : rien ne traverse le meuble (%.3f m)" % [nom, plus_bas])
	verifier(plus_bas < 0.02, "%s : le corps touche le matelas (%.3f m)" % [nom, plus_bas])
	verifier(plus_bas_tete > -ENFONCEMENT and plus_bas_tete <= MARGE_MAX, "%s : la tête repose sur l'oreiller (%.3f m)" % [nom, plus_bas_tete])
	principal.bouton_action.pressed.emit()
	await _attendre(0.6)
	verifier(not joueuse.occupee and not personnage.pose_allongee.active, "%s : debout, pose couchée finie" % nom)


func test_allongee_sur_le_lit_et_les_transats() -> void:
	Engine.time_scale = 2.0
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	var village: ActionsMaison = principal.actions_village
	var transats := 0
	for k in village.elements.size():
		if village.elements[k]["action"] == "s_allonger":
			transats += 1
			await _verifier_allongee(principal, village, k)
	verifier(transats == 3, "trois transats (%d)" % transats)
	await principal.entrer(6)
	var maison: ActionsMaison = principal.actions_maison
	var lits := 0
	for k in maison.elements.size():
		if maison.elements[k]["action"] == "s_allonger":
			lits += 1
			await _verifier_allongee(principal, maison, k)
	verifier(lits == 2, "un lit dans chaque pièce de Ma maison (%d)" % lits)
	principal.free()
	Engine.time_scale = 1.0
