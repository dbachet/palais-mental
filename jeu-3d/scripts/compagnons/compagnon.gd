class_name Compagnon
extends Node3D
## Un compagnon fantaisie (lot 4 de la feuille de route 2) : un petit esprit kawaii entièrement fait
## par code, repris du prototype validé par Damien (prototypes/compagnon/, que le jeu n'utilise pas).
##
## Cinq espèces : « fee » (fée-boule), « lapin » (lapin-nuage), « dragon » (mini-dragon pastel), et
## deux de plus dans le même style : « licorne » (chat-licorne) et « mouton » (mouton-nuage). Chacune a
## quelques couleurs (COULEURS). Corps rond pastel, grands yeux noirs à reflets blancs, joues roses,
## petite bouche, ailes translucides qui battent, ombre douce au sol, traînée d'étincelles.
##
## Repère : l'origine du nœud est le point au sol ; le corps flotte à `altitude` m au-dessus.
## Il regarde vers +Z local (comme la joueuse).
##
## Budget (PLAN §7) : toutes les pièces fixes du corps sont fusionnées en un seul maillage à couleurs
## de sommets (un appel de dessin) ; ce qui bouge à part (antenne ou oreilles, queue, une aile de
## chaque côté) a son propre maillage ; plus l'ombre et les étincelles : 6 ou 7 appels de dessin,
## 2 000 à 6 000 triangles, sans ombre portée.
##
## Animation (par le code) : poser(t) place tout à l'instant t (s) : flottement ou petits bonds,
## battement d'ailes, balancement des oreilles et de la queue. `vitesse` (m/s, donnée par
## SuiteCompagnons) penche le corps en avant et accélère les ailes ; rejouir() : un bond et une
## pirouette (bonne réponse) ; apparaitre() et disparaitre() : grandir ou rapetisser doucement.

const ETOILE := "res://assets/kenney/particle-pack/star_06.png"
const ESPECES: PackedStringArray = ["fee", "lapin", "dragon", "mouton", "licorne"]

## Les couleurs de chaque espèce : identifiant, nom, et les teintes qui changent (le reste vient de
## BASES). La première est celle de l'aperçu.
const COULEURS := {
	"fee": [
		{"id": "rose", "nom": "Rose", "corps": Color(1.0, 0.80, 0.86)},
		{"id": "lilas", "nom": "Lilas", "corps": Color(0.84, 0.78, 1.0), "aile": Color(1.0, 0.70, 0.86)},
		{"id": "menthe", "nom": "Menthe", "corps": Color(0.74, 0.95, 0.86), "aile": Color(0.66, 0.82, 1.0)},
		{"id": "peche", "nom": "Pêche", "corps": Color(1.0, 0.84, 0.70), "aile": Color(1.0, 0.72, 0.80)},
	],
	"lapin": [
		{"id": "blanc", "nom": "Blanc", "corps": Color(0.95, 0.97, 1.0)},
		{"id": "rose", "nom": "Rose", "corps": Color(1.0, 0.86, 0.92), "nuage": Color(1.0, 0.95, 0.82)},
		{"id": "ciel", "nom": "Bleu ciel", "corps": Color(0.80, 0.90, 1.0), "nuage": Color(1.0, 0.86, 0.94)},
		{"id": "citron", "nom": "Citron", "corps": Color(1.0, 0.96, 0.72), "nuage": Color(0.80, 0.94, 0.86)},
	],
	"dragon": [
		{"id": "menthe", "nom": "Menthe", "corps": Color(0.68, 0.93, 0.80)},
		{"id": "lilas", "nom": "Lilas", "corps": Color(0.80, 0.74, 1.0), "aile": Color(1.0, 0.78, 0.88)},
		{"id": "ciel", "nom": "Bleu ciel", "corps": Color(0.70, 0.86, 1.0), "aile": Color(0.86, 0.80, 1.0)},
		{"id": "rose", "nom": "Rose", "corps": Color(1.0, 0.76, 0.84), "aile": Color(0.80, 0.90, 1.0)},
	],
	"mouton": [
		{"id": "creme", "nom": "Crème", "corps": Color(1.0, 0.95, 0.86), "laine": Color(1.0, 0.99, 0.96)},
		{"id": "rose", "nom": "Rose", "corps": Color(1.0, 0.88, 0.90), "laine": Color(1.0, 0.82, 0.90)},
		{"id": "lavande", "nom": "Lavande", "corps": Color(0.94, 0.90, 1.0), "laine": Color(0.86, 0.80, 1.0)},
		{"id": "nuage", "nom": "Bleu nuage", "corps": Color(0.92, 0.96, 1.0), "laine": Color(0.78, 0.89, 1.0)},
	],
	"licorne": [
		{"id": "blanc", "nom": "Blanc", "corps": Color(0.99, 0.97, 1.0)},
		{"id": "lilas", "nom": "Lilas", "corps": Color(0.88, 0.82, 1.0)},
		{"id": "rose", "nom": "Rose", "corps": Color(1.0, 0.84, 0.90)},
		{"id": "menthe", "nom": "Menthe", "corps": Color(0.80, 0.96, 0.90)},
	],
}

## Les teintes de départ de chaque espèce (une couleur de COULEURS en remplace certaines).
const BASES := {
	"fee": {"corps": Color(1.0, 0.80, 0.86), "aile": Color(0.72, 0.62, 1.0), "bord": Color(1.0, 0.96, 1.0),
			"accent": Color(1.0, 0.85, 0.35), "joues": Color(1.0, 0.55, 0.66)},
	"lapin": {"corps": Color(0.95, 0.97, 1.0), "aile": Color(0.70, 0.88, 1.0), "bord": Color(1.0, 1.0, 1.0),
			"accent": Color(1.0, 0.72, 0.82), "joues": Color(1.0, 0.58, 0.70), "nuage": Color(0.78, 0.89, 1.0)},
	"dragon": {"corps": Color(0.68, 0.93, 0.80), "aile": Color(0.82, 0.74, 1.0), "bord": Color(0.93, 0.86, 1.0),
			"accent": Color(1.0, 0.93, 0.74), "joues": Color(1.0, 0.60, 0.66), "ventre": Color(1.0, 0.95, 0.80)},
	"mouton": {"corps": Color(1.0, 0.95, 0.86), "aile": Color(0.80, 0.88, 1.0), "bord": Color(1.0, 1.0, 1.0),
			"accent": Color(1.0, 0.86, 0.62), "joues": Color(1.0, 0.60, 0.68), "laine": Color(1.0, 0.99, 0.96)},
	"licorne": {"corps": Color(0.99, 0.97, 1.0), "aile": Color(1.0, 0.76, 0.90), "bord": Color(1.0, 0.97, 0.88),
			"accent": Color(1.0, 0.84, 0.40), "joues": Color(1.0, 0.58, 0.70)},
}

## Les mèches arc-en-ciel du chat-licorne.
const ARC_EN_CIEL: Array[Color] = [Color(1.0, 0.70, 0.80), Color(1.0, 0.86, 0.62), Color(0.76, 0.94, 0.78),
		Color(0.72, 0.84, 1.0), Color(0.86, 0.74, 1.0)]

## Espèce et couleur (identifiants de COULEURS).
var espece := "fee"
var couleur := ""
## Hauteur du centre du corps au-dessus du sol (m).
var altitude := 0.72
## Rayon du corps (m) : à peu près la moitié de la tête de la fille chibi.
var rayon := 0.1
## Décalage de phase (s) pour que plusieurs compagnons ne battent pas ensemble.
var phase := 0.0
var anime := true
var etincelles := true
## Vitesse de déplacement (m/s) : penche le corps et accélère les ailes.
var vitesse := 0.0
## Au-dessus de l'eau (lot 5, la mare) : le lapin et le mouton ne font plus de petits bonds, ils
## flottent doucement comme une bouée (passage en fondu, sans à-coup).
var sur_l_eau := false
var _eau := 0.0

var _temps := 0.0
var _corps: Node3D  # tout ce qui flotte
var _ombre: MeshInstance3D
var _ailes: Array[Node3D] = []  # pivots d'ailes (signe dans la méta « cote »)
var _antenne: Node3D
var _queue: Node3D
var _particules: CPUParticles3D
var _vitesse_lissee := 0.0
## Bond de joie (rejouir()) : temps restant (s) et attente avant de commencer.
var _joie := 0.0
var _joie_attente := -1.0
## Apparition (0 : invisible, 1 : là) et sens (+1 grandit, -1 rapetisse, 0 stable).
var apparition := 1.0
var _sens_apparition := 0.0

## Les morceaux de chaque maillage fusionné : [Mesh, Transform3D, Color].
var _morceaux_corps: Array = []
var _morceaux_antenne: Array = []
var _morceaux_queue: Array = []

const DUREE_JOIE := 0.9
const DUREE_APPARITION := 0.35

static var _materiau_corps: ShaderMaterial
## Lot 7 (la nuit) : la lueur pastel des compagnons, dehors la nuit (0 de jour et dans les maisons).
static var lueur := 0.0
static var _materiau_aile: StandardMaterial3D
static var _materiau_ombre: StandardMaterial3D
static var _etoile_alpha: ImageTexture


func _ready() -> void:
	if _corps == null:
		construire()


## La palette d'une espèce dans une couleur (couleur inconnue : la première).
static func palette(e: String, c: String) -> Dictionary:
	var pal: Dictionary = BASES.get(e, BASES["fee"]).duplicate()
	for v: Dictionary in COULEURS.get(e, []):
		if v["id"] == c:
			for cle: String in v:
				if cle != "id" and cle != "nom":
					pal[cle] = v[cle]
	return pal


## Les identifiants des couleurs d'une espèce.
static func couleurs_de(e: String) -> PackedStringArray:
	var ids: PackedStringArray = []
	for v: Dictionary in COULEURS.get(e, []):
		ids.append(v["id"])
	return ids


static func nom_couleur(e: String, c: String) -> String:
	for v: Dictionary in COULEURS.get(e, []):
		if v["id"] == c:
			return v["nom"]
	return ""


## La teinte principale d'une couleur (ronds de l'atelier).
static func teinte(e: String, c: String) -> Color:
	var pal := palette(e, c)
	return pal.get("laine", pal["corps"]) if e == "mouton" else pal["corps"]


func construire() -> void:
	if not espece in ESPECES:
		espece = "fee"
	if not couleur in couleurs_de(espece):
		couleur = couleurs_de(espece)[0]
	var pal := palette(espece, couleur)
	_corps = Node3D.new()
	_corps.name = "Corps"
	add_child(_corps)
	var R := rayon
	# Corps : une boule un peu aplatie
	_morceau(_morceaux_corps, _sphere(R, 24, 12), Transform3D(Basis.from_scale(Vector3(1.0, 0.93, 0.97)), Vector3.ZERO), pal["corps"])
	_visage(pal)
	match espece:
		"lapin":
			_lapin(pal)
		"dragon":
			_dragon(pal)
		"mouton":
			_mouton(pal)
		"licorne":
			_licorne(pal)
		_:
			_fee(pal)
	_corps.add_child(_fusion(_morceaux_corps, "Maillage"))
	if _antenne and not _morceaux_antenne.is_empty():
		_antenne.add_child(_fusion(_morceaux_antenne, "Maillage"))
	if _queue and not _morceaux_queue.is_empty():
		_queue.add_child(_fusion(_morceaux_queue, "Maillage"))
	_ombre_douce()
	if etincelles:
		_traine(pal)
	poser(0.0)


# --- Visage -----------------------------------------------------------------------------

func _sur_corps(direction: Vector3, enfoncement := 0.985) -> Vector3:
	var d := direction.normalized()
	return Vector3(d.x * rayon, d.y * rayon * 0.93, d.z * rayon * 0.97) * enfoncement


func _vers(direction: Vector3) -> Basis:
	# local +Z selon la direction (Basis.looking_at oriente -Z vers la cible)
	return Basis.looking_at(-direction.normalized(), Vector3.UP)


func _visage(pal: Dictionary) -> void:
	var R := rayon
	var noir := Color(0.13, 0.09, 0.16)
	for cote in [-1.0, 1.0]:
		var dir := Vector3(0.36 * cote, 0.06, 0.93)
		var pivot := Transform3D(_vers(dir), _sur_corps(dir, 0.955))
		_morceau(_morceaux_corps, _sphere(R * 0.205, 12, 7), pivot * Transform3D(Basis.from_scale(Vector3(0.95, 1.28, 0.5)), Vector3.ZERO), noir)
		_morceau(_morceaux_corps, _sphere(R * 0.072, 8, 5), pivot * Transform3D(Basis(), Vector3(-R * 0.055, R * 0.09, R * 0.085)), Color.WHITE)
		_morceau(_morceaux_corps, _sphere(R * 0.036, 6, 4), pivot * Transform3D(Basis(), Vector3(R * 0.06, -R * 0.085, R * 0.08)), Color.WHITE)
		# Joue rose (disque aplati, mêlé à la couleur du corps : opaque, dans le même maillage)
		var dj := Vector3(0.62 * cote, -0.16, 0.77)
		_morceau(_morceaux_corps, _sphere(R * 0.16, 12, 6), Transform3D(_vers(dj).scaled(Vector3(1.0, 0.62, 0.22)), _sur_corps(dj, 0.975)),
				(pal["corps"] as Color).lerp(pal["joues"], 0.75))
	# Petite bouche en sourire (un « u »)
	var points: Array[Vector3] = []
	for i in 9:
		var a := lerpf(deg_to_rad(205), deg_to_rad(335), i / 8.0)
		var p := Vector3(cos(a) * 0.15, -0.17 + sin(a) * 0.09 + 0.09, 1.0)
		points.append(_sur_corps(p, 1.003))
	_morceau(_morceaux_corps, _tube(points, R * 0.022), Transform3D(), Color(0.45, 0.18, 0.26))


# --- Espèces -----------------------------------------------------------------------------

func _fee(pal: Dictionary) -> void:
	var R := rayon
	# Antenne courbe terminée par une étoile dorée
	_antenne = _pivot("Antenne", _sur_corps(Vector3(0, 1, 0.1), 0.96))
	var pts: Array[Vector3] = []
	for i in 7:
		var s := i / 6.0
		pts.append(Vector3(0, s * R * 0.75, sin(s * PI * 0.8) * R * 0.28 - s * R * 0.05))
	_morceau(_morceaux_antenne, _tube(pts, R * 0.035), Transform3D(), (pal["corps"] as Color).darkened(0.08))
	_morceau(_morceaux_antenne, _etoile(R * 0.36, R * 0.16, R * 0.12),
			Transform3D(Basis(Vector3.BACK, deg_to_rad(8)), pts[-1] + Vector3(0, R * 0.22, 0)), pal["accent"])
	# Ailes de fée : une grande en haut, une petite en bas, de chaque côté (une aile par côté)
	_ailes_paire(pal, [[Vector3(0.40, 0.25, -0.80), R * 1.45, R * 0.62, 38.0, "fee", 1.0],
			[Vector3(0.40, -0.05, -0.82), R * 0.95, R * 0.42, -22.0, "fee", 0.9]])


func _lapin(pal: Dictionary) -> void:
	var R := rayon
	_antenne = _pivot("Oreilles", _sur_corps(Vector3(0, 1, -0.05), 0.9))  # les oreilles se balancent
	for cote in [-1.0, 1.0]:
		var oreille := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-8), 0, deg_to_rad(-cote * 16))), Vector3(cote * R * 0.36, 0, 0))
		_morceau(_morceaux_antenne, _capsule(R * 0.27, R * 1.35), oreille * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3(0, R * 0.55, 0)), pal["corps"])
		_morceau(_morceaux_antenne, _capsule(R * 0.15, R * 0.95), oreille * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.35)), Vector3(0, R * 0.6, R * 0.09)), pal["accent"])
	# Petite étoile-barrette à la base d'une oreille
	_morceau(_morceaux_corps, _etoile(R * 0.2, R * 0.09, R * 0.08),
			Transform3D(Basis(Vector3.BACK, deg_to_rad(-15)), _sur_corps(Vector3(0.45, 0.85, 0.35), 1.02)), Color(1.0, 0.85, 0.35))
	# Nuage sous le corps
	for d in [Vector3(0, -0.78, 0.15), Vector3(0.55, -0.7, 0.1), Vector3(-0.55, -0.7, 0.1),
			Vector3(0.3, -0.75, -0.5), Vector3(-0.3, -0.75, -0.5), Vector3(0.85, -0.45, -0.1), Vector3(-0.85, -0.45, -0.1)]:
		_morceau(_morceaux_corps, _sphere(R * (0.42 if absf(d.x) < 0.7 else 0.32), 12, 6), Transform3D(Basis(), d * R), pal["nuage"])
	# Queue pompon
	_morceau(_morceaux_corps, _sphere(R * 0.24, 10, 5), Transform3D(Basis(), _sur_corps(Vector3(0, -0.2, -1), 1.05)), pal["corps"])
	_ailes_paire(pal, [[Vector3(0.42, 0.15, -0.85), R * 0.95, R * 0.55, 28.0, "rond", 1.0]])


func _dragon(pal: Dictionary) -> void:
	var R := rayon
	var creme: Color = pal["ventre"]
	# Ventre crème (sous la bouche)
	var dv := Vector3(0, -0.75, 0.66)
	_morceau(_morceaux_corps, _sphere(R * 0.45, 14, 7), Transform3D(_vers(dv).scaled(Vector3(1.0, 0.7, 0.3)), _sur_corps(dv, 0.9)), creme)
	# Deux petites cornes (elles bougent un peu, comme une antenne)
	_antenne = _pivot("Cornes", Vector3.ZERO)
	for cote in [-1.0, 1.0]:
		var d := Vector3(0.45 * cote, 0.85, 0.05)
		_morceau(_morceaux_antenne, _cone(R * 0.17, R * 0.55),
				Transform3D(Basis.from_euler(Vector3(deg_to_rad(-12), 0, deg_to_rad(-cote * 26))), _sur_corps(d, 1.05)), creme)
	# Une crête
	var crete := (pal["corps"] as Color).darkened(0.12).lerp(Color(0.55, 0.85, 0.9), 0.3)
	for i in 4:
		var a := deg_to_rad(70 - i * 30)
		var d := Vector3(0, sin(a), -cos(a))
		_morceau(_morceaux_corps, _cone(R * (0.2 - i * 0.025), R * (0.42 - i * 0.05)),
				Transform3D(Basis(Vector3(1, 0, 0), -(PI * 0.5 - a)).scaled(Vector3(0.45, 1.0, 1.0)), _sur_corps(d, 1.06)), crete)
	# Queue courbée terminée par une pointe
	_queue = _pivot("Queue", _sur_corps(Vector3(0, -0.55, -0.85), 0.9))
	var pts: Array[Vector3] = []
	for i in 8:
		var s := i / 7.0
		pts.append(Vector3(sin(s * PI) * R * 0.25, -s * R * 0.25 + s * s * R * 0.55, -s * R * 1.0))
	_morceau(_morceaux_queue, _tube(pts, R * 0.11, R * 0.05), Transform3D(), pal["corps"])
	_morceau(_morceaux_queue, _cone(R * 0.12, R * 0.22), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-60)), pts[-1]), crete)
	# Ailes de chauve-souris pastel
	_ailes_paire(pal, [[Vector3(0.45, 0.30, -0.78), R * 1.35, R * 0.75, 30.0, "dragon", 1.0]])


## Mouton-nuage : une toison de petites boules autour du crâne et du dos, deux petites oreilles
## pendantes, deux cornes roulées dorées, quatre petits pieds qui pendent. Il flotte sur sa laine,
## sans ailes (il fait de petits bonds).
func _mouton(pal: Dictionary) -> void:
	var R := rayon
	var laine: Color = pal["laine"]
	var n := 0
	for anneau in [[0.95, 6, 0.0], [0.62, 9, 0.35], [0.22, 10, 0.0], [-0.2, 9, 0.35], [-0.55, 7, 0.0]]:
		var y: float = anneau[0]
		for k in int(anneau[1]):
			var a: float = TAU * (k + float(anneau[2])) / float(anneau[1])
			var d := Vector3(sin(a) * sqrt(maxf(0.0, 1.0 - y * y)), y, cos(a) * sqrt(maxf(0.0, 1.0 - y * y)))
			# Le visage reste dégagé (devant, entre les yeux et le menton).
			if d.z > 0.4 and y < 0.62 and y > -0.8:
				continue
			n += 1
			var r := R * (0.3 + 0.05 * float(n % 3))
			_morceau(_morceaux_corps, _sphere(r, 7, 4), Transform3D(Basis(), _sur_corps(d, 1.0)), laine)
	# Petite houppette sur le front
	for d in [Vector3(-0.22, 0.8, 0.55), Vector3(0.2, 0.82, 0.55), Vector3(0.0, 0.92, 0.42)]:
		_morceau(_morceaux_corps, _sphere(R * 0.26, 8, 4), Transform3D(Basis(), _sur_corps(d, 1.03)), laine)
	# Cornes roulées dorées (de petits anneaux sur les côtés)
	for cote in [-1.0, 1.0]:
		var d := Vector3(0.86 * cote, 0.42, 0.1)
		var tore := TorusMesh.new()
		tore.inner_radius = R * 0.1
		tore.outer_radius = R * 0.27
		tore.rings = 14
		tore.ring_segments = 6
		_morceau(_morceaux_corps, tore, Transform3D(Basis(Vector3.BACK, PI * 0.5).rotated(Vector3.UP, cote * 0.3), _sur_corps(d, 1.08)), pal["accent"])
	# Petits pieds qui pendent (sombres et doux)
	var sabot := (pal["corps"] as Color).darkened(0.45).lerp(Color(0.55, 0.42, 0.5), 0.5)
	for p in [Vector3(0.38, -0.88, 0.32), Vector3(-0.38, -0.88, 0.32), Vector3(0.36, -0.88, -0.36), Vector3(-0.36, -0.88, -0.36)]:
		_morceau(_morceaux_corps, _capsule(R * 0.12, R * 0.5), Transform3D(Basis(), p * R), sabot)
	# Oreilles pendantes, qui se balancent
	_antenne = _pivot("Oreilles", _sur_corps(Vector3(0, 0.55, 0.15), 0.85))
	for cote in [-1.0, 1.0]:
		var oreille := Transform3D(Basis.from_euler(Vector3(0, 0, cote * deg_to_rad(70))), Vector3(cote * R * 0.62, 0, 0))
		_morceau(_morceaux_antenne, _capsule(R * 0.17, R * 0.7), oreille * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), Vector3(0, -R * 0.2, 0)), pal["corps"])
		_morceau(_morceaux_antenne, _capsule(R * 0.09, R * 0.45), oreille * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.4)), Vector3(0, -R * 0.2, R * 0.05)), pal["joues"].lerp(Color.WHITE, 0.3))


## Chat-licorne : oreilles de chat, corne dorée torsadée, crinière arc-en-ciel, longue queue à
## pompon arc-en-ciel, petites ailes rondes.
func _licorne(pal: Dictionary) -> void:
	var R := rayon
	_antenne = _pivot("Oreilles", _sur_corps(Vector3(0, 1, 0.05), 0.92))
	for cote in [-1.0, 1.0]:
		var base := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-6), 0, deg_to_rad(-cote * 30))), Vector3(cote * R * 0.5, -R * 0.08, 0))
		_morceau(_morceaux_antenne, _cone(R * 0.3, R * 0.5, 4), base * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3(0, R * 0.2, 0)), pal["corps"])
		_morceau(_morceaux_antenne, _cone(R * 0.17, R * 0.32, 4), base * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.4)), Vector3(0, R * 0.16, R * 0.07)), pal["joues"].lerp(Color.WHITE, 0.35))
	# Corne torsadée (un cône et une spirale de petites boules)
	var corne := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(18)), Vector3(0, R * 0.12, R * 0.22))
	_morceau(_morceaux_antenne, _cone(R * 0.13, R * 0.62, 10), corne * Transform3D(Basis(), Vector3(0, R * 0.31, 0)), pal["accent"])
	for i in 5:
		var s := i / 5.0
		var a := s * TAU * 1.6
		var r := R * 0.12 * (1.0 - s)
		_morceau(_morceaux_antenne, _sphere(R * 0.045 * (1.0 - s * 0.5), 6, 4), corne * Transform3D(Basis(), Vector3(cos(a) * r, R * (0.05 + s * 0.5), sin(a) * r)), (pal["accent"] as Color).lightened(0.35))
	# Crinière : des petites boules arc-en-ciel du front à la nuque
	for i in 6:
		var a := deg_to_rad(80 - i * 24)
		var d := Vector3(0.0, sin(a), -cos(a) * 1.0 + 0.15)
		_morceau(_morceaux_corps, _sphere(R * 0.2, 10, 5), Transform3D(Basis(), _sur_corps(d, 1.05)), ARC_EN_CIEL[i % ARC_EN_CIEL.size()])
	# Queue de chat qui ondule, et son pompon
	_queue = _pivot("Queue", _sur_corps(Vector3(0, -0.45, -0.9), 0.92))
	var pts: Array[Vector3] = []
	for i in 9:
		var s := i / 8.0
		pts.append(Vector3(sin(s * PI * 1.2) * R * 0.3, s * R * 0.9 - sin(s * PI) * R * 0.25, -s * R * 0.8))
	_morceau(_morceaux_queue, _tube(pts, R * 0.08, R * 0.07), Transform3D(), pal["corps"])
	for k in 3:
		_morceau(_morceaux_queue, _sphere(R * 0.14, 8, 5), Transform3D(Basis(), pts[-1] + Vector3((k - 1) * R * 0.09, R * 0.06 * float(k % 2), 0)), ARC_EN_CIEL[k + 1])
	_ailes_paire(pal, [[Vector3(0.42, 0.2, -0.85), R * 1.0, R * 0.55, 30.0, "rond", 1.0]])


# --- Ailes ------------------------------------------------------------------------------

## Une aile de chaque côté, attachée au dos. `ailes` : [[direction, longueur, largeur, élévation,
## forme, opacité], …] : plusieurs ailes d'un même côté forment un seul maillage (un pivot par côté,
## à l'attache de la première).
func _ailes_paire(pal: Dictionary, ailes: Array) -> void:
	for cote in [-1.0, 1.0]:
		var d0: Vector3 = ailes[0][0]
		var attache := _sur_corps(Vector3(d0.x * cote, d0.y, d0.z), 0.9)
		var pivot := _pivot("Aile", attache)
		pivot.set_meta("cote", cote)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for a: Array in ailes:
			var d: Vector3 = a[0]
			var decalage := _sur_corps(Vector3(d.x * cote, d.y, d.z), 0.9) - attache
			_maillage_aile(st, decalage, a[1], a[2], a[3], a[4], cote, pal, a[5])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _mat_aile()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		_ailes.append(pivot)


func _maillage_aile(st: SurfaceTool, decalage: Vector3, L: float, W: float, elevation: float, forme: String, cote: float,
		pal: Dictionary, opacite: float) -> void:
	var n := 28
	var a := L * 0.5
	var bord: Array[Vector2] = []
	for i in n:
		var t := TAU * i / n
		var rapport := (1.0 + cos(t)) * 0.5  # 0 à l'attache, 1 au bout
		var y := sin(t) * W * (0.45 + 0.55 * rapport)
		var x := a + a * cos(t)
		if forme == "dragon" and sin(t) < -0.05:
			# bord inférieur festonné (trois pointes)
			var f := absf(sin(t * 3.0 + 0.4))
			y *= 0.35 + 0.65 * f
		if forme == "rond":
			y = sin(t) * W * (0.75 + 0.25 * rapport)
		bord.append(Vector2(x, y))
	var centre := Vector2(a * 0.95, 0.0)
	var rot := deg_to_rad(elevation)
	var c_centre := Color(pal["aile"], 0.35 * opacite)
	var c_bord := Color((pal["bord"] as Color).lerp(pal["aile"], 0.25), 0.95 * opacite)
	var c_milieu := Color(pal["aile"], 0.62 * opacite)
	var vers3 := func(p: Vector2) -> Vector3:
		var q := p.rotated(rot)
		return decalage + Vector3(q.x * cote, q.y, 0.0)
	for i in n:
		var p0: Vector2 = bord[i]
		var p1: Vector2 = bord[(i + 1) % n]
		var m0 := centre.lerp(p0, 0.72)
		var m1 := centre.lerp(p1, 0.72)
		st.set_color(c_centre); st.add_vertex(vers3.call(centre))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m0))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m1))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m0))
		st.set_color(c_bord); st.add_vertex(vers3.call(p0))
		st.set_color(c_bord); st.add_vertex(vers3.call(p1))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m0))
		st.set_color(c_bord); st.add_vertex(vers3.call(p1))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m1))


# --- Ombre et étincelles ---------------------------------------------------------------

func _ombre_douce() -> void:
	if _materiau_ombre == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.35, 0.2, 0.3, 0.42))
		g.set_color(1, Color(0.35, 0.2, 0.3, 0.0))
		g.add_point(0.55, Color(0.35, 0.2, 0.3, 0.22))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_materiau_ombre = StandardMaterial3D.new()
		_materiau_ombre.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materiau_ombre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materiau_ombre.albedo_texture = tex
		_materiau_ombre.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var plan := PlaneMesh.new()
	plan.size = Vector2(rayon * 3.2, rayon * 3.2)
	_ombre = MeshInstance3D.new()
	_ombre.name = "Ombre"
	_ombre.mesh = plan
	_ombre.material_override = _materiau_ombre
	_ombre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ombre.position.y = 0.012
	add_child(_ombre)


func _traine(pal: Dictionary) -> void:
	var p := CPUParticles3D.new()
	p.name = "Etincelles"
	p.amount = 18
	p.lifetime = 1.1
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = rayon * 0.7
	p.direction = Vector3(0, -1, -0.4)
	p.spread = 50.0
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.09
	p.gravity = Vector3(0, -0.12, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.4))
	courbe.add_point(Vector2(0.2, 1.0))
	courbe.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = courbe
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	g.set_color(1, Color(pal["aile"], 0.0))
	g.add_point(0.5, Color((pal["accent"] as Color).lerp(Color(1, 0.75, 0.9), 0.4), 0.9))
	p.color_ramp = g
	var quad := QuadMesh.new()
	quad.size = Vector2(rayon * 0.7, rayon * 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _texture_etoile()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = m
	p.mesh = quad
	_corps.add_child(p)
	_particules = p


## L'étoile du Particle Pack est blanche sur fond noir, sans transparence : on en fait une étoile
## blanche dont l'opacité suit la luminosité (visible aussi sur les fonds clairs). Calculée une fois.
static func _texture_etoile() -> ImageTexture:
	if _etoile_alpha == null:
		var im: Image = (load(ETOILE) as Texture2D).get_image()
		im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(64, 64, Image.INTERPOLATE_BILINEAR)
		for y in im.get_height():
			for x in im.get_width():
				var l := im.get_pixel(x, y).get_luminance()
				im.set_pixel(x, y, Color(1, 1, 1, clampf(l * 1.3, 0.0, 1.0)))
		im.generate_mipmaps()
		_etoile_alpha = ImageTexture.create_from_image(im)
	return _etoile_alpha


# --- Animation --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if anime:
		avancer(delta)


## Avance l'animation de `delta` secondes (appelé par _process, ou par les tests).
func avancer(delta: float) -> void:
	_temps += delta
	_vitesse_lissee = lerpf(_vitesse_lissee, vitesse, 1.0 - exp(-5.0 * delta))
	_eau = move_toward(_eau, 1.0 if sur_l_eau else 0.0, delta / 0.6)
	if _joie_attente >= 0.0:
		_joie_attente -= delta
		if _joie_attente < 0.0:
			_joie = DUREE_JOIE
	elif _joie > 0.0:
		_joie = maxf(0.0, _joie - delta)
	if _sens_apparition != 0.0:
		apparition = clampf(apparition + _sens_apparition * delta / DUREE_APPARITION, 0.0, 1.0)
		if apparition <= 0.0 or apparition >= 1.0:
			_sens_apparition = 0.0
	poser(_temps)


## Un petit bond de joie avec une pirouette, après `attente` secondes.
func rejouir(attente := 0.0) -> void:
	_joie_attente = maxf(0.0, attente)


func est_joyeux() -> bool:
	return _joie > 0.0 or _joie_attente >= 0.0


## Grandit doucement depuis rien (apparition après un retour près d'elle).
func apparaitre() -> void:
	apparition = 0.0
	_sens_apparition = 1.0


## Rapetisse doucement jusqu'à disparaître.
func disparaitre() -> void:
	_sens_apparition = -1.0


func en_transition() -> bool:
	return _sens_apparition != 0.0


## Pose à l'instant t (s) : flottement (ou bonds), battement d'ailes, balancement des oreilles
## et de la queue, élan vers l'avant, joie et apparition.
func poser(t: float) -> void:
	if _corps == null:
		return
	t += phase
	var v := clampf(_vitesse_lissee, 0.0, 4.0)
	var flottement := sin(t * TAU / 1.6)
	var hauteur := altitude + flottement * rayon * 0.28
	if espece == "lapin" or espece == "mouton":
		# Petits bonds sur place (plus rapides quand il avance)
		var periode := 0.62 if espece == "lapin" else 0.9
		var bond := absf(sin(t * PI / periode))
		var sautille := altitude - rayon * 0.15 + bond * rayon * (0.55 if espece == "lapin" else 0.35)
		# Au-dessus de l'eau : une bouée qui monte et descend lentement.
		var bouee := altitude + sin(t * TAU / 2.2) * rayon * 0.22
		hauteur = lerpf(sautille, bouee, smoothstep(0.0, 1.0, _eau))
	var u := 0.0
	if _joie > 0.0:
		u = 1.0 - _joie / DUREE_JOIE
		hauteur += sin(u * PI) * rayon * 2.2
	_corps.position = Vector3(0.0, hauteur, 0.0)
	var penche := v * deg_to_rad(6.0)
	_corps.rotation = Vector3(cos(t * TAU / 1.6) * deg_to_rad(3) + penche, 0.0,
			sin(t * TAU / 3.2) * deg_to_rad(5 + 4 * _eau))
	if _joie > 0.0:
		_corps.rotation.y = ease(u, -2.0) * TAU
	var s := apparition * apparition * (3.0 - 2.0 * apparition)
	var gonfle := 1.0 + (sin(u * PI * 2.0) * 0.08 if _joie > 0.0 else 0.0)
	_corps.scale = Vector3.ONE * maxf(s, 0.001) * gonfle
	var frequence := 2.5 + v * 0.8 + (2.0 if _joie > 0.0 else 0.0)
	if espece == "dragon":
		frequence *= 0.8
	var battement := sin(t * TAU * frequence)
	for pivot in _ailes:
		var cote: float = pivot.get_meta("cote")
		var angle := deg_to_rad(28.0 + battement * 32.0)
		pivot.rotation = Vector3(0, cote * angle, cote * deg_to_rad(battement * 6.0))
	if _antenne:
		_antenne.rotation.x = -cos(t * TAU / 1.6) * deg_to_rad(9) - penche * 0.6
	if _queue:
		_queue.rotation.y = sin(t * TAU / 1.4) * deg_to_rad(22)
	if _ombre:
		var o := (1.0 - (hauteur - altitude) / maxf(altitude, 0.1) * 0.5) * s
		_ombre.scale = Vector3(maxf(o, 0.001), 1, maxf(o, 0.001))
	if _particules:
		_particules.emitting = s > 0.5


# --- Fusion des morceaux ---------------------------------------------------------------

func _pivot(nom: String, position_pivot: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = nom
	p.position = position_pivot
	_corps.add_child(p)
	return p


func _morceau(liste: Array, maillage: Mesh, transformation: Transform3D, teinte_morceau: Color) -> void:
	liste.append([maillage, transformation, teinte_morceau])


## Un seul maillage (une surface à couleurs de sommets) fait de tous les `morceaux`.
func _fusion(morceaux: Array, nom: String) -> MeshInstance3D:
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for m: Array in morceaux:
		var maillage: Mesh = m[0]
		var t: Transform3D = m[1]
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
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = am
	mi.material_override = _mat_corps()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Le matériau du corps : couleurs des sommets, lisière claire (comme un StandardMaterial3D, rugosité
## 0,7) ; la nuit (lot 7), une lueur pastel douce (lueur_pastel.gdshader, regler_lueur()).
static func _mat_corps() -> ShaderMaterial:
	if _materiau_corps == null:
		_materiau_corps = ShaderMaterial.new()
		_materiau_corps.shader = preload("res://scripts/nuit/lueur_pastel.gdshader")
		_materiau_corps.set_shader_parameter("lisiere", 0.35)
		_materiau_corps.set_shader_parameter("lueur", lueur)
	return _materiau_corps


## Lot 7 : la lueur de tous les compagnons (0 : de jour ; environ 0,3 : dehors la nuit).
static func regler_lueur(v: float) -> void:
	if v == lueur and _materiau_corps != null:
		return
	lueur = v
	_mat_corps().set_shader_parameter("lueur", v)


static func _mat_aile() -> StandardMaterial3D:
	if _materiau_aile == null:
		_materiau_aile = StandardMaterial3D.new()
		_materiau_aile.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materiau_aile.vertex_color_use_as_albedo = true
		_materiau_aile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materiau_aile.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiau_aile.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _materiau_aile


# --- Petites briques de maillage --------------------------------------------------------

func _sphere(r: float, segments: int, anneaux: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = anneaux
	return s


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	return c


## Cône pointe en haut, centré (comme CylinderMesh).
func _cone(r: float, h: float, cotes := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = cotes
	c.rings = 1
	return c


## Tube lisse le long de « points » (rayon r0 au début, r1 à la fin), extrémités arrondies.
func _tube(points: Array[Vector3], r0: float, r1 := -1.0) -> ArrayMesh:
	if r1 < 0.0:
		r1 = r0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cotes := 8
	var anneaux: Array = []
	var normales: Array = []
	var ref := Vector3.UP
	for i in points.size():
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if absf(t.dot(ref)) > 0.9:
			ref = Vector3.RIGHT
		var u := t.cross(ref).normalized()
		var v := t.cross(u).normalized()
		var r := lerpf(r0, r1, float(i) / (points.size() - 1))
		var anneau: Array[Vector3] = []
		var ns: Array[Vector3] = []
		for k in cotes:
			var a := TAU * k / cotes
			var d := u * cos(a) + v * sin(a)
			anneau.append(points[i] + d * r)
			ns.append(d)
		anneaux.append(anneau)
		normales.append(ns)
	for i in points.size() - 1:
		for k in cotes:
			var k2 := (k + 1) % cotes
			for pair in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
				st.set_normal(normales[pair[0]][pair[1]])
				st.add_vertex(anneaux[pair[0]][pair[1]])
	# bouts arrondis : de petites calottes (éventails)
	for bout in [[0, r0, -1.0], [points.size() - 1, r1, 1.0]]:
		var i: int = bout[0]
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized() * bout[2]
		var sommet: Vector3 = points[i] + t * float(bout[1]) * 0.8
		for k in cotes:
			var k2 := (k + 1) % cotes
			st.set_normal(t); st.add_vertex(sommet)
			st.set_normal(normales[i][k]); st.add_vertex(anneaux[i][k])
			st.set_normal(normales[i][k2]); st.add_vertex(anneaux[i][k2])
	return st.commit()


## Étoile à cinq branches, épaisse, dans le plan XY (face vers +Z).
func _etoile(r_ext: float, r_int: float, epaisseur: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for i in 10:
		var a := PI * 0.5 + PI * i / 5.0
		var r := r_ext if i % 2 == 0 else r_int
		pts.append(Vector2(cos(a), sin(a)) * r)
	var e := epaisseur * 0.5
	for i in 10:
		var p0 := pts[i]
		var p1 := pts[(i + 1) % 10]
		st.set_normal(Vector3(0, 0, 1)); st.add_vertex(Vector3(0, 0, e * 1.6))
		st.set_normal(Vector3(p0.x, p0.y, r_ext * 0.8).normalized()); st.add_vertex(Vector3(p0.x, p0.y, e * 0.4))
		st.set_normal(Vector3(p1.x, p1.y, r_ext * 0.8).normalized()); st.add_vertex(Vector3(p1.x, p1.y, e * 0.4))
		st.set_normal(Vector3(0, 0, -1)); st.add_vertex(Vector3(0, 0, -e * 1.6))
		st.set_normal(Vector3(p1.x, p1.y, -r_ext * 0.8).normalized()); st.add_vertex(Vector3(p1.x, p1.y, -e * 0.4))
		st.set_normal(Vector3(p0.x, p0.y, -r_ext * 0.8).normalized()); st.add_vertex(Vector3(p0.x, p0.y, -e * 0.4))
		var n := Vector3(p1.y - p0.y, p0.x - p1.x, 0).normalized()
		for q in [Vector3(p0.x, p0.y, e * 0.4), Vector3(p0.x, p0.y, -e * 0.4), Vector3(p1.x, p1.y, -e * 0.4),
				Vector3(p0.x, p0.y, e * 0.4), Vector3(p1.x, p1.y, -e * 0.4), Vector3(p1.x, p1.y, e * 0.4)]:
			st.set_normal(n); st.add_vertex(q)
	return st.commit()
