class_name ModificateurChibi
extends SkeletonModifier3D
## Effet chibi, appliqué au squelette à chaque image, juste après l'animation.
##
## Enfant du Skeleton3D. Un SkeletonModifier3D passe après l'AnimationPlayer : l'animation
## ne peut donc pas écraser ces échelles (les animations UAL n'ont pas de pistes d'échelle,
## mais on ne dépend pas de ce détail).
##
## « Vraie chibi » (feuille de route 2, lot 2, prototype validé prototypes/chibi/) : des échelles
## d'os ABSOLUES, par rapport au modèle adulte d'origine. Pour chaque os réglé, l'échelle locale
## posée est cible / (cible de l'os réglé le plus proche parmi ses ancêtres) : rapetisser le buste
## ne rapetisse pas la tête, etc. Échelles uniformes seulement (pas de cisaillement pendant les
## animations), sauf la forme de la tête (atelier).
##   - tête : os Head × echelle_tete (environ 2,7 têtes de haut en tout) ; cheveux, accessoires et
##     visage, skinnés sur cet os, suivent ;
##   - cou : neck_01 × echelle_cou (plus d'un : la tête ne s'enfonce pas dans les épaules) ;
##   - buste : spine_01 (buste, bras, épaules) ; bras : upperarm (bras et mains plus courts) ;
##   - bassin : pelvis (hanches plus étroites) ;
##   - jambes : les deux cuisses ; mollets et pieds (leurs enfants) raccourcissent avec elles. Les
##     pieds remontent donc d'environ (1 - echelle_jambes) × hauteur des hanches :
##     PersonnageQuaternius descend le corps d'autant pour qu'ils restent au sol. Le déplacement du
##     bassin par l'animation (flexion des genoux, sauts, assise) est réduit dans la même mesure
##     (des jambes deux fois plus courtes plient deux fois moins haut).

@export var echelle_tete := 1.9
@export var echelle_cou := 1.35
@export var echelle_buste := 0.62
@export var echelle_bras := 0.66
@export var echelle_bassin := 0.85
@export var echelle_jambes := 0.5
## Forme de la tête (atelier, retour iPad « changer forme de la tête ») : échelle de plus par axe
## du modèle (x : largeur, y : hauteur, z : profondeur), passée dans les axes de l'os Head.
@export var forme_tete := Vector3.ONE:
	set(v):
		forme_tete = v
		_calculer_forme_locale()

var _index_tete := -1
var _index_bassin := -1
## index d'os -> échelle locale
var _locales := {}
var _forme_locale := Vector3.ONE


func _ready() -> void:
	_calculer()


func _skeleton_changed(_ancien: Skeleton3D, _nouveau: Skeleton3D) -> void:
	_calculer()


## Os réglé -> échelle absolue voulue.
func cibles() -> Dictionary:
	return ModificateurChibi.cibles_pour(echelle_tete, echelle_cou, echelle_buste, echelle_bras, echelle_bassin, echelle_jambes)


static func cibles_pour(tete: float, cou: float, buste: float, bras: float, bassin: float, jambes: float) -> Dictionary:
	return {
		"pelvis": bassin,
		"spine_01": buste,
		"upperarm_l": bras, "upperarm_r": bras,
		"thigh_l": jambes, "thigh_r": jambes,
		"neck_01": cou,
		"Head": tete,
	}


## Les échelles absolues par défaut (celles des exports ci-dessus ; AnimationManger, mesures).
static func cibles_defaut() -> Dictionary:
	return cibles_pour(1.9, 1.35, 0.62, 0.66, 0.85, 0.5)


## Échelles locales (cible / cible de l'ancêtre réglé le plus proche) de chaque os de `squelette`.
static func echelles_locales(squelette: Skeleton3D, voulues: Dictionary) -> Dictionary:
	var r := {}
	for nom: String in voulues:
		var i := squelette.find_bone(nom)
		if i == -1:
			continue
		var parent_abs := 1.0
		var j := squelette.get_bone_parent(i)
		while j != -1:
			var nj := squelette.get_bone_name(j)
			if voulues.has(nj):
				parent_abs = float(voulues[nj])
				break
			j = squelette.get_bone_parent(j)
		r[i] = float(voulues[nom]) / parent_abs
	return r


## À rappeler après un changement d'une échelle (les exports sont lus une fois).
func _calculer() -> void:
	_locales.clear()
	var squelette := get_skeleton()
	if squelette == null:
		return
	_locales = echelles_locales(squelette, cibles())
	_index_tete = squelette.find_bone("Head")
	_index_bassin = squelette.find_bone("pelvis")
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
	if _locales.is_empty():
		_calculer()
	for i: int in _locales:
		var e := Vector3.ONE * float(_locales[i])
		squelette.set_bone_pose_scale(i, e * _forme_locale if i == _index_tete else e)
	if _index_bassin != -1:
		var repos := squelette.get_bone_rest(_index_bassin).origin
		var pose := squelette.get_bone_pose_position(_index_bassin)
		squelette.set_bone_pose_position(_index_bassin, repos + (pose - repos) * echelle_jambes)
