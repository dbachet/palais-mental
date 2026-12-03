class_name Animal
extends Node3D
## Un animal du village (lot 6 de la feuille de route 2), fait par code (ModelesAnimaux) et mené par
## un Promeneur (il se promène, s'arrête pour un geste calme, la regarde quand elle approche, la suit
## un moment après une caresse). AnimauxVillage les crée, les fait avancer et gère les caresses.
##
## Repère : l'origine est au sol (sur l'eau pour les canards), sous le corps ; il regarde vers +Z.
##
## Budget (PLAN §7) : chaque partie qui bouge est un seul maillage à couleurs de sommets (un appel de
## dessin) : corps, tête, queue, et deux paires de pattes (chat, chien, poule) ; 2 à 5 appels de dessin
## de près, sans ombre portée (l'ombre douce est dans un MultiMesh commun à tous les animaux). Plus loin
## que DISTANCE_DETAIL, une seule copie fusionnée immobile le remplace (1 appel) ; au-delà de
## DISTANCE_MAX, rien. Les pattes « marchent » par un cisaillement de leur maillage autour des hanches
## (pas d'os, pas d'animation importée).
##
## Gestes (Promeneur.geste) : « assis », « couche », « renifle », « toilette », « picore »,
## « grignote », « debout », « plonge », et « dort » la nuit (lot 7 : couché, la tête posée et tournée
## sur le côté, souffle lent ; les canards, la tête sous l'aile) ; la tête suit `Promeneur.regard` (elle,
## quand elle approche) ;
## rejouir() : un petit bond de joie (caresse).

## Ce que chaque espèce sait faire, et son caractère.
const ESPECES := {
	"chat": {"nom": "Chat", "action": "Caresser", "son": "ronron", "vitesse": 0.5, "rayon": 0.3,
			"gestes": ["assis", "toilette", "renifle", "couche", "assis"]},
	"chien": {"nom": "Chien", "action": "Caresser", "son": "ouaf", "vitesse": 0.75, "rayon": 0.36,
			"gestes": ["assis", "renifle", "couche", "renifle"]},
	"lapin": {"nom": "Lapin", "action": "Caresser", "son": "caresse", "vitesse": 0.6, "rayon": 0.24,
			"gestes": ["grignote", "renifle", "toilette", "grignote"]},
	"canard": {"nom": "Canard", "action": "Nourrir", "son": "coin", "vitesse": 0.38, "rayon": 0.33, "milieu": "eau",
			"gestes": ["", "plonge", "toilette", "", "picore"]},
	"caneton": {"nom": "Caneton", "action": "Nourrir", "son": "coin", "vitesse": 0.4, "rayon": 0.18, "milieu": "eau",
			"gestes": ["", "picore", "toilette"]},
	"poule": {"nom": "Poule", "action": "Caresser", "son": "piou", "vitesse": 0.45, "rayon": 0.27,
			"gestes": ["picore", "picore", "toilette", "renifle"]},
	"poussin": {"nom": "Poussin", "action": "Caresser", "son": "piou", "vitesse": 0.45, "rayon": 0.15,
			"gestes": ["picore", "picore", ""]},
	"herisson": {"nom": "Hérisson", "action": "Caresser", "son": "caresse", "vitesse": 0.36, "rayon": 0.24,
			"gestes": ["renifle", "renifle", "grignote"]},
	"ecureuil": {"nom": "Écureuil", "action": "Caresser", "son": "caresse", "vitesse": 0.85, "rayon": 0.21,
			"gestes": ["debout", "grignote", "renifle", "debout"]},
	# Lot 11 : les animaux de la montagne.
	"marmotte": {"nom": "Marmotte", "action": "Caresser", "son": "siffle", "vitesse": 0.5, "rayon": 0.24,
			"gestes": ["debout", "grignote", "debout", "renifle"]},
	"chamois": {"nom": "Chamois", "action": "Caresser", "son": "caresse", "vitesse": 0.6, "rayon": 0.36,
			"gestes": ["renifle", "renifle", "couche", ""]},
	"mesange": {"nom": "Mésange", "action": "Saluer", "son": "piou", "vitesse": 0.4, "rayon": 0.14,
			"gestes": ["picore", "picore", "toilette", ""]},
	# Lot 12 : Noisette, la mascotte de l'école (elle ne se promène pas : elle dort, puis dans son panier).
	"hamster": {"nom": "Noisette", "action": "Caresser", "son": "piou", "vitesse": 0.4, "rayon": 0.2,
			"gestes": ["grignote", "renifle", "toilette"]},
}

## Distance (m) à la caméra en dessous de laquelle toutes les parties sont montrées et animées.
const DISTANCE_DETAIL := 16.0
## Au-delà : plus rien (la copie immobile s'arrête là).
const DISTANCE_MAX := 42.0
const DUREE_JOIE := 1.3
## Les modèles ont à peu près la taille réelle de l'animal ; à côté de la fille chibi et vus de la caméra
## du jeu, ils sont agrandis (comme les compagnons, plus mignons et bien lisibles).
const ECHELLE := 1.55

var espece := "chat"
var robe := ""
var promeneur: Promeneur
## Hauteur du sol sous l'animal (m), donnée par AnimauxVillage (la place est un peu plus haute).
var sol := 0.0
## Vrai si animé de près (sinon seule la position suit).
var de_pres := true
## Rayon de l'ombre douce (m), 0 : pas d'ombre (canards).
var ombre := 0.2
## Le dessus de la tête (m, repère de l'animal) : les cœurs partent de là.
var haut := 0.3
var allure := "trot"

var _plan: Dictionary
var _corps: Node3D
var _tete: Node3D
var _queue: Node3D
var _pattes: Array[MeshInstance3D] = []
var _copie: MeshInstance3D
var _parties: Array[GeometryInstance3D] = []
var _temps := 0.0
var _pas := 0.0
var _joie := 0.0
## Fondus des gestes (0 à 1) : nom -> valeur.
var _fondus := {}
var _lacet_tete := 0.0
## La marmotte : a-t-elle déjà sifflé depuis qu'elle s'est dressée ; combien de fois (tests).
var _siffle := false
var sifflements := 0
var _tangage_tete := 0.0

static var _materiau: StandardMaterial3D


func _ready() -> void:
	if _corps == null:
		construire()


## La fiche de l'espèce (ESPECES).
func fiche() -> Dictionary:
	return ESPECES.get(espece, ESPECES["chat"])


func construire() -> void:
	if not ESPECES.has(espece):
		espece = "chat"
	_plan = ModelesAnimaux.plan(espece, robe)
	scale = Vector3.ONE * ECHELLE
	ombre = _plan["ombre"] * ECHELLE
	haut = _plan["haut"] * ECHELLE
	allure = _plan["allure"]
	_corps = Node3D.new()
	_corps.name = "Corps"
	add_child(_corps)
	_ajouter(_corps, ModelesAnimaux.fusion(_plan["corps"]), "Maillage")
	_tete = Node3D.new()
	_tete.name = "Tete"
	_tete.position = _plan["pivot_tete"]
	_corps.add_child(_tete)
	_ajouter(_tete, ModelesAnimaux.fusion(_plan["tete"]), "Maillage")
	if not (_plan["queue"] as Array).is_empty():
		_queue = Node3D.new()
		_queue.name = "Queue"
		_queue.position = _plan["pivot_queue"]
		_corps.add_child(_queue)
		_ajouter(_queue, ModelesAnimaux.fusion(_plan["queue"]), "Maillage")
	# Les pattes restent au sol (enfants de l'animal, pas du corps) : assis, le corps bascule au-dessus.
	for cle in ["pattes_a", "pattes_b"]:
		if not (_plan[cle] as Array).is_empty():
			_pattes.append(_ajouter(self, ModelesAnimaux.fusion(_plan[cle]), "Pattes"))
	# La copie lointaine : tout en un seul maillage, immobile, aux sphères moins fines.
	var simple := ModelesAnimaux.plan_simple(espece, robe)
	var tout: Array = []
	tout.append_array(simple["corps"])
	for m: Array in simple["tete"]:
		tout.append([m[0], Transform3D(Basis(), simple["pivot_tete"]) * (m[1] as Transform3D), m[2]])
	for m: Array in simple["queue"]:
		tout.append([m[0], Transform3D(Basis(), simple["pivot_queue"]) * (m[1] as Transform3D), m[2]])
	tout.append_array(simple["pattes_a"])
	tout.append_array(simple["pattes_b"])
	_copie = MeshInstance3D.new()
	_copie.name = "Loin"
	_copie.mesh = ModelesAnimaux.fusion(tout)
	_copie.material_override = materiau()
	_copie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_copie.visibility_range_begin = DISTANCE_DETAIL
	_copie.visibility_range_end = DISTANCE_MAX
	add_child(_copie)
	for p in _parties:
		p.visibility_range_end = DISTANCE_DETAIL
	poser(0.0)


func _ajouter(parent: Node3D, maillage: Mesh, nom: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = maillage
	mi.material_override = materiau()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_parties.append(mi)
	return mi


## Le matériau commun (couleurs des sommets, un peu de lisière claire comme les compagnons).
static func materiau() -> StandardMaterial3D:
	if _materiau == null:
		_materiau = StandardMaterial3D.new()
		_materiau.vertex_color_use_as_albedo = true
		_materiau.roughness = 0.75
		_materiau.rim_enabled = true
		_materiau.rim = 0.3
		_materiau.rim_tint = 0.6
	return _materiau


## Toutes les instances de maillage (tests et budget).
func instances() -> Array[GeometryInstance3D]:
	var r: Array[GeometryInstance3D] = _parties.duplicate()
	r.append(_copie)
	return r


## Un petit bond de joie (caresse, miettes).
func rejouir() -> void:
	_joie = DUREE_JOIE


func est_joyeux() -> bool:
	return _joie > 0.0


## Le dessus de la tête (monde).
func point_tete() -> Vector3:
	if _tete:
		return _tete.global_transform * Vector3(0, 0.05, 0.03)
	return global_transform * Vector3(0, haut, 0)


## Place l'animal sur son promeneur et anime ses parties (`delta` s).
func suivre_promeneur(delta: float) -> void:
	if promeneur == null:
		return
	transform = Transform3D(Basis(Vector3.UP, promeneur.cap).scaled(Vector3.ONE * ECHELLE), Vector3(promeneur.position.x, sol, promeneur.position.y))
	if de_pres:
		poser(delta)


## Avance l'animation de `delta` s et pose toutes les parties.
func poser(delta: float) -> void:
	if _corps == null:
		return
	_temps += delta
	_joie = maxf(0.0, _joie - delta)
	var v := promeneur.vitesse if promeneur else 0.0
	var etat := promeneur.etat if promeneur else "pause"
	var geste := promeneur.geste if promeneur else ""
	# Les gestes en fondu (0,35 s), et seulement à l'arrêt.
	for nom in ["assis", "couche", "renifle", "toilette", "picore", "grignote", "debout", "plonge", "dort"]:
		var voulu := 1.0 if geste == nom and v < 0.08 else 0.0
		_fondus[nom] = move_toward(float(_fondus.get(nom, 0.0)), voulu, delta / (0.8 if nom == "dort" else 0.35))
	var f := _fondus
	# La marmotte debout siffle doucement (une fois chaque fois qu'elle se dresse, de près).
	if espece == "marmotte":
		if float(f["debout"]) > 0.95 and not _siffle:
			_siffle = true
			sifflements += 1
			var sons := get_node_or_null("/root/Sons")
			if sons and de_pres and is_inside_tree():
				sons.jouer("siffle")
		elif float(f["debout"]) < 0.2:
			_siffle = false
	# Endormi : couché comme « couche » (sauf les canards, qui flottent).
	var dodo := float(f["dort"])
	var couche := maxf(float(f["couche"]), dodo if allure != "nage" else 0.0)
	# Le pas : la phase avance avec la vitesse (une foulée ≈ 0,22 m pour un chat).
	var foulee := {"trot": 0.2, "bonds": 0.26, "picore": 0.12, "picore_petit": 0.07, "trottine": 0.07, "nage": 0.3}.get(allure, 0.2) as float
	_pas += v * delta / foulee * PI
	var marche := clampf(v / 0.25, 0.0, 1.0)
	var corps_y := 0.0
	var corps_tangage := 0.0
	var corps_roulis := 0.0
	var corps_z := 0.0
	# Pattes (chat, chien, poule) : en avant, en arrière ; couché, repliées sous le corps.
	var amplitude := 0.6 if allure == "picore" else 0.55
	for i in _pattes.size():
		_poser_pattes(_pattes[i], (1.0 if i == 0 else -1.0) * sin(_pas) * amplitude * marche, 1.0 - 0.7 * couche)
	match allure:
		"trot":
			corps_y = absf(sin(_pas)) * 0.008 * marche
		"picore":
			corps_y = absf(sin(_pas)) * 0.01 * marche
			corps_roulis = sin(_pas) * 0.06 * marche
		"bonds":
			var bond := maxf(0.0, sin(_pas))
			corps_y = bond * 0.07 * marche
			corps_tangage = -cos(_pas) * 0.18 * marche * float(sin(_pas) > 0.0)
		"trottine", "picore_petit":
			corps_y = absf(sin(_pas)) * 0.012 * marche
			corps_roulis = sin(_pas) * 0.12 * marche
		"nage":
			corps_y = sin(_temps * 1.7 + float(get_instance_id() % 7)) * 0.006
			corps_roulis = sin(_temps * 1.1) * 0.03
	# Respiration douce.
	var souffle := sin(_temps * TAU / lerpf(2.6, 4.2, dodo)) * lerpf(0.006, 0.012, dodo)
	# Assis (bascule vers l'arrière autour de `assis`), couché (le corps descend), debout (écureuil),
	# plonge (canard : la tête sous l'eau, la queue en l'air).
	var bascule := -0.48 * float(f["assis"]) - 1.0 * float(f["debout"]) + 0.75 * float(f["plonge"])
	corps_y -= (_plan["hanches"] as float) * 0.75 * couche
	# Joie : un bond (et, pour le chat et le chien, la queue qui s'agite).
	var u := 1.0 - _joie / DUREE_JOIE if _joie > 0.0 else 0.0
	if _joie > 0.0:
		corps_y += sin(u * PI) * 0.07 * (0.6 if allure == "nage" else 1.0)
		corps_roulis += sin(u * TAU * 2.0) * 0.08
	var pivot: Vector3 = _plan["assis"]
	var b := Basis(Vector3.RIGHT, corps_tangage + bascule) * Basis(Vector3.BACK, corps_roulis)
	var t := Transform3D(Basis(), pivot) * Transform3D(b, Vector3.ZERO) * Transform3D(Basis(), -pivot)
	t.origin += Vector3(0, corps_y + souffle * 0.3, corps_z)
	_corps.transform = t
	_corps.scale = Vector3(1.0 + souffle, 1.0 - souffle * 0.5, 1.0)
	# La tête : vers elle si elle approche, sinon le geste.
	var lacet := 0.0
	var tangage := 0.0
	var roulis := 0.0
	if promeneur and promeneur.regard != Vector2.INF:
		var local := to_local(Vector3(promeneur.regard.x, global_position.y, promeneur.regard.y))
		lacet = clampf(atan2(local.x, local.z), -1.1, 1.1)
		tangage = -0.25  # elle est plus grande : il lève un peu la tête
		roulis = sin(_temps * 0.9) * 0.08  # petite tête penchée, curieuse
	tangage += float(f["renifle"]) * (0.45 + sin(_temps * 14.0) * 0.06)
	lacet += float(f["toilette"]) * 1.0
	tangage += float(f["toilette"]) * (0.5 + sin(_temps * 9.0) * 0.1)
	var picore := pow(maxf(0.0, sin(_temps * 5.0)), 6.0)
	tangage += float(f["picore"]) * (0.3 + picore * 0.7)
	tangage += float(f["grignote"]) * (0.2 + sin(_temps * 16.0) * 0.05)
	tangage += float(f["assis"]) * 0.4  # assis, la tête reste droite malgré la bascule
	tangage += float(f["debout"]) * (0.75 if espece == "marmotte" else 0.9)
	tangage += float(f["plonge"]) * 0.5
	# Endormi : la tête posée, tournée sur le côté (le canard la glisse vers son dos).
	tangage += dodo * (0.25 if allure == "nage" else 0.42)
	lacet += dodo * (1.25 if allure == "nage" else 0.55)
	roulis += dodo * 0.25
	if _joie > 0.0:
		roulis += sin(u * TAU) * 0.3
	_lacet_tete = lerp_angle(_lacet_tete, lacet, 1.0 - exp(-6.0 * delta)) if delta > 0.0 else lacet
	_tangage_tete = lerpf(_tangage_tete, tangage, 1.0 - exp(-8.0 * delta)) if delta > 0.0 else tangage
	_tete.rotation = Vector3(_tangage_tete, _lacet_tete, roulis)
	# La queue : le chien remue quand il la voit (et de joie), le chat la balance lentement.
	if _queue:
		var vif := etat in ["regarde", "suit"] or _joie > 0.0
		match espece:
			"chien":
				_queue.rotation = Vector3(-0.2, sin(_temps * (14.0 if vif else 4.0)) * (0.55 if vif else 0.2), 0.0)
			"chat":
				_queue.rotation = Vector3(0.1 * couche * 8.0 - 0.1, sin(_temps * (3.0 if vif else 1.3)) * 0.35, sin(_temps * 0.7) * 0.1)
			"ecureuil":
				_queue.rotation = Vector3(sin(_temps * 2.2) * 0.06 - float(f["debout"]) * -0.6, sin(_temps * 1.5) * 0.12, 0.0)
			_:
				_queue.rotation = Vector3(0.0, sin(_temps * 2.0) * 0.2, 0.0)


## Pose un maillage de pattes : cisaillé autour de la hauteur des hanches (`k` > 0 avance les pieds),
## et écrasé de `sy` vers le sol (couché).
func _poser_pattes(mi: MeshInstance3D, k: float, sy: float) -> void:
	var h: float = _plan["hanches"]
	var cisaille := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, -k), Vector3(0, 0, 1)), Vector3.ZERO)
	mi.transform = Transform3D(Basis.from_scale(Vector3(1, sy, 1)), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, h, 0)) \
			* cisaille * Transform3D(Basis(), Vector3(0, -h, 0))
