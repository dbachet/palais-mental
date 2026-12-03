extends "res://tests/cas_de_test.gd"
## Lot 3 de la feuille de route 2 (demande de l'enfant : « nouveaux vêtements ») : les pièces cousues
## par code (Couture : robe, robe d'été, jupe plissée, T-shirt, sweat, pyjama, short, salopette,
## baskets, ballerines), leurs motifs, les nouvelles tenues complètes, la peau en zones, l'atelier et
## la sauvegarde (nouveaux identifiants seulement, schéma 7 inchangé).
## Les jambes ne traversent ni les jupes ni les robes : marche, course, saut, manger, assise et
## allongée (squelette posé, sommets skinnés sur le processeur, comparés à l'os des jambes).

const SauvegardeScript := preload("res://scripts/autoload/sauvegarde.gd")
const PIECES_A_JUPE: PackedStringArray = ["robe", "robe_ete", "jupe"]
## Os des membres et leur os suivant (segment de l'os).
const SEGMENTS := {"thigh_l": "calf_l", "thigh_r": "calf_r", "calf_l": "foot_l", "calf_r": "foot_r"}
## Poses vérifiées : [animation, instants (s), pose spéciale].
const POSES := [
	["Idle", [0.0, 1.0], ""], ["Walk", [0.0, 0.17, 0.33, 0.5, 0.67, 0.83, 1.0, 1.17], ""],
	["Jog_Fwd", [0.0, 0.15, 0.3, 0.45, 0.6, 0.75], ""], ["Jump_Start", [0.8, 1.0], ""], ["Jump", [0.0, 0.3], ""],
	["Jump_Land", [0.0, 0.2, 0.4], ""], ["Manger", [0.5, 1.5, 2.5], ""],
	["Sitting_Idle", [0.0, 1.0], "assise"], ["Sitting_Idle", [0.5], "assise_relax"], ["Idle", [0.5], "allongee"],
]

var _dossier := ""


func _init() -> void:
	_dossier = "user://tests_vetements/%d_%d/" % [Time.get_ticks_usec(), randi()]
	DirAccess.make_dir_recursive_absolute(_dossier)


func _nouveau_modele() -> ModelePersonnage:
	var modele := ModelePersonnage.new()
	modele.porter_tenue_gardee = false
	add_child(modele)
	await get_tree().process_frame
	return modele


## Les poses globales des os (repère du squelette), telles qu'affichées.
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


## Sommets skinnés d'une instance (repère du squelette) : [position, os principal].
func _sommets(sq: Skeleton3D, mi: MeshInstance3D, poses: Array) -> Array:
	var liste := []
	var skin: Skin = mi.skin
	var os_de := PackedInt32Array()
	for i in skin.get_bind_count():
		os_de.append(sq.find_bone(skin.get_bind_name(i)))
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var n := bo.size() / v.size()
	for j in v.size():
		var p := Vector3.ZERO
		var principal := -1
		var w_max := 0.0
		for q in n:
			var poids := w[j * n + q]
			if poids <= 0.0:
				continue
			p += poids * ((poses[os_de[bo[j * n + q]]] as Transform3D) * skin.get_bind_pose(bo[j * n + q]) * v[j])
			if poids > w_max:
				w_max = poids
				principal = os_de[bo[j * n + q]]
		liste.append([p, principal, v[j]])
	return liste


static func _distance_segment(p: Vector3, a: Vector3, b: Vector3) -> Array:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return [p.distance_to(a + ab * t), t]


## Met le personnage dans la pose `pose` (POSES) à l'instant `instant`.
func _poser(p: PersonnageQuaternius, animation: String, instant: float, pose: String) -> void:
	match pose:
		"assise", "assise_relax":
			p.pose_assise.mollets = 0.61 if pose == "assise_relax" else 0.0
			if p.etat() != "assise":
				p.jouer_action("assise")
		"allongee":
			if p.etat() != "allongee":
				p.jouer_action("allongee")
		_:
			if p.en_action():
				p.finir_action()
	if pose != "":
		await get_tree().create_timer(0.3).timeout
	else:
		await get_tree().create_timer(0.25).timeout
	p.lecteur.play(animation)
	p.lecteur.seek(instant, true)
	p.lecteur.pause()


## Profondeur (m) dont la jupe (ou la robe) rentre dans les jambes dans la pose courante : pour
## chaque segment de jambe, le rayon de la jambe est le plus petit écart des sommets de la peau
## (Peau) qui le suivent, moins 2 mm ; aucun sommet de la jupe ne doit être plus près de l'os.
func _enfoncement(p: PersonnageQuaternius, poses: Array) -> Dictionary:
	var sq := p.squelette
	var peau := _sommets(sq, sq.get_node("Peau") as MeshInstance3D, poses)
	var tissu := _sommets(sq, sq.get_node("Tenue_Haut" if p.porte_une_robe() else "Tenue_Bas") as MeshInstance3D, poses)
	var pire := 0.0
	var ou := ""
	for nom_os: String in SEGMENTS:
		var i := sq.find_bone(nom_os)
		var a := (poses[i] as Transform3D).origin
		var b := (poses[sq.find_bone(SEGMENTS[nom_os])] as Transform3D).origin
		var rayon := INF
		for s: Array in peau:
			if s[1] == i:
				var d: Array = _distance_segment(s[0], a, b)
				if d[1] > 0.15 and d[1] < 0.95:
					rayon = minf(rayon, d[0])
		if rayon == INF:
			continue
		rayon -= 0.002
		for s: Array in tissu:
			var d: Array = _distance_segment(s[0], a, b)
			if d[1] <= 0.15 or d[1] >= 0.95:
				continue
			if rayon - d[0] > pire:
				pire = rayon - d[0]
				ou = "%s (%.2f le long de l'os, sommet %s)" % [nom_os, d[1], s[2]]
	return {"profondeur": pire, "ou": ou}


func test_jambes_jamais_a_travers_les_jupes() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	modele.set_process(false)
	for id in PIECES_A_JUPE:
		var t := GardeRobe.tenue_defaut()
		var emplacement := str(Couture.PIECES[id]["emplacement"])
		t[emplacement] = id
		t["chaussures"] = "ballerines"
		GardeRobe.appliquer(p, t)
		var pire := 0.0
		var detail := ""
		for pose: Array in POSES:
			for instant: float in pose[1]:
				await _poser(p, pose[0], instant, pose[2])
				var poses := await _poses(p.squelette)
				var e := _enfoncement(p, poses)
				if OS.get_environment("DETAIL") != "" and e["profondeur"] > 0.0:
					print("      %s %s %s %.2f : %.4f %s" % [id, pose[0], pose[2], instant, e["profondeur"], e["ou"]])
				if e["profondeur"] > pire:
					pire = e["profondeur"]
					detail = "%s %s %.2f s : %s" % [pose[0], pose[2], instant, e["ou"]]
		print("    %s : la jambe s'approche à %.4f m dans le tissu au pire (%s)" % [id, pire, detail])
		verifier(pire <= 0.0, "%s : aucune jambe à travers le tissu (%.4f m, %s)" % [id, pire, detail])
		p.finir_action()


# ---------------------------------------------------------------------------------------
# Pièces préparées, assemblage, peau
# ---------------------------------------------------------------------------------------

func test_pieces_cousues_preparees_a_jour() -> void:
	# genere/couture/*.res doivent correspondre à un nouveau calcul (sinon : relancer
	# outils/preparer_personnage.gd).
	for id: String in Couture.PIECES:
		if not verifier(ResourceLoader.exists(Couture.chemin(id)), "%s préparée" % id):
			continue
		var enregistre := load(Couture.chemin(id)) as ArrayMesh
		var calcule := Couture.construire(id)
		var n := MasqueCorps.nombre_triangles(calcule)
		verifier(MasqueCorps.nombre_triangles(enregistre) == n and enregistre.get_surface_count() == 1, "%s.res est à jour" % id)
		verifier(n > 300 and n <= 6000, "%s : %d triangles (6 000 au plus)" % [id, n])
		verifier(enregistre.get_surface_count() == 1, "%s : une seule surface (un appel de dessin)" % id)
	var peau := load(Couture.PEAU_RES) as ArrayMesh
	verifier(MasqueCorps.nombre_triangles(peau) == MasqueCorps.nombre_triangles(Couture.calculer_peau()), "peau.res est à jour")
	var zones: PackedByteArray = peau.get_meta("zones", PackedByteArray())
	verifier(zones.size() == MasqueCorps.nombre_triangles(peau), "une zone par triangle de peau")
	for z in zones:
		if not verifier(int(z) in Couture.toutes_les_zones(), "zone %d connue" % z):
			break


func test_chaque_piece_cousue_s_assemble() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	# La tenue du village (tout du pack) : aucune peau en plus (rien ne change pour elle).
	GardeRobe.appliquer(p, GardeRobe.tenue_defaut())
	verifier(not (p.squelette.get_node("Peau") as MeshInstance3D).visible, "tenue du village : pas de peau en plus")
	var liens := Couture.skin().get_bind_count()
	for id: String in Couture.PIECES:
		var emplacement := str(Couture.PIECES[id]["emplacement"])
		var t := GardeRobe.tenue_defaut()
		t[emplacement] = id
		GardeRobe.appliquer(p, t)
		var noeud := p.squelette.get_node(PersonnageQuaternius.NOEUDS[emplacement]) as MeshInstance3D
		verifier(p.pieces[emplacement] == id and noeud.visible and noeud.mesh == load(Couture.chemin(id)), "%s porté" % id)
		verifier(noeud.get_surface_override_material(0) == p.tissu(emplacement), "%s : le tissu (shader)" % id)
		verifier(noeud.skin != null and noeud.get_node(noeud.skeleton) == p.squelette, "%s skinné sur le squelette" % id)
		var a := noeud.mesh.surface_get_arrays(0)
		var os: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var bons := true
		for v in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			var somme := 0.0
			for k in 4:
				somme += w[v * 4 + k]
				if os[v * 4 + k] >= liens:
					bons = false
			if absf(somme - 1.0) > 0.01:
				bons = false
		verifier(bons, "%s : poids d'os valides (liaisons du Skin commun, somme 1)" % id)
		var bras := p.squelette.get_node(PersonnageQuaternius.NOEUDS["bras"]) as MeshInstance3D
		if emplacement == "haut":
			verifier(not bras.visible, "%s : pas de manches du pack" % id)
		var robe := bool(Couture.PIECES[id].get("robe", false))
		verifier((p.squelette.get_node("Tenue_Bas") as MeshInstance3D).visible == (not robe), "%s : bas %s" % [id, "caché" if robe else "montré"])
		var peau := p.squelette.get_node("Peau") as MeshInstance3D
		# Avec le haut et les bottines du pack, un pantalon cousu ne laisse aucune peau voir.
		if peau.visible:
			verifier(peau.get_surface_override_material(0) == p.materiau("mains"), "%s : la peau autour, teinte des mains" % id)
		else:
			verifier(id in ["pyjama_bas", "salopette"], "%s : de la peau autour" % id)
	# Ce que montre la peau : mains et avant-bras avec un T-shirt, mains seules avec un sweat ;
	# genoux sous une jupe, rien des jambes avec le pyjama et les baskets.
	var cas := [["tshirt", "jupe", "baskets", [25, 24, 22, 4, 6], [20, 1, 10]],
			["sweat", "pyjama_bas", "baskets", [25], [24, 4, 9, 10]],
			["robe", "pantalon", "ballerines", [25, 3, 5, 10], [20, 1]]]
	for c: Array in cas:
		var t := GardeRobe.tenue_defaut()
		t["haut"] = c[0]
		t["bas"] = c[1]
		t["chaussures"] = c[2]
		GardeRobe.appliquer(p, t)
		var couverts: Array = []
		for e in PersonnageQuaternius.EMPLACEMENTS:
			if not (e == "bas" and p.porte_une_robe()):
				couverts.append(p.couverture(e))
		var zones := Couture.zones_visibles(couverts)
		for z: int in c[3]:
			verifier(z in zones, "%s + %s + %s : zone %d visible" % [c[0], c[1], c[2], z])
		for z: int in c[4]:
			verifier(not z in zones, "%s + %s + %s : zone %d cachée" % [c[0], c[1], c[2], z])


func test_motifs_et_couleurs() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	verifier(GardeRobe.liste("motif").size() == 4, "4 motifs (rayures, pois, étoiles, cœurs)")
	for e: Dictionary in GardeRobe.liste("motif"):
		verifier(Couture.MOTIFS.has(str(e["id"])), "motif %s dessiné par le shader" % e["id"])
	var t := GardeRobe.tenue_defaut()
	t["haut"] = "tshirt"
	t["bas"] = "jupe"
	t["couleurs"]["haut"] = "menthe"
	t["couleurs"]["bas"] = "framboise"
	t["motifs"] = {"haut": "pois", "bas": "coeurs"}
	t["couleurs"]["motif_haut"] = "citron"
	t = GardeRobe.tenue_propre(t)
	GardeRobe.appliquer(p, t)
	var haut := p.tissu("haut")
	var bas := p.tissu("bas")
	verifier(int(haut.get_shader_parameter("motif")) == 2 and int(bas.get_shader_parameter("motif")) == 4, "pois en haut, cœurs en bas")
	verifier((haut.get_shader_parameter("couleur") as Color).is_equal_approx(GardeRobe.couleur("couleur", "menthe")), "haut menthe")
	verifier((haut.get_shader_parameter("couleur_motif") as Color).is_equal_approx(GardeRobe.couleur("couleur", "citron")), "pois citron")
	verifier((bas.get_shader_parameter("couleur_motif") as Color).is_equal_approx(GardeRobe.couleur("couleur", GardeRobe.COULEUR_MOTIF)),
			"couleur de motif par défaut")
	# Chacune des 12 couleurs de la palette va au tissu et au motif.
	for c: Dictionary in GardeRobe.liste("couleur"):
		t["couleurs"]["bas"] = str(c["id"])
		t["couleurs"]["motif_bas"] = str(c["id"])
		GardeRobe.appliquer(p, t)
		verifier((bas.get_shader_parameter("couleur") as Color).is_equal_approx(c["couleur"]), "jupe %s" % c["id"])
	# Une tenue complète sans motif remet l'uni ; une nouvelle tenue complète apporte les siens.
	var village := GardeRobe.avec_tenue_complete(t, "village")
	verifier(village["motifs"] == {"haut": "", "bas": ""}, "tenue du village : unie")
	var pyjama := GardeRobe.avec_tenue_complete(t, "pyjama")
	verifier(pyjama["motifs"] == {"haut": "etoiles", "bas": "etoiles"} and pyjama["couleurs"]["motif_haut"] == "citron", "pyjama étoilé")
	# Inconnu : uni.
	verifier(GardeRobe.tenue_propre({"motifs": {"haut": "zebre"}})["motifs"]["haut"] == "", "motif inconnu : uni")


func test_nouvelles_tenues_completes_et_budget() -> void:
	var modele := await _nouveau_modele()
	var p := modele.personnage
	if not verifier(p != null, "personnage assemblé"):
		return
	var nouvelles := 0
	for e: Dictionary in GardeRobe.liste("tenue"):
		var t := GardeRobe.avec_tenue_complete(GardeRobe.tenue_defaut(), str(e["id"]))
		t["accessoires"] = Array(Accessoires.NOMS)
		GardeRobe.appliquer(p, t)
		await get_tree().process_frame
		for x in PersonnageQuaternius.EMPLACEMENTS:
			var source := str(GardeRobe.element(x, str(e[x])).get("source", ""))
			verifier(p.pieces[x] == source, "tenue %s : %s porté" % [e["id"], x])
			if Couture.existe(source):
				nouvelles += 1
		var m := p.mesures()
		verifier(m["surfaces"] + m["ombres"] <= 25 and m["triangles"] <= 45000,
				"tenue %s et 8 accessoires dans le budget (%d appels, %d triangles)" % [e["id"], m["surfaces"] + m["ombres"], m["triangles"]])
	verifier(nouvelles > 0 and GardeRobe.liste("tenue").size() >= 12, "6 nouvelles tenues complètes (%d)" % GardeRobe.liste("tenue").size())
	# Le pire mélange : la robe la plus lourde, les baskets, 8 accessoires.
	var pire := GardeRobe.tenue_defaut()
	pire["haut"] = "robe"
	pire["chaussures"] = "baskets"
	pire["coiffure"] = "chignons"
	pire["accessoires"] = Array(Accessoires.NOMS)
	GardeRobe.appliquer(p, pire)
	await get_tree().process_frame
	var m := p.mesures()
	print("    robe + baskets + 8 accessoires : %d surfaces (%d avec ombre), %d triangles" % [m["surfaces"], m["ombres"], m["triangles"]])
	verifier(m["surfaces"] + m["ombres"] <= 25 and m["triangles"] <= 45000, "pire mélange dans le budget")


func test_motifs_sans_deformation_sur_les_jupes() -> void:
	# Les jupes sont dépliées en cône dans la pose debout du corps chibi (Couture._coordonnees_cone) :
	# debout, un pois reste à peu près rond (anisotropie de l'application 3D -> tissu près de 1 ; les
	# cuisses écartées cisaillent un peu le devant, les plis et le raccord du dos font le reste) et de
	# la même taille qu'ailleurs (1 m de tissu pour 1 m du personnage fini). Avant (dépliage dans le
	# repère de liaison adulte) : des traînées en travers du devant.
	Couture.pose_debout = await Couture.calculer_pose_debout(self)
	var jupes := {"jupe": Couture.jupe(1.0, 0.64, 0.1, 0.009, 16, 0.02), "robe": Couture.jupe(1.03, 0.64, 0.12, 0.016)}
	for nom: String in jupes:
		var m: Couture.Maille = jupes[nom]
		var anisotropies: Array = []
		var echelles: Array = []
		for t in range(0, m.idx.size(), 3):
			var p: Array = []
			var u: Array = []
			for k in 3:
				p.append(Couture._pose(m, m.idx[t + k]) * Couture.ECHELLE_GLOBALE)
				u.append(m.uv[m.idx[t + k]])
			var e1: Vector3 = p[1] - p[0]
			var e2: Vector3 = p[2] - p[0]
			var n := e1.cross(e2)
			if n.length() < 1e-8:
				continue
			var x := e1.normalized()
			var y := n.normalized().cross(x)
			var a := Transform2D(Vector2(e1.length(), 0.0), Vector2(e2.dot(x), e2.dot(y)), Vector2.ZERO)
			var d := Transform2D(u[1] - u[0], u[2] - u[0], Vector2.ZERO)
			var j := d * a.affine_inverse()
			# Valeurs singulières de la matrice 2 × 2 j.
			var c1 := j.x
			var c2 := j.y
			var somme := c1.length_squared() + c2.length_squared()
			var det := absf(c1.x * c2.y - c1.y * c2.x)
			var racine := sqrt(maxf(somme * somme - 4.0 * det * det, 0.0))
			var s1 := sqrt((somme + racine) * 0.5)
			var s2 := sqrt(maxf((somme - racine) * 0.5, 1e-12))
			anisotropies.append(s1 / s2)
			echelles.append(sqrt(s1 * s2))
		anisotropies.sort()
		echelles.sort()
		var mediane: float = anisotropies[anisotropies.size() / 2]
		var p90: float = anisotropies[int(anisotropies.size() * 0.9)]
		var e: float = echelles[echelles.size() / 2]
		print("    %s : anisotropie médiane %.2f, 90 %% sous %.2f ; échelle %.2f" % [nom, mediane, p90, e])
		verifier(mediane < 1.35 and p90 < 2.5, "%s : motifs non étirés debout (%.2f, %.2f)" % [nom, mediane, p90])
		verifier(e > 0.8 and e < 1.25, "%s : motifs de la bonne taille (%.2f)" % [nom, e])
	Couture.pose_debout = []


# ---------------------------------------------------------------------------------------
# Sauvegarde
# ---------------------------------------------------------------------------------------

func test_sauvegarde_des_nouveaux_vetements() -> void:
	var chemin := _dossier + "sauvegarde.json"
	Sauvegarde.utiliser(chemin)
	var t := GardeRobe.avec_tenue_complete(GardeRobe.tenue_defaut(), "salopette")
	t["motifs"]["bas"] = "pois"
	t["couleurs"]["motif_bas"] = "framboise"
	t = GardeRobe.tenue_propre(t)
	Sauvegarde.garder_tenue(t)
	var lu = SauvegardeScript.lire_fichier(chemin)
	verifier(int(lu["schema"]) == SauvegardeScript.SCHEMA, "le schéma actuel (7 au lot 3, 8 depuis les compagnons)")
	Sauvegarde.utiliser(chemin)
	verifier(GardeRobe.tenue_portee() == t, "nouveaux vêtements et motifs relus à l'identique")
	var modele := ModelePersonnage.new()
	add_child(modele)
	await get_tree().process_frame
	var p := modele.personnage
	if verifier(p != null, "personnage assemblé"):
		verifier(p.pieces == {"haut": "tshirt", "bas": "salopette", "chaussures": "baskets"}, "la salopette gardée est portée")
		verifier(int(p.tissu("bas").get_shader_parameter("motif")) == 2, "avec ses pois")
	modele.free()
	# Une sauvegarde d'avant le lot 3 (schéma 7, sans motifs) se relit telle quelle.
	var ancienne := _dossier + "ancienne.json"
	var tenue_avant := {"haut": "veste", "bas": "pantalon", "chaussures": "bottes", "coiffure": "longs", "accessoires": ["noeud"],
			"couleurs": {"haut": "menthe", "bas": "ciel", "chaussures": "peche", "cheveux": "blond", "noeud": "rose"},
			"peau": "doree", "tete": "coeur", "maquillage": {"fard": "", "blush": "rose", "levres": "", "paillettes": false}}
	var f := FileAccess.open(ancienne, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": 7, "etoiles": 12, "garde_robe": {"achats": [], "tenue": tenue_avant}}))
	f.close()
	Sauvegarde.utiliser(ancienne)
	verifier(Sauvegarde.schema_lu == 7 and Sauvegarde.etoiles() == 12, "ancienne sauvegarde lue (schéma 7)")
	verifier(Sauvegarde.tenue() == tenue_avant, "sa tenue est relue sans changement")
	var propre := GardeRobe.tenue_portee()
	for cle: String in tenue_avant:
		if cle != "couleurs":
			verifier(propre[cle] == tenue_avant[cle], "%s inchangé" % cle)
	for partie: String in tenue_avant["couleurs"]:
		verifier(propre["couleurs"][partie] == tenue_avant["couleurs"][partie], "couleur %s inchangée" % partie)
	verifier(propre["motifs"] == {"haut": "", "bas": ""}, "pas de motif")
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


# ---------------------------------------------------------------------------------------
# Atelier
# ---------------------------------------------------------------------------------------

func test_atelier_robes_et_motifs() -> void:
	Sauvegarde.utiliser(_dossier + "atelier.json")
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	await principal.entrer(6)
	principal.ouvrir_atelier()
	var atelier: Atelier = principal.atelier
	if not verifier(atelier.est_ouvert(), "atelier ouvert"):
		principal.free()
		Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
		return
	var p: PersonnageQuaternius = (principal.joueuse.get_node("Modele") as ModelePersonnage).personnage
	atelier.montrer_onglet("vetements")
	var noms := atelier.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	verifier("Robes" in noms, "une section « Robes »")
	for categorie in ["haut", "bas", "chaussures", "tenue"]:
		for e: Dictionary in GardeRobe.liste(categorie):
			var carte := atelier.find_child("Carte_%s_%s" % [categorie, e["id"]], true, false) as Button
			if verifier(carte != null, "vignette %s:%s" % [categorie, e["id"]]):
				verifier(carte.icon != null and carte.custom_minimum_size.x >= 140 and carte.custom_minimum_size.y >= 150,
						"%s:%s : vignette dessinée, grande carte" % [categorie, e["id"]])
	# Chaque nouvelle vignette a son dessin (pas le rond par défaut).
	var rond := Vignettes.dessiner("inconnu", "", Color.RED, Color.RED, Color.RED)
	for id: String in Couture.PIECES:
		var e := str(Couture.PIECES[id]["emplacement"])
		verifier(Vignettes.dessiner(e, id, Color.RED, Color.RED, Color.RED).get_data() != rond.get_data(), "vignette de %s" % id)
	# Une robe : le bas disparaît ; choisir un bas la remplace par un T-shirt.
	atelier.choisir("haut", "robe")
	verifier(p.porte_une_robe() and not (p.squelette.get_node("Tenue_Bas") as MeshInstance3D).visible, "la robe est essayée, le bas caché")
	verifier(not atelier.est_porte("bas", atelier.tenue["bas"]), "aucun bas marqué porté sous la robe")
	atelier.choisir("bas", "jupe")
	verifier(atelier.tenue["haut"] == "tshirt" and p.pieces["bas"] == "jupe" and not p.porte_une_robe(), "un bas choisi : T-shirt et jupe")
	# Couleurs : le motif de la jupe.
	atelier.montrer_onglet("couleurs")
	atelier.partie_couleur = "bas"
	atelier.montrer_onglet("couleurs")
	verifier(atelier.find_child("Carte_motif_pois", true, false) != null and atelier.find_child("Carte_motif_sans", true, false) != null,
			"cartes des motifs (et « Sans »)")
	verifier(atelier.find_child("Carte_couleur_motif_citron", true, false) == null, "pas de couleur de motif tant qu'elle est unie")
	atelier.choisir("motif", "etoiles")
	verifier(int(p.tissu("bas").get_shader_parameter("motif")) == 3, "étoiles essayées")
	verifier(atelier.find_child("Carte_couleur_motif_citron", true, false) != null, "couleur du motif proposée")
	atelier.choisir("couleur_motif", "citron")
	verifier((p.tissu("bas").get_shader_parameter("couleur_motif") as Color).is_equal_approx(GardeRobe.couleur("couleur", "citron")), "étoiles citron")
	verifier(atelier.est_porte("motif", "etoiles") and atelier.est_porte("couleur_motif", "citron"), "marqués portés")
	# Pas de motif pour une pièce du pack.
	atelier.choisir("bas", "pantalon")
	atelier.montrer_onglet("couleurs")
	verifier(atelier.find_child("Carte_motif_pois", true, false) == null, "pas de motif sur le pantalon du pack")
	atelier.choisir("bas", "jupe")
	atelier.garder()
	verifier(GardeRobe.tenue_portee()["motifs"]["bas"] == "etoiles" and GardeRobe.tenue_portee()["bas"] == "jupe", "jupe étoilée gardée")
	atelier.fermer()
	principal.free()
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)


# ---------------------------------------------------------------------------------------
# Assise sur un banc, allongée sur un lit, en jupe et en robe
# ---------------------------------------------------------------------------------------

func test_assise_et_allongee_en_jupe_et_en_robe() -> void:
	Engine.time_scale = 2.0
	TempsJeu.set_process(false)
	Sauvegarde.utiliser(_dossier + "assise_%d.json" % randi())
	var aide_assise: Node = load("res://tests/test_assise.gd").new()
	var aide_allongee: Node = load("res://tests/test_allongee.gd").new()
	add_child(aide_assise)
	add_child(aide_allongee)
	var principal: Node = await charger_principal()
	principal.duree_fondu = 0.0
	for tenue in ["ecoliere", "fete", "ete"]:
		Sauvegarde.garder_tenue(GardeRobe.avec_tenue_complete(GardeRobe.tenue_defaut(), tenue))
		var village: ActionsMaison = principal.actions_village
		var faits := 0
		for k in village.elements.size():
			if faits < 1 and village.elements[k]["action"] == "s_asseoir":
				await aide_assise._verifier_assise(principal, village, k)
				faits += 1
		faits = 0
		for k in village.elements.size():
			if faits < 1 and village.elements[k]["action"] == "s_allonger":
				await aide_allongee._verifier_allongee(principal, village, k)
				faits += 1
		for echec in aide_assise.echecs + aide_allongee.echecs:
			verifier(false, "%s : %s" % [tenue, echec])
		aide_assise.echecs.clear()
		aide_allongee.echecs.clear()
	await principal.entrer(6)
	var maison: ActionsMaison = principal.actions_maison
	for k in maison.elements.size():
		if maison.elements[k]["action"] == "s_allonger" or str(maison.elements[k]["id"]).begins_with("fixe:fauteuil"):
			if maison.elements[k]["action"] == "s_allonger":
				await aide_allongee._verifier_allongee(principal, maison, k)
			else:
				await aide_assise._verifier_assise(principal, maison, k)
	for echec in aide_assise.echecs + aide_allongee.echecs:
		verifier(false, "ete, Ma maison : %s" % echec)
	principal.free()
	aide_assise.free()
	aide_allongee.free()
	Engine.time_scale = 1.0
	TempsJeu.set_process(true)
	Sauvegarde.utiliser(Sauvegarde.CHEMIN_DEFAUT)
