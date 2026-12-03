class_name Monstre
extends Node3D
## Un petit monstre gentil de la nuit (lot 7 de la feuille de route 2), fait par code (ModelesMonstres)
## et mené par un Promeneur (comme les animaux) : il se promène dans son coin, s'arrête pour un geste
## (petits bonds, une pirouette, regarder les étoiles, se balancer), et quand elle approche il la
## regarde et lui fait coucou de la main. MonstresNuit le crée, le fait avancer et gère les jeux :
## « Dire bonjour » (danser()), « Jouer à cache-cache » (cacher() derrière un buisson ou un arbre, d'où
## il sort la tête de temps en temps), « Trouvé ! » (trouve()).
##
## Repère : l'origine au sol sous le corps ; il regarde vers +Z.
## Budget (PLAN §7) : trois maillages à couleurs de sommets (corps, un bras de chaque côté), soit 3 appels
## de dessin, sans ombre portée ; une lueur pastel par émission (lueur_pastel.gdshader), pas de lumière.
## La flaque de lumière sous lui est dans un MultiMesh commun (MonstresNuit).

const SHADER := preload("res://scripts/nuit/lueur_pastel.gdshader")
const DUREE_DANSE := 1.8
const DUREE_APPARITION := 0.6
## Au-delà de cette distance à la caméra (m), il n'est plus dessiné.
const DISTANCE_MAX := 40.0
## Lueur la nuit (émission de sa propre couleur).
const LUEUR := 0.5

var espece := "fantome"
var couleur := ""
var promeneur: Promeneur
## Hauteur du sol sous lui (m), donnée par MonstresNuit.
var sol := 0.0
var haut := 0.6
var rayon := 0.28
var allure := "bonds"
var teinte := Color.WHITE
## Apparition (0 : invisible, 1 : là) et sens (+1 il arrive, -1 il s'en va).
var apparition := 0.0
var _sens := 0.0
var _attente_apparition := 0.0
## Il a déjà dit bonjour cette nuit (le bouton propose alors de jouer).
var salue := false
## Cache-cache : il court se cacher (ou il est caché) ; temps passé caché ; côté d'où il sort la tête.
var cache := false
var temps_cache := 0.0
var cote_coucou := 1.0
## Nombre de danses (tests).
var danses := 0

var _plan: Dictionary
var _corps: Node3D
var _bras: Array[Node3D] = []
var _parties: Array[GeometryInstance3D] = []
var _temps := 0.0
var _danse := 0.0
var _coucou := 0.0
var _salut := 0.0

static var _materiau: ShaderMaterial


func _ready() -> void:
	if _corps == null:
		construire()


func construire() -> void:
	if not espece in ModelesMonstres.ESPECES:
		espece = "fantome"
	if not couleur in ModelesMonstres.couleurs(espece):
		couleur = ModelesMonstres.couleurs(espece)[0]
	_plan = ModelesMonstres.plan(espece, couleur)
	haut = _plan["haut"]
	rayon = _plan["rayon"]
	allure = _plan["allure"]
	teinte = _plan["lueur"]
	_corps = Node3D.new()
	_corps.name = "Corps"
	add_child(_corps)
	_ajouter(_corps, ModelesAnimaux.fusion(_plan["corps"]), "Maillage")
	for cote in ["g", "d"]:
		var pivot := Node3D.new()
		pivot.name = "Bras_" + cote
		pivot.position = _plan["pivot_bras_" + cote]
		_corps.add_child(pivot)
		_ajouter(pivot, ModelesAnimaux.fusion(_plan["bras_" + cote]), "Maillage")
		_bras.append(pivot)
	poser(0.0)


func _ajouter(parent: Node3D, maillage: Mesh, nom: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = maillage
	mi.material_override = materiau()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DISTANCE_MAX
	parent.add_child(mi)
	_parties.append(mi)


## Le matériau commun : couleurs des sommets et lueur pastel douce.
static func materiau() -> ShaderMaterial:
	if _materiau == null:
		_materiau = ShaderMaterial.new()
		_materiau.shader = SHADER
		_materiau.set_shader_parameter("lueur", LUEUR)
		_materiau.set_shader_parameter("lisiere", 0.45)
	return _materiau


## Toutes les instances de maillage (tests et budget).
func instances() -> Array[GeometryInstance3D]:
	return _parties


## Arrive en grandissant (après `attente` s), avec un petit rebond.
func apparaitre(attente := 0.0) -> void:
	_attente_apparition = attente
	_sens = 1.0


## S'en va (le matin) : un dernier coucou, puis il rapetisse jusqu'à disparaître.
func disparaitre(attente := 0.0) -> void:
	_attente_apparition = attente
	_sens = -1.0
	_salut = 1.2
	cache = false


func est_la() -> bool:
	return apparition > 0.5 and _sens >= 0.0


## Une petite danse de joie : trois bonds, une pirouette, les bras en l'air.
func danser() -> void:
	_danse = DUREE_DANSE
	danses += 1


func est_joyeux() -> bool:
	return _danse > 0.0


## Avance de `delta` s : apparition, cache-cache, pose du corps.
func avancer(delta: float) -> void:
	_temps += delta
	_danse = maxf(0.0, _danse - delta)
	_salut = maxf(0.0, _salut - delta)
	if _sens != 0.0:
		if _attente_apparition > 0.0:
			_attente_apparition -= delta
		elif _salut <= 0.0 or _sens > 0.0:
			apparition = clampf(apparition + _sens * delta / DUREE_APPARITION, 0.0, 1.0)
			if apparition <= 0.0 or apparition >= 1.0:
				_sens = 0.0
	if cache:
		temps_cache += delta
	visible = apparition > 0.001
	transform = Transform3D(Basis(Vector3.UP, promeneur.cap if promeneur else 0.0), Vector3(promeneur.position.x, sol, promeneur.position.y) if promeneur else position)
	poser(delta)


## Vrai quand il est arrivé à sa cachette (il ne bouge plus, il sort la tête de temps en temps).
func dans_sa_cachette() -> bool:
	return cache and promeneur != null and promeneur.etat != "va"


## Pose toutes les parties (`delta` s).
func poser(delta: float) -> void:
	if _corps == null:
		return
	var t := _temps
	var v := promeneur.vitesse if promeneur else 0.0
	var etat := promeneur.etat if promeneur else "pause"
	var geste := promeneur.geste if promeneur and v < 0.1 else ""
	var marche := clampf(v / 0.4, 0.0, 1.0)
	var y := float(_plan["altitude"])
	var tangage := marche * 0.12
	var roulis := 0.0
	var lacet := 0.0
	var dx := 0.0
	var ecrase := 0.0
	match allure:
		"flotte":
			y += sin(t * 2.1) * 0.035 + marche * 0.03
			roulis = sin(t * 1.3) * 0.06
		"bonds":
			var periode := 0.32 if marche > 0.3 else 0.55
			var b := absf(sin(t * PI / periode))
			y += b * (0.07 if marche > 0.3 else 0.025)
			ecrase = (1.0 - b) * (0.08 if marche > 0.3 else 0.03)
		"dandine":
			roulis = sin(t * (7.0 if marche > 0.3 else 2.0)) * (0.14 * marche + 0.04)
			y += absf(sin(t * 7.0)) * 0.025 * marche
	# Gestes à l'arrêt.
	match geste:
		"sautille":
			var b2 := absf(sin(t * PI / 0.38))
			y += b2 * 0.06
			ecrase += (1.0 - b2) * 0.05
		"tourne":
			lacet = fmod(t * 2.4, TAU)
		"regarde_ciel":
			tangage -= 0.32
			roulis += sin(t * 0.8) * 0.1
		"balance":
			roulis += sin(t * 2.6) * 0.16
	# Bras : au repos, ils se balancent ; quand elle est là, la main droite fait coucou.
	# (les bras pendent sous l'épaule : un angle positif lève le bras droit, négatif le gauche)
	var bras_g := -0.35 + sin(t * 2.0) * 0.12 + marche * sin(t * 9.0) * 0.35
	var bras_d := 0.35 + sin(t * 2.0) * 0.12 + marche * sin(t * 9.0) * 0.35
	var coucou := etat in ["regarde", "suit"] and not cache
	_coucou = move_toward(_coucou, 1.0 if coucou or _salut > 0.0 else 0.0, delta / 0.3)
	bras_d = lerpf(bras_d, 2.75 + sin(t * 10.0) * 0.4, _coucou)
	if coucou:
		roulis += sin(t * 1.4) * 0.1  # tête penchée, curieux
	# Caché : il se tasse derrière sa cachette et sort la tête d'un côté, toutes les 3 s environ.
	if dans_sa_cachette():
		var cycle := fmod(temps_cache + 1.0, 3.2) / 3.2
		var sortie := smoothstep(0.35, 0.5, cycle) * (1.0 - smoothstep(0.75, 0.9, cycle))
		if cycle < 0.05:
			cote_coucou = 1.0 if fmod(floor((temps_cache + 1.0) / 3.2), 2.0) == 0.0 else -1.0
		dx = cote_coucou * 0.24 * sortie
		roulis -= cote_coucou * 0.35 * sortie
		y -= 0.06 * (1.0 - sortie)
		ecrase += 0.08 * (1.0 - sortie)  # tout tassé derrière sa cachette
		bras_d = lerpf(bras_d, 2.75 + sin(t * 10.0) * 0.4, sortie)
	# Danse : trois bonds, une pirouette, les deux bras en l'air.
	if _danse > 0.0:
		var u := 1.0 - _danse / DUREE_DANSE
		y += absf(sin(u * PI * 3.0)) * 0.16
		lacet += ease(u, -2.0) * TAU
		ecrase += (1.0 - absf(sin(u * PI * 3.0))) * 0.07
		bras_g = -2.7 + sin(t * 12.0) * 0.35
		bras_d = 2.7 + sin(t * 12.0 + 1.0) * 0.35
		roulis += sin(u * TAU * 2.0) * 0.12
	# Apparition : il grandit avec un petit rebond.
	var a := apparition
	var s := maxf(a * a * (3.0 - 2.0 * a) * (1.0 + 0.18 * sin(a * PI)), 0.001)
	_corps.position = Vector3(dx, y, 0.0)
	_corps.rotation = Vector3(tangage, lacet, roulis)
	_corps.scale = Vector3(1.0 + ecrase * 0.6, 1.0 - ecrase, 1.0 + ecrase * 0.6) * s
	_bras[0].rotation = Vector3(0, 0, bras_g)
	_bras[1].rotation = Vector3(0, 0, bras_d)
