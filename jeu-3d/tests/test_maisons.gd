extends "res://tests/cas_de_test.gd"
## Les intérieurs (étape 2) : les 6 fichiers donnees/maisons/maison_N.cfg se chargent,
## 12 cachettes par pièce pour les maisons 1 à 5 (noms uniques, positions dans la pièce,
## hors des murs, près de leur meuble, atteignables à pied), Ma maison avec un miroir.

const CACHETTES_PAR_PIECE := 12


func _charger(n: int) -> Interieur:
	var interieur := Interieur.creer(n)
	if interieur:
		add_child(interieur)
	return interieur


func test_les_six_interieurs_se_chargent() -> void:
	for n in range(1, 7):
		var interieur := _charger(n)
		if not verifier(interieur != null, "maison %d : intérieur chargé" % n):
			continue
		verifier(interieur.numero == n and interieur.nom != "", "maison %d : numéro et nom" % n)
		verifier(interieur.pieces.size() >= 1 and interieur.pieces[0] == "rez", "maison %d : la pièce « rez » est déclarée" % n)
		verifier(interieur.taille.x >= 5.0 and interieur.taille.x <= 7.0 and interieur.taille.z >= 5.0 and interieur.taille.z <= 7.0,
				"maison %d : une pièce d'environ 6 × 6 m (%s)" % [n, interieur.taille])
		verifier(interieur.meubles.size() >= 4, "maison %d : meublée (%d meubles)" % [n, interieur.meubles.size()])
		verifier(interieur.porte != null, "maison %d : une porte de sortie" % n)
		verifier(interieur.dans_la_piece(interieur.point_entree, 0.5), "maison %d : on entre dans la pièce" % n)
		var ids := {}
		for m in interieur.meubles:
			verifier(not ids.has(m["id"]), "maison %d : identifiant de meuble unique (%s)" % [n, m["id"]])
			ids[m["id"]] = true
			var boite: AABB = m["boite"]
			var salle: Dictionary = interieur.salles[int(m["piece"])]
			var centre: Vector3 = boite.get_center() - (salle["centre"] as Vector3)
			var t: Vector3 = salle["taille"]
			verifier(absf(centre.x) + boite.size.x * 0.5 <= t.x * 0.5 + 0.05
					and absf(centre.z) + boite.size.z * 0.5 <= t.z * 0.5 + 0.05,
					"maison %d : le meuble %s ne rentre pas dans un mur" % [n, m["id"]])
		var lampes := interieur.find_children("*", "OmniLight3D", true, false)
		verifier(lampes.size() == interieur.salles.size(), "maison %d : un plafonnier par pièce (%d)" % [n, lampes.size()])
		verifier(interieur.find_children("*", "DirectionalLight3D", true, false).is_empty(), "maison %d : pas de soleil" % n)
		if n == 6:
			verifier(interieur.cachettes.is_empty(), "Ma maison : pas de cachettes")
			verifier(interieur.miroir != Vector3.INF and interieur.get_node_or_null("Miroir") != null, "Ma maison : un miroir")
			verifier(interieur.salles.size() == 2, "Ma maison : deux pièces (%d)" % interieur.salles.size())
			for k in interieur.salles.size():
				var dans_k := interieur.meubles.filter(func(m: Dictionary) -> bool: return int(m["piece"]) == k).size()
				verifier(dans_k >= 4 and dans_k <= 6, "Ma maison, pièce %d : peu de meubles (elle la meublera ; %d)" % [k + 1, dans_k])
		else:
			verifier(interieur.salles.size() == 1, "maison %d : une seule pièce" % n)
			verifier(interieur.cachettes.size() == CACHETTES_PAR_PIECE,
					"maison %d : 12 cachettes (%d)" % [n, interieur.cachettes.size()])
		interieur.free()


func test_cachettes_lisibles_et_bien_placees() -> void:
	var tous_les_noms := {}
	for n in range(1, 6):
		var interieur := _charger(n)
		if not verifier(interieur != null, "maison %d : intérieur chargé" % n):
			continue
		var noms := {}
		var demi := Vector2(interieur.taille.x, interieur.taille.z) * 0.5
		var grille := GrilleNavigation.new(Rect2(-demi, demi * 2.0), interieur.obstacles, 0.28, 0.25)
		var entree := Vector2(interieur.point_entree.x, interieur.point_entree.z)
		verifier(grille.est_libre(entree), "maison %d : l'entrée est libre" % n)
		for c in interieur.cachettes:
			var nom: String = c["nom"]
			var p: Vector3 = c["position"]
			verifier(nom.length() >= 6 and nom == nom.strip_edges(), "maison %d : nom de cachette lisible (« %s »)" % [n, nom])
			verifier(nom == nom.to_lower(), "maison %d : pas de majuscules (« %s »)" % [n, nom])
			verifier(not noms.has(nom), "maison %d : nom de cachette unique (« %s »)" % [n, nom])
			noms[nom] = true
			tous_les_noms[nom] = true
			verifier(interieur.dans_la_piece(p, 0.15), "maison %d : « %s » est dans la pièce, hors des murs (%s)" % [n, nom, p])
			verifier(p.y <= 1.6, "maison %d : « %s » est à hauteur d'enfant (%.2f m)" % [n, nom, p.y])
			var support := interieur.meuble(c["meuble"])
			if verifier(not support.is_empty(), "maison %d : « %s » a un meuble" % [n, nom]):
				var boite: AABB = (support["boite"] as AABB).grow(0.35)
				verifier(boite.has_point(p), "maison %d : « %s » est sur ou près de son meuble %s" % [n, nom, c["meuble"]])
			verifier(_atteignable(grille, entree, Vector2(p.x, p.z), 1.3),
					"maison %d : on peut marcher jusqu'à « %s »" % [n, nom])
		interieur.free()
	verifier(tous_les_noms.size() >= 40, "des cachettes variées d'une maison à l'autre (%d noms différents)" % tous_les_noms.size())


## Vrai si une case libre à moins de `portee` (à plat) de `cible` est reliée à `depart`.
func _atteignable(grille: GrilleNavigation, depart: Vector2, cible: Vector2, portee: float) -> bool:
	var pas := grille.pas
	var n := int(ceil(portee / pas))
	var meilleures: Array[Vector2] = []
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := cible + Vector2(i, j) * pas
			if p.distance_to(cible) <= portee and grille.est_libre(p):
				meilleures.append(p)
	meilleures.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(cible) < b.distance_to(cible))
	for p in meilleures.slice(0, 6):
		if not grille.chemin(depart, p).is_empty():
			return true
	return false


func test_reperes_des_cachettes_caches_par_defaut() -> void:
	verifier(not Interieur.reperes_visibles, "le mode debug est désactivé par défaut")
	var interieur := _charger(1)
	var reperes := interieur.get_node_or_null("ReperesCachettes") as Node3D
	verifier(reperes != null and not reperes.visible, "les repères des cachettes sont cachés")
	interieur.afficher_reperes(true)
	verifier(reperes.visible, "on peut les afficher")
	interieur.free()


## Retour iPad après l'étape 8 : « un vide entre les murs et le toit ». Pour les deux toits, le
## dessous du toit touche (ou chevauche de peu) le haut des murs tout le long du tour de la
## maison, le toit couvre les murs, et le pied de la cheminée est caché dans le toit.
func test_toits_poses_sur_les_murs() -> void:
	var dossier := MaisonExterieure.DOSSIER
	var e := MaisonExterieure.ECHELLE
	var haut_murs := 0.0
	var murs := AABB()
	for modele in ["wall", "wall-door", "wall-window-shutters"]:
		var b := Assembleur.boite_modele(dossier + modele + ".glb")
		haut_murs = maxf(haut_murs, b.end.y * e)
	verifier_proche(haut_murs, MaisonExterieure.HAUT_MURS * e, 0.001, "les murs du kit font une tuile de haut")
	var demi := MaisonExterieure.demi_emprise()
	# Épaisseur des murs : 0,1 tuile, du bord extérieur vers l'intérieur.
	var epaisseur := 0.1 * e
	for toit in ["pignon", "pointu"]:
		var modele := MaisonExterieure.modele_toit(toit)
		var t := MaisonExterieure.transformation_toit(toit)
		var tris := MaisonExterieure.triangles_modele(dossier + modele + ".glb", t)
		verifier(tris.size() > 30, "%s : triangles du toit lus" % toit)
		var boite := AABB(tris[0], Vector3.ZERO)
		for p in tris:
			boite = boite.expand(p)
		verifier(boite.position.x <= -demi.x and boite.end.x >= demi.x and boite.position.z <= -demi.y and boite.end.z >= demi.y,
				"%s : le toit couvre les murs (AABB %s)" % [toit, boite])
		verifier(boite.position.y <= haut_murs + 0.001, "%s : le bas du toit (%.3f) touche le haut des murs (%.3f)" % [toit, boite.position.y, haut_murs])
		# Tout le tour, dans l'épaisseur des murs : la première face du toit au-dessus du mur est à
		# sa hauteur (au plus 1 mm au-dessus, au plus 5 cm dedans).
		var pires := Vector2(INF, -INF)
		var trous := 0
		for k in 48:
			var f := (k + 0.5) / 48.0 * 2.0 - 1.0
			for d in [0.02, epaisseur * 0.5, epaisseur - 0.02]:
				for p: Vector2 in [Vector2(f * (demi.x - d), demi.y - d), Vector2(f * (demi.x - d), -demi.y + d),
						Vector2(demi.x - d, f * (demi.y - d)), Vector2(-demi.x + d, f * (demi.y - d))]:
					var y := MaisonExterieure.traversees_verticale(tris, p.x, p.y).x
					if y == INF:
						trous += 1
						continue
					pires.x = minf(pires.x, y)
					pires.y = maxf(pires.y, y)
		verifier(trous == 0, "%s : le toit est au-dessus de tout le tour des murs (%d trous)" % [toit, trous])
		verifier(pires.y <= haut_murs + 0.001, "%s : aucun vide entre murs et toit (dessous du toit jusqu'à %.3f m, murs %.3f m)" % [toit, pires.y, haut_murs])
		verifier(pires.x >= haut_murs - 0.05, "%s : le toit n'est pas enfoncé dans les murs (%.3f m)" % [toit, pires.x])
		# Cheminée : son pied est sous la pente, à ses quatre coins.
		var b_ch := Assembleur.boite_modele(dossier + "chimney.glb")
		var s := MaisonExterieure.ECHELLE_CHEMINEE
		var pied := MaisonExterieure.PIED_CHEMINEE
		for coin in [Vector2(b_ch.position.x, b_ch.position.z), Vector2(b_ch.end.x, b_ch.position.z),
				Vector2(b_ch.position.x, b_ch.end.z), Vector2(b_ch.end.x, b_ch.end.z)]:
			var c: Vector2 = (Vector2(pied.x, pied.z) + coin * s) * e
			var dessus := MaisonExterieure.traversees_verticale(tris, c.x, c.y).y
			verifier(dessus > pied.y * e + 0.1, "%s : le pied de la cheminée est caché dans le toit (%s : toit %.2f m, pied %.2f m)" % [toit, c, dessus, pied.y * e])
	# Les six maisons du village utilisent ces deux toits (et rien d'autre).
	var cfg := ConfigFile.new()
	cfg.load("res://donnees/village.cfg")
	for n in range(1, 7):
		verifier(cfg.get_value("maison_%d" % n, "toit_modele", "pignon") in ["pignon", "pointu"], "maison %d : toit connu" % n)
