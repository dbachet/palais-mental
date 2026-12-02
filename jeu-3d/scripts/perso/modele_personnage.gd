class_name ModelePersonnage
extends Node3D
## Le modèle visuel de la joueuse (le nœud « Modele » de Joueuse).
##
## Deux modes :
## 1. Par défaut, une fille chibi temporaire en formes simples (grosse tête, petit corps,
##    couleurs pastel), animée par code : balancement de marche et respiration au repos.
## 2. `charger_glb(chemin)` : un personnage Quaternius importé (GLB). On joue ses animations
##    de repos, marche et course (noms réglables dans `noms_animations`) et on applique l'effet
##    chibi en agrandissant l'os de la tête. Code prêt mais pas encore essayé sur un vrai asset.
##
## Interface utilisée par Joueuse : `definir_vitesse(vitesse_m_s: float)`.
## Le modèle regarde vers +Z local.

## Nom de l'os de la tête dans le squelette du GLB.
@export var nom_os_tete := "Head"
## Agrandissement de la tête (effet chibi).
@export var echelle_tete := 1.35
## Nom cherché pour chaque état. La recherche accepte le nom exact, puis sans tenir compte
## des majuscules, puis un nom qui le contient (« walk » trouve « Walk_Loop »).
@export var noms_animations := {"repos": "idle", "marche": "walk", "course": "run"}
## Rotation ajoutée au GLB si son avant n'est pas +Z (en degrés).
@export var correction_lacet_deg := 0.0
## Vitesses (m/s) qui séparent repos, marche et course.
@export var seuil_marche := 0.2
@export var seuil_course := 4.0
## Vitesses auxquelles les animations du GLB ont été faites (pour régler leur rythme).
@export var vitesse_nominale_marche := 3.0
@export var vitesse_nominale_course := 5.0

const PEAU := Color(1.0, 0.87, 0.78)
const CHEVEUX := Color(0.66, 0.45, 0.36)
const ROBE := Color(1.0, 0.71, 0.8)
const COL := Color(1.0, 0.97, 0.9)
const CHAUSSURES := Color(0.72, 0.62, 0.92)
const NOEUD := Color(0.55, 0.82, 0.92)
const YEUX := Color(0.22, 0.17, 0.25)
const JOUES := Color(1.0, 0.62, 0.68)

var _vitesse := 0.0
var _etat := "repos"
var _phase := 0.0
var _amplitude := 0.0
var _temps := 0.0
# Mode chibi en formes simples
var _chibi: Node3D
var _corps: Node3D
var _tete: Node3D
var _jambes: Array[Node3D] = []
var _bras: Array[Node3D] = []
# Mode GLB
var _instance_glb: Node3D
var _lecteur: AnimationPlayer
var _squelette: Skeleton3D
var _index_os_tete := -1


func _ready() -> void:
	if _instance_glb == null and _chibi == null:
		_construire_chibi()


## Reçoit la vitesse horizontale de la joueuse (m/s) et choisit l'état.
func definir_vitesse(vitesse: float) -> void:
	_vitesse = vitesse
	var etat := "repos"
	if vitesse >= seuil_course:
		etat = "course"
	elif vitesse >= seuil_marche:
		etat = "marche"
	if _lecteur:
		_jouer_glb(etat)
	_etat = etat


func etat() -> String:
	return _etat


# ---------------------------------------------------------------------------
# Mode GLB (Quaternius)
# ---------------------------------------------------------------------------

## Charge un personnage GLB importé. Renvoie faux (avec un avertissement) en cas de problème ;
## le chibi temporaire reste alors affiché.
func charger_glb(chemin: String) -> bool:
	if not ResourceLoader.exists(chemin):
		push_warning("Modèle introuvable : %s" % chemin)
		return false
	var scene := load(chemin) as PackedScene
	if scene == null:
		push_warning("Ce fichier n'est pas une scène importée : %s" % chemin)
		return false
	var instance := scene.instantiate() as Node3D
	if instance == null:
		push_warning("La racine du modèle n'est pas un Node3D : %s" % chemin)
		return false
	if _instance_glb:
		_instance_glb.queue_free()
	if _chibi:
		_chibi.queue_free()
		_chibi = null
	_instance_glb = instance
	_instance_glb.rotation.y = deg_to_rad(correction_lacet_deg)
	add_child(_instance_glb)
	_lecteur = _chercher(_instance_glb, "AnimationPlayer") as AnimationPlayer
	_squelette = _chercher(_instance_glb, "Skeleton3D") as Skeleton3D
	if _lecteur == null:
		push_warning("Pas d'AnimationPlayer dans %s : le personnage restera immobile." % chemin)
	else:
		for etat_anim: String in noms_animations:
			var nom := trouver_animation(noms_animations[etat_anim])
			if nom == "":
				push_warning("Animation « %s » (%s) absente de %s." % [noms_animations[etat_anim], etat_anim, chemin])
			else:
				_lecteur.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
		# L'animation réécrit la pose à chaque image : on réapplique la tête juste après.
		_lecteur.mixer_applied.connect(_appliquer_echelle_tete)
		_jouer_glb("repos")
	appliquer_chibi()
	return true


## Effet chibi sur le squelette : agrandit l'os de la tête (sans erreur s'il manque).
func appliquer_chibi() -> void:
	_index_os_tete = -1
	if _squelette == null:
		push_warning("Pas de Skeleton3D : effet chibi impossible.")
		return
	_index_os_tete = _squelette.find_bone(nom_os_tete)
	if _index_os_tete == -1:
		push_warning("Os « %s » introuvable : effet chibi ignoré. Os disponibles : %s" % [
				nom_os_tete, ", ".join(_noms_os())])
		return
	_appliquer_echelle_tete()


## Nom réel de l'animation correspondant à `voulu` dans le lecteur, ou "" si aucune.
func trouver_animation(voulu: String) -> String:
	if _lecteur == null:
		return ""
	var liste := _lecteur.get_animation_list()
	if voulu in liste:
		return voulu
	for nom in liste:
		if nom.to_lower() == voulu.to_lower():
			return nom
	for nom in liste:
		if nom.to_lower().contains(voulu.to_lower()):
			return nom
	return ""


func _jouer_glb(etat_anim: String) -> void:
	var nom := trouver_animation(noms_animations.get(etat_anim, ""))
	if nom == "":
		return
	if _lecteur.current_animation != nom:
		_lecteur.play(nom, 0.2)
	match etat_anim:
		"marche":
			_lecteur.speed_scale = clampf(_vitesse / vitesse_nominale_marche, 0.5, 1.5)
		"course":
			_lecteur.speed_scale = clampf(_vitesse / vitesse_nominale_course, 0.7, 1.4)
		_:
			_lecteur.speed_scale = 1.0


func _appliquer_echelle_tete() -> void:
	if _squelette and _index_os_tete != -1:
		_squelette.set_bone_pose_scale(_index_os_tete, Vector3.ONE * echelle_tete)


func _noms_os() -> PackedStringArray:
	var noms := PackedStringArray()
	for i in _squelette.get_bone_count():
		noms.append(_squelette.get_bone_name(i))
	return noms


func _chercher(racine: Node, classe: String) -> Node:
	if racine.is_class(classe):
		return racine
	for enfant in racine.get_children():
		var trouve := _chercher(enfant, classe)
		if trouve:
			return trouve
	return null


# ---------------------------------------------------------------------------
# Chibi temporaire en formes simples
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _chibi == null:
		return
	_temps += delta
	var amplitude_voulue := 0.0
	if _etat == "marche":
		amplitude_voulue = 0.55
	elif _etat == "course":
		amplitude_voulue = 0.85
	_amplitude = lerpf(_amplitude, amplitude_voulue, 1.0 - exp(-10.0 * delta))
	# Le rythme des pas suit la vitesse.
	_phase = wrapf(_phase + delta * (4.0 + _vitesse * 2.2), 0.0, TAU)
	var balancement := sin(_phase) * _amplitude
	_jambes[0].rotation.x = balancement
	_jambes[1].rotation.x = -balancement
	_bras[0].rotation.x = -balancement * 0.9
	_bras[1].rotation.x = balancement * 0.9
	var respiration := sin(_temps * 2.2) * 0.012 * (1.0 - _amplitude)
	_corps.position.y = absf(sin(_phase)) * 0.05 * _amplitude + respiration
	_corps.rotation.x = 0.12 * _amplitude
	_tete.rotation.z = sin(_temps * 1.3) * 0.04 * (1.0 - _amplitude)


func _construire_chibi() -> void:
	_chibi = Node3D.new()
	_chibi.name = "Chibi"
	add_child(_chibi)
	_corps = Node3D.new()
	_corps.name = "Corps"
	_chibi.add_child(_corps)
	var peau := _matiere(PEAU)
	# Jambes (pivot à la hanche) et chaussures
	for cote in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.085 * cote, 0.36, 0.0)
		_corps.add_child(pivot)
		_forme(pivot, _capsule(0.06, 0.34), peau, Vector3(0, -0.15, 0))
		_forme(pivot, _sphere(0.075), _matiere(CHAUSSURES), Vector3(0, -0.31, 0.025), Vector3(1.0, 0.7, 1.35))
		_jambes.append(pivot)
	# Robe évasée et col
	var robe := CylinderMesh.new()
	robe.top_radius = 0.13
	robe.bottom_radius = 0.26
	robe.height = 0.4
	robe.radial_segments = 16
	robe.rings = 1
	_forme(_corps, robe, _matiere(ROBE), Vector3(0, 0.52, 0))
	_forme(_corps, _sphere(0.12), _matiere(COL), Vector3(0, 0.72, 0), Vector3(1.0, 0.45, 1.0))
	# Bras (pivot à l'épaule)
	for cote in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.17 * cote, 0.68, 0.0)
		pivot.rotation.z = 0.25 * cote
		_corps.add_child(pivot)
		_forme(pivot, _capsule(0.045, 0.28), peau, Vector3(0, -0.12, 0))
		_bras.append(pivot)
	# Tête
	_tete = Node3D.new()
	_tete.name = "Tete"
	_tete.position = Vector3(0, 1.0, 0)
	_corps.add_child(_tete)
	_forme(_tete, _sphere(0.3), peau, Vector3.ZERO)
	var cheveux := _matiere(CHEVEUX)
	_forme(_tete, _sphere(0.315), cheveux, Vector3(0, 0.06, -0.07))
	_forme(_tete, _sphere(0.2), cheveux, Vector3(0, 0.17, 0.1), Vector3(1.35, 0.55, 1.0))
	for cote in [-1.0, 1.0]:
		_forme(_tete, _sphere(0.11), cheveux, Vector3(0.29 * cote, -0.04, -0.06), Vector3(0.9, 1.25, 0.9))
		_forme(_tete, _sphere(0.05), _matiere(YEUX), Vector3(0.1 * cote, -0.01, 0.265), Vector3(0.85, 1.15, 0.5))
		_forme(_tete, _sphere(0.045), _matiere(JOUES), Vector3(0.17 * cote, -0.09, 0.235), Vector3(1.0, 0.6, 0.4))
		_forme(_tete, _sphere(0.07), _matiere(NOEUD), Vector3(0.09 * cote, 0.3, -0.02), Vector3(1.2, 0.8, 0.6))
	_forme(_tete, _sphere(0.035), _matiere(NOEUD), Vector3(0, 0.3, -0.02))


func _forme(parent: Node3D, maillage: Mesh, matiere: Material, position_locale: Vector3,
		echelle := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = maillage
	instance.material_override = matiere
	instance.position = position_locale
	instance.scale = echelle
	parent.add_child(instance)
	return instance


func _matiere(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = 0.9
	return matiere


func _sphere(rayon: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = rayon
	sphere.height = rayon * 2.0
	sphere.radial_segments = 20
	sphere.rings = 10
	return sphere


func _capsule(rayon: float, hauteur: float) -> CapsuleMesh:
	var capsule := CapsuleMesh.new()
	capsule.radius = rayon
	capsule.height = hauteur
	capsule.radial_segments = 12
	capsule.rings = 4
	return capsule
