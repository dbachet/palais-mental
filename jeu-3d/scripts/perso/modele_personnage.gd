class_name ModelePersonnage
extends Node3D
## Le modèle visuel de la joueuse (le nœud « Modele » de Joueuse).
##
## Deux modes :
## 1. Par défaut, la fille chibi Quaternius animée (PersonnageQuaternius : corps, tenue,
##    cheveux et animations des packs CC0, tête × 1,35 et jambes raccourcies).
## 2. Repli, si une ressource manque : une fille chibi temporaire en formes simples (grosse
##    tête, petit corps, couleurs pastel), animée par code. Un avertissement est affiché,
##    jamais une erreur.
##
## Interface utilisée par Joueuse : `definir_vitesse(vitesse_m_s: float)`.
## Le modèle regarde vers +Z local.

## Essayer le personnage Quaternius (faux : toujours le chibi en formes simples).
@export var utiliser_quaternius := true
## Porter la tenue gardée à l'atelier (Sauvegarde), et se rhabiller quand elle change (étape 6).
@export var porter_tenue_gardee := true
## Vitesses (m/s) qui séparent repos, marche et course (mode formes simples).
@export var seuil_marche := 0.15
@export var seuil_course := 1.9

const PEAU := Color(1.0, 0.87, 0.78)
const CHEVEUX := Color(0.66, 0.45, 0.36)
const ROBE := Color(1.0, 0.71, 0.8)
const COL := Color(1.0, 0.97, 0.9)
const CHAUSSURES := Color(0.72, 0.62, 0.92)
const NOEUD := Color(0.55, 0.82, 0.92)
const YEUX := Color(0.22, 0.17, 0.25)
const JOUES := Color(1.0, 0.62, 0.68)

## Le personnage Quaternius, s'il a pu être assemblé.
var personnage: PersonnageQuaternius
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


func _ready() -> void:
	if personnage == null and _chibi == null:
		if not (utiliser_quaternius and charger_quaternius()):
			_construire_chibi()
	var sauvegarde := GardeRobe.sauvegarde()
	if porter_tenue_gardee and sauvegarde and not sauvegarde.tenue_changee.is_connected(remettre_tenue_gardee):
		sauvegarde.tenue_changee.connect(remettre_tenue_gardee)
		sauvegarde.rechargee.connect(remettre_tenue_gardee)


## Remet la tenue gardée (après l'atelier, ou une autre sauvegarde relue).
func remettre_tenue_gardee() -> void:
	if personnage:
		GardeRobe.appliquer(personnage, GardeRobe.tenue_portee())


## Essaie une tenue sans la garder (atelier).
func essayer_tenue(tenue: Dictionary) -> void:
	if personnage:
		GardeRobe.appliquer(personnage, tenue)


## Assemble le personnage Quaternius. Renvoie faux (avec un avertissement) en cas de problème ;
## le chibi en formes simples reste alors affiché. `reglages` (facultatif) remplace des
## propriétés de PersonnageQuaternius avant l'assemblage (par ex. {"coiffure": "longs"}).
func charger_quaternius(reglages := {}) -> bool:
	var nouveau := PersonnageQuaternius.new()
	nouveau.name = "Quaternius"
	for cle in reglages:
		nouveau.set(cle, reglages[cle])
	if not nouveau.assembler():
		nouveau.free()
		push_warning("Personnage Quaternius indisponible : la joueuse temporaire en formes simples est utilisée.")
		return false
	if personnage:
		personnage.queue_free()
	if _chibi:
		_chibi.queue_free()
		_chibi = null
	personnage = nouveau
	add_child(personnage)
	if porter_tenue_gardee:
		GardeRobe.appliquer(personnage, GardeRobe.tenue_portee())
	return true


## Reçoit la vitesse horizontale de la joueuse (m/s) et choisit l'état.
func definir_vitesse(vitesse: float) -> void:
	_vitesse = vitesse
	if personnage:
		personnage.definir_vitesse(vitesse)
		_etat = personnage.etat()
		return
	var etat_voulu := "repos"
	if vitesse >= seuil_course:
		etat_voulu = "course"
	elif vitesse >= seuil_marche:
		etat_voulu = "marche"
	_etat = etat_voulu


## Saut de la joueuse : décollage puis atterrissage (le chibi en formes simples ne change rien).
func sauter() -> void:
	if personnage:
		personnage.sauter()


func atterrir(vitesse: float) -> void:
	if personnage:
		personnage.atterrir(vitesse)


## Nage (lot 5) : la joueuse est dans l'eau profonde, ou en sort.
func nager(oui: bool) -> void:
	if personnage:
		personnage.nager(oui)


func etat() -> String:
	return _etat


## Teinte d'une partie du personnage (sans effet sur le chibi en formes simples).
func definir_couleur(partie: String, couleur: Color) -> bool:
	return personnage.definir_couleur(partie, couleur) if personnage else false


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
