extends "res://tests/cas_de_test.gd"
## Retour iPad « s'asseoir sur les bancs bug, les jambes passent à travers ; sur un fauteuil aussi » :
## assise (Sitting_Idle, PoseAssise, ActionsMaison.pose_assise()) sur chaque siège : les 3 bancs du
## village, et dans Ma maison la chaise à coussin, la chaise longue, le fauteuil et le pouf posés,
## et le fauteuil fixe de la chambre. Les cuisses reposent sur l'assise, les mollets pendent devant
## son bord (ou au-dessus d'un repose-jambes), les pieds restent au-dessus du sol, et rien du corps
## n'entre dans le siège (dossier, accoudoirs compris).
## Les poses des os sont lues juste après les modificateurs du squelette (skeleton_updated) ; le
## dessus réel du siège est relu ici sur les triangles de son modèle (MaMaison.dessus_local(),
## indépendamment de la carte d'ActionsMaison).
## La Sauvegarde est redirigée vers user://tests_assise/… ; le temps de jeu ne tourne pas.

## Les sièges posés dans Ma maison pour le test (inventaire : offerts et meubles gagnables).
const SIEGES_POSES: PackedStringArray = ["offert:chairCushion", "offert:loungeChairRelax", "meuble:loungeChair",
		"meuble:loungeSofaOttoman"]
## Os des jambes vérifiés (au-dessus du siège, devant le dossier).
const OS_JAMBES: PackedStringArray = ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"]
## Un sommet du corps peut s'enfoncer de si peu (m) dans un siège (coussin).
const ENFONCEMENT := 0.003

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_assise/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes, true, true).timeout


## Le dessus réel du siège `e` à la verticale de `p` (repère des actions) ; -INF hors du siège.
func _dessus(e: Dictionary, p: Vector3) -> float:
	var t: Transform3D = e["modele_transformation"]
	var l := t.affine_inverse() * p
	var d := MaMaison.dessus_local(str(e["chemin"]), l.x, l.z)
	return (t * Vector3(l.x, d.x, l.z)).y if not is_nan(d.x) else -INF


## Les poses globales des os, telles qu'affichées (après ModificateurChibi et PoseAssise).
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


func _verifier_assise(principal: Node, actions: ActionsMaison, k: int) -> void:
	var e: Dictionary = actions.elements[k]
	var nom := str(e["id"]).get_slice("@", 0)
	var b: AABB = e["boite"]
	var joueuse: Joueuse = principal.joueuse
	var devant: Vector3 = e["devant"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	joueuse.global_position = actions.to_global(centre + devant * (maxf(b.size.x, b.size.z) * 0.5 + 0.6) + Vector3(0, 0.02, 0))
	joueuse.reset_physics_interpolation()
	await get_tree().physics_frame
	var pose := ActionsMaison.pose_assise(e)
	verifier(float(pose["ecart"]) <= 0.0, "%s : une pose sans rien dans le siège (écart %.3f m)" % [nom, pose["ecart"]])
	verifier(actions.utiliser(k), "%s : elle s'assied" % nom)
	await _attendre(1.0)
	var modele := joueuse.get_node("Modele") as Node3D
	var personnage := (modele as ModelePersonnage).personnage
	var sq := personnage.squelette
	verifier(personnage.pose_assise.active and personnage.pose_assise.influence > 0.99, "%s : pose assise" % nom)
	verifier_proche(personnage.pose_assise.mollets, float(pose["mollets"]), 0.001, "%s : mollets réglés" % nom)
	verifier_proche(personnage.pose_assise.bras, float(pose["bras"]), 0.001, "%s : bras réglés" % nom)
	verifier_proche(personnage.couettes_devant, float(pose["couettes"]), 0.001, "%s : couettes réglées" % nom)
	print("    %s : assise %.2f m, mollets %.2f rad, bras %.2f rad, couettes %.0f" % [nom, pose["assise"], pose["mollets"], pose["bras"], pose["couettes"]])
	var poses := await _poses(sq)
	if not verifier(poses.size() == sq.get_bone_count(), "%s : poses du squelette lues" % nom):
		return
	var a_os := func(nom_os: String) -> Vector3:
		return actions.to_local(sq.global_transform * (poses[sq.find_bone(nom_os)] as Transform3D).origin)
	# Le siège : son assise (dessus réel sous le bassin) et son dossier (le dessus, derrière le bassin
	# sur la ligne du milieu, qui monte de plus de 10 cm au-dessus de l'assise ; INF s'il n'y en a pas).
	var bassin: Vector3 = a_os.call("pelvis")
	var assise := _dessus(e, bassin)
	verifier(assise > 0.15, "%s : le bassin est au-dessus de l'assise (%.2f m)" % [nom, assise])
	var a_bassin := (bassin - centre).dot(devant)
	var dossier := -INF
	var a := a_bassin
	while a > -dimensions_profondeur(e):
		if _dessus(e, centre + devant * a) > assise + 0.1:
			dossier = a
			break
		a -= 0.01
	# Les os des jambes : au-dessus du siège (ou du sol devant lui), devant le dossier ; les cuisses
	# sur l'assise, les genoux à peine plus haut que les hanches (cuisses à plat).
	for nom_os in OS_JAMBES:
		var p: Vector3 = a_os.call(nom_os)
		var dessous := maxf(_dessus(e, p), 0.0)
		verifier(p.y > dessous, "%s : %s au-dessus du siège (%.3f > %.3f)" % [nom, nom_os, p.y, dessous])
		verifier((p - centre).dot(devant) > dossier + 0.05, "%s : %s devant le dossier" % [nom, nom_os])
	for cote in ["l", "r"]:
		var hanche: Vector3 = a_os.call("thigh_" + cote)
		var genou: Vector3 = a_os.call("calf_" + cote)
		verifier(absf(genou.y - hanche.y) < 0.03 and (genou - hanche).dot(devant) > 0.12,
				"%s : cuisse %s à plat vers le devant" % [nom, cote])
	# Tout le corps (peau, habits, cheveux) : rien sous le dessus du siège ni sous le sol ; les fesses
	# et les cuisses touchent presque l'assise.
	var os_assis := [sq.find_bone("pelvis"), sq.find_bone("thigh_l"), sq.find_bone("thigh_r")]
	var dans_le_siege := INF
	var sous_le_sol := INF
	var fesses := INF
	var pire := Vector3.ZERO
	for sommet: Array in _sommets(sq, poses):
		var p := actions.to_local(sommet[0])
		sous_le_sol = minf(sous_le_sol, p.y)
		if p.x < b.position.x or p.x > b.end.x or p.z < b.position.z or p.z > b.end.z or p.y > b.end.y + 0.01:
			continue
		var h := p.y - _dessus(e, p)
		if h < dans_le_siege:
			dans_le_siege = h
			pire = p
		if sommet[1] in os_assis:
			fesses = minf(fesses, h)
	verifier(dans_le_siege > -ENFONCEMENT, "%s : rien ne traverse le siège (%.3f m en %s)" % [nom, dans_le_siege, pire])
	verifier(sous_le_sol > -ENFONCEMENT, "%s : rien sous le sol (%.3f m)" % [nom, sous_le_sol])
	verifier(fesses > -ENFONCEMENT and fesses < 0.02, "%s : assise sur le siège (fesses à %.3f m)" % [nom, fesses])
	# Les pieds : devant le siège ou au-dessus, jamais dedans ; pas plus haut que les genoux.
	for cote in ["l", "r"]:
		var pied: Vector3 = a_os.call("foot_" + cote)
		verifier(pied.y < (a_os.call("calf_" + cote) as Vector3).y, "%s : pied %s sous le genou" % [nom, cote])
	principal.bouton_action.pressed.emit()
	await _attendre(0.6)
	verifier(not joueuse.occupee and not personnage.pose_assise.active, "%s : debout, pose assise finie" % nom)
	verifier(is_zero_approx(personnage.couettes_devant), "%s : debout, les couettes pendent" % nom)


## Profondeur (m) du siège `e`, vers son devant.
func dimensions_profondeur(e: Dictionary) -> float:
	return ActionsMaison.dimensions(e).y


func test_assise_sur_chaque_siege() -> void:
	Engine.time_scale = 2.0
	TempsJeu.set_process(false)
	Sauvegarde.utiliser(_dossier + "sauvegarde_%d.json" % randi())
	Sauvegarde.ajouter_meuble("loungeChair")
	Sauvegarde.ajouter_meuble("loungeSofaOttoman")
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	# Le village : les bancs de la place.
	var village: ActionsMaison = principal.actions_village
	var bancs := 0
	for k in village.elements.size():
		if village.elements[k]["action"] == "s_asseoir":
			bancs += 1
			await _verifier_assise(principal, village, k)
	verifier(bancs == 3, "les trois bancs de la place (%d)" % bancs)
	# Ma maison : un siège de chaque sorte posé, espacés, au milieu de la grande pièce ; le fauteuil
	# fixe de la chambre.
	await principal.entrer(6)
	var m: MaMaison = principal.ma_maison
	var cases := m.cases_utilisables(0)
	var k_case := cases.size() / 4
	for cle in SIEGES_POSES:
		while k_case < cases.size() and not m.case_libre(cases[k_case]):
			k_case += 1
		verifier(k_case < cases.size() and m.poser(cle, cases[k_case], 0), "%s posé" % cle)
		k_case += 3
	var maison: ActionsMaison = principal.actions_maison
	var vus := {}
	for k in maison.elements.size():
		if maison.elements[k]["action"] == "s_asseoir":
			vus[str(maison.elements[k]["id"]).get_slice("@", 0)] = true
			await _verifier_assise(principal, maison, k)
	for cle in SIEGES_POSES:
		verifier(vus.has(cle), "%s essayé" % cle)
	verifier(vus.has("fixe:fauteuil"), "le fauteuil de la chambre essayé")
	principal.free()
	Engine.time_scale = 1.0
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
