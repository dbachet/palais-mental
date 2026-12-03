class_name DecorNuit
extends Node3D
## Le décor de la nuit du village (lot 7 de la feuille de route 2, demande de l'enfant : « nuit avec
## monstres ») : étoiles qui scintillent et lune dans le ciel, lanternes allumées (verre qui brille,
## halo, flaque de lumière chaude au sol), fenêtres des maisons éclairées, lucioles.
##
## Budget (PLAN §7) : aucune lumière du moteur ; les lumières sont « ajoutées » à l'image par un même
## petit shader (lueur_nuit.gdshader : étoiles, halos, flaques, lucioles), les fenêtres et le verre des
## lanternes sont des surfaces chaudes sans éclairage ; un MultiMesh par sorte (plus la lune), soit 7
## appels de dessin la nuit, et rien de jour (tout est caché).
## `appliquer(v)` (v : 0 jour, 1 nuit, entre les deux : le crépuscule) règle l'intensité de tout.

const SHADER := preload("res://scripts/nuit/lueur_nuit.gdshader")
## Rayon de la voûte des étoiles (m), centrée sur la caméra (la caméra voit jusqu'à 150 m).
const RAYON_CIEL := 120.0
const ETOILES := 240
const LUCIOLES := 44
## La lune : direction (au nord, au-dessus de la Maison Lavande, vue du départ) et taille (m).
const DIRECTION_LUNE := Vector3(-0.28, 0.42, -1.0)
const TAILLE_LUNE := 15.0
## Couleur chaude des lanternes et des fenêtres.
const CHAUD := Color(1.0, 0.82, 0.52)

var camera: Camera3D
## Intensité actuelle (0 à 1).
var nuit := 0.0

var _ciel: Node3D
var _etoiles: MultiMeshInstance3D
var _lune: MeshInstance3D
var _verres: MultiMeshInstance3D
var _halos: MultiMeshInstance3D
var _flaques: MultiMeshInstance3D
var _fenetres: MultiMeshInstance3D
var _lucioles: MultiMeshInstance3D
var _materiaux: Array[ShaderMaterial] = []
var _materiaux_chauds: Array[StandardMaterial3D] = []
var _materiau_lune: StandardMaterial3D
var _hasard := RandomNumberGenerator.new()

static var _texture_disque: ImageTexture
static var _texture_lune: ImageTexture
static var _texture_pleine: ImageTexture


## Construit tout : `lanternes` (x, z) et la hauteur du verre (m) ; `fenetres` : une transformation
## par fenêtre (repère du village : centre de l'ouverture, +Z vers dehors, échelle = taille du carreau) ;
## `coins` : des points (x, z) où voltigent les lucioles ; `sol` : Callable(Vector2) -> hauteur du sol.
func construire(lanternes: Array[Vector2], hauteur_verre: float, fenetres: Array[Transform3D], coins: Array[Vector2],
		sol: Callable) -> void:
	_hasard.seed = 77
	_ciel = Node3D.new()
	_ciel.name = "Ciel"
	add_child(_ciel)
	_construire_etoiles()
	_construire_lune()
	# Lanternes : le verre qui brille (petit cylindre), un halo autour, une flaque de lumière au sol.
	var verre := CylinderMesh.new()
	verre.top_radius = 0.19
	verre.bottom_radius = 0.19
	verre.height = 0.42
	verre.radial_segments = 10
	verre.rings = 1
	var t_verres: Array[Transform3D] = []
	var t_halos: Array[Transform3D] = []
	var t_flaques: Array[Transform3D] = []
	for p in lanternes:
		t_verres.append(Transform3D(Basis(), Vector3(p.x, hauteur_verre, p.y)))
		t_halos.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(p.x, hauteur_verre, p.y)))
		var y: float = sol.call(p) + 0.03
		t_flaques.append(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * 4.6), Vector3(p.x, y, p.y)))
	_verres = _multimesh("Verres", verre, t_verres, _materiau_chaud(Color(1.0, 0.9, 0.62), null))
	var quad := QuadMesh.new()
	_halos = _multimesh("Halos", quad, t_halos, _materiau(CHAUD, 0.55, _disque(), true))
	_flaques = _multimesh("Flaques", quad, t_flaques, _materiau(CHAUD, 0.38, _disque(), false))
	_fenetres = _multimesh("Fenetres", quad, fenetres, _materiau_chaud(Color(1.0, 0.84, 0.5), _disque_large()))
	# Lucioles : de petits points jaune-vert qui voltigent près des buissons et des fleurs.
	var t_lucioles: Array[Transform3D] = []
	for i in LUCIOLES:
		var c: Vector2 = coins[i % coins.size()] if not coins.is_empty() else Vector2.ZERO
		var p := c + Vector2(_hasard.randf_range(-1.6, 1.6), _hasard.randf_range(-1.6, 1.6))
		var h: float = sol.call(p) + _hasard.randf_range(0.35, 1.5)
		t_lucioles.append(Transform3D(Basis.from_scale(Vector3.ONE * _hasard.randf_range(0.1, 0.16)), Vector3(p.x, h, p.y)))
	var m_lucioles := _materiau(Color(0.9, 1.0, 0.55), 1.0, _disque(), true)
	m_lucioles.set_shader_parameter("voltige", 0.5)
	m_lucioles.set_shader_parameter("scintille", 0.8)
	_lucioles = _multimesh("Lucioles", quad, t_lucioles, m_lucioles)
	appliquer(nuit)


## Règle l'intensité (0 : jour, rien ne se voit ; 1 : nuit).
func appliquer(v: float) -> void:
	nuit = clampf(v, 0.0, 1.0)
	visible = nuit > 0.01
	for m in _materiaux:
		m.set_shader_parameter("nuit", nuit)
	for m in _materiaux_chauds:
		m.albedo_color.a = smoothstep(0.15, 0.8, nuit)
	if _materiau_lune:
		_materiau_lune.albedo_color = Color(1, 1, 1, smoothstep(0.25, 0.9, nuit))
	# Les étoiles et les lucioles n'arrivent qu'à la vraie nuit (pas en plein crépuscule).
	for mm: MultiMeshInstance3D in [_etoiles, _lucioles]:
		if mm:
			(mm.material_override as ShaderMaterial).set_shader_parameter("nuit", smoothstep(0.45, 1.0, nuit))


func _process(_delta: float) -> void:
	# La voûte suit la caméra : les étoiles et la lune restent « à l'infini ».
	var cam := camera if camera and is_instance_valid(camera) and camera.is_inside_tree() else get_viewport().get_camera_3d()
	if cam and _ciel:
		_ciel.global_position = cam.global_position


## Nombre de lumières de chaque sorte (tests).
func compter(nom: String) -> int:
	var mm := get_node_or_null(NodePath(nom)) as MultiMeshInstance3D
	if mm == null:
		mm = _ciel.get_node_or_null(NodePath(nom)) as MultiMeshInstance3D
	return mm.multimesh.instance_count if mm else 0


# --- Ciel -------------------------------------------------------------------------------------

func _construire_etoiles() -> void:
	var t: Array[Transform3D] = []
	var k := 0
	while t.size() < ETOILES and k < ETOILES * 4:
		k += 1
		# Réparties sur la voûte au-dessus de 9° (les arbres et la clôture cachent l'horizon).
		var a := _hasard.randf() * TAU
		var h := asin(_hasard.randf_range(sin(deg_to_rad(9.0)), 1.0))
		var d := Vector3(cos(h) * cos(a), sin(h), cos(h) * sin(a))
		if d.normalized().dot(DIRECTION_LUNE.normalized()) > 0.985:
			continue  # pas d'étoile sur la lune
		var taille := _hasard.randf_range(0.55, 1.25) * (1.6 if _hasard.randf() < 0.1 else 1.0)
		t.append(Transform3D(Basis.from_scale(Vector3.ONE * taille), d * RAYON_CIEL))
	var m := _materiau(Color(1.0, 0.97, 0.86), 1.25, _disque(), true)
	m.set_shader_parameter("scintille", 0.55)
	_etoiles = _multimesh("Etoiles", QuadMesh.new(), t, m, _ciel)
	_etoiles.multimesh.custom_aabb = AABB(Vector3.ONE * -RAYON_CIEL, Vector3.ONE * RAYON_CIEL * 2.0)


func _construire_lune() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * TAILLE_LUNE
	_materiau_lune = StandardMaterial3D.new()
	_materiau_lune.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materiau_lune.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materiau_lune.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_materiau_lune.albedo_texture = _texture_de_lune()
	_materiau_lune.disable_fog = true
	_materiau_lune.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_materiau_lune.disable_receive_shadows = true
	_lune = MeshInstance3D.new()
	_lune.name = "Lune"
	_lune.mesh = quad
	_lune.material_override = _materiau_lune
	_lune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lune.position = DIRECTION_LUNE.normalized() * (RAYON_CIEL - 6.0)
	_ciel.add_child(_lune)


# --- Briques ----------------------------------------------------------------------------------

func _materiau(c: Color, intensite: float, forme: Texture2D, face_camera: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("couleur", c)
	m.set_shader_parameter("intensite", intensite)
	m.set_shader_parameter("forme", forme)
	m.set_shader_parameter("face_camera", face_camera)
	m.set_shader_parameter("nuit", nuit)
	_materiaux.append(m)
	return m


## Une surface chaude, sans éclairage, qui apparaît avec la nuit (fenêtres, verre des lanternes).
func _materiau_chaud(c: Color, forme: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c, 0.0)
	m.albedo_texture = forme
	m.disable_fog = true
	m.disable_receive_shadows = true
	_materiaux_chauds.append(m)
	return m


func _multimesh(nom: String, maillage: Mesh, transformations: Array[Transform3D], m: Material, parent: Node3D = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = maillage
	mm.instance_count = transformations.size()
	for i in transformations.size():
		mm.set_instance_transform(i, transformations[i])
		mm.set_instance_custom_data(i, Color(_hasard.randf(), 0, 0, 0))
	var aabb := AABB()
	for i in transformations.size():
		var o := transformations[i].origin
		aabb = AABB(o, Vector3.ZERO) if i == 0 else aabb.expand(o)
	mm.custom_aabb = aabb.grow(3.0)
	var mi := MultiMeshInstance3D.new()
	mi.name = nom
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(mi)
	return mi


## Un disque blanc très doux (lumière) : opaque au centre, qui s'efface vers le bord.
static func _disque() -> ImageTexture:
	if _texture_disque == null:
		var n := 64
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var r := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
				var a := pow(clampf(1.0 - r, 0.0, 1.0), 1.8)
				im.set_pixel(x, y, Color(1, 1, 1, a))
		im.generate_mipmaps()
		_texture_disque = ImageTexture.create_from_image(im)
	return _texture_disque


## Une fenêtre éclairée : presque pleine, adoucie seulement au bord (cachée par le cadre).
func _disque_large() -> ImageTexture:
	var n := 32
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var q := (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)).abs() * 2.0
			var a := 1.0 - smoothstep(0.75, 1.0, maxf(q.x, q.y))
			# Un peu plus clair au milieu, comme une lampe dans la pièce.
			var c := lerpf(0.75, 1.0, 1.0 - clampf(Vector2(q.x, q.y * 0.8).length(), 0.0, 1.0))
			im.set_pixel(x, y, Color(c, c, c, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


static func _pleine() -> ImageTexture:
	if _texture_pleine == null:
		var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_texture_pleine = ImageTexture.create_from_image(im)
	return _texture_pleine


## La lune : un disque crème avec deux taches douces et un halo lilas, bord lissé.
static func _texture_de_lune() -> ImageTexture:
	if _texture_lune == null:
		var n := 128
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var creme := Color(1.0, 0.97, 0.86)
		var tache := Color(0.93, 0.89, 0.86)
		var halo := Color(0.86, 0.82, 1.0)
		for y in n:
			for x in n:
				var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var r := p.length()
				var rayon := 0.42
				var c := creme
				for t in [[Vector2(-0.12, -0.08), 0.1], [Vector2(0.14, 0.12), 0.07], [Vector2(0.05, -0.2), 0.05]]:
					var dt := p.distance_to(t[0]) / float(t[1])
					c = c.lerp(tache, (1.0 - smoothstep(0.7, 1.0, dt)) * 0.8)
				var dedans := clampf((rayon - r) * n * 0.5 + 0.5, 0.0, 1.0)
				var a_halo := pow(clampf(1.0 - (r - rayon) / (1.0 - rayon), 0.0, 1.0), 2.2) * 0.45
				var couleur := halo.lerp(c, dedans)
				im.set_pixel(x, y, Color(couleur, maxf(dedans, a_halo)))
		im.generate_mipmaps()
		_texture_lune = ImageTexture.create_from_image(im)
	return _texture_lune
