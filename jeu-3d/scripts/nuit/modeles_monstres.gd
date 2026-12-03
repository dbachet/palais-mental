class_name ModelesMonstres
extends RefCounted
## Les petits monstres gentils de la nuit (lot 7 de la feuille de route 2, demande de l'enfant : « nuit
## avec monstres », jamais effrayants), faits par code dans le style des compagnons : formes rondes et
## douces, couleurs pastel, très grands yeux brillants, joues roses, petit sourire, aucune dent, aucune
## griffe, aucun rouge.
##
## Trois espèces :
## - « fantome » : un petit fantôme-goutte qui flotte, une boucle sur la tête, une jupe de bulles ;
## - « pompon » : une boule de poils toute ronde, un seul grand œil, deux antennes à pompon, petits pieds ;
## - « guimauve » : une guimauve cylindrique aux bords ronds, deux petites cornes dorées toutes rondes.
##
## plan(espèce, couleur) rend des listes de morceaux [Mesh, Transform3D, Color] (fusionnées ensuite par
## ModelesAnimaux.fusion() : une surface à couleurs de sommets par partie qui bouge) :
## « corps » (tout ce qui ne bouge pas à part), « bras_g », « bras_d » (autour de leur pivot), et
## pivot_bras_g, pivot_bras_d, haut (dessus de la tête), rayon (au sol), altitude (le fantôme flotte),
## allure (« flotte », « bonds », « dandine »), lueur (couleur de la flaque de lumière sous lui).
## Repère : l'origine au sol sous le corps, il regarde vers +Z.

const ESPECES: PackedStringArray = ["fantome", "pompon", "guimauve"]
const COULEURS := {
	"fantome": {"lilas": Color(0.9, 0.86, 1.0), "menthe": Color(0.84, 0.98, 0.92), "ciel": Color(0.84, 0.92, 1.0),
			"rose": Color(1.0, 0.88, 0.95)},
	"pompon": {"rose": Color(1.0, 0.74, 0.86), "peche": Color(1.0, 0.8, 0.64), "lilas": Color(0.8, 0.72, 1.0),
			"menthe": Color(0.66, 0.92, 0.82)},
	"guimauve": {"rose": Color(1.0, 0.82, 0.9), "menthe": Color(0.78, 0.96, 0.88), "citron": Color(1.0, 0.94, 0.7),
			"lilas": Color(0.88, 0.8, 1.0)},
}
const NOIR := Color(0.14, 0.1, 0.2)
const BLANC := Color(1.0, 1.0, 1.0)
const JOUES := Color(1.0, 0.56, 0.7)
const BOUCHE := Color(0.5, 0.22, 0.34)
const DORE := Color(1.0, 0.88, 0.6)

static var _spheres := {}


static func couleurs(espece: String) -> PackedStringArray:
	return PackedStringArray((COULEURS.get(espece, COULEURS["fantome"]) as Dictionary).keys())


static func teinte(espece: String, couleur: String) -> Color:
	var c: Dictionary = COULEURS.get(espece, COULEURS["fantome"])
	return c.get(couleur, c.values()[0])


static func plan(espece: String, couleur := "") -> Dictionary:
	var c := teinte(espece, couleur)
	var p := {"corps": [], "bras_g": [], "bras_d": [], "pivot_bras_g": Vector3.ZERO, "pivot_bras_d": Vector3.ZERO,
			"haut": 0.6, "rayon": 0.28, "altitude": 0.0, "allure": "bonds", "lueur": c}
	match espece:
		"pompon":
			_pompon(p, c)
		"guimauve":
			_guimauve(p, c)
		_:
			_fantome(p, c)
	return p


# --- Espèces -----------------------------------------------------------------------------------

static func _fantome(p: Dictionary, c: Color) -> void:
	p["allure"] = "flotte"
	p["altitude"] = 0.14
	p["haut"] = 0.66
	p["rayon"] = 0.27
	var t: Array = p["corps"]
	var clair := c.lerp(Color.WHITE, 0.35)
	# La tête ronde et le bas du corps, plus large, qui finit en jupe de bulles.
	_ellipsoide(t, Vector3(0, 0.37, 0), Vector3(0.26, 0.26, 0.24), c, Basis(), 20, 12)
	_ellipsoide(t, Vector3(0, 0.22, 0), Vector3(0.255, 0.2, 0.235), c, Basis(), 20, 10)
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		_ellipsoide(t, Vector3(sin(a) * 0.18, 0.06, cos(a) * 0.17), Vector3.ONE * 0.085, c.lerp(clair, 0.3 * float(i % 2)), Basis(), 10, 6)
	# La petite boucle sur la tête (comme une goutte qui se recourbe).
	_ellipsoide(t, Vector3(0, 0.62, -0.02), Vector3(0.06, 0.07, 0.06), c, Basis(Vector3.BACK, 0.4), 10, 6)
	_ellipsoide(t, Vector3(-0.04, 0.675, -0.01), Vector3(0.035, 0.035, 0.035), clair, Basis(), 8, 5)
	_visage(t, Vector3(0, 0.37, 0), Vector3(0.26, 0.26, 0.24), 0.36, 0.0, 0.074, c)
	# Les petits bras ronds, sur les côtés.
	p["pivot_bras_g"] = Vector3(-0.23, 0.28, 0.02)
	p["pivot_bras_d"] = Vector3(0.23, 0.28, 0.02)
	_bras(p, Vector3(0.055, 0.1, 0.055), c)


static func _pompon(p: Dictionary, c: Color) -> void:
	p["allure"] = "bonds"
	p["haut"] = 0.72
	p["rayon"] = 0.29
	var t: Array = p["corps"]
	var centre := Vector3(0, 0.33, 0)
	var r := 0.23
	var clair := c.lerp(Color.WHITE, 0.3)
	var fonce := c.darkened(0.06)
	_ellipsoide(t, centre, Vector3.ONE * r, c, Basis(), 18, 10)
	# Les poils : de petites boules tout autour (sauf devant l'œil), deux teintes mêlées.
	var n := 62
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var rr := sqrt(1.0 - y * y)
		var a := i * 2.39996
		var d := Vector3(cos(a) * rr, y, sin(a) * rr)
		if d.z > 0.42 and absf(d.y - 0.12) < 0.62 and absf(d.x) < 0.7:
			continue  # le visage reste dégagé
		var taille := 0.07 + 0.015 * float(i % 3)
		_ellipsoide(t, centre + d * (r + 0.005), Vector3.ONE * taille, [c, clair, fonce][i % 3], Basis(), 7, 4)
	# Un seul grand œil (blanc, iris violet, pupille, deux reflets), un sourire, des joues.
	var dir := Vector3(0, 0.15, 1).normalized()
	var pivot := Transform3D(Basis.looking_at(-dir, Vector3.UP), centre + dir * r * 1.06)
	t.append([_sphere(16, 9), pivot * Transform3D(Basis.from_scale(Vector3(0.135, 0.14, 0.07)), Vector3.ZERO), BLANC])
	t.append([_sphere(14, 8), pivot * Transform3D(Basis.from_scale(Vector3(0.09, 0.095, 0.045)), Vector3(0, -0.006, 0.035)), Color(0.46, 0.34, 0.68)])
	t.append([_sphere(12, 7), pivot * Transform3D(Basis.from_scale(Vector3(0.058, 0.062, 0.035)), Vector3(0, -0.006, 0.058)), NOIR])
	t.append([_sphere(6, 4), pivot * Transform3D(Basis.from_scale(Vector3.ONE * 0.026), Vector3(-0.03, 0.035, 0.085)), BLANC])
	t.append([_sphere(5, 3), pivot * Transform3D(Basis.from_scale(Vector3.ONE * 0.013), Vector3(0.028, -0.028, 0.085)), BLANC])
	_sourire(t, centre, Vector3.ONE * r * 1.04, -0.5, 0.11)
	for s in [-1.0, 1.0]:
		var dj := Vector3(0.52 * s, -0.25, 0.82).normalized()
		t.append([_sphere(8, 4), Transform3D(Basis.looking_at(-dj, Vector3.UP) * Basis.from_scale(Vector3(0.05, 0.03, 0.012)), centre + dj * (r + 0.01)),
				c.lerp(JOUES, 0.75)])
	# Deux antennes à pompon, deux petits pieds.
	for s in [-1.0, 1.0]:
		var base := centre + Vector3(0.08 * s, r * 0.92, 0)
		var bout := base + Vector3(0.06 * s, 0.13, 0.01)
		var pts: Array = []
		for k in 5:
			var u := k / 4.0
			pts.append(base.lerp(bout, u) + Vector3(0.02 * s * sin(u * PI), 0, 0))
		t.append([ModelesAnimaux._tube(pts, 0.014, 0.011, 6), Transform3D(), fonce])
		_ellipsoide(t, bout + Vector3(0, 0.03, 0), Vector3.ONE * 0.042, clair.lerp(JOUES, 0.25), Basis(), 10, 6)
		_ellipsoide(t, Vector3(0.1 * s, 0.045, 0.05), Vector3(0.075, 0.045, 0.095), fonce, Basis(), 10, 6)
	# Les bras : un petit pompon au bout d'une patte courte.
	p["pivot_bras_g"] = centre + Vector3(-0.27, 0.0, 0.03)
	p["pivot_bras_d"] = centre + Vector3(0.27, 0.0, 0.03)
	_bras(p, Vector3(0.05, 0.11, 0.05), fonce)
	for cote in ["bras_g", "bras_d"]:
		_ellipsoide(p[cote], Vector3(0, -0.14, 0), Vector3.ONE * 0.058, clair, Basis(), 10, 6)  # le pompon de la main


static func _guimauve(p: Dictionary, c: Color) -> void:
	p["allure"] = "dandine"
	p["haut"] = 0.66
	p["rayon"] = 0.27
	var t: Array = p["corps"]
	var clair := c.lerp(Color.WHITE, 0.45)
	# Le corps : un cylindre aux bords bien ronds (un tube vertical et deux dômes aplatis).
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.235
	cyl.bottom_radius = 0.235
	cyl.height = 0.3
	cyl.radial_segments = 20
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	t.append([cyl, Transform3D(Basis(), Vector3(0, 0.29, 0)), c])
	_ellipsoide(t, Vector3(0, 0.44, 0), Vector3(0.235, 0.12, 0.235), clair.lerp(c, 0.45), Basis(), 20, 8)
	_ellipsoide(t, Vector3(0, 0.14, 0), Vector3(0.235, 0.1, 0.235), c, Basis(), 20, 8)
	# Deux petites cornes dorées, courtes et toutes rondes au bout.
	for s in [-1.0, 1.0]:
		var base := Vector3(0.12 * s, 0.52, -0.01)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.016
		cone.bottom_radius = 0.045
		cone.height = 0.11
		cone.radial_segments = 10
		cone.rings = 1
		var b := Basis(Vector3.BACK, -0.35 * s)
		t.append([cone, Transform3D(b, base + b * Vector3(0, 0.05, 0)), DORE])
		_ellipsoide(t, base + b * Vector3(0, 0.105, 0), Vector3.ONE * 0.022, DORE.lerp(Color.WHITE, 0.3), Basis(), 8, 5)
	var tete := Vector3(0, 0.33, 0)
	var rayons := Vector3(0.235, 0.2, 0.235)
	_visage(t, tete, rayons, 0.34, 0.12, 0.066, c)
	# Petits pieds ronds.
	for s in [-1.0, 1.0]:
		_ellipsoide(t, Vector3(0.11 * s, 0.035, 0.06), Vector3(0.07, 0.04, 0.085), c.darkened(0.08), Basis(), 10, 6)
	p["pivot_bras_g"] = Vector3(-0.235, 0.27, 0.02)
	p["pivot_bras_d"] = Vector3(0.235, 0.27, 0.02)
	_bras(p, Vector3(0.05, 0.095, 0.05), c)


## Deux petits bras ronds qui pendent sous leur pivot (l'épaule) : Monstre les lève pour faire coucou.
static func _bras(p: Dictionary, rayons: Vector3, c: Color) -> void:
	for cote in ["bras_g", "bras_d"]:
		_ellipsoide(p[cote], Vector3(0, -rayons.y * 0.75, 0), rayons, c, Basis(), 10, 6)


# --- Visage ------------------------------------------------------------------------------------

## Deux grands yeux noirs brillants (deux reflets, une petite étincelle), des joues roses et un sourire,
## posés sur l'ellipsoïde (`centre`, `rayons`) ; `ecart`, `haut` : direction des yeux ; `taille` : leur rayon.
static func _visage(t: Array, centre: Vector3, rayons: Vector3, ecart: float, haut: float, taille: float, peau: Color) -> void:
	for s in [-1.0, 1.0]:
		var d := Vector3(ecart * s, haut, 1.0).normalized()
		var pivot := Transform3D(Basis.looking_at(-d, Vector3.UP), centre + d * rayons * 0.955)
		t.append([_sphere(14, 8), pivot * Transform3D(Basis.from_scale(Vector3(0.85, 1.1, 0.5) * taille), Vector3.ZERO), NOIR])
		t.append([_sphere(6, 4), pivot * Transform3D(Basis.from_scale(Vector3.ONE * taille * 0.38), Vector3(-0.3 * s, 0.42, 0.34) * taille), BLANC])
		t.append([_sphere(5, 3), pivot * Transform3D(Basis.from_scale(Vector3.ONE * taille * 0.18), Vector3(0.28 * s, -0.4, 0.32) * taille), BLANC])
		var dj := Vector3((ecart + 0.3) * s, haut - 0.36, 0.84).normalized()
		t.append([_sphere(8, 4), Transform3D(Basis.looking_at(-dj, Vector3.UP) * Basis.from_scale(Vector3(0.95, 0.55, 0.2) * taille), centre + dj * rayons * 0.975),
				peau.lerp(JOUES, 0.72)])
	_sourire(t, centre, rayons, haut - 0.3, 0.12)


## Un petit sourire en « u » (une rangée de petites boules), sur l'ellipsoïde, à la hauteur `haut`.
static func _sourire(t: Array, centre: Vector3, rayons: Vector3, haut: float, largeur: float) -> void:
	for i in 7:
		var u := lerpf(-1.0, 1.0, i / 6.0)
		var d := Vector3(u * largeur, haut - (1.0 - u * u) * 0.07, 1.0).normalized()
		t.append([_sphere(6, 4), Transform3D(Basis.from_scale(Vector3.ONE * 0.013), centre + d * rayons * 1.0), BOUCHE])


# --- Briques -----------------------------------------------------------------------------------

static func _ellipsoide(liste: Array, centre: Vector3, rayons: Vector3, couleur: Color, rotation := Basis(), segments := 10, anneaux := 6) -> void:
	liste.append([_sphere(segments, anneaux), Transform3D(rotation * Basis.from_scale(rayons), centre), couleur])


## Une sphère de rayon 1 (partagée par finesse).
static func _sphere(segments: int, anneaux: int) -> SphereMesh:
	var cle := segments * 100 + anneaux
	if not _spheres.has(cle):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = segments
		s.rings = anneaux
		_spheres[cle] = s
	return _spheres[cle]
