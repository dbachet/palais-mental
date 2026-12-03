class_name EffetsMaison
extends Node3D
## Lot « Sac à dos, valise, cuisine et salle de bain » : les petits effets des nouvelles actions de Ma
## maison (ActionsMaison), faits de sphères (un MultiMesh : un appel de dessin par effet), qui
## s'animent seuls et se retirent à la fin :
## - « eau » : un filet d'eau du robinet (cylindre bleu pâle) et quelques gouttes qui rebondissent
##   (« Se laver les mains » à l'évier ou au lavabo) ;
## - « vapeur » : des petits nuages qui montent en grossissant et s'effacent (« Cuisiner ») ;
## - « douche » : des gouttes qui tombent en pluie douce (« Prendre une douche ») ;
## - « mousse » : la baignoire pleine de mousse (des boules blanches à ras du bord) et des bulles qui
##   montent et éclatent (« Prendre un bain » : la mousse cache ses jambes).
## Demande du parent (3 déc. 2026 : « utiliser (manger, jouer, petite animation) » les objets sortis) :
## - « notes » : des notes de musique (une croche : tête ronde, hampe, crochet) roses, lilas et bleues
##   qui montent en se balançant au-dessus de la radio (« Jouer de la musique ») ;
## - « paillettes » : de petites boules dorées et roses qui s'envolent de l'objet touché (« Toucher »).
## Repère : celui du parent (l'intérieur de la maison, ou le lieu du dehors).

var genre := ""
## Durée (s) ; négative : jusqu'à ce qu'on le retire (la mousse du bain).
var duree := -1.0
var _temps := 0.0
var _particules: MultiMeshInstance3D
var _filet: MeshInstance3D
## Paramètres de chaque genre : point de départ, taille de la zone (m), hauteur de chute ou de montée.
var _point := Vector3.ZERO
var _zone := Vector2.ONE
var _hauteur := 0.3
var _base := Basis()
var _graines: Array[Vector3] = []


static func _materiau(couleur: Color, transparent := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.3
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _creer_particules(nombre: int, couleur: Color, rayon := 1.0, transparent := true) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = rayon
	sphere.height = rayon * 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	sphere.material = _materiau(couleur, transparent)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sphere
	mm.instance_count = nombre
	_particules = MultiMeshInstance3D.new()
	_particules.name = "Particules"
	_particules.multimesh = mm
	_particules.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_particules)
	var g := RandomNumberGenerator.new()
	g.seed = hash(genre)
	for k in nombre:
		_graines.append(Vector3(g.randf(), g.randf(), g.randf()))


## Un filet d'eau de `robinet` (point de la sortie) qui tombe de `hauteur` m.
static func eau(robinet: Vector3, hauteur: float, secondes := 2.2) -> EffetsMaison:
	var e := EffetsMaison.new()
	e.name = "Eau"
	e.genre = "eau"
	e.duree = secondes
	e._point = robinet
	e._hauteur = maxf(hauteur, 0.05)
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = 0.018
	cylindre.bottom_radius = 0.024
	cylindre.height = e._hauteur
	cylindre.radial_segments = 8
	cylindre.rings = 1
	cylindre.material = _materiau(Color(0.45, 0.72, 1.0, 0.85))
	e._filet = MeshInstance3D.new()
	e._filet.mesh = cylindre
	e._filet.position = robinet - Vector3(0, e._hauteur * 0.5, 0)
	e._filet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.add_child(e._filet)
	e._creer_particules(10, Color(0.5, 0.76, 1.0, 0.9), 0.016)
	return e


## De la vapeur qui monte de `point` (le dessus d'une casserole).
static func vapeur(point: Vector3, secondes := 3.0) -> EffetsMaison:
	var e := EffetsMaison.new()
	e.name = "Vapeur"
	e.genre = "vapeur"
	e.duree = secondes
	e._point = point
	e._creer_particules(9, Color(1, 1, 1, 0.7), 1.0)
	return e


## Une pluie douce sous la pomme de douche : un disque de `rayon` m à `haut`, jusqu'au sol en `sol`.
static func douche(haut: Vector3, rayon: float, sol: float, secondes := 3.0) -> EffetsMaison:
	var e := EffetsMaison.new()
	e.name = "Douche"
	e.genre = "douche"
	e.duree = secondes
	e._point = haut
	e._zone = Vector2(rayon, rayon)
	e._hauteur = maxf(haut.y - sol, 0.2)
	e._creer_particules(22, Color(0.72, 0.88, 1.0, 0.75), 1.0)
	return e


## La mousse d'une baignoire : `centre` au niveau de la mousse, `base` (axes x et z de la baignoire),
## `demi` : demi-longueur et demi-largeur de l'intérieur (m).
static func mousse(centre: Vector3, base: Basis, demi: Vector2) -> EffetsMaison:
	var e := EffetsMaison.new()
	e.name = "Mousse"
	e.genre = "mousse"
	e._point = centre
	e._base = base.orthonormalized()
	e._zone = demi
	e._creer_particules(30, Color(1, 1, 1, 1), 1.0, false)
	return e


## Des notes de musique qui montent de `point` (le dessus de la radio) pendant `secondes`.
static func notes(point: Vector3, secondes := 3.0) -> EffetsMaison:
	var e := EffetsMaison.new()
	e.name = "Notes"
	e.genre = "notes"
	e.duree = secondes
	e._point = point
	e._creer_particules(6, Color(1, 1, 1, 1), 1.0, false)
	e._particules.multimesh.mesh = _maillage_note()
	return e


## De petites paillettes qui s'envolent de `point` (le dessus de l'objet touché).
static func paillettes(point: Vector3, secondes := 0.8) -> EffetsMaison:
	var e := EffetsMaison.new()
	e.name = "Paillettes"
	e.genre = "paillettes"
	e.duree = secondes
	e._point = point
	e._creer_particules(10, Color(1, 1, 1, 1), 1.0, false)
	return e


## Une croche de 1 m de haut environ (tête ronde un peu penchée, hampe, crochet), couleurs des sommets
## blanches (la couleur de chaque note vient du MultiMesh).
static func _maillage_note() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tete := SphereMesh.new()
	tete.radius = 0.28
	tete.height = 0.4
	tete.radial_segments = 12
	tete.rings = 6
	st.append_from(tete, 0, Transform3D(Basis(Vector3.FORWARD, 0.45), Vector3(0, 0.0, 0)))
	var hampe := BoxMesh.new()
	hampe.size = Vector3(0.07, 0.85, 0.07)
	st.append_from(hampe, 0, Transform3D(Basis.IDENTITY, Vector3(0.22, 0.42, 0)))
	var crochet := BoxMesh.new()
	crochet.size = Vector3(0.3, 0.09, 0.07)
	st.append_from(crochet, 0, Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0.34, 0.76, 0)))
	var m := st.commit()
	m.surface_set_material(0, _materiau(Color(1, 1, 1, 1), false))
	return m


func _ready() -> void:
	_mettre_a_jour()


func _process(delta: float) -> void:
	_temps += delta
	if duree >= 0.0 and _temps >= duree:
		queue_free()
		return
	_mettre_a_jour()


func _mettre_a_jour() -> void:
	if _particules == null:
		return
	var mm := _particules.multimesh
	# Apparition et disparition douces (0,3 s).
	var fondu := 1.0 if duree < 0.0 else clampf(minf(_temps, duree - _temps) / 0.3, 0.0, 1.0)
	match genre:
		"eau":
			if _filet:
				_filet.scale = Vector3(fondu, 1.0, fondu)
			for k in mm.instance_count:
				var g := _graines[k]
				var t := fmod(_temps * 1.6 + g.x, 1.0)
				var dir := Vector2(cos(TAU * g.y), sin(TAU * g.y)) * (0.04 + 0.05 * g.z)
				var p := _point + Vector3(dir.x * t, -_hauteur + 0.01 + 0.08 * sin(PI * t), dir.y * t)
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - 0.6 * t) * fondu), p))
				mm.set_instance_color(k, Color(0.5, 0.76, 1.0, 0.9 * (1.0 - t)))
		"vapeur":
			for k in mm.instance_count:
				var g := _graines[k]
				var t := fmod(_temps * 0.55 + g.x, 1.0)
				var p := _point + Vector3((g.y - 0.5) * 0.12 + 0.03 * sin(_temps * 2.0 + g.z * 6.0), 0.45 * t, (g.z - 0.5) * 0.12)
				var taille := (0.025 + 0.06 * t) * fondu
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * taille), p))
				mm.set_instance_color(k, Color(1, 1, 1, 0.75 * sin(PI * t)))
		"douche":
			for k in mm.instance_count:
				var g := _graines[k]
				var t := fmod(_temps * 1.8 + g.x, 1.0)
				var r := sqrt(g.y) * _zone.x
				var p := _point + Vector3(cos(TAU * g.z) * r, -_hauteur * t, sin(TAU * g.z) * r)
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(0.006, 0.03, 0.006) * fondu), p))
				mm.set_instance_color(k, Color(0.72, 0.88, 1.0, 0.75))
		"notes":
			var couleurs := [Color(1.0, 0.5, 0.72), Color(0.72, 0.55, 1.0), Color(0.45, 0.7, 1.0)]
			for k in mm.instance_count:
				var g := _graines[k]
				var t := fmod(_temps * 0.45 + float(k) / mm.instance_count, 1.0)
				var p := _point + Vector3(0.16 * sin(_temps * 3.0 + g.x * 6.0) + (g.y - 0.5) * 0.3, 0.8 * t, (g.z - 0.5) * 0.15)
				var taille := 0.17 * sin(PI * t) * fondu
				mm.set_instance_transform(k, Transform3D(Basis(Vector3.FORWARD, 0.25 * sin(_temps * 4.0 + g.z * 6.0))
						.scaled(Vector3.ONE * maxf(taille, 0.0001)), p))
				mm.set_instance_color(k, couleurs[k % couleurs.size()])
		"paillettes":
			var couleurs := [Color(1.0, 0.86, 0.35), Color(1.0, 0.6, 0.78), Color(1, 1, 1)]
			var u := clampf(_temps / maxf(duree, 0.01), 0.0, 1.0)
			for k in mm.instance_count:
				var g := _graines[k]
				var dir := Vector3(cos(TAU * g.x), 0.0, sin(TAU * g.x)) * (0.12 + 0.12 * g.y)
				var p := _point + dir * u + Vector3(0, 0.05 + (0.25 + 0.15 * g.z) * sin(PI * 0.5 * u), 0)
				var r := 0.022 * (1.0 - u * u) * (0.7 + 0.6 * g.z)
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.0001)), p))
				mm.set_instance_color(k, couleurs[k % couleurs.size()])
		"mousse":
			# 20 boules de mousse à ras du bord, puis 10 bulles qui montent et éclatent.
			for k in mm.instance_count:
				var g := _graines[k]
				if k < 20:
					var u := Vector2((g.x * 2.0 - 1.0) * _zone.x * 0.85, (g.y * 2.0 - 1.0) * _zone.y * 0.7)
					var gonfle := 1.0 + 0.06 * sin(_temps * 2.0 + g.z * 6.0)
					var r := (0.07 + 0.05 * g.z) * gonfle
					var p := _point + _base * Vector3(u.x, 0.015 * sin(_temps * 1.5 + g.x * 5.0), u.y)
					mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(r, r * 0.55, r)), p))
					mm.set_instance_color(k, Color(1, 1, 1, 1))
				else:
					var t := fmod(_temps * 0.4 + g.x, 1.0)
					var u := Vector2((g.y * 2.0 - 1.0) * _zone.x * 0.7, (g.z * 2.0 - 1.0) * _zone.y * 0.5)
					var p := _point + _base * Vector3(u.x, 0.04 + 0.35 * t, u.y)
					var r := 0.018 + 0.02 * g.z
					mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 if t < 0.9 else 0.0)), p))
					mm.set_instance_color(k, Color(0.85, 0.93, 1.0, 1))
