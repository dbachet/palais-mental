class_name PoseAssise
extends SkeletonModifier3D
## Pose « assise » accordée au siège (retour iPad : « s'asseoir sur les bancs bug, les jambes passent
## à travers ; sur un fauteuil aussi »). Sitting_Idle a déjà les cuisses à plat et les genoux pliés
## à 90° (mollets verticaux) : ActionsMaison place la fille pour que ses cuisses reposent sur le
## siège et que ses mollets pendent devant son bord (ActionsMaison.pose_assise(), mesuré sur le
## dessus réel du siège). Sur un siège bas (chaise longue, et son repose-jambes), des mollets
## verticaux passeraient dans le sol ou dans le siège : ce modificateur, enfant du Skeleton3D et
## appliqué après l'animation (et après ModificateurChibi), avance les mollets de `mollets`
## radians autour du genou, et redresse les pieds d'autant (ils restent à plat). Entre des
## accoudoirs serrés (la chaise longue), il rapproche aussi un peu les bras du corps (`bras`).
## `influence` (de SkeletonModifier3D) passe de 0 à 1 en fondu (PersonnageQuaternius).

## Avancée des mollets (radians, 0 : verticaux comme dans Sitting_Idle ; vers PI/2 : jambes tendues
## devant elle). Réglée par ActionsMaison selon le siège.
var mollets := 0.0
## Bras rapprochés du corps (radians, autour de l'épaule ; 0 : comme dans Sitting_Idle).
var bras := 0.0

## [mollet, pied] de chaque jambe.
var _jambes: Array[PackedInt32Array] = []
## Os des bras (gauche, droit).
var _bras := PackedInt32Array()


func _ready() -> void:
	_trouver_os()


func _skeleton_changed(_ancien: Skeleton3D, _nouveau: Skeleton3D) -> void:
	_trouver_os()


func _trouver_os() -> void:
	_jambes.clear()
	_bras.clear()
	var squelette := get_skeleton()
	if squelette == null:
		return
	for cote in ["l", "r"]:
		_bras.append(squelette.find_bone("upperarm_" + cote))
	for cote in ["l", "r"]:
		var mollet := squelette.find_bone("calf_" + cote)
		var pied := squelette.find_bone("foot_" + cote)
		if mollet != -1 and pied != -1:
			_jambes.append(PackedInt32Array([mollet, pied]))


func _process_modification_with_delta(_delta: float) -> void:
	var squelette := get_skeleton()
	if squelette == null:
		return
	# Les bras : autour de l'axe z du modèle (son devant), le gauche (côté +x) vers -x et le droit vers +x.
	if not is_zero_approx(bras):
		for k in _bras.size():
			var os := _bras[k]
			if os == -1:
				continue
			var epaule := squelette.get_bone_global_pose(squelette.get_bone_parent(os)).basis.orthonormalized()
			var axe := (epaule.inverse() * Vector3.BACK).normalized()
			var angle := -bras if k == 0 else bras
			squelette.set_bone_pose_rotation(os, Quaternion(axe, angle) * squelette.get_bone_pose_rotation(os))
	if is_zero_approx(mollets):
		return
	# L'axe du genou : l'axe x du modèle (de sa gauche à sa droite) ; tourner de -mollets autour de
	# lui avance le bas de la jambe (+z, le devant du modèle).
	for jambe in _jambes:
		var mollet := jambe[0]
		var pied := jambe[1]
		var cuisse := squelette.get_bone_global_pose(squelette.get_bone_parent(mollet)).basis.orthonormalized()
		var ancien_mollet := squelette.get_bone_global_pose(mollet).basis.orthonormalized()
		var axe_cuisse := (cuisse.inverse() * Vector3.RIGHT).normalized()
		var axe_mollet := (ancien_mollet.inverse() * Vector3.RIGHT).normalized()
		squelette.set_bone_pose_rotation(mollet, Quaternion(axe_cuisse, -mollets) * squelette.get_bone_pose_rotation(mollet))
		# Le pied garde son orientation d'avant (à plat) : tourné d'autant dans l'autre sens.
		squelette.set_bone_pose_rotation(pied, Quaternion(axe_mollet, mollets) * squelette.get_bone_pose_rotation(pied))
