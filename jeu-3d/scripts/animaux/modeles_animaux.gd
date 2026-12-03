class_name ModelesAnimaux
extends RefCounted
## Les animaux du village (lot 6 de la feuille de route 2, demande de l'enfant), faits entièrement par
## code (aucun pack d'animaux CC0 n'est joignable depuis le cloud) dans le style des compagnons
## (Compagnon) : formes rondes et douces, couleurs pastel, grands yeux noirs à reflets blancs, joues
## roses ; mais de vrais animaux, reconnaissables : chat, chien, lapin, canard et caneton, poule et
## poussin, hérisson, écureuil ; et ceux de la montagne (lot 11) : marmotte, chamois, mésange ; et
## Noisette, le hamster de la classe (lot 12, la mascotte de l'enquête).
##
## plan(espece, robe) rend les morceaux de chaque partie qui bouge à part (Animal les fusionne en un
## maillage chacune, à couleurs de sommets) :
## - « corps » (repère de l'animal : origine au sol sous le corps, +Z devant, y en haut) ;
## - « tete » (repère du pivot du cou, `pivot_tete`) ; « queue » (repère de `pivot_queue`) ;
## - « pattes_a », « pattes_b » (repère de l'animal) : deux pattes en diagonale chacune (trot) ou une
##   patte chacune (poule) ; Animal les cisaille autour de la hauteur des hanches (`hanches`) pour les
##   faire avancer et reculer : un seul maillage par paire, pas d'os.
## Plus : `assis` (point autour duquel le corps bascule pour s'asseoir), `ombre` (rayon de l'ombre
## douce), `haut` (dessus de la tête, pour les cœurs), `allure` (trot, bonds, dandine, nage).

const NOIR := Color(0.13, 0.09, 0.16)
const BLANC := Color(1.0, 1.0, 1.0)
const ROSE_NEZ := Color(1.0, 0.62, 0.70)
const JOUES := Color(1.0, 0.62, 0.70)

## Les robes de chaque espèce (couleurs pastel, mais celles de l'animal réel).
const ROBES := {
	"chat": {
		"roux": {"base": Color(1.0, 0.76, 0.52), "rayures": Color(0.94, 0.60, 0.40), "clair": Color(1.0, 0.96, 0.90)},
		"gris": {"base": Color(0.74, 0.75, 0.84), "rayures": Color(0.62, 0.63, 0.74), "clair": Color(1.0, 0.99, 0.98)},
	},
	"chien": {
		"dore": {"base": Color(1.0, 0.86, 0.62), "oreilles": Color(0.93, 0.70, 0.50), "clair": Color(1.0, 0.96, 0.88), "collier": Color(1.0, 0.55, 0.66)},
		"tache": {"base": Color(0.99, 0.97, 0.95), "oreilles": Color(0.78, 0.58, 0.46), "clair": Color(1.0, 1.0, 1.0), "collier": Color(0.50, 0.72, 1.0)},
	},
	"lapin": {
		"blanc": {"base": Color(0.99, 0.98, 1.0), "clair": Color(1.0, 1.0, 1.0), "interieur": Color(1.0, 0.76, 0.82)},
		"caramel": {"base": Color(0.92, 0.78, 0.62), "clair": Color(1.0, 0.96, 0.90), "interieur": Color(1.0, 0.78, 0.80)},
	},
	"canard": {"blanc": {"base": Color(1.0, 0.99, 0.96), "bec": Color(1.0, 0.70, 0.36), "aile": Color(0.94, 0.93, 0.92)}},
	"caneton": {"jaune": {"base": Color(1.0, 0.91, 0.48), "bec": Color(1.0, 0.68, 0.36), "aile": Color(1.0, 0.86, 0.42)}},
	"poule": {"rousse": {"base": Color(0.97, 0.74, 0.56), "queue": Color(0.86, 0.58, 0.46), "crete": Color(1.0, 0.45, 0.52),
			"bec": Color(1.0, 0.84, 0.42), "pattes": Color(1.0, 0.76, 0.40)}},
	"poussin": {"jaune": {"base": Color(1.0, 0.93, 0.52), "bec": Color(1.0, 0.70, 0.36), "pattes": Color(1.0, 0.70, 0.36)}},
	"herisson": {"brun": {"base": Color(0.98, 0.90, 0.80), "piquants": Color(0.70, 0.56, 0.48), "pointes": Color(0.90, 0.80, 0.72)}},
	"ecureuil": {"roux": {"base": Color(0.96, 0.62, 0.40), "clair": Color(1.0, 0.93, 0.82), "queue": Color(0.98, 0.68, 0.44)}},
	# Lot 11 (la montagne).
	# Retours iPad (« la marmotte ressemble à un chat ») : brun-gris comme la vraie, plus le roux du chat.
	"marmotte": {"brune": {"base": Color(0.68, 0.59, 0.52), "dos": Color(0.55, 0.48, 0.45), "clair": Color(0.90, 0.83, 0.74),
			"fonce": Color(0.34, 0.28, 0.28)}},
	"chamois": {"noisette": {"base": Color(0.88, 0.70, 0.54), "clair": Color(1.0, 0.95, 0.88), "raies": Color(0.48, 0.38, 0.40),
			"cornes": Color(0.36, 0.30, 0.34), "sabots": Color(0.44, 0.38, 0.40)}},
	"mesange": {"bleue": {"base": Color(1.0, 0.88, 0.45), "calotte": Color(0.50, 0.72, 1.0), "joues": Color(1.0, 1.0, 1.0),
			"ailes": Color(0.56, 0.74, 0.98), "bec": Color(0.40, 0.36, 0.42), "pattes": Color(0.62, 0.58, 0.68)}},
	# Lot 12 (la mascotte de l'école).
	"hamster": {"dore": {"base": Color(1.0, 0.78, 0.5), "clair": Color(1.0, 0.97, 0.92), "interieur": Color(1.0, 0.74, 0.78),
			"pattes": Color(1.0, 0.8, 0.8)}},
}

static var _spheres := {}
## Finesse des sphères (1 : de près ; plus bas pour la copie lointaine, plan_simple()).
static var _finesse := 1.0


## Les robes d'une espèce.
static func robes(espece: String) -> PackedStringArray:
	return PackedStringArray(ROBES.get(espece, {}).keys())


## Le même plan, avec des sphères moins fines (la copie lointaine d'Animal : deux fois moins de triangles).
static func plan_simple(espece: String, robe := "") -> Dictionary:
	_finesse = 0.6
	var p := plan(espece, robe)
	_finesse = 1.0
	return p


static func plan(espece: String, robe := "") -> Dictionary:
	var r: Dictionary = ROBES.get(espece, ROBES["chat"])
	var pal: Dictionary = r.get(robe, r.values()[0])
	var p := {"corps": [], "tete": [], "queue": [], "pattes_a": [], "pattes_b": [], "pivot_tete": Vector3.ZERO,
			"pivot_queue": Vector3.ZERO, "hanches": 0.1, "assis": Vector3.ZERO, "ombre": 0.2, "haut": 0.3, "allure": "trot"}
	match espece:
		"chien":
			_chien(p, pal, robe)
		"lapin":
			_lapin(p, pal)
		"canard":
			_canard(p, pal, 1.0)
		"caneton":
			_canard(p, pal, 0.52)
		"poule":
			_poule(p, pal)
		"poussin":
			_poussin(p, pal)
		"herisson":
			_herisson(p, pal)
		"ecureuil":
			_ecureuil(p, pal)
		"marmotte":
			_marmotte(p, pal)
		"chamois":
			_chamois(p, pal)
		"mesange":
			_mesange(p, pal)
		"hamster":
			_hamster(p, pal)
		_:
			_chat(p, pal, robe)
	return p


# --- Espèces ----------------------------------------------------------------------------------

## Chat : corps souple, tête ronde et large, oreilles pointues (intérieur rose), museau blanc en deux
## petites boules, moustaches, longue queue relevée ; le roux est tigré (rayures et « M » sur le front),
## le gris a des chaussettes blanches.
static func _chat(p: Dictionary, pal: Dictionary, robe: String) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var c: Array = p["corps"]
	var h := 0.12  # hauteur des hanches
	p["hanches"] = h
	_ellipsoide(c, Vector3(0, 0.165, -0.01), Vector3(0.105, 0.095, 0.165), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.15, 0.1), Vector3(0.08, 0.08, 0.07), clair)  # poitrail blanc
	if robe == "roux":
		for k in 3:
			var z := -0.1 + k * 0.07
			_ellipsoide(c, Vector3(0, 0.25, z), Vector3(0.085, 0.022, 0.022), pal["rayures"], Basis(Vector3.RIGHT, 0.1))
	_pattes_quatre(p, h, 0.032, Vector2(0.058, 0.085), -0.1, base, clair if robe == "gris" else base.lerp(clair, 0.4))
	p["pivot_tete"] = Vector3(0, 0.24, 0.12)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.05, 0.045)
	var rt := Vector3(0.118, 0.1, 0.1)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	# Museau : deux petites joues blanches, le nez rose, le menton.
	for s in [-1.0, 1.0]:
		_ellipsoide(t, ct + Vector3(0.028 * s, -0.035, 0.085), Vector3(0.032, 0.026, 0.024), clair)
	_ellipsoide(t, ct + Vector3(0, -0.012, 0.1), Vector3(0.014, 0.01, 0.009), ROSE_NEZ)
	_yeux(t, ct, rt, 0.42, 0.12, 0.034, base)
	for s in [-1.0, 1.0]:
		# Oreilles pointues, un peu écartées.
		var o := Transform3D(Basis.from_euler(Vector3(-0.15, 0, -0.42 * s)), ct + Vector3(0.068 * s, 0.075, -0.005))
		t.append([_cone(0.046, 0.085, 6), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0, 0.03, 0)), base])
		t.append([_cone(0.028, 0.06, 6), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.4)), Vector3(0, 0.026, 0.012)), ROSE_NEZ.lerp(BLANC, 0.3)])
		# Moustaches (trois de chaque côté).
		for k in 3:
			var a := -0.18 + k * 0.18
			var depart := ct + Vector3(0.045 * s, -0.03 + k * 0.006, 0.085)
			var bout := depart + Vector3(0.085 * s, a * 0.12, -0.01)
			t.append([_tube([depart, bout], 0.0022, 0.0015, 4), Transform3D(), clair.darkened(0.25)])
	if robe == "roux":
		for k in [-1, 0, 1]:
			_ellipsoide(t, ct + Vector3(0.025 * k, 0.085, 0.045 - absf(k) * 0.01), Vector3(0.008, 0.02, 0.012), pal["rayures"],
					Basis(Vector3.BACK, 0.35 * k))
	p["pivot_queue"] = Vector3(0, 0.2, -0.17)
	var pts: Array[Vector3] = []
	for i in 9:
		var s := i / 8.0
		pts.append(Vector3(sin(s * PI) * 0.03, s * 0.2 - s * s * 0.02, -0.03 - s * 0.07 + s * s * 0.05))
	p["queue"].append([_tube(pts, 0.024, 0.02, 8), Transform3D(), base])
	_ellipsoide(p["queue"], pts[-1], Vector3(0.022, 0.026, 0.022), pal["rayures"] if robe == "roux" else base)
	p["assis"] = Vector3(0, h, 0.085)  # assis : le corps bascule autour des épaules, l'arrière se pose
	p["ombre"] = 0.2
	p["haut"] = 0.42
	p["allure"] = "trot"


## Chien : un peu plus grand, museau allongé crème avec une truffe noire, grandes oreilles tombantes,
## petite langue rose, collier, queue en trompette qui remue ; « tache » : blanc avec une tache brune
## autour d'un œil et sur le dos.
static func _chien(p: Dictionary, pal: Dictionary, robe: String) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var c: Array = p["corps"]
	var h := 0.14
	p["hanches"] = h
	_ellipsoide(c, Vector3(0, 0.2, -0.01), Vector3(0.12, 0.11, 0.19), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.17, 0.11), Vector3(0.085, 0.09, 0.08), clair)
	if robe == "tache":
		_ellipsoide(c, Vector3(0.03, 0.27, -0.05), Vector3(0.09, 0.05, 0.1), pal["oreilles"])
	_pattes_quatre(p, h, 0.038, Vector2(0.065, 0.1), -0.11, base, clair)
	# Collier et sa médaille dorée.
	var tore := TorusMesh.new()
	tore.inner_radius = 0.055
	tore.outer_radius = 0.075
	tore.rings = 16
	tore.ring_segments = 6
	c.append([tore, Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 0.27, 0.12)), pal["collier"]])
	_ellipsoide(c, Vector3(0, 0.215, 0.19), Vector3(0.018, 0.018, 0.008), Color(1.0, 0.86, 0.4))
	p["pivot_tete"] = Vector3(0, 0.29, 0.15)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.07, 0.04)
	var rt := Vector3(0.12, 0.115, 0.11)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	# Museau allongé, truffe, langue.
	_ellipsoide(t, ct + Vector3(0, -0.04, 0.095), Vector3(0.065, 0.05, 0.06), clair)
	_ellipsoide(t, ct + Vector3(0, -0.012, 0.15), Vector3(0.026, 0.02, 0.016), NOIR.lerp(Color(0.3, 0.2, 0.25), 0.3))
	_ellipsoide(t, ct + Vector3(0, -0.085, 0.12), Vector3(0.022, 0.008, 0.02), ROSE_NEZ, Basis(Vector3.RIGHT, 0.3))
	if robe == "tache":
		_ellipsoide(t, ct + Vector3(0.045, 0.03, 0.08), Vector3(0.042, 0.04, 0.03), pal["oreilles"])
	_yeux(t, ct, rt, 0.4, 0.2, 0.033, base)
	for s in [-1.0, 1.0]:
		# Oreilles tombantes, douces.
		var o := Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.32 * s)), ct + Vector3(0.1 * s, 0.04, -0.01))
		t.append([_capsule(0.038, 0.15), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.45)), Vector3(0, -0.05, 0)), pal["oreilles"]])
	p["pivot_queue"] = Vector3(0, 0.25, -0.18)
	var pts: Array[Vector3] = []
	for i in 7:
		var s := i / 6.0
		pts.append(Vector3(0, s * 0.12, -s * 0.07 + s * s * 0.04))
	p["queue"].append([_tube(pts, 0.026, 0.016, 8), Transform3D(), base])
	_ellipsoide(p["queue"], pts[-1] + Vector3(0, 0.005, 0), Vector3(0.018, 0.022, 0.018), clair)
	p["assis"] = Vector3(0, h, 0.1)
	p["ombre"] = 0.24
	p["haut"] = 0.5
	p["allure"] = "trot"


## Lapin : boule douce assise sur ses grosses pattes arrière, longues oreilles droites (intérieur
## rose), nez rose, pompon blanc ; il avance par petits bonds.
static func _lapin(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.11, -0.02), Vector3(0.105, 0.1, 0.125), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.1, 0.07), Vector3(0.07, 0.07, 0.05), clair)
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.07 * s, 0.075, -0.05), Vector3(0.045, 0.06, 0.07), base)  # cuisses
		_ellipsoide(c, Vector3(0.07 * s, 0.018, 0.0), Vector3(0.03, 0.02, 0.07), base.lerp(clair, 0.3))  # grands pieds
		_ellipsoide(c, Vector3(0.04 * s, 0.03, 0.09), Vector3(0.022, 0.03, 0.025), base.lerp(clair, 0.3))  # pattes avant
	_ellipsoide(c, Vector3(0, 0.12, -0.15), Vector3(0.04, 0.04, 0.04), BLANC)  # pompon
	p["pivot_tete"] = Vector3(0, 0.17, 0.07)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.05, 0.03)
	var rt := Vector3(0.09, 0.082, 0.085)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	for s in [-1.0, 1.0]:
		_ellipsoide(t, ct + Vector3(0.02 * s, -0.03, 0.07), Vector3(0.024, 0.02, 0.018), clair)
	_ellipsoide(t, ct + Vector3(0, -0.012, 0.083), Vector3(0.011, 0.008, 0.007), ROSE_NEZ)
	_yeux(t, ct, rt, 0.45, 0.12, 0.028, base)
	for s in [-1.0, 1.0]:
		var o := Transform3D(Basis.from_euler(Vector3(-0.2, 0, -0.16 * s)), ct + Vector3(0.035 * s, 0.065, -0.01))
		t.append([_capsule(0.028, 0.17), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0, 0.075, 0)), base])
		t.append([_capsule(0.016, 0.12), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.35)), Vector3(0, 0.075, 0.012)), pal["interieur"]])
	p["assis"] = Vector3(0, 0.05, -0.1)
	p["ombre"] = 0.17
	p["haut"] = 0.42
	p["allure"] = "bonds"


## Canard (et caneton, plus petit, `e` < 1) : sur l'eau, corps en bateau avec la queue relevée, ailes
## repliées, cou et tête ronde, large bec orange. L'origine est à la surface de l'eau.
static func _canard(p: Dictionary, pal: Dictionary, e: float) -> void:
	var base: Color = pal["base"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.05, -0.01) * e, Vector3(0.1, 0.075, 0.14) * e, base, Basis(), 18, 10)
	c.append([_cone(0.06 * e, 0.09 * e, 8), Transform3D(Basis(Vector3.RIGHT, -0.9).scaled(Vector3(1, 1, 0.6)), Vector3(0, 0.08, -0.13) * e), base])
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.08 * s, 0.07, -0.03) * e, Vector3(0.03, 0.045, 0.1) * e, pal["aile"], Basis(Vector3.RIGHT, -0.15))
	_ellipsoide(c, Vector3(0, 0.1, 0.07) * e, Vector3(0.045, 0.06, 0.045) * e, base)  # le cou
	p["pivot_tete"] = Vector3(0, 0.13, 0.08) * e
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.05, 0.015) * e
	var rt := Vector3(0.062, 0.06, 0.062) * e
	if e < 1.0:
		rt *= 1.25  # le caneton : grosse tête ronde
		ct.y += 0.01 * e
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	# Le bec : large et plat.
	_ellipsoide(t, ct + Vector3(0, -0.012, rt.z + 0.022 * e), Vector3(0.034, 0.012, 0.036) * e, pal["bec"])
	_ellipsoide(t, ct + Vector3(0, -0.022, rt.z + 0.014 * e), Vector3(0.028, 0.008, 0.028) * e, (pal["bec"] as Color).darkened(0.06))
	_yeux(t, ct, rt, 0.55, 0.22, 0.016 * e * (1.35 if e < 1.0 else 1.0), base)
	p["ombre"] = 0.0
	p["haut"] = 0.22 * e + 0.04
	p["allure"] = "nage"


## Poule rousse : corps rond, plumes de la queue relevées, crête et barbillon rouges, petit bec
## jaune, deux pattes orange (chacune son maillage : elle marche) ; elle picore.
static func _poule(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var c: Array = p["corps"]
	var h := 0.12
	p["hanches"] = h
	_ellipsoide(c, Vector3(0, 0.2, -0.01), Vector3(0.11, 0.105, 0.13), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.18, 0.07), Vector3(0.08, 0.085, 0.07), base.lightened(0.15))
	for k in 3:
		var a := -0.5 + k * 0.5
		_ellipsoide(c, Vector3(0.03 * (k - 1), 0.29, -0.12), Vector3(0.025, 0.075, 0.04), pal["queue"], Basis(Vector3.BACK, a * 0.5) * Basis(Vector3.RIGHT, -0.35))
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.088 * s, 0.215, -0.03), Vector3(0.024, 0.05, 0.085), (pal["queue"] as Color).lerp(base, 0.4), Basis(Vector3.RIGHT, -0.25))
	for s in [-1.0, 1.0]:
		var patte: Array = p["pattes_a"] if s < 0 else p["pattes_b"]
		patte.append([_capsule(0.012, h + 0.02), Transform3D(Basis(), Vector3(0.04 * s, h * 0.5, 0)), pal["pattes"]])
		for d in [-0.5, 0.0, 0.5]:
			_ellipsoide(patte, Vector3(0.04 * s + d * 0.03, 0.006, 0.025), Vector3(0.009, 0.006, 0.028), pal["pattes"], Basis(Vector3.UP, d))
	p["pivot_tete"] = Vector3(0, 0.27, 0.09)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.06, 0.02)
	var rt := Vector3(0.062, 0.064, 0.062)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	for k in 3:
		_ellipsoide(t, ct + Vector3(0, rt.y + 0.008 - absf(k - 1) * 0.008, 0.02 - (k - 1) * 0.025), Vector3(0.012, 0.022, 0.016), pal["crete"])
	_ellipsoide(t, ct + Vector3(0, -0.045, 0.05), Vector3(0.012, 0.02, 0.01), pal["crete"])
	t.append([_cone(0.016, 0.035, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ct + Vector3(0, -0.008, rt.z + 0.012)), pal["bec"]])
	_yeux(t, ct, rt, 0.55, 0.15, 0.017, base)
	p["assis"] = Vector3(0, h, 0)
	p["ombre"] = 0.17
	p["haut"] = 0.42
	p["allure"] = "picore"


## Poussin : une petite boule jaune duveteuse, de grands yeux, un petit bec et deux pattes fines ;
## il trottine en se dandinant.
static func _poussin(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.06, -0.005), Vector3(0.055, 0.05, 0.06), base, Basis(), 18, 10)
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.05 * s, 0.065, -0.01), Vector3(0.014, 0.025, 0.035), base.darkened(0.04))
		c.append([_capsule(0.006, 0.03), Transform3D(Basis(), Vector3(0.02 * s, 0.012, 0)), pal["pattes"]])
		_ellipsoide(c, Vector3(0.02 * s, 0.003, 0.012), Vector3(0.008, 0.004, 0.014), pal["pattes"])
	p["pivot_tete"] = Vector3(0, 0.09, 0.025)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.025, 0.01)
	var rt := Vector3(0.045, 0.044, 0.044)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	_ellipsoide(t, ct + Vector3(0, rt.y, -0.005), Vector3(0.008, 0.014, 0.008), base, Basis(Vector3.RIGHT, -0.4))  # petite houppe
	t.append([_cone(0.01, 0.02, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ct + Vector3(0, -0.006, rt.z + 0.006)), pal["bec"]])
	_yeux(t, ct, rt, 0.5, 0.15, 0.013, base)
	p["ombre"] = 0.08
	p["haut"] = 0.15
	p["allure"] = "picore_petit"


## Hérisson : un dôme de piquants doux (petits cônes) sur un corps crème, museau pointu avec une
## truffe noire, petites oreilles rondes ; il trottine.
static func _herisson(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var c: Array = p["corps"]
	var ce := Vector3(0, 0.075, -0.02)
	var re := Vector3(0.1, 0.075, 0.12)
	_ellipsoide(c, ce, re, pal["piquants"])
	_ellipsoide(c, Vector3(0, 0.055, 0.03), Vector3(0.085, 0.05, 0.1), base)
	var n := 0
	for anneau in [[0.95, 1, 0.0], [0.75, 8, 0.5], [0.5, 12, 0.0], [0.25, 14, 0.5], [0.0, 14, 0.0]]:
		var y: float = anneau[0]
		var nb: int = anneau[1]
		for k in nb:
			var a := TAU * (k + float(anneau[2])) / nb + PI
			var d := Vector3(sin(a) * sqrt(1.0 - y * y), y, cos(a) * sqrt(1.0 - y * y))
			if d.z > 0.5:
				continue  # pas de piquants sur le visage
			n += 1
			var pos := ce + d * re * 0.97
			var bas := Basis(Quaternion(Vector3.UP, (d * Vector3(1.0, 1.15, 1.0)).normalized()))
			c.append([_cone(0.022, 0.055, 4), Transform3D(bas, pos + d * 0.015), pal["piquants"] if n % 3 else pal["pointes"]])
	for s in [-1.0, 1.0]:
		for z in [0.05, -0.06]:
			_ellipsoide(c, Vector3(0.05 * s, 0.01, z), Vector3(0.016, 0.012, 0.02), base.darkened(0.12))
	p["pivot_tete"] = Vector3(0, 0.06, 0.09)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.01, 0.02)
	var rt := Vector3(0.062, 0.05, 0.06)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	t.append([_cone(0.034, 0.07, 10), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ct + Vector3(0, -0.012, 0.075)), base])
	_ellipsoide(t, ct + Vector3(0, -0.012, 0.112), Vector3(0.013, 0.011, 0.01), NOIR)
	for s in [-1.0, 1.0]:
		_ellipsoide(t, ct + Vector3(0.045 * s, 0.04, -0.01), Vector3(0.016, 0.016, 0.008), base.darkened(0.08))
	_yeux(t, ct, rt, 0.5, 0.25, 0.017, base)
	p["ombre"] = 0.15
	p["haut"] = 0.2
	p["allure"] = "trottine"


## Écureuil : corps en poire roux, ventre crème, oreilles à pinceaux, très grande queue en panache
## enroulée dans le dos ; il avance par bonds et s'assoit debout pour grignoter.
static func _ecureuil(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.08, -0.01), Vector3(0.065, 0.07, 0.09), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.07, 0.04), Vector3(0.045, 0.055, 0.045), clair)
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.045 * s, 0.045, -0.04), Vector3(0.028, 0.04, 0.05), base)
		_ellipsoide(c, Vector3(0.04 * s, 0.01, 0.0), Vector3(0.017, 0.01, 0.045), base.darkened(0.05))
		_ellipsoide(c, Vector3(0.025 * s, 0.05, 0.08), Vector3(0.012, 0.025, 0.014), base.darkened(0.05))
	p["pivot_tete"] = Vector3(0, 0.12, 0.06)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.035, 0.02)
	var rt := Vector3(0.058, 0.055, 0.058)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	_ellipsoide(t, ct + Vector3(0, -0.02, 0.045), Vector3(0.032, 0.026, 0.022), clair)
	_ellipsoide(t, ct + Vector3(0, -0.006, 0.063), Vector3(0.009, 0.007, 0.006), Color(0.45, 0.28, 0.3))
	_yeux(t, ct, rt, 0.48, 0.15, 0.019, base)
	for s in [-1.0, 1.0]:
		var o := Transform3D(Basis.from_euler(Vector3(-0.1, 0, -0.3 * s)), ct + Vector3(0.035 * s, 0.045, -0.01))
		t.append([_cone(0.02, 0.045, 6), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.6)), Vector3(0, 0.018, 0)), base])
		_ellipsoide(t, o * Vector3(0, 0.045, 0), Vector3(0.007, 0.014, 0.007), base.darkened(0.15))  # pinceau
	p["pivot_queue"] = Vector3(0, 0.06, -0.09)
	# Grande queue en panache : des boules qui montent dans le dos et s'enroulent vers l'arrière.
	var q: Array = p["queue"]
	for i in 15:
		var s := i / 14.0
		var a := s * PI * 1.15
		var pos := Vector3(0, 0.02 + sin(a) * 0.13 + s * 0.06, -0.03 - (1.0 - cos(a)) * 0.05 + s * s * 0.06)
		var r := 0.042 + sin(s * PI) * 0.03
		_ellipsoide(q, pos, Vector3(r * 0.8, r, r), (pal["queue"] as Color).lerp(clair, s * s * 0.35), Basis(), 8, 5)
	p["assis"] = Vector3(0, 0.02, -0.06)
	p["ombre"] = 0.13
	p["haut"] = 0.3
	p["allure"] = "bonds"


## Marmotte (lot 11 ; refaite après les retours iPad : « la marmotte ressemble à un chat ») : une grosse
## poire brun-gris toute basse (le dos plus foncé, le ventre crème), sans cou, la tête large et un peu
## aplatie posée sur le corps, de toutes petites oreilles rondes collées à la tête, de petits yeux, un
## large museau crème et une truffe foncée, deux grandes dents blanches bien visibles, de grosses joues,
## des pattes courtes et foncées, une queue courte et plate au bout foncé ; ni moustaches, ni oreilles
## pointues. Elle trottine en roulant, se dresse debout sur ses pattes arrière, les pattes avant contre
## le ventre, et siffle doucement (Animal).
static func _marmotte(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var fonce: Color = pal["fonce"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.112, -0.035), Vector3(0.118, 0.106, 0.15), base, Basis(), 18, 10)  # la poire
	_ellipsoide(c, Vector3(0, 0.1, -0.1), Vector3(0.124, 0.095, 0.09), base, Basis(), 14, 8)  # le gros derrière
	_ellipsoide(c, Vector3(0, 0.165, -0.05), Vector3(0.088, 0.055, 0.125), pal["dos"])  # le dos plus foncé
	_ellipsoide(c, Vector3(0, 0.1, 0.05), Vector3(0.08, 0.085, 0.07), clair)  # le ventre
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.078 * s, 0.055, -0.09), Vector3(0.045, 0.05, 0.065), base)  # cuisses
		_ellipsoide(c, Vector3(0.068 * s, 0.014, -0.06), Vector3(0.03, 0.014, 0.055), fonce)  # pieds arrière
		_ellipsoide(c, Vector3(0.045 * s, 0.035, 0.095), Vector3(0.022, 0.035, 0.022), fonce)  # pattes avant
		_ellipsoide(c, Vector3(0.045 * s, 0.006, 0.105), Vector3(0.022, 0.008, 0.026), fonce)
	p["pivot_tete"] = Vector3(0, 0.16, 0.1)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.022, 0.035)
	var rt := Vector3(0.074, 0.06, 0.07)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	_ellipsoide(t, ct + Vector3(0, 0.03, -0.01), Vector3(0.06, 0.03, 0.055), pal["dos"])  # le dessus de la tête
	for s in [-1.0, 1.0]:
		_ellipsoide(t, ct + Vector3(0.042 * s, -0.022, 0.035), Vector3(0.036, 0.032, 0.034), clair)  # grosses joues
		# Toutes petites oreilles rondes, collées sur les côtés.
		_ellipsoide(t, ct + Vector3(0.062 * s, 0.03, -0.022), Vector3(0.012, 0.016, 0.016), fonce)
	_ellipsoide(t, ct + Vector3(0, -0.012, 0.06), Vector3(0.042, 0.03, 0.026), clair)  # museau large
	_ellipsoide(t, ct + Vector3(0, 0.004, 0.084), Vector3(0.017, 0.011, 0.009), fonce)  # truffe
	var dent := BoxMesh.new()
	dent.size = Vector3(0.011, 0.024, 0.006)
	for s in [-1.0, 1.0]:
		t.append([dent, Transform3D(Basis(Vector3.RIGHT, -0.15), ct + Vector3(0.0065 * s, -0.045, 0.073)), BLANC])  # deux grandes dents
	_yeux(t, ct, rt, 0.62, 0.32, 0.016, base)
	p["pivot_queue"] = Vector3(0, 0.075, -0.18)
	# Queue courte et plate, le bout foncé.
	_ellipsoide(p["queue"], Vector3(0, 0.004, -0.035), Vector3(0.032, 0.014, 0.05), pal["dos"], Basis(Vector3.RIGHT, -0.25))
	_ellipsoide(p["queue"], Vector3(0, 0.016, -0.08), Vector3(0.028, 0.013, 0.025), fonce, Basis(Vector3.RIGHT, -0.25))
	p["assis"] = Vector3(0, 0.02, -0.09)
	p["ombre"] = 0.17
	p["haut"] = 0.3
	p["allure"] = "trottine"


## Hamster (lot 12, Noisette, la mascotte de la classe) : une boule dorée au ventre blanc, de grosses
## joues blanches, de petites oreilles rondes (intérieur rose), des pattes roses toutes petites et une
## queue minuscule ; il trottine.
static func _hamster(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.085, -0.01), Vector3(0.1, 0.082, 0.11), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.07, 0.04), Vector3(0.075, 0.062, 0.07), clair)
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.05 * s, 0.012, -0.05), Vector3(0.022, 0.012, 0.03), pal["pattes"])  # pattes arrière
		_ellipsoide(c, Vector3(0.04 * s, 0.014, 0.07), Vector3(0.016, 0.014, 0.018), pal["pattes"])  # pattes avant
	_ellipsoide(c, Vector3(0, 0.07, -0.12), Vector3(0.015, 0.015, 0.015), base)  # queue minuscule
	p["pivot_tete"] = Vector3(0, 0.12, 0.08)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.03, 0.03)
	var rt := Vector3(0.078, 0.07, 0.07)
	_ellipsoide(t, ct, rt, base, Basis(), 18, 10)
	for s in [-1.0, 1.0]:
		_ellipsoide(t, ct + Vector3(0.045 * s, -0.025, 0.035), Vector3(0.042, 0.036, 0.036), clair)  # grosses joues
		_ellipsoide(t, ct + Vector3(0.052 * s, 0.062, -0.01), Vector3(0.022, 0.022, 0.009), base)  # oreilles
		_ellipsoide(t, ct + Vector3(0.052 * s, 0.062, -0.002), Vector3(0.013, 0.013, 0.004), pal["interieur"])
	_ellipsoide(t, ct + Vector3(0, -0.004, 0.072), Vector3(0.011, 0.008, 0.007), ROSE_NEZ)
	_yeux(t, ct, rt, 0.42, 0.2, 0.022, base)
	p["assis"] = Vector3(0, 0.02, -0.06)
	p["ombre"] = 0.15
	p["haut"] = 0.24
	p["allure"] = "trottine"


## Chamois (lot 11) : corps souple couleur noisette, longues pattes fines aux sabots foncés, tête crème
## avec deux raies douces sur les joues, petites cornes recourbées en crochet, courte queue ; il trotte
## et broute (geste « renifle »).
static func _chamois(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var clair: Color = pal["clair"]
	var c: Array = p["corps"]
	var h := 0.2
	p["hanches"] = h
	_ellipsoide(c, Vector3(0, 0.29, -0.01), Vector3(0.1, 0.1, 0.19), base, Basis(), 18, 10)
	_ellipsoide(c, Vector3(0, 0.26, 0.11), Vector3(0.075, 0.085, 0.07), clair)  # poitrail
	_ellipsoide(c, Vector3(0, 0.37, -0.02), Vector3(0.03, 0.018, 0.16), (pal["raies"] as Color).lerp(base, 0.5))  # raie du dos
	_pattes_quatre(p, h, 0.026, Vector2(0.06, 0.12), -0.12, base, pal["sabots"])
	_ellipsoide(c, Vector3(0, 0.34, 0.16), Vector3(0.05, 0.08, 0.05), base, Basis(Vector3.RIGHT, -0.5))  # le cou
	p["pivot_tete"] = Vector3(0, 0.42, 0.2)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.03, 0.04)
	var rt := Vector3(0.068, 0.075, 0.08)
	_ellipsoide(t, ct, rt, clair, Basis(), 18, 10)
	_ellipsoide(t, ct + Vector3(0, -0.035, 0.07), Vector3(0.042, 0.035, 0.045), clair)  # museau
	_ellipsoide(t, ct + Vector3(0, -0.03, 0.112), Vector3(0.014, 0.01, 0.008), Color(0.45, 0.34, 0.38))  # nez
	for s in [-1.0, 1.0]:
		_ellipsoide(t, ct + Vector3(0.045 * s, 0.0, 0.03), Vector3(0.012, 0.045, 0.045), (pal["raies"] as Color).lerp(clair, 0.35), Basis(Vector3.RIGHT, 0.5))
		# Oreilles en pointe, sur les côtés.
		var o := Transform3D(Basis.from_euler(Vector3(0.0, 0, -1.1 * s)), ct + Vector3(0.055 * s, 0.05, -0.02))
		t.append([_capsule(0.018, 0.08), o * Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(0, 0.035, 0)), base])
		# Cornes : un petit crochet foncé vers l'arrière.
		var pts: Array[Vector3] = []
		for i in 7:
			var u := i / 6.0
			var a := u * 2.2
			pts.append(ct + Vector3(0.025 * s, 0.06, 0.01) + Vector3(0, sin(a) * 0.05 + u * 0.02, -(1.0 - cos(a)) * 0.03 + u * 0.005))
		t.append([_tube(pts, 0.011, 0.006, 6), Transform3D(), pal["cornes"]])
	_yeux(t, ct, rt, 0.5, 0.2, 0.022, clair)
	p["pivot_queue"] = Vector3(0, 0.33, -0.19)
	_ellipsoide(p["queue"], Vector3(0, -0.02, -0.02), Vector3(0.022, 0.04, 0.02), base.darkened(0.1))
	p["assis"] = Vector3(0, h, 0.1)
	p["ombre"] = 0.22
	p["haut"] = 0.62
	p["allure"] = "trot"


## Mésange bleue (lot 11) : une petite boule au ventre jaune, calotte et ailes bleu ciel, joues blanches,
## bec court et deux pattes fines ; elle sautille et picore.
static func _mesange(p: Dictionary, pal: Dictionary) -> void:
	var base: Color = pal["base"]
	var c: Array = p["corps"]
	_ellipsoide(c, Vector3(0, 0.065, -0.005), Vector3(0.05, 0.05, 0.065), base, Basis(), 18, 10)
	for s in [-1.0, 1.0]:
		_ellipsoide(c, Vector3(0.042 * s, 0.075, -0.02), Vector3(0.016, 0.03, 0.05), pal["ailes"], Basis(Vector3.RIGHT, -0.2))
		c.append([_capsule(0.004, 0.03), Transform3D(Basis(), Vector3(0.018 * s, 0.014, 0.0)), pal["pattes"]])
		_ellipsoide(c, Vector3(0.018 * s, 0.003, 0.01), Vector3(0.006, 0.003, 0.012), pal["pattes"])
	c.append([_cone(0.025, 0.07, 6), Transform3D(Basis(Vector3.RIGHT, -1.25).scaled(Vector3(1, 1, 0.35)), Vector3(0, 0.08, -0.08)), pal["ailes"]])  # queue
	p["pivot_tete"] = Vector3(0, 0.1, 0.03)
	var t: Array = p["tete"]
	var ct := Vector3(0, 0.025, 0.01)
	var rt := Vector3(0.042, 0.04, 0.042)
	_ellipsoide(t, ct, rt, pal["joues"], Basis(), 18, 10)
	_ellipsoide(t, ct + Vector3(0, 0.018, -0.004), Vector3(0.04, 0.026, 0.04), pal["calotte"])  # calotte
	_ellipsoide(t, ct + Vector3(0, -0.03, 0.0), Vector3(0.03, 0.012, 0.03), (pal["calotte"] as Color).darkened(0.25))  # collier
	t.append([_cone(0.008, 0.018, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ct + Vector3(0, -0.004, rt.z + 0.006)), pal["bec"]])
	_yeux(t, ct, rt, 0.55, 0.12, 0.012, pal["joues"])
	p["ombre"] = 0.07
	p["haut"] = 0.15
	p["allure"] = "picore_petit"


# --- Morceaux communs --------------------------------------------------------------------------

## Quatre pattes rondes (capsules) avec un petit pied : avant gauche et arrière droite dans « pattes_a »,
## les deux autres dans « pattes_b » (trot). `ecart` : (demi-écart en x, z des pattes avant).
static func _pattes_quatre(p: Dictionary, h: float, r: float, ecart: Vector2, z_arriere: float, couleur: Color, pied: Color) -> void:
	for patte in [[-1.0, ecart.y, "pattes_a"], [1.0, z_arriere, "pattes_a"], [1.0, ecart.y, "pattes_b"], [-1.0, z_arriere, "pattes_b"]]:
		var x: float = patte[0] * ecart.x
		var z: float = patte[1]
		var l: Array = p[patte[2]]
		l.append([_capsule(r, h + r), Transform3D(Basis(), Vector3(x, (h + r) * 0.5, z)), couleur])
		_ellipsoide(l, Vector3(x, r * 0.55, z + r * 0.35), Vector3(r * 1.1, r * 0.6, r * 1.3), pied)


## Deux grands yeux noirs brillants (deux reflets blancs) et deux joues roses, posés sur la tête
## (ellipsoïde `centre`, `rayons`) ; `ecart` et `haut` : direction des yeux ; `taille` : leur rayon.
static func _yeux(t: Array, centre: Vector3, rayons: Vector3, ecart: float, haut: float, taille: float, peau: Color) -> void:
	for s in [-1.0, 1.0]:
		var d := Vector3(ecart * s, haut, 1.0).normalized()
		var pos := centre + d * rayons * 0.96
		var b := Basis.looking_at(-d, Vector3.UP)
		var pivot := Transform3D(b, pos)
		t.append([_sphere_unite(12, 7), pivot * Transform3D(Basis.from_scale(Vector3(0.82, 1.08, 0.5) * taille), Vector3.ZERO), NOIR])
		t.append([_sphere_unite(6, 4), pivot * Transform3D(Basis.from_scale(Vector3.ONE * taille * 0.36), Vector3(-0.28 * s, 0.4, 0.32) * taille), BLANC])
		t.append([_sphere_unite(5, 3), pivot * Transform3D(Basis.from_scale(Vector3.ONE * taille * 0.17), Vector3(0.25 * s, -0.38, 0.3) * taille), BLANC])
		var dj := Vector3((ecart + 0.28) * s, haut - 0.38, 0.85).normalized()
		var bj := Basis.looking_at(-dj, Vector3.UP)
		t.append([_sphere_unite(8, 4), Transform3D(bj.scaled(Vector3(0.9, 0.55, 0.2) * taille), centre + dj * rayons * 0.975), peau.lerp(JOUES, 0.7)])


static func _ellipsoide(liste: Array, centre: Vector3, rayons: Vector3, couleur: Color, rotation := Basis(), segments := 10, anneaux := 5) -> void:
	liste.append([_sphere_unite(segments, anneaux), Transform3D(rotation * Basis.from_scale(rayons), centre), couleur])


## Une sphère de rayon 1 (partagée par taille de maillage).
static func _sphere_unite(segments: int, anneaux: int) -> SphereMesh:
	segments = maxi(5, int(round(segments * _finesse)))
	anneaux = maxi(3, int(round(anneaux * _finesse)))
	var cle := segments * 100 + anneaux
	if not _spheres.has(cle):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = segments
		s.rings = anneaux
		_spheres[cle] = s
	return _spheres[cle]


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 8
	c.rings = 2
	return c


## Cône pointe en haut, centré (comme CylinderMesh).
static func _cone(r: float, h: float, cotes := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = cotes
	c.rings = 1
	return c


## Tube lisse le long de « points » (rayon r0 au début, r1 à la fin), bouts arrondis.
static func _tube(points: Array, r0: float, r1: float, cotes := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anneaux: Array = []
	var normales: Array = []
	var ref := Vector3.UP
	for i in points.size():
		var t: Vector3 = ((points[mini(i + 1, points.size() - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		if absf(t.dot(ref)) > 0.9:
			ref = Vector3.RIGHT
		var u := t.cross(ref).normalized()
		var v := t.cross(u).normalized()
		var r := lerpf(r0, r1, float(i) / maxf(points.size() - 1, 1))
		var anneau: Array[Vector3] = []
		var ns: Array[Vector3] = []
		for k in cotes:
			var a := TAU * k / cotes
			var d := u * cos(a) + v * sin(a)
			anneau.append((points[i] as Vector3) + d * r)
			ns.append(d)
		anneaux.append(anneau)
		normales.append(ns)
	for i in points.size() - 1:
		for k in cotes:
			var k2 := (k + 1) % cotes
			for paire in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
				st.set_normal(normales[paire[0]][paire[1]])
				st.add_vertex(anneaux[paire[0]][paire[1]])
	for bout in [[0, r0, -1.0], [points.size() - 1, r1, 1.0]]:
		var i: int = bout[0]
		var t: Vector3 = ((points[mini(i + 1, points.size() - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized() * float(bout[2])
		var sommet: Vector3 = (points[i] as Vector3) + t * float(bout[1]) * 0.8
		for k in cotes:
			var k2 := (k + 1) % cotes
			var ordre := [k, k2] if bout[2] > 0.0 else [k2, k]
			st.set_normal(t); st.add_vertex(sommet)
			st.set_normal(normales[i][ordre[0]]); st.add_vertex(anneaux[i][ordre[0]])
			st.set_normal(normales[i][ordre[1]]); st.add_vertex(anneaux[i][ordre[1]])
	return st.commit()


## Un seul maillage (une surface à couleurs de sommets) fait de tous les morceaux [Mesh, Transform3D, Color],
## chacun placé par `avant` puis sa propre transformation.
static func fusion(morceaux: Array, avant := Transform3D()) -> ArrayMesh:
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for m: Array in morceaux:
		var maillage: Mesh = m[0]
		var t: Transform3D = avant * (m[1] as Transform3D)
		var c: Color = m[2]
		var tableaux := maillage.surface_get_arrays(0)
		var v: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
		var base := sommets.size()
		var normale := t.basis.inverse().transposed()
		for k in v.size():
			sommets.append(t * v[k])
			normales.append((normale * n[k]).normalized() if k < n.size() else Vector3.UP)
			couleurs.append(c)
		var ind = tableaux[Mesh.ARRAY_INDEX]
		if ind == null or (ind as PackedInt32Array).is_empty():
			for k in v.size():
				indices.append(base + k)
		else:
			for k: int in ind:
				indices.append(base + k)
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = sommets
	tab[Mesh.ARRAY_NORMAL] = normales
	tab[Mesh.ARRAY_COLOR] = couleurs
	tab[Mesh.ARRAY_INDEX] = indices
	var am := ArrayMesh.new()
	if not sommets.is_empty():
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	return am
