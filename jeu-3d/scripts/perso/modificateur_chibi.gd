class_name ModificateurChibi
extends SkeletonModifier3D
## Effet chibi, appliqué au squelette à chaque image, juste après l'animation.
##
## Enfant du Skeleton3D. Un SkeletonModifier3D passe après l'AnimationPlayer : l'animation
## ne peut donc pas écraser ces échelles (les animations UAL n'ont pas de pistes d'échelle,
## mais on ne dépend pas de ce détail).
##   - tête : l'os « Head » est agrandi ; cheveux, yeux et sourcils, skinnés sur cet os, suivent ;
##   - jambes : les deux cuisses sont réduites uniformément ; mollets et pieds (leurs enfants)
##     raccourcissent avec elles, sans cisaillement pendant la marche. Les pieds remontent
##     donc de (1 - echelle_jambes) × hauteur des hanches : PersonnageQuaternius descend le
##     corps d'autant pour qu'ils restent au sol ;
##   - buste : l'os spine_01 est un peu réduit (buste et bras plus courts, comme une enfant).
##     La tête est un descendant de cet os : on compense pour qu'elle reste à echelle_tete
##     par rapport au modèle adulte d'origine (os Head : echelle_tete / echelle_buste).

## Taille de la tête par rapport au modèle adulte d'origine.
@export var echelle_tete := 1.35
@export var echelle_jambes := 0.72
@export var echelle_buste := 0.9
## Cou plus court (étape 6) : avec la grosse tête, un cou d'adulte paraissait long et
## dépassait du col. La tête est compensée comme pour le buste.
@export var echelle_cou := 0.8
## Forme de la tête (atelier, retour iPad « changer forme de la tête ») : échelle de plus par axe
## du modèle (x : largeur, y : hauteur, z : profondeur), passée dans les axes de l'os Head.
@export var forme_tete := Vector3.ONE:
	set(v):
		forme_tete = v
		_calculer_forme_locale()
@export var os_tete := "Head"
@export var os_cou := "neck_01"
@export var os_cuisses: PackedStringArray = ["thigh_l", "thigh_r"]
@export var os_buste := "spine_01"

var _index_tete := -1
var _index_cuisses: PackedInt32Array = []
var _index_buste := -1
var _index_cou := -1
var _forme_locale := Vector3.ONE


func _ready() -> void:
	_trouver_os()


func _skeleton_changed(_ancien: Skeleton3D, _nouveau: Skeleton3D) -> void:
	_trouver_os()


func _trouver_os() -> void:
	var squelette := get_skeleton()
	_index_tete = -1
	_index_buste = -1
	_index_cou = -1
	_index_cuisses.clear()
	if squelette == null:
		return
	_index_tete = squelette.find_bone(os_tete)
	_index_buste = squelette.find_bone(os_buste)
	_index_cou = squelette.find_bone(os_cou)
	for nom in os_cuisses:
		var i := squelette.find_bone(nom)
		if i != -1:
			_index_cuisses.append(i)
	_calculer_forme_locale()


## forme_tete (axes du modèle) -> axes locaux de l'os Head : chaque axe local prend l'échelle de
## l'axe du modèle dont il est le plus proche au repos (l'os Head est presque aligné sur le modèle).
func _calculer_forme_locale() -> void:
	_forme_locale = forme_tete
	var squelette := get_skeleton()
	if squelette == null or _index_tete == -1:
		return
	var base := squelette.get_bone_global_rest(_index_tete).basis.orthonormalized()
	for axe in 3:
		var dans_modele := base[axe].abs()
		_forme_locale[axe] = forme_tete[dans_modele.max_axis_index()]


func _process_modification_with_delta(_delta: float) -> void:
	var squelette := get_skeleton()
	if squelette == null:
		return
	if _index_tete != -1:
		var buste := echelle_buste if _index_buste != -1 else 1.0
		var cou := echelle_cou if _index_cou != -1 else 1.0
		squelette.set_bone_pose_scale(_index_tete, _forme_locale * (echelle_tete / (buste * cou)))
	if _index_cou != -1:
		squelette.set_bone_pose_scale(_index_cou, Vector3.ONE * echelle_cou)
	if _index_buste != -1:
		squelette.set_bone_pose_scale(_index_buste, Vector3.ONE * echelle_buste)
	for i in _index_cuisses:
		squelette.set_bone_pose_scale(i, Vector3.ONE * echelle_jambes)
