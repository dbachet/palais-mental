extends SkeletonModifier3D
## Prototype « vraie chibi » : échelles d'os ABSOLUES (par rapport au modèle adulte d'origine).
## Pour chaque os listé, l'échelle locale posée est cible / (produit des cibles de ses ancêtres),
## donc changer le buste ne grossit pas la tête, etc. Échelles uniformes seulement (pas de
## cisaillement pendant les animations).

## os -> échelle absolue voulue
@export var cibles := {
	"pelvis": 0.85,
	"spine_01": 0.62,
	"upperarm_l": 0.66, "upperarm_r": 0.66,
	"thigh_l": 0.5, "thigh_r": 0.5,
	"neck_01": 1.35,
	"Head": 1.9,
}

var _locales := {}  # index d'os -> échelle locale


func _ready() -> void:
	_calculer()


func _calculer() -> void:
	_locales.clear()
	var sq := get_skeleton()
	if sq == null:
		return
	for nom: String in cibles:
		var i := sq.find_bone(nom)
		if i == -1:
			continue
		var parent_abs := 1.0
		var j := sq.get_bone_parent(i)
		while j != -1:
			var nj := sq.get_bone_name(j)
			if cibles.has(nj):
				parent_abs = float(cibles[nj])
				break
			j = sq.get_bone_parent(j)
		_locales[i] = float(cibles[nom]) / parent_abs


func _process_modification_with_delta(_delta: float) -> void:
	var sq := get_skeleton()
	if sq == null:
		return
	if _locales.is_empty():
		_calculer()
	for i: int in _locales:
		sq.set_bone_pose_scale(i, Vector3.ONE * _locales[i])
