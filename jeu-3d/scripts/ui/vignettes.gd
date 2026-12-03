class_name Vignettes
extends RefCounted
## Les vignettes de l'atelier (étape 6) : de petites icônes dessinées par code (formes simples,
## bords lissés par distance signée), à la couleur de la pièce. Aucune emoji (l'iPad ne les
## affiche pas avec la police du jeu), aucun fichier : rien à télécharger ni à préparer.
##   bouton.icon = Vignettes.texture("accessoire", "lunettes", Color.PINK)

const COTE := 80
const TRAIT := Color(0.36, 0.22, 0.36)
const PEAU := Color(1.0, 0.86, 0.76)

static var _cache := {}


static func texture(categorie: String, id: String, couleur := Color(1, 0.74, 0.84), couleur2 := Color(0.8, 0.72, 1), couleur3 := Color(0.72, 0.62, 0.92)) -> Texture2D:
	var cle := "%s:%s:%s:%s:%s" % [categorie, id, couleur.to_html(), couleur2.to_html(), couleur3.to_html()]
	if not _cache.has(cle):
		_cache[cle] = ImageTexture.create_from_image(dessiner(categorie, id, couleur, couleur2, couleur3))
	return _cache[cle]


## Une liste de formes, dessinées dans l'ordre : [type, couleur, paramètres…] dans un carré 0..1.
static func formes(categorie: String, id: String, c: Color, c2: Color, c3: Color) -> Array:
	var f: Array = []
	match categorie:
		"haut" when id in ["robe", "robe_ete", "maillot"]:
			f.append_array(_robe(id, c))
		"haut" when id in ["sweat", "pyjama_haut"]:
			# Manches longues.
			f.append(["poly", c, [Vector2(0.32, 0.16), Vector2(0.42, 0.13), Vector2(0.5, 0.2), Vector2(0.58, 0.13), Vector2(0.68, 0.16),
					Vector2(0.86, 0.36), Vector2(0.92, 0.8), Vector2(0.8, 0.82), Vector2(0.72, 0.46), Vector2(0.72, 0.86), Vector2(0.28, 0.86),
					Vector2(0.28, 0.46), Vector2(0.2, 0.82), Vector2(0.08, 0.8), Vector2(0.14, 0.36)]])
			if id == "sweat":
				f.append(["poly", c.lerp(Color.WHITE, 0.3), [Vector2(0.36, 0.6), Vector2(0.64, 0.6), Vector2(0.68, 0.76), Vector2(0.32, 0.76)]])
				f.append(["trait", c.darkened(0.2), Vector2(0.29, 0.84), Vector2(0.71, 0.84), 0.03])
			else:
				f.append(["poly", Color(1, 0.97, 0.9), [Vector2(0.4, 0.16), Vector2(0.5, 0.3), Vector2(0.6, 0.16), Vector2(0.62, 0.26), Vector2(0.5, 0.34), Vector2(0.38, 0.26)]])
				for k in 3:
					f.append(["cercle", Color(1, 0.97, 0.9), Vector2(0.5, 0.45 + k * 0.13), 0.035])
		"haut":
			f.append(["poly", c, [Vector2(0.3, 0.2), Vector2(0.42, 0.16), Vector2(0.5, 0.24), Vector2(0.58, 0.16), Vector2(0.7, 0.2),
					Vector2(0.9, 0.4), Vector2(0.78, 0.5), Vector2(0.7, 0.42), Vector2(0.7, 0.84), Vector2(0.3, 0.84), Vector2(0.3, 0.42),
					Vector2(0.22, 0.5), Vector2(0.1, 0.4)]])
			if id == "veste":
				f.append(["trait", c.darkened(0.3), Vector2(0.3, 0.6), Vector2(0.7, 0.6), 0.035])
				f.append(["trait", c.darkened(0.3), Vector2(0.5, 0.26), Vector2(0.5, 0.84), 0.015])
		"bas" when id == "jupe":
			f.append(["poly", c, [Vector2(0.32, 0.22), Vector2(0.68, 0.22), Vector2(0.88, 0.78), Vector2(0.12, 0.78)]])
			f.append(["trait", c.darkened(0.2), Vector2(0.32, 0.25), Vector2(0.68, 0.25), 0.04])
			for k in 5:
				var x := 0.3 + 0.1 * k
				f.append(["trait", c.darkened(0.15), Vector2(lerpf(0.4, 0.6, k / 4.0), 0.32), Vector2(x - 0.02 + (k - 2) * 0.05, 0.76), 0.012])
		"bas" when id == "short_bain":
			f.append(["poly", c, [Vector2(0.24, 0.3), Vector2(0.76, 0.3), Vector2(0.84, 0.66), Vector2(0.56, 0.68), Vector2(0.5, 0.5),
					Vector2(0.44, 0.68), Vector2(0.16, 0.66)]])
			f.append(["trait", c.darkened(0.2), Vector2(0.24, 0.33), Vector2(0.76, 0.33), 0.035])
			f.append(["trait", c.lerp(Color.WHITE, 0.6), Vector2(0.27, 0.4), Vector2(0.2, 0.62), 0.03])
			f.append(["trait", c.lerp(Color.WHITE, 0.6), Vector2(0.73, 0.4), Vector2(0.8, 0.62), 0.03])
		"bas" when id == "short":
			f.append(["poly", c, [Vector2(0.26, 0.24), Vector2(0.74, 0.24), Vector2(0.8, 0.68), Vector2(0.55, 0.7), Vector2(0.5, 0.46),
					Vector2(0.45, 0.7), Vector2(0.2, 0.68)]])
			f.append(["trait", c.darkened(0.2), Vector2(0.26, 0.27), Vector2(0.74, 0.27), 0.03])
		"bas" when id == "salopette":
			f.append(["trait", c.darkened(0.1), Vector2(0.34, 0.08), Vector2(0.36, 0.3), 0.035])
			f.append(["trait", c.darkened(0.1), Vector2(0.66, 0.08), Vector2(0.64, 0.3), 0.035])
			f.append(["poly", c, [Vector2(0.33, 0.24), Vector2(0.67, 0.24), Vector2(0.67, 0.44), Vector2(0.75, 0.46), Vector2(0.78, 0.92),
					Vector2(0.55, 0.92), Vector2(0.5, 0.62), Vector2(0.45, 0.92), Vector2(0.22, 0.92), Vector2(0.25, 0.46), Vector2(0.33, 0.44)]])
			f.append(["poly", c.darkened(0.12), [Vector2(0.42, 0.3), Vector2(0.58, 0.3), Vector2(0.58, 0.4), Vector2(0.42, 0.4)]])
			f.append(["cercle", Color(1.0, 0.82, 0.4), Vector2(0.37, 0.27), 0.03])
			f.append(["cercle", Color(1.0, 0.82, 0.4), Vector2(0.63, 0.27), 0.03])
		"bas":
			f.append(["poly", c, [Vector2(0.28, 0.12), Vector2(0.72, 0.12), Vector2(0.76, 0.9), Vector2(0.55, 0.9), Vector2(0.5, 0.4),
					Vector2(0.45, 0.9), Vector2(0.24, 0.9)]])
			if id == "jambieres":
				f.append(["trait", c.darkened(0.25), Vector2(0.28, 0.2), Vector2(0.72, 0.2), 0.03])
			elif id == "pyjama_bas":
				for pt in [Vector2(0.36, 0.34), Vector2(0.62, 0.3), Vector2(0.34, 0.62), Vector2(0.66, 0.58), Vector2(0.5, 0.2)]:
					f.append(["etoile", Color(1, 0.94, 0.58), pt, 0.06])
		"chaussures" when id == "baskets":
			f.append(["poly", c, [Vector2(0.22, 0.4), Vector2(0.5, 0.36), Vector2(0.62, 0.52), Vector2(0.86, 0.62), Vector2(0.9, 0.78),
					Vector2(0.2, 0.78)]])
			f.append(["poly", Color.WHITE, [Vector2(0.18, 0.74), Vector2(0.92, 0.74), Vector2(0.9, 0.86), Vector2(0.2, 0.86)]])
			for k in 3:
				f.append(["trait", Color.WHITE, Vector2(0.4 + k * 0.07, 0.42 + k * 0.05), Vector2(0.5 + k * 0.07, 0.4 + k * 0.05), 0.02])
		"chaussures" when id == "tongs":
			f.append(["ellipse", c, Vector2(0.5, 0.56), Vector2(0.18, 0.34)])
			f.append(["ellipse", c.lerp(Color.WHITE, 0.5), Vector2(0.5, 0.58), Vector2(0.12, 0.27)])
			f.append(["trait", c.darkened(0.25), Vector2(0.5, 0.36), Vector2(0.38, 0.56), 0.035])
			f.append(["trait", c.darkened(0.25), Vector2(0.5, 0.36), Vector2(0.62, 0.56), 0.035])
		"chaussures" when id == "ballerines":
			f.append(["poly", c, [Vector2(0.14, 0.56), Vector2(0.4, 0.62), Vector2(0.62, 0.56), Vector2(0.88, 0.62), Vector2(0.9, 0.76),
					Vector2(0.14, 0.76)]])
			f.append(["trait", c.darkened(0.3), Vector2(0.14, 0.76), Vector2(0.9, 0.76), 0.03])
			f.append(["poly", c.lerp(Color.WHITE, 0.4), [Vector2(0.7, 0.58), Vector2(0.6, 0.5), Vector2(0.6, 0.66)]])
			f.append(["poly", c.lerp(Color.WHITE, 0.4), [Vector2(0.7, 0.58), Vector2(0.8, 0.5), Vector2(0.8, 0.66)]])
		"chaussures":
			var haut := 0.12 if id == "bottes" else 0.4
			f.append(["poly", c, [Vector2(0.3, haut), Vector2(0.55, haut), Vector2(0.55, 0.62), Vector2(0.84, 0.72), Vector2(0.86, 0.86),
					Vector2(0.26, 0.86)]])
			f.append(["trait", c.darkened(0.3), Vector2(0.26, 0.85), Vector2(0.86, 0.85), 0.03])
		"tenue" when GardeRobe.est_robe(str(GardeRobe.element("tenue", id).get("haut", ""))):
			f.append_array(_robe(str(GardeRobe.element("tenue", id).get("haut", "")), c))
			f.append(["ellipse", c3, Vector2(0.39, 0.92), Vector2(0.08, 0.05)])
			f.append(["ellipse", c3, Vector2(0.61, 0.92), Vector2(0.08, 0.05)])
		"tenue" when _tenue_cousue(id):
			# Lot 3 : les pièces de la tenue elles-mêmes (T-shirt et jupe, sweat et short…), réduites.
			f.append_array(_tenue(id, c, c2, c3))
		"tenue":
			f.append(["poly", c, [Vector2(0.32, 0.08), Vector2(0.68, 0.08), Vector2(0.8, 0.22), Vector2(0.7, 0.28), Vector2(0.66, 0.24),
					Vector2(0.66, 0.46), Vector2(0.34, 0.46), Vector2(0.34, 0.24), Vector2(0.3, 0.28), Vector2(0.2, 0.22)]])
			f.append(["poly", c2, [Vector2(0.35, 0.47), Vector2(0.65, 0.47), Vector2(0.67, 0.8), Vector2(0.53, 0.8), Vector2(0.5, 0.58),
					Vector2(0.47, 0.8), Vector2(0.33, 0.8)]])
			f.append(["ellipse", c3, Vector2(0.39, 0.86), Vector2(0.09, 0.06)])
			f.append(["ellipse", c3, Vector2(0.61, 0.86), Vector2(0.09, 0.06)])
		"coiffure":
			match id:
				"chignons":
					f.append(["cercle", c, Vector2(0.24, 0.24), 0.13])
					f.append(["cercle", c, Vector2(0.76, 0.24), 0.13])
				"couettes":
					f.append(["cercle", c, Vector2(0.24, 0.24), 0.13])
					f.append(["cercle", c, Vector2(0.76, 0.24), 0.13])
					for cote in [-1.0, 1.0]:
						f.append(["poly", c.darkened(0.08), [Vector2(0.5 + cote * 0.26, 0.36), Vector2(0.5 + cote * 0.38, 0.4),
								Vector2(0.5 + cote * 0.4, 0.94), Vector2(0.5 + cote * 0.3, 0.6)]])
				"longs":
					f.append(["poly", c, [Vector2(0.2, 0.4), Vector2(0.8, 0.4), Vector2(0.84, 0.92), Vector2(0.16, 0.92)]])
				"raie":
					f.append(["poly", c, [Vector2(0.18, 0.4), Vector2(0.82, 0.4), Vector2(0.84, 0.74), Vector2(0.16, 0.74)]])
			f.append(["cercle", c, Vector2(0.5, 0.5), 0.3 if id != "courts" else 0.29])
			f.append(["ellipse", PEAU, Vector2(0.5, 0.6), Vector2(0.22, 0.22)])
			f.append(["cercle", TRAIT, Vector2(0.42, 0.62), 0.03])
			f.append(["cercle", TRAIT, Vector2(0.58, 0.62), 0.03])
		"accessoire":
			match id:
				"noeud":
					f.append(["poly", c, [Vector2(0.5, 0.5), Vector2(0.12, 0.26), Vector2(0.12, 0.74)]])
					f.append(["poly", c, [Vector2(0.5, 0.5), Vector2(0.88, 0.26), Vector2(0.88, 0.74)]])
					f.append(["cercle", c.darkened(0.15), Vector2(0.5, 0.5), 0.1])
				"serre_tete":
					f.append(["arc", c, Vector2(0.5, 0.68), 0.36, 0.06])
				"lunettes":
					f.append(["anneau", c, Vector2(0.3, 0.52), 0.16, 0.045])
					f.append(["anneau", c, Vector2(0.7, 0.52), 0.16, 0.045])
					f.append(["trait", c, Vector2(0.44, 0.48), Vector2(0.56, 0.48), 0.03])
				"couronne":
					f.append(["poly", c, [Vector2(0.16, 0.74), Vector2(0.16, 0.3), Vector2(0.33, 0.5), Vector2(0.5, 0.22), Vector2(0.67, 0.5),
							Vector2(0.84, 0.3), Vector2(0.84, 0.74)]])
					f.append(["cercle", Accessoires.ROSE_VIF, Vector2(0.5, 0.6), 0.07])
				"sac":
					f.append(["trait", c.darkened(0.2), Vector2(0.18, 0.12), Vector2(0.6, 0.5), 0.03])
					f.append(["poly", c, [Vector2(0.4, 0.45), Vector2(0.85, 0.45), Vector2(0.82, 0.86), Vector2(0.43, 0.86)]])
					f.append(["cercle", Accessoires.ROSE_VIF, Vector2(0.62, 0.58), 0.05])
				"barrettes":
					f.append(["etoile", c, Vector2(0.36, 0.38), 0.22])
					f.append(["etoile", c, Vector2(0.66, 0.68), 0.17])
				"fleur":
					for i in 5:
						var a := TAU * i / 5.0
						f.append(["cercle", c, Vector2(0.5, 0.5) + Vector2(sin(a), -cos(a)) * 0.2, 0.15])
					f.append(["cercle", Accessoires.OR, Vector2(0.5, 0.5), 0.12])
				"oreilles_chat":
					f.append(["arc", c, Vector2(0.5, 0.78), 0.34, 0.05])
					f.append(["poly", c, [Vector2(0.14, 0.62), Vector2(0.22, 0.18), Vector2(0.44, 0.48)]])
					f.append(["poly", c, [Vector2(0.86, 0.62), Vector2(0.78, 0.18), Vector2(0.56, 0.48)]])
					f.append(["poly", Accessoires.ROSE_VIF, [Vector2(0.21, 0.5), Vector2(0.24, 0.3), Vector2(0.36, 0.48)]])
					f.append(["poly", Accessoires.ROSE_VIF, [Vector2(0.79, 0.5), Vector2(0.76, 0.3), Vector2(0.64, 0.48)]])
		"tete":
			# Forme de la tête (couleur de peau) : ronde, ovale, en cœur (menton fin), petite.
			var yeux := 0.55
			match id:
				"ovale":
					f.append(["ellipse", c, Vector2(0.5, 0.5), Vector2(0.27, 0.4)])
					yeux = 0.52
				"coeur":
					var pts: Array = []
					for i in 13:
						var a := PI * i / 12.0
						pts.append(Vector2(0.5 - 0.35 * cos(a), 0.47 - 0.33 * sin(a)))
					pts.append_array([Vector2(0.8, 0.64), Vector2(0.5, 0.92), Vector2(0.2, 0.64)])
					f.append(["poly", c, pts])
					yeux = 0.52
				"petite":
					f.append(["cercle", c, Vector2(0.5, 0.58), 0.25])
					yeux = 0.6
				_:
					f.append(["cercle", c, Vector2(0.5, 0.52), 0.36])
			f.append(["cercle", TRAIT, Vector2(0.4, yeux), 0.035])
			f.append(["cercle", TRAIT, Vector2(0.6, yeux), 0.035])
		"fard":
			f.append(["ellipse", c, Vector2(0.5, 0.42), Vector2(0.36, 0.2)])
			f.append(["ellipse", Color.WHITE, Vector2(0.5, 0.6), Vector2(0.26, 0.18)])
			f.append(["cercle", Color(0.45, 0.28, 0.24), Vector2(0.5, 0.62), 0.13])
			f.append(["trait", TRAIT, Vector2(0.24, 0.52), Vector2(0.76, 0.52), 0.035])
		"blush":
			f.append(["cercle", PEAU, Vector2(0.5, 0.5), 0.42])
			f.append(["ellipse", Color(1.0, 0.55, 0.62, c.a), Vector2(0.3, 0.6), Vector2(0.13, 0.08)])
			f.append(["ellipse", Color(1.0, 0.55, 0.62, c.a), Vector2(0.7, 0.6), Vector2(0.13, 0.08)])
			f.append(["cercle", TRAIT, Vector2(0.36, 0.44), 0.04])
			f.append(["cercle", TRAIT, Vector2(0.64, 0.44), 0.04])
		"levres":
			f.append(["ellipse", c, Vector2(0.5, 0.52), Vector2(0.32, 0.16)])
			f.append(["trait", c.darkened(0.35), Vector2(0.22, 0.52), Vector2(0.78, 0.52), 0.025])
		"paillettes":
			f.append(["etoile", c, Vector2(0.42, 0.42), 0.3])
			f.append(["etoile", c, Vector2(0.76, 0.74), 0.15])
			f.append(["etoile", c, Vector2(0.22, 0.76), 0.11])
		"motif":
			# Un carré de tissu (couleur c) et son motif (couleur c2).
			f.append(["poly", c, [Vector2(0.14, 0.14), Vector2(0.86, 0.14), Vector2(0.86, 0.86), Vector2(0.14, 0.86)]])
			match id:
				"rayures":
					for k in 3:
						var y := 0.24 + k * 0.22
						f.append(["poly", c2, [Vector2(0.17, y), Vector2(0.83, y), Vector2(0.83, y + 0.09), Vector2(0.17, y + 0.09)]])
				"pois":
					for pt in [Vector2(0.3, 0.3), Vector2(0.7, 0.3), Vector2(0.5, 0.5), Vector2(0.3, 0.7), Vector2(0.7, 0.7)]:
						f.append(["cercle", c2, pt, 0.07])
				"etoiles":
					f.append(["etoile", c2, Vector2(0.35, 0.36), 0.15])
					f.append(["etoile", c2, Vector2(0.66, 0.66), 0.15])
				"coeurs":
					f.append(["poly", c2, coeur(Vector2(0.35, 0.36), 0.14)])
					f.append(["poly", c2, coeur(Vector2(0.66, 0.66), 0.14)])
		"sans":
			f.append(["anneau", Color(TRAIT, 0.5), Vector2(0.5, 0.5), 0.3, 0.05])
			f.append(["trait", Color(TRAIT, 0.5), Vector2(0.3, 0.7), Vector2(0.7, 0.3), 0.035])
		_:
			f.append(["cercle", c, Vector2(0.5, 0.5), 0.4])
	return f


## Vrai si la tenue complète a une pièce cousue (lot 3) : sa vignette montre ses pièces.
static func _tenue_cousue(id: String) -> bool:
	var e := GardeRobe.element("tenue", id)
	for x in ["haut", "bas"]:
		if GardeRobe.est_cousue(x, str(e.get(x, ""))):
			return true
	return false


## La vignette d'une tenue faite de ses pièces : le haut (couleur c) en haut, le bas (c2) dessous
## (la salopette par-dessus le haut), les chaussures (c3) ; un peu de son motif sur le haut.
static func _tenue(id: String, c: Color, c2: Color, c3: Color) -> Array:
	var e := GardeRobe.element("tenue", id)
	var haut := _placer(formes("haut", str(e["haut"]), c, c, c), Vector2(0.5, 0.28), 0.54)
	var bas := _placer(formes("bas", str(e["bas"]), c2, c2, c2), Vector2(0.5, 0.64), 0.5)
	var f: Array = []
	var motif := str(e.get("motifs", {}).get("haut", ""))
	if motif != "":
		var cm := GardeRobe.couleur("couleur", str(e.get("couleurs", {}).get("motif_haut", GardeRobe.COULEUR_MOTIF)))
		for pt in [Vector2(0.42, 0.24), Vector2(0.58, 0.3), Vector2(0.44, 0.38)]:
			haut.append_array(_petit_motif(motif, cm, pt, 0.035))
	if str(e["bas"]) == "salopette":
		f.append_array(haut)
		f.append_array(_placer(formes("bas", "salopette", c2, c2, c2), Vector2(0.5, 0.5), 0.72))
	else:
		f.append_array(bas)
		f.append_array(haut)
	f.append(["ellipse", c3, Vector2(0.39, 0.9), Vector2(0.08, 0.05)])
	f.append(["ellipse", c3, Vector2(0.61, 0.9), Vector2(0.08, 0.05)])
	return f


## Les formes `f` (carré 0..1) réduites d'un facteur `echelle` autour de `centre`.
static func _placer(f: Array, centre: Vector2, echelle: float) -> Array:
	var r: Array = []
	var point := func(p: Vector2) -> Vector2: return centre + (p - Vector2(0.5, 0.5)) * echelle
	for forme: Array in f:
		var g := forme.duplicate()
		match forme[0]:
			"poly":
				g[2] = (forme[2] as Array).map(point)
			"trait":
				g[2] = point.call(forme[2])
				g[3] = point.call(forme[3])
				g[4] = float(forme[4]) * echelle
			"ellipse":
				g[2] = point.call(forme[2])
				g[3] = (forme[3] as Vector2) * echelle
			"anneau", "arc":
				g[2] = point.call(forme[2])
				g[3] = float(forme[3]) * echelle
				g[4] = float(forme[4]) * echelle
			_:
				g[2] = point.call(forme[2])
				g[3] = float(forme[3]) * echelle
		r.append(g)
	return r


## Un petit motif (rayure, pois, étoile, cœur) de couleur `c` en `pt`.
static func _petit_motif(motif: String, c: Color, pt: Vector2, r: float) -> Array:
	match motif:
		"rayures":
			return [["trait", c, pt - Vector2(r * 1.6, 0), pt + Vector2(r * 1.6, 0), r * 0.35]]
		"etoiles":
			return [["etoile", c, pt, r * 1.2]]
		"coeurs":
			return [["poly", c, coeur(pt, r * 1.1)]]
	return [["cercle", c, pt, r * 0.7]]


## Une robe (vignettes de la robe et des tenues à robe), couleur c.
static func _robe(id: String, c: Color) -> Array:
	var f: Array = []
	if id == "maillot":
		# Le maillot une pièce : bretelles, échancré sur les hanches, un petit nœud.
		f.append(["trait", c, Vector2(0.38, 0.1), Vector2(0.39, 0.26), 0.04])
		f.append(["trait", c, Vector2(0.62, 0.1), Vector2(0.61, 0.26), 0.04])
		f.append(["poly", c, [Vector2(0.34, 0.22), Vector2(0.66, 0.22), Vector2(0.62, 0.5), Vector2(0.7, 0.72), Vector2(0.56, 0.84),
				Vector2(0.44, 0.84), Vector2(0.3, 0.72), Vector2(0.38, 0.5)]])
		f.append(["cercle", Color.WHITE, Vector2(0.5, 0.3), 0.04])
		return f
	if id == "robe_ete":
		f.append(["trait", c, Vector2(0.38, 0.06), Vector2(0.4, 0.2), 0.03])
		f.append(["trait", c, Vector2(0.62, 0.06), Vector2(0.6, 0.2), 0.03])
		f.append(["poly", c, [Vector2(0.36, 0.18), Vector2(0.64, 0.18), Vector2(0.62, 0.42), Vector2(0.84, 0.84), Vector2(0.16, 0.84),
				Vector2(0.38, 0.42)]])
		f.append(["cercle", Color.WHITE, Vector2(0.5, 0.24), 0.04])
	else:
		f.append(["poly", c, [Vector2(0.38, 0.1), Vector2(0.5, 0.16), Vector2(0.62, 0.1), Vector2(0.78, 0.18), Vector2(0.72, 0.3),
				Vector2(0.64, 0.26), Vector2(0.63, 0.42), Vector2(0.88, 0.84), Vector2(0.12, 0.84), Vector2(0.37, 0.42), Vector2(0.36, 0.26),
				Vector2(0.28, 0.3), Vector2(0.22, 0.18)]])
		f.append(["trait", c.lerp(Color.WHITE, 0.5), Vector2(0.37, 0.43), Vector2(0.63, 0.43), 0.025])
		f.append(["poly", Color(1, 0.97, 0.9), [Vector2(0.5, 0.43), Vector2(0.4, 0.37), Vector2(0.4, 0.49)]])
		f.append(["poly", Color(1, 0.97, 0.9), [Vector2(0.5, 0.43), Vector2(0.6, 0.37), Vector2(0.6, 0.49)]])
	return f


## Un cœur (polygone) de centre `centre` et de demi-largeur `r`.
static func coeur(centre: Vector2, r: float) -> Array:
	var pts: Array = []
	for i in 28:
		var t := TAU * i / 28.0
		var x := pow(sin(t), 3.0)
		var y := (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0
		pts.append(centre + Vector2(x, -y - 0.1) * r)
	return pts


static func dessiner(categorie: String, id: String, c: Color, c2: Color, c3: Color) -> Image:
	var image := Image.create(COTE, COTE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var liste := formes(categorie, id, c, c2, c3)
	for y in COTE:
		for x in COTE:
			var p := Vector2((x + 0.5) / COTE, (y + 0.5) / COTE)
			var fond := Color(0, 0, 0, 0)
			for forme: Array in liste:
				var d := distance(forme, p) * COTE
				# Contour foncé de 2 px, puis remplissage.
				var bord := clampf(0.5 - (d - 0.0), 0.0, 1.0)
				if bord <= 0.0:
					continue
				var dedans := clampf(0.5 - (d + 2.0), 0.0, 1.0)
				var couleur: Color = forme[1]
				var contour := Color(couleur.darkened(0.45), couleur.a)
				var px := contour.lerp(couleur, dedans)
				px.a = couleur.a * bord
				fond = fond.blend(px)
			image.set_pixel(x, y, fond)
	return image


## Distance signée (négative dedans) du point p à la forme, en unités du carré.
static func distance(forme: Array, p: Vector2) -> float:
	match forme[0]:
		"cercle":
			return p.distance_to(forme[2]) - forme[3]
		"ellipse":
			var r: Vector2 = forme[3]
			var q: Vector2 = (p - forme[2]) / r
			return (q.length() - 1.0) * minf(r.x, r.y)
		"anneau":
			return absf(p.distance_to(forme[2]) - forme[3]) - forme[4]
		"arc":
			var c: Vector2 = forme[2]
			var d: float = absf(p.distance_to(c) - forme[3]) - forme[4]
			return d if p.y <= c.y else maxf(d, p.y - c.y)
		"trait":
			return _segment(p, forme[2], forme[3]) - forme[4]
		"poly":
			return _polygone(p, forme[2])
		"etoile":
			var pts: Array = []
			for i in 10:
				var a := TAU * i / 10.0
				var r: float = forme[3] if i % 2 == 0 else forme[3] * 0.45
				pts.append(forme[2] + Vector2(sin(a), -cos(a)) * r)
			return _polygone(p, pts)
	return 1.0


static func _segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _polygone(p: Vector2, pts: Array) -> float:
	var d := INF
	var dedans := false
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		d = minf(d, _segment(p, a, b))
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			dedans = not dedans
	return -d if dedans else d
