class_name PoseAllongee
extends SkeletonModifier3D
## Pose « allongée » (retour iPad : « quand on s'allonge, les jambes passent à travers le lit ou
## le transat »). Le pack n'a pas d'animation couchée : ActionsMaison bascule le modèle de 90° et
## l'Idle continue (respiration des bras et de la tête). Mais dans Idle, une jambe est en avant
## et l'autre en arrière, écartées : couchée, un pied passait sous le matelas et l'autre flottait.
##
## Ce modificateur, enfant du Skeleton3D et appliqué après l'animation, remet le bassin, le dos et
## les jambes dans leur pose de repos (le modèle de base est debout bien droit, jambes tendues et
## parallèles, pieds à plat) : couchée, le dos et les jambes sont à plat, les orteils vers le ciel.
## Le cou se penche un peu (relever_tete) : la tête repose sur l'oreiller.
## `influence` (de SkeletonModifier3D) passe de 0 à 1 en fondu (PersonnageQuaternius).

## Os remis dans leur pose de repos (rotation ; le bassin aussi en position).
const OS_DROITS: PackedStringArray = ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "calf_l",
		"foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
## Le cou penché vers l'avant (radians) : couchée sur le dos, la tête se relève sur l'oreiller.
## Réglé par ActionsMaison selon la hauteur de l'oreiller (ActionsMaison.pose_allongee()).
var relever_tete := 0.25

var _index: PackedInt32Array = []
var _bassin := -1
var _cou := -1
var _tete := -1


func _ready() -> void:
	_trouver_os()


func _skeleton_changed(_ancien: Skeleton3D, _nouveau: Skeleton3D) -> void:
	_trouver_os()


func _trouver_os() -> void:
	_index.clear()
	var squelette := get_skeleton()
	if squelette == null:
		return
	for nom in OS_DROITS:
		var i := squelette.find_bone(nom)
		if i != -1:
			_index.append(i)
	_bassin = squelette.find_bone("pelvis")
	_cou = squelette.find_bone("neck_01")
	_tete = squelette.find_bone("Head")


func _process_modification_with_delta(_delta: float) -> void:
	var squelette := get_skeleton()
	if squelette == null:
		return
	for i in _index:
		var repos := squelette.get_bone_rest(i)
		squelette.set_bone_pose_rotation(i, repos.basis.get_rotation_quaternion())
	if _bassin != -1:
		squelette.set_bone_pose_position(_bassin, squelette.get_bone_rest(_bassin).origin)
	# Cou et tête : au repos, puis le cou penché vers la poitrine (axe x du modèle).
	for i in [_cou, _tete]:
		if i != -1:
			squelette.set_bone_pose_rotation(i, squelette.get_bone_rest(i).basis.get_rotation_quaternion())
	if _cou != -1:
		var parent := squelette.get_bone_global_pose(squelette.get_bone_parent(_cou)).basis.orthonormalized()
		var axe := (parent.inverse() * Vector3.RIGHT).normalized()
		var repos := squelette.get_bone_rest(_cou).basis.get_rotation_quaternion()
		squelette.set_bone_pose_rotation(_cou, Quaternion(axe, relever_tete) * repos)
