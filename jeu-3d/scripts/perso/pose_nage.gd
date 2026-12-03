class_name PoseNage
extends SkeletonModifier3D
## Pose de nage (lot 5 de la feuille de route 2, demande de l'enfant : « pouvoir aller dans la mare »).
## Le pack a Swim_Fwd (crawl, corps à plat) et Swim_Idle (sur place, debout, les bras qui godillent).
## À plat, la grosse tête chibi serait à moitié sous l'eau : ce modificateur, enfant du Skeleton3D et
## appliqué après l'animation (et après ModificateurChibi), redresse tout le corps autour du bassin
## (`redresse` radians autour de l'axe x du modèle : la tête monte, les jambes descendent dans l'eau),
## puis relève la tête d'autant que voulu (`tete`, autour de l'axe x, à l'origine du cou) pour que le
## visage regarde devant elle, toujours au-dessus de la surface.
## `influence` (de SkeletonModifier3D) passe de 0 à 1 en fondu (PersonnageQuaternius).

## Corps redressé (radians ; 0 : comme l'animation ; vers PI/2 : debout).
var redresse := 0.0
## Tête relevée (radians, en plus du corps).
var tete := 0.0

var _bassin := -1
var _cou := -1


func _ready() -> void:
	_trouver_os()


func _skeleton_changed(_ancien: Skeleton3D, _nouveau: Skeleton3D) -> void:
	_trouver_os()


func _trouver_os() -> void:
	var squelette := get_skeleton()
	if squelette == null:
		return
	_bassin = squelette.find_bone("pelvis")
	_cou = squelette.find_bone("neck_01")


func _process_modification_with_delta(_delta: float) -> void:
	var squelette := get_skeleton()
	if squelette == null:
		return
	# Tourner de -a autour de l'axe x du modèle fait monter son devant (+z) : la tête se lève.
	_tourner(squelette, _bassin, -redresse)
	_tourner(squelette, _cou, -tete)


## Tourne l'os `os` de `angle` radians autour de l'axe x du modèle, à son origine (tous ses enfants suivent).
static func _tourner(squelette: Skeleton3D, os: int, angle: float) -> void:
	if os == -1 or is_zero_approx(angle):
		return
	var parent_os := squelette.get_bone_parent(os)
	var parent := Basis.IDENTITY
	if parent_os != -1:
		parent = squelette.get_bone_global_pose(parent_os).basis.orthonormalized()
	var axe := (parent.inverse() * Vector3.RIGHT).normalized()
	squelette.set_bone_pose_rotation(os, Quaternion(axe, angle) * squelette.get_bone_pose_rotation(os))
