class_name AnimationManger
extends RefCounted
## L'animation « Manger » (retour iPad : « ajouter animations pour manger »), composée une fois
## par outils/preparer_personnage.gd et rangée dans animations.res avec les autres.
##
## Le pack UAL1 n'a pas d'animation pour manger (ni Eat, ni Drink). On part de Idle (le corps
## respire comme au repos) et on remplace les pistes du bras droit (upperarm_r, lowerarm_r,
## hand_r) : le bras se lève, la main vient devant la bouche, trois petites bouchées (la main
## avance de quelques centimètres vers la bouche), puis le bras redescend à la pose de Idle.
##
## La pose « main à la bouche » est calculée et non réglée à la main : une cinématique inverse à
## deux os (épaule, coude) sur les poses de Idle, avec les échelles de l'effet chibi (bassin, buste,
## bras, cou, grosse tête : ModificateurChibi), pour que la main arrive devant la bouche de la grosse
## tête chibi et non devant celle du modèle adulte. La main est ensuite tournée pour que les
## doigts (et la gourmandise qu'ils tiennent) pointent vers la bouche.

const NOM := "Manger"
const DUREE := 2.5
## Instants (s) où la gourmandise touche la bouche (sons « croquer », gourmandise qui diminue).
const BOUCHEES: Array[float] = [0.65, 1.05, 1.45]
## La bouche dessinée, dans la fenêtre du visage (VisageKawaii.FENETRE : y de la bouche de
## outils/visages.py, ligne 334 sur 512) ; posée sur la grosse tête par TeteChibi.point_visage().
const BOUCHE_DESSIN := Vector2(0.0, 1.6026)
## Où va le poignet, par rapport à la bouche (repère du modèle, avant l'échelle globale et celle du
## buste) : un peu sur la droite de la fille (-x), dessous et devant ; la bouchée avance de
## AVANCE_BOUCHEE.
const POIGNET := Vector3(-0.07, -0.1, 0.13)
const AVANCE_BOUCHEE := 0.03
const OS_BRAS: PackedStringArray = ["upperarm_r", "lowerarm_r", "hand_r"]
const PREFIXE_PISTE := "Armature/Skeleton3D:"


## L'animation Manger, à partir de `idle` (Idle de UAL1) et du squelette du corps de base.
static func composer(idle: Animation, squelette: Skeleton3D, skin: Skin) -> Animation:
	var anim := idle.duplicate(true) as Animation
	anim.length = DUREE
	anim.loop_mode = Animation.LOOP_NONE
	var repos := poses_globales(squelette, idle, 0.0)
	var bouche := bouche_posee(squelette, skin, repos)
	var poignet := bouche + POIGNET * float(ModificateurChibi.cibles_defaut()["spine_01"])
	var loin := _pose_bras(squelette, repos, poignet, bouche)
	var pres := _pose_bras(squelette, repos, poignet + (bouche - poignet).normalized() * AVANCE_BOUCHEE, bouche)
	var fin := fmod(DUREE, idle.length)
	# Instant -> pose du bras (null : celle de Idle à cet instant).
	var cles := [[0.0, null], [0.42, loin]]
	for b in BOUCHEES:
		cles.append([b, pres])
		cles.append([b + 0.2, loin])
	cles.append([1.95, loin])
	cles.append([DUREE, null])
	for k in OS_BRAS.size():
		var os: String = OS_BRAS[k]
		var piste := anim.find_track(NodePath(PREFIXE_PISTE + os), Animation.TYPE_ROTATION_3D)
		var piste_idle := idle.find_track(NodePath(PREFIXE_PISTE + os), Animation.TYPE_ROTATION_3D)
		if piste == -1:
			piste = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(piste, NodePath(PREFIXE_PISTE + os))
		while anim.track_get_key_count(piste) > 0:
			anim.track_remove_key(piste, 0)
		anim.track_set_interpolation_type(piste, Animation.INTERPOLATION_CUBIC)
		for c: Array in cles:
			var q: Quaternion
			if c[1] == null:
				var t: float = 0.0 if c[0] == 0.0 else fin
				q = idle.rotation_track_interpolate(piste_idle, t) if piste_idle != -1 \
						else squelette.get_bone_rest(squelette.find_bone(os)).basis.get_rotation_quaternion()
			else:
				q = c[1][k]
			anim.rotation_track_insert_key(piste, c[0], q)
	return anim


## La bouche dessinée sur la grosse tête, dans le repère du modèle adulte au repos (m).
static func bouche() -> Vector3:
	return TeteChibi.point_visage(BOUCHE_DESSIN)


## Poses globales (repère du squelette) de chaque os à l'instant `t` de `anim`, avec les échelles
## de l'effet chibi par défaut, comme les affiche ModificateurChibi (bassin compris).
static func poses_globales(squelette: Skeleton3D, anim: Animation, t: float) -> Array[Transform3D]:
	var cibles := ModificateurChibi.cibles_defaut()
	var locales := ModificateurChibi.echelles_locales(squelette, cibles)
	var jambes: float = cibles["thigh_l"]
	var poses: Array[Transform3D] = []
	for i in squelette.get_bone_count():
		var repos := squelette.get_bone_rest(i)
		var nom := squelette.get_bone_name(i)
		var chemin := NodePath(PREFIXE_PISTE + nom)
		var position := repos.origin
		var rotation := repos.basis.get_rotation_quaternion()
		var piste := anim.find_track(chemin, Animation.TYPE_POSITION_3D)
		if piste != -1:
			position = anim.position_track_interpolate(piste, t)
		piste = anim.find_track(chemin, Animation.TYPE_ROTATION_3D)
		if piste != -1:
			rotation = anim.rotation_track_interpolate(piste, t)
		if nom == "pelvis":
			position = repos.origin + (position - repos.origin) * jambes
		var echelle: float = locales.get(i, 1.0)
		var locale := Transform3D(Basis(rotation).scaled(Vector3.ONE * echelle), position)
		var parent := squelette.get_bone_parent(i)
		poses.append(poses[parent] * locale if parent != -1 else locale)
	return poses


## La bouche dessinée, posée (repère du squelette) : elle suit l'os Head comme la tête skinnée.
static func bouche_posee(squelette: Skeleton3D, skin: Skin, poses: Array[Transform3D]) -> Vector3:
	var tete := squelette.find_bone("Head")
	for i in skin.get_bind_count():
		if String(skin.get_bind_name(i)) == "Head":
			return poses[tete] * skin.get_bind_pose(i) * bouche()
	return poses[tete] * squelette.get_bone_global_rest(tete).affine_inverse() * bouche()


## Rotations locales [épaule, coude, main] qui mettent le poignet en `cible` (coude vers le bas et
## l'extérieur), les doigts tournés vers `bouche`.
static func _pose_bras(squelette: Skeleton3D, poses: Array[Transform3D], cible: Vector3, bouche: Vector3) -> Array:
	var i_bras := squelette.find_bone("upperarm_r")
	var i_avant := squelette.find_bone("lowerarm_r")
	var i_main := squelette.find_bone("hand_r")
	var i_doigt := squelette.find_bone("middle_01_r")
	var epaule := poses[i_bras].origin
	var coude := poses[i_avant].origin
	var poignet := poses[i_main].origin
	var doigt := poses[i_doigt].origin
	var a := epaule.distance_to(coude)
	var b := coude.distance_to(poignet)
	var vers := cible - epaule
	var d := clampf(vers.length(), absf(a - b) + 0.001, (a + b) * 0.999)
	var u := vers.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	# Le coude part vers le bas, sur le côté droit de la fille (-x), un peu en arrière.
	var pole := Vector3(-0.6, -1.0, -0.2)
	var v := (pole - u * pole.dot(u)).normalized()
	var nouveau_coude := epaule + u * a * cos_a + v * a * sqrt(1.0 - cos_a * cos_a)
	var r1 := Quaternion((coude - epaule).normalized(), (nouveau_coude - epaule).normalized())
	var poignet_1 := nouveau_coude + r1 * (poignet - coude)
	var r2 := Quaternion((poignet_1 - nouveau_coude).normalized(), (epaule + u * d - nouveau_coude).normalized())
	var doigts := r2 * r1 * (doigt - poignet)
	var r3 := Quaternion(doigts.normalized(), (bouche - (epaule + u * d)).normalized())
	var base_bras := Basis(r1) * poses[i_bras].basis.orthonormalized()
	var base_avant := Basis(r2 * r1) * poses[i_avant].basis.orthonormalized()
	var base_main := Basis(r3 * r2 * r1) * poses[i_main].basis.orthonormalized()
	var parent := poses[squelette.get_bone_parent(i_bras)].basis.orthonormalized()
	return [
		(parent.inverse() * base_bras).get_rotation_quaternion(),
		(base_bras.inverse() * base_avant).get_rotation_quaternion(),
		(base_avant.inverse() * base_main).get_rotation_quaternion(),
	]
