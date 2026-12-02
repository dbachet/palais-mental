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
			verifier(absf(boite.get_center().x) + boite.size.x * 0.5 <= interieur.taille.x * 0.5 + 0.05
					and absf(boite.get_center().z) + boite.size.z * 0.5 <= interieur.taille.z * 0.5 + 0.05,
					"maison %d : le meuble %s ne rentre pas dans un mur" % [n, m["id"]])
		var lampes := interieur.find_children("*", "OmniLight3D", true, false)
		verifier(lampes.size() >= 1 and lampes.size() <= 4, "maison %d : 1 à 4 lumières" % n)
		verifier(interieur.find_children("*", "DirectionalLight3D", true, false).is_empty(), "maison %d : pas de soleil" % n)
		if n == 6:
			verifier(interieur.cachettes.is_empty(), "Ma maison : pas de cachettes")
			verifier(interieur.miroir != Vector3.INF and interieur.get_node_or_null("Miroir") != null, "Ma maison : un miroir")
			verifier(interieur.meubles.size() <= 6, "Ma maison : peu de meubles (elle la meublera)")
		else:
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
