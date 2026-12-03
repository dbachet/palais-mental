class_name Cachettes
extends RefCounted
## Les vraies cachettes du village pour le cache-cache (retours iPad sur l'aire de jeux : « à cache-cache,
## elle ne se cache pas vraiment »). Ce qui cache vraiment, vu de dessus : les maisons (boîtes de
## MAISON_HAUT m), les troncs des arbres, les rochers et les buissons (cylindres de leur vraie taille,
## Village.abris). Les jeux de l'aire n'en sont pas : on voit à travers le toboggan et le portique.
##
## « Vu » : un segment de l'œil à un point du corps qui ne passe sous le haut d'aucun écran. Une cachette
## n'est bonne que si aucun point du corps (le haut de la tête, ses deux côtés, le ventre) n'est vu ni de
## ses yeux ni de la caméra. Tout se calcule en 2D avec des hauteurs : aucune requête physique.
## Sert aux enfants de l'aire (EnfantsVillage) et aux petits monstres de la nuit (MonstresNuit).

const MAISON_HAUT := 2.6
## Recul (m) derrière l'écran, selon son type.
const RECUL := {"buisson": 0.12, "arbre": 0.42, "rocher": 0.4, "maison": 0.55}

## Les écrans : { type : « cercle » (centre, rayon) ou « boite » (centre, demi, angle), haut, abri (son
## type : buisson, arbre, rocher, maison) }.
var ecrans: Array[Dictionary] = []


static func du_village(v: Village) -> Cachettes:
	var c := Cachettes.new()
	for m in v.maisons:
		c.ecrans.append({"type": "boite", "centre": Vector2(m.position.x, m.position.z), "demi": MaisonExterieure.demi_emprise(),
				"angle": m.rotation.y, "haut": MAISON_HAUT, "abri": "maison"})
	for a: Dictionary in v.abris:
		if not a.has("haut"):
			continue
		c.ecrans.append({"type": "cercle", "centre": a["centre"], "rayon": float(a.get("rayon_vu", a["rayon"])),
				"haut": float(a["haut"]), "abri": a["type"]})
	return c


## Vrai si le segment de `oeil` à `point` (monde) passe derrière un écran (sous son haut).
func cache(oeil: Vector3, point: Vector3) -> bool:
	var a := Vector2(oeil.x, oeil.z)
	var b := Vector2(point.x, point.z)
	for e in ecrans:
		var t := _traversee(e, a, b)
		if t.x > t.y:
			continue
		# La hauteur de la ligne est la plus basse à un bout de la traversée.
		var y := minf(lerpf(oeil.y, point.y, t.x), lerpf(oeil.y, point.y, t.y))
		if y < float(e["haut"]):
			return true
	return false


## Vrai si un des `points` est vu d'un des `yeux`.
func vu(yeux: Array[Vector3], points: Array[Vector3]) -> bool:
	for oeil in yeux:
		for p in points:
			if not cache(oeil, p):
				return true
	return false


## Les points d'un corps de `haut` m et `demi_largeur` m posé en `q` (x, z, au sol `sol`), vus de `oeil` :
## le haut de la tête, ses deux côtés un peu plus bas, le milieu et le bas du corps des deux côtés, l'avant
## et l'arrière de la tête, et ses coins de devant.
static func points_corps(q: Vector2, sol: float, haut: float, demi_largeur: float, oeil: Vector3) -> Array[Vector3]:
	var vers := q - Vector2(oeil.x, oeil.z)
	var cote := Vector2(-vers.y, vers.x).normalized() * demi_largeur if vers.length() > 0.01 else Vector2(demi_largeur, 0)
	var devant := -vers.normalized() * demi_largeur if vers.length() > 0.01 else Vector2.ZERO
	return [Vector3(q.x, sol + haut, q.y), Vector3(q.x + cote.x, sol + haut * 0.8, q.y + cote.y),
			Vector3(q.x - cote.x, sol + haut * 0.8, q.y - cote.y), Vector3(q.x, sol + haut * 0.45, q.y),
			Vector3(q.x + cote.x, sol + haut * 0.3, q.y + cote.y), Vector3(q.x - cote.x, sol + haut * 0.3, q.y - cote.y),
			Vector3(q.x + devant.x, sol + haut * 0.9, q.y + devant.y), Vector3(q.x - devant.x, sol + haut * 0.9, q.y - devant.y),
			Vector3(q.x + cote.x + devant.x * 0.7, sol + haut * 0.95, q.y + cote.y + devant.y * 0.7),
			Vector3(q.x - cote.x + devant.x * 0.7, sol + haut * 0.95, q.y - cote.y + devant.y * 0.7)]


## Vrai si un corps (`haut`, `demi_largeur`) posé en `q` est vu d'un des `yeux`.
func corps_vu(q: Vector2, sol: float, haut: float, demi_largeur: float, yeux: Array[Vector3]) -> bool:
	return points_vus(q, sol, haut, demi_largeur, yeux) > 0


## Le nombre de points du corps (`haut`, `demi_largeur`) posé en `q` vus d'un des `yeux`.
func points_vus(q: Vector2, sol: float, haut: float, demi_largeur: float, yeux: Array[Vector3]) -> int:
	var n := 0
	for oeil in yeux:
		for p in points_corps(q, sol, haut, demi_largeur, oeil):
			if not cache(oeil, p):
				n += 1
	return n


## Les places derrière les écrans, de l'autre côté par rapport à `regard` (x, z) : [{ point, abri }],
## sur une case libre de `carte`, à moins de `portee` m de `centre`.
func places(carte: CartePassage, regard: Vector2, centre: Vector2, portee: float) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for e in ecrans:
		var c: Vector2 = e["centre"]
		if c.distance_to(centre) > portee + 4.0:
			continue
		var loin := (c - regard).normalized() if c.distance_to(regard) > 0.1 else Vector2(0, 1)
		# Pile derrière, et un peu de biais (les coins des maisons, les deux côtés d'un tronc).
		for biais: float in [0.0, 0.45, -0.45]:
			var dir := loin.rotated(biais)
			var bord := _bord(e, c, dir)
			var p := c + dir * (bord + float(RECUL.get(e["abri"], 0.4)))
			p = carte.plus_proche_libre(p, "sol", 0.6)
			if p == Vector2.INF or p.distance_to(centre) > portee:
				continue
			r.append({"point": p, "abri": e["abri"], "centre": c})
	return r


## Une cachette où un corps (`haut`, `demi_largeur`) n'est vu d'aucun des `yeux`, à `dmin`–`dmax` m de
## marche de `depuis` (`droit` : en ligne droite), à moins de `portee` m de `centre` ; tirée au hasard parmi
## les trois plus proches.
## { point, abri, centre (de l'écran) }, ou {} s'il n'y en a pas.
func choisir(carte: CartePassage, depuis: Vector2, yeux: Array[Vector3], haut: float, demi_largeur: float,
		dmin: float, dmax: float, centre: Vector2, portee: float, hasard: RandomNumberGenerator, sol := 0.0,
		droit := false) -> Dictionary:
	var regard := Vector2(yeux[0].x, yeux[0].z)
	var bonnes: Array[Dictionary] = []
	var moins_pires: Array[Dictionary] = []
	for place in places(carte, regard, centre, portee):
		var p: Vector2 = place["point"]
		if p.distance_to(depuis) > dmax or p.distance_to(regard) < 3.5:
			continue
		if droit and not carte.ligne_libre(depuis, p):
			continue
		var vus := points_vus(p, sol, haut, demi_largeur, yeux)
		if vus > 0 and not bonnes.is_empty():
			continue
		var l := depuis.distance_to(p) if droit else carte.longueur_chemin(depuis, p)
		if l < dmin or l > dmax:
			continue
		place["longueur"] = l
		place["vus"] = vus
		if vus == 0:
			bonnes.append(place)
		else:
			moins_pires.append(place)
	if bonnes.is_empty():
		# Aucune cachette parfaite (rare) : celle où l'on voit le moins de lui.
		if moins_pires.is_empty():
			return {}
		moins_pires.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["vus"]) < int(y["vus"]))
		return moins_pires[0]
	bonnes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["longueur"]) < float(y["longueur"]))
	return bonnes[hasard.randi() % mini(3, bonnes.size())]


## Les paramètres d'entrée et de sortie (x, y) du segment `a`–`b` dans l'écran `e` (x > y : il ne le
## traverse pas).
static func _traversee(e: Dictionary, a: Vector2, b: Vector2) -> Vector2:
	var c: Vector2 = e["centre"]
	if e["type"] == "cercle":
		var r := float(e["rayon"])
		var d := b - a
		var f := a - c
		var qa := d.dot(d)
		if qa < 0.000001:
			return Vector2(1, 0)
		var qb := 2.0 * f.dot(d)
		var qc := f.dot(f) - r * r
		var disc := qb * qb - 4.0 * qa * qc
		if disc < 0.0:
			return Vector2(1, 0)
		var s := sqrt(disc)
		var t0 := (-qb - s) / (2.0 * qa)
		var t1 := (-qb + s) / (2.0 * qa)
		return Vector2(maxf(t0, 0.0), minf(t1, 1.0))
	# Boîte tournée (convention de rotation.y, comme GrilleNavigation.dans_obstacle) : méthode des tranches.
	var base := Basis(Vector3.UP, -float(e["angle"]))
	var la3 := base * Vector3(a.x - c.x, 0.0, a.y - c.y)
	var lb3 := base * Vector3(b.x - c.x, 0.0, b.y - c.y)
	var la := Vector2(la3.x, la3.z)
	var ld := Vector2(lb3.x, lb3.z) - la
	var demi: Vector2 = e["demi"]
	var t_min := 0.0
	var t_max := 1.0
	for k in 2:
		var o := la[k]
		var dd := ld[k]
		var lim := demi[k]
		if absf(dd) < 0.000001:
			if absf(o) > lim:
				return Vector2(1, 0)
			continue
		var u0 := (-lim - o) / dd
		var u1 := (lim - o) / dd
		t_min = maxf(t_min, minf(u0, u1))
		t_max = minf(t_max, maxf(u0, u1))
	return Vector2(t_min, t_max)


## La distance du centre `c` au bord de l'écran `e` dans la direction `dir` (unitaire).
static func _bord(e: Dictionary, c: Vector2, dir: Vector2) -> float:
	if e["type"] == "cercle":
		return float(e["rayon"])
	var t := _traversee(e, c, c + dir * 20.0)
	return t.y * 20.0
