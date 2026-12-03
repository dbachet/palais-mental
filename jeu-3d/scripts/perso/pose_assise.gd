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
## Lot 9 (aire de jeux) : les mains tiennent les chaînes de la balançoire ou les poignées du tape-cul.
## `tenir` : les bras levés vers l'avant (radians, autour de l'épaule) ; `plier` : les avant-bras pliés
## vers le haut (radians, autour du coude) ; `ecarter` : les bras écartés du corps (radians, vers
## l'extérieur). 0 : comme dans Sitting_Idle.
var tenir := 0.0
var plier := 0.0
var ecarter := 0.0
## Lot 9 (toboggan) : le buste penché en arrière (radians, autour du bassin ; négatif : en avant).
var pencher := 0.0
## Retour iPad (« bug jambes sur toboggan ») : les cuisses levées (radians, autour de la hanche ; les
## genoux montent), pour que les jambes tendues suivent la courbe de la glissière au lieu de la traverser.
var cuisses := 0.0
## Vrai : les pieds suivent les mollets (jambes tendues, pointes vers le ciel) au lieu de rester à plat.
var pieds_suivent := false

## [mollet, pied] de chaque jambe.
var _jambes: Array[PackedInt32Array] = []
## Os des bras (gauche, droit).
var _bras := PackedInt32Array()
## Os des avant-bras (gauche, droit), et le bas du dos (lot 9).
var _avant_bras := PackedInt32Array()
var _dos := -1


func _ready() -> void:
	_trouver_os()


func _skeleton_changed(_ancien: Skeleton3D, _nouveau: Skeleton3D) -> void:
	_trouver_os()


func _trouver_os() -> void:
	_jambes.clear()
	_bras.clear()
	_avant_bras.clear()
	var squelette := get_skeleton()
	if squelette == null:
		return
	for cote in ["l", "r"]:
		_bras.append(squelette.find_bone("upperarm_" + cote))
		_avant_bras.append(squelette.find_bone("lowerarm_" + cote))
	_dos = squelette.find_bone("spine_01")
	for cote in ["l", "r"]:
		var cuisse := squelette.find_bone("thigh_" + cote)
		var mollet := squelette.find_bone("calf_" + cote)
		var pied := squelette.find_bone("foot_" + cote)
		if mollet != -1 and pied != -1 and cuisse != -1:
			_jambes.append(PackedInt32Array([mollet, pied, cuisse]))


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
	if not (is_zero_approx(tenir) and is_zero_approx(plier) and is_zero_approx(ecarter)):
		_tenir(squelette)
	if not is_zero_approx(pencher) and _dos != -1:
		var bassin := squelette.get_bone_global_pose(squelette.get_bone_parent(_dos)).basis.orthonormalized()
		var axe := (bassin.inverse() * Vector3.RIGHT).normalized()
		squelette.set_bone_pose_rotation(_dos, Quaternion(axe, -pencher) * squelette.get_bone_pose_rotation(_dos))
	if not is_zero_approx(cuisses):
		# Les cuisses levées autour de la hanche (axe x du modèle) : -cuisses lève les genoux.
		for jambe in _jambes:
			var os := jambe[2]
			var bassin := squelette.get_bone_global_pose(squelette.get_bone_parent(os)).basis.orthonormalized()
			var axe := (bassin.inverse() * Vector3.RIGHT).normalized()
			squelette.set_bone_pose_rotation(os, Quaternion(axe, -cuisses) * squelette.get_bone_pose_rotation(os))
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
		# Le pied garde son orientation d'avant (à plat) : tourné d'autant dans l'autre sens (sauf jambes
		# tendues sur le toboggan : il suit le mollet, les pointes vers le ciel).
		if pieds_suivent:
			continue
		squelette.set_bone_pose_rotation(pied, Quaternion(axe_mollet, mollets) * squelette.get_bone_pose_rotation(pied))


## Lot 9 : les bras levés vers l'avant (`tenir`), écartés (`ecarter`), les avant-bras pliés vers le
## haut (`plier`) : les mains tiennent les chaînes de la balançoire.
func _tenir(squelette: Skeleton3D) -> void:
	for k in _bras.size():
		var os := _bras[k]
		if os == -1:
			continue
		var epaule := squelette.get_bone_global_pose(squelette.get_bone_parent(os)).basis.orthonormalized()
		var lateral := (epaule.inverse() * Vector3.RIGHT).normalized()
		var avant := (epaule.inverse() * Vector3.BACK).normalized()
		var dehors := ecarter if k == 0 else -ecarter
		squelette.set_bone_pose_rotation(os, Quaternion(lateral, -tenir) * Quaternion(avant, dehors) * squelette.get_bone_pose_rotation(os))
		var coude := _avant_bras[k] if k < _avant_bras.size() else -1
		if coude == -1 or is_zero_approx(plier):
			continue
		var haut_bras := squelette.get_bone_global_pose(os).basis.orthonormalized()
		var axe := (haut_bras.inverse() * Vector3.RIGHT).normalized()
		squelette.set_bone_pose_rotation(coude, Quaternion(axe, -plier) * squelette.get_bone_pose_rotation(coude))
