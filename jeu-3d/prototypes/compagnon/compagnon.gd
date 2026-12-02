extends Node3D
## Prototype « compagnon » : un petit esprit kawaii entièrement fait par code (aucun modèle à télécharger).
##
## Trois espèces : « fee » (fée-boule), « lapin » (lapin-nuage), « dragon » (mini-dragon pastel).
## Corps rond pastel, grands yeux noirs à reflets blancs, joues roses, petite bouche, ailes
## translucides qui battent, une ombre douce au sol et une traînée d'étincelles (Particle Pack).
##
## Repère : l'origine du nœud est le point au sol ; le corps flotte à « altitude » m au-dessus.
## Le compagnon regarde vers +Z local (comme ModelePersonnage).
## Animation : poser(t) place tout à l'instant t (s) ; _process l'appelle si « anime » est vrai.

const ETOILE := "res://assets/kenney/particle-pack/star_06.png"

## Espèce : fee, lapin ou dragon.
var espece := "fee"
## Hauteur du centre du corps au-dessus du sol (m).
var altitude := 0.85
## Rayon du corps (m) : 0,11 m, à peu près la taille de la tête de la fille.
var rayon := 0.11
## Décalage de phase (s) pour que plusieurs compagnons ne battent pas ensemble.
var phase := 0.0
var anime := true
var etincelles := true

var _temps := 0.0
var _corps: Node3D  # tout ce qui flotte
var _ombre: MeshInstance3D
var _ailes: Array[Node3D] = []  # pivots d'ailes (signe dans la méta « cote »)
var _antenne: Node3D
var _queue: Node3D
var _particules: CPUParticles3D

const PALETTES := {
	"fee": {"corps": Color(1.0, 0.80, 0.86), "aile": Color(0.72, 0.62, 1.0), "bord": Color(1.0, 0.96, 1.0),
			"accent": Color(1.0, 0.85, 0.35), "joues": Color(1.0, 0.55, 0.66)},
	"lapin": {"corps": Color(0.95, 0.97, 1.0), "aile": Color(0.70, 0.88, 1.0), "bord": Color(1.0, 1.0, 1.0),
			"accent": Color(1.0, 0.72, 0.82), "joues": Color(1.0, 0.58, 0.70), "nuage": Color(0.78, 0.89, 1.0)},
	"dragon": {"corps": Color(0.68, 0.93, 0.80), "aile": Color(0.82, 0.74, 1.0), "bord": Color(0.93, 0.86, 1.0),
			"accent": Color(1.0, 0.93, 0.74), "joues": Color(1.0, 0.60, 0.66), "ventre": Color(1.0, 0.95, 0.80)},
}


func _ready() -> void:
	construire()


func construire() -> void:
	var pal: Dictionary = PALETTES.get(espece, PALETTES["fee"])
	_corps = Node3D.new()
	_corps.name = "Corps"
	add_child(_corps)
	var R := rayon
	# Corps : une boule un peu aplatie
	var boule := _mi(_sphere(R, 28, 14), _mat(pal["corps"], 0.75))
	boule.scale = Vector3(1.0, 0.93, 0.97)
	_corps.add_child(boule)
	_visage(pal)
	match espece:
		"lapin":
			_lapin(pal)
		"dragon":
			_dragon(pal)
		_:
			_fee(pal)
	_ombre_douce()
	if etincelles:
		_traine(pal)
	poser(0.0)


# --- Visage -----------------------------------------------------------------------------

func _sur_corps(direction: Vector3, enfoncement := 0.985) -> Vector3:
	var d := direction.normalized()
	return Vector3(d.x * rayon, d.y * rayon * 0.93, d.z * rayon * 0.97) * enfoncement


func _vers(direction: Vector3) -> Basis:
	# local +Z selon la direction (Basis.looking_at oriente -Z vers la cible)
	return Basis.looking_at(-direction.normalized(), Vector3.UP)


func _visage(pal: Dictionary) -> void:
	var R := rayon
	var noir := _mat(Color(0.13, 0.09, 0.16), 0.25)
	noir.metallic_specular = 0.8
	var blanc := _mat_plat(Color(1, 1, 1))
	for cote in [-1.0, 1.0]:
		var dir := Vector3(0.36 * cote, 0.06, 0.93)
		var pivot := Node3D.new()
		pivot.position = _sur_corps(dir, 0.955)
		pivot.basis = _vers(dir)
		_corps.add_child(pivot)
		var oeil := _mi(_sphere(R * 0.205, 18, 10), noir)
		oeil.scale = Vector3(0.95, 1.28, 0.5)
		pivot.add_child(oeil)
		var reflet := _mi(_sphere(R * 0.072, 10, 6), blanc)
		reflet.position = Vector3(-R * 0.055, R * 0.09, R * 0.085)
		pivot.add_child(reflet)
		var petit := _mi(_sphere(R * 0.036, 8, 5), blanc)
		petit.position = Vector3(R * 0.06, -R * 0.085, R * 0.08)
		pivot.add_child(petit)
		# Joue rose (disque aplati, un peu transparent)
		var dj := Vector3(0.62 * cote, -0.16, 0.77)
		var joue := _mi(_sphere(R * 0.16, 14, 6), _mat_plat(Color(pal["joues"], 0.75)))
		joue.position = _sur_corps(dj, 0.975)
		joue.basis = _vers(dj).scaled(Vector3(1.0, 0.62, 0.22))
		_corps.add_child(joue)
	# Petite bouche en sourire (un « u »)
	var points: Array[Vector3] = []
	for i in 9:
		var a := lerpf(deg_to_rad(205), deg_to_rad(335), i / 8.0)
		var p := Vector3(cos(a) * 0.15, -0.17 + sin(a) * 0.09 + 0.09, 1.0)
		points.append(_sur_corps(p, 1.003))
	_corps.add_child(_mi(_tube(points, R * 0.022), _mat(Color(0.45, 0.18, 0.26), 0.6)))


# --- Espèces -----------------------------------------------------------------------------

func _fee(pal: Dictionary) -> void:
	var R := rayon
	# Antenne courbe terminée par une étoile dorée
	_antenne = Node3D.new()
	_antenne.position = _sur_corps(Vector3(0, 1, 0.1), 0.96)
	_corps.add_child(_antenne)
	var pts: Array[Vector3] = []
	for i in 7:
		var s := i / 6.0
		pts.append(Vector3(0, s * R * 0.75, sin(s * PI * 0.8) * R * 0.28 - s * R * 0.05))
	_antenne.add_child(_mi(_tube(pts, R * 0.035), _mat(pal["corps"].darkened(0.08), 0.7)))
	var etoile := _mi(_etoile(R * 0.36, R * 0.16, R * 0.12), _mat_brillant(pal["accent"]))
	etoile.position = pts[-1] + Vector3(0, R * 0.22, 0)
	etoile.rotation.z = deg_to_rad(8)
	_antenne.add_child(etoile)
	# Petite mèche-boucle sur le front : deux mini boules
	# Ailes de fée : une grande en haut, une petite en bas, de chaque côté
	_aile(pal, Vector3(0.40, 0.25, -0.80), R * 1.45, R * 0.62, 38.0, "fee", 1.0)
	_aile(pal, Vector3(0.40, -0.05, -0.82), R * 0.95, R * 0.42, -22.0, "fee", 0.9)


func _lapin(pal: Dictionary) -> void:
	var R := rayon
	var mat := _mat(pal["corps"], 0.8)
	var rose := _mat(pal["accent"], 0.8)
	_antenne = Node3D.new()  # les oreilles se balancent comme l'antenne
	_antenne.position = _sur_corps(Vector3(0, 1, -0.05), 0.9)
	_corps.add_child(_antenne)
	for cote in [-1.0, 1.0]:
		var oreille := Node3D.new()
		oreille.position = Vector3(cote * R * 0.36, 0, 0)
		oreille.rotation = Vector3(deg_to_rad(-8), 0, deg_to_rad(-cote * 16))
		_antenne.add_child(oreille)
		var o := _mi(_capsule(R * 0.27, R * 1.35), mat)
		o.position.y = R * 0.55
		o.scale = Vector3(1.0, 1.0, 0.55)
		oreille.add_child(o)
		var dedans := _mi(_capsule(R * 0.15, R * 0.95), rose)
		dedans.position = Vector3(0, R * 0.6, R * 0.09)
		dedans.scale = Vector3(1.0, 1.0, 0.35)
		oreille.add_child(dedans)
	# Petite étoile-barrette à la base d'une oreille
	var barrette := _mi(_etoile(R * 0.2, R * 0.09, R * 0.08), _mat_brillant(Color(1.0, 0.85, 0.35)))
	barrette.position = _sur_corps(Vector3(0.45, 0.85, 0.35), 1.02)
	barrette.rotation.z = deg_to_rad(-15)
	_corps.add_child(barrette)
	# Nuage sous le corps : des boules bleu ciel
	var nuage := _mat(pal["nuage"], 0.9)
	for d in [Vector3(0, -0.78, 0.15), Vector3(0.55, -0.7, 0.1), Vector3(-0.55, -0.7, 0.1),
			Vector3(0.3, -0.75, -0.5), Vector3(-0.3, -0.75, -0.5), Vector3(0.85, -0.45, -0.1), Vector3(-0.85, -0.45, -0.1)]:
		var b := _mi(_sphere(R * (0.42 if absf(d.x) < 0.7 else 0.32), 16, 8), nuage)
		b.position = d * R
		_corps.add_child(b)
	# Queue pompon
	var pompon := _mi(_sphere(R * 0.24, 12, 6), mat)
	pompon.position = _sur_corps(Vector3(0, -0.2, -1), 1.05)
	_corps.add_child(pompon)
	# Petites ailes rondes
	_aile(pal, Vector3(0.42, 0.15, -0.85), R * 0.95, R * 0.55, 28.0, "rond", 1.0)


func _dragon(pal: Dictionary) -> void:
	var R := rayon
	var creme := _mat(pal["ventre"], 0.8)
	# Ventre crème (sous la bouche)
	var ventre := _mi(_sphere(R * 0.45, 18, 8), creme)
	ventre.position = _sur_corps(Vector3(0, -0.75, 0.66), 0.9)
	ventre.basis = _vers(Vector3(0, -0.75, 0.66)).scaled(Vector3(1.0, 0.7, 0.3))
	_corps.add_child(ventre)
	# Deux petites cornes et une crête
	_antenne = Node3D.new()
	_antenne.position = Vector3.ZERO
	_corps.add_child(_antenne)
	for cote in [-1.0, 1.0]:
		var d := Vector3(0.45 * cote, 0.85, 0.05)
		var corne := _mi(_cone(R * 0.17, R * 0.55), creme)
		corne.position = _sur_corps(d, 1.05)
		corne.rotation = Vector3(deg_to_rad(-12), 0, deg_to_rad(-cote * 26))
		_antenne.add_child(corne)
	var crete := _mat(pal["corps"].darkened(0.12).lerp(Color(0.55, 0.85, 0.9), 0.3), 0.7)
	for i in 4:
		var a := deg_to_rad(70 - i * 30)
		var d := Vector3(0, sin(a), -cos(a))
		var pointe := _mi(_cone(R * (0.2 - i * 0.025), R * (0.42 - i * 0.05)), crete)
		pointe.position = _sur_corps(d, 1.06)
		pointe.basis = Basis(Vector3(1, 0, 0), -(PI * 0.5 - a)).scaled(Vector3(0.45, 1.0, 1.0))
		_corps.add_child(pointe)
	# Queue courbée terminée par une pointe en cœur (deux petites boules)
	_queue = Node3D.new()
	_queue.position = _sur_corps(Vector3(0, -0.55, -0.85), 0.9)
	_corps.add_child(_queue)
	var pts: Array[Vector3] = []
	for i in 8:
		var s := i / 7.0
		pts.append(Vector3(sin(s * PI) * R * 0.25, -s * R * 0.25 + s * s * R * 0.55, -s * R * 1.0))
	_queue.add_child(_mi(_tube(pts, R * 0.11, R * 0.05), _mat(pal["corps"], 0.75)))
	var bout := _mi(_cone(R * 0.12, R * 0.22), crete)
	bout.position = pts[-1]
	bout.rotation.x = deg_to_rad(-60)
	_queue.add_child(bout)
	# Ailes de chauve-souris pastel
	_aile(pal, Vector3(0.45, 0.30, -0.78), R * 1.35, R * 0.75, 30.0, "dragon", 1.0)


# --- Ailes ------------------------------------------------------------------------------

## Une paire d'ailes (gauche et droite) attachées au dos, au point « direction » du corps.
func _aile(pal: Dictionary, direction: Vector3, longueur: float, largeur: float, elevation: float,
		forme: String, opacite: float) -> void:
	for cote in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = _sur_corps(Vector3(direction.x * cote, direction.y, direction.z), 0.9)
		pivot.set_meta("cote", cote)
		_corps.add_child(pivot)
		var mi := _mi(_maillage_aile(longueur, largeur, elevation, forme, cote, pal, opacite), _mat_aile())
		pivot.add_child(mi)
		_ailes.append(pivot)


func _maillage_aile(L: float, W: float, elevation: float, forme: String, cote: float,
		pal: Dictionary, opacite: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 36
	var a := L * 0.5
	var bord: Array[Vector2] = []
	for i in n:
		var t := TAU * i / n
		var rapport := (1.0 + cos(t)) * 0.5  # 0 à l'attache, 1 au bout
		var y := sin(t) * W * (0.45 + 0.55 * rapport)
		var x := a + a * cos(t)
		if forme == "dragon" and sin(t) < -0.05:
			# bord inférieur festonné (trois pointes)
			var f := absf(sin(t * 3.0 + 0.4))
			y *= 0.35 + 0.65 * f
		if forme == "rond":
			y = sin(t) * W * (0.75 + 0.25 * rapport)
		bord.append(Vector2(x, y))
	var centre := Vector2(a * 0.95, 0.0)
	var rot := deg_to_rad(elevation)
	var c_centre := Color(pal["aile"], 0.35 * opacite)
	var c_bord := Color(pal["bord"].lerp(pal["aile"], 0.25), 0.95 * opacite)
	var c_milieu := Color(pal["aile"], 0.62 * opacite)
	var vers3 := func(p: Vector2) -> Vector3:
		var q := p.rotated(rot)
		return Vector3(q.x * cote, q.y, 0.0)
	for i in n:
		var p0: Vector2 = bord[i]
		var p1: Vector2 = bord[(i + 1) % n]
		var m0 := centre.lerp(p0, 0.72)
		var m1 := centre.lerp(p1, 0.72)
		# centre -> anneau du milieu
		st.set_color(c_centre); st.add_vertex(vers3.call(centre))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m0))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m1))
		# anneau du milieu -> bord (bord plus clair et plus opaque)
		st.set_color(c_milieu); st.add_vertex(vers3.call(m0))
		st.set_color(c_bord); st.add_vertex(vers3.call(p0))
		st.set_color(c_bord); st.add_vertex(vers3.call(p1))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m0))
		st.set_color(c_bord); st.add_vertex(vers3.call(p1))
		st.set_color(c_milieu); st.add_vertex(vers3.call(m1))
	return st.commit()


# --- Ombre et étincelles ---------------------------------------------------------------

func _ombre_douce() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.35, 0.2, 0.3, 0.42))
	g.set_color(1, Color(0.35, 0.2, 0.3, 0.0))
	g.add_point(0.55, Color(0.35, 0.2, 0.3, 0.22))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var plan := PlaneMesh.new()
	plan.size = Vector2(rayon * 3.2, rayon * 3.2)
	_ombre = _mi(plan, m)
	_ombre.position.y = 0.006
	add_child(_ombre)


func _traine(pal: Dictionary) -> void:
	var p := CPUParticles3D.new()
	p.name = "Etincelles"
	p.amount = 30
	p.lifetime = 1.3
	p.local_coords = false
	p.preprocess = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = rayon * 0.7
	p.direction = Vector3(0, -1, -0.4)
	p.spread = 50.0
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.09
	p.gravity = Vector3(0, -0.12, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.4))
	courbe.add_point(Vector2(0.2, 1.0))
	courbe.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = courbe
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	g.set_color(1, Color(pal["aile"], 0.0))
	g.add_point(0.5, Color(pal["accent"].lerp(Color(1, 0.75, 0.9), 0.4), 0.9))
	p.color_ramp = g
	var quad := QuadMesh.new()
	quad.size = Vector2(rayon * 0.7, rayon * 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _texture_etoile()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = m
	p.mesh = quad
	_corps.add_child(p)
	_particules = p


static var _etoile_alpha: ImageTexture

## L'étoile du Particle Pack est blanche sur fond noir, sans transparence : on en fait une étoile
## blanche dont l'opacité suit la luminosité (visible aussi sur les fonds clairs, sans mélange additif).
static func _texture_etoile() -> ImageTexture:
	if _etoile_alpha == null:
		var im: Image = (load(ETOILE) as Texture2D).get_image()
		im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(128, 128, Image.INTERPOLATE_BILINEAR)
		for y in im.get_height():
			for x in im.get_width():
				var l := im.get_pixel(x, y).get_luminance()
				im.set_pixel(x, y, Color(1, 1, 1, clampf(l * 1.3, 0.0, 1.0)))
		im.generate_mipmaps()
		_etoile_alpha = ImageTexture.create_from_image(im)
	return _etoile_alpha


# --- Animation --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if anime:
		_temps += delta
		poser(_temps)


## Pose à l'instant t (s) : flottement, battement d'ailes, balancement de l'antenne.
func poser(t: float) -> void:
	t += phase
	var flottement := sin(t * TAU / 1.6)
	_corps.position.y = altitude + flottement * rayon * 0.28
	_corps.rotation.z = sin(t * TAU / 3.2) * deg_to_rad(5)
	_corps.rotation.x = cos(t * TAU / 1.6) * deg_to_rad(3)
	var battement := sin(t * TAU * 2.5)  # 2,5 battements par seconde
	for pivot in _ailes:
		var cote: float = pivot.get_meta("cote")
		var angle := deg_to_rad(28.0 + battement * 32.0)
		pivot.rotation = Vector3(0, cote * angle, cote * deg_to_rad(battement * 6.0))
	if _antenne:
		_antenne.rotation.x = -cos(t * TAU / 1.6) * deg_to_rad(9)
	if _queue:
		_queue.rotation.y = sin(t * TAU / 1.4) * deg_to_rad(22)
	if _ombre:
		var s := 1.0 - flottement * 0.08
		_ombre.scale = Vector3(s, 1, s)


# --- Petites briques de maillage --------------------------------------------------------

func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _sphere(r: float, segments: int, anneaux: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = anneaux
	return s


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 14
	c.rings = 4
	return c


func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	# l'origine du cône à sa base
	var mi := c
	return mi


func _mat(c: Color, rugosite: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosite
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	return m


func _mat_plat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _mat_brillant(c: Color) -> StandardMaterial3D:
	var m := _mat(c, 0.35)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mat_aile() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


## Tube lisse le long de « points » (rayon r0 au début, r1 à la fin), extrémités arrondies.
func _tube(points: Array[Vector3], r0: float, r1 := -1.0) -> ArrayMesh:
	if r1 < 0.0:
		r1 = r0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cotes := 8
	var anneaux: Array = []
	var normales: Array = []
	var ref := Vector3.UP
	for i in points.size():
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if absf(t.dot(ref)) > 0.9:
			ref = Vector3.RIGHT
		var u := t.cross(ref).normalized()
		var v := t.cross(u).normalized()
		var r := lerpf(r0, r1, float(i) / (points.size() - 1))
		var anneau: Array[Vector3] = []
		var ns: Array[Vector3] = []
		for k in cotes:
			var a := TAU * k / cotes
			var d := u * cos(a) + v * sin(a)
			anneau.append(points[i] + d * r)
			ns.append(d)
		anneaux.append(anneau)
		normales.append(ns)
	for i in points.size() - 1:
		for k in cotes:
			var k2 := (k + 1) % cotes
			for pair in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
				st.set_normal(normales[pair[0]][pair[1]])
				st.add_vertex(anneaux[pair[0]][pair[1]])
	# bouts arrondis : de petites calottes (éventails)
	for bout in [[0, r0, -1.0], [points.size() - 1, r1, 1.0]]:
		var i: int = bout[0]
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized() * bout[2]
		var sommet: Vector3 = points[i] + t * float(bout[1]) * 0.8
		for k in cotes:
			var k2 := (k + 1) % cotes
			st.set_normal(t); st.add_vertex(sommet)
			st.set_normal(normales[i][k]); st.add_vertex(anneaux[i][k])
			st.set_normal(normales[i][k2]); st.add_vertex(anneaux[i][k2])
	var m := st.commit()
	return m


## Étoile à cinq branches, épaisse, dans le plan XY (face vers +Z).
func _etoile(r_ext: float, r_int: float, epaisseur: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for i in 10:
		var a := PI * 0.5 + PI * i / 5.0
		var r := r_ext if i % 2 == 0 else r_int
		pts.append(Vector2(cos(a), sin(a)) * r)
	var e := epaisseur * 0.5
	for i in 10:
		var p0 := pts[i]
		var p1 := pts[(i + 1) % 10]
		# faces avant et arrière légèrement bombées (centre en relief)
		st.set_normal(Vector3(0, 0, 1)); st.add_vertex(Vector3(0, 0, e * 1.6))
		st.set_normal(Vector3(p0.x, p0.y, r_ext * 0.8).normalized()); st.add_vertex(Vector3(p0.x, p0.y, e * 0.4))
		st.set_normal(Vector3(p1.x, p1.y, r_ext * 0.8).normalized()); st.add_vertex(Vector3(p1.x, p1.y, e * 0.4))
		st.set_normal(Vector3(0, 0, -1)); st.add_vertex(Vector3(0, 0, -e * 1.6))
		st.set_normal(Vector3(p1.x, p1.y, -r_ext * 0.8).normalized()); st.add_vertex(Vector3(p1.x, p1.y, -e * 0.4))
		st.set_normal(Vector3(p0.x, p0.y, -r_ext * 0.8).normalized()); st.add_vertex(Vector3(p0.x, p0.y, -e * 0.4))
		var n := Vector3(p1.y - p0.y, p0.x - p1.x, 0).normalized()
		for q in [Vector3(p0.x, p0.y, e * 0.4), Vector3(p0.x, p0.y, -e * 0.4), Vector3(p1.x, p1.y, -e * 0.4),
				Vector3(p0.x, p0.y, e * 0.4), Vector3(p1.x, p1.y, -e * 0.4), Vector3(p1.x, p1.y, e * 0.4)]:
			st.set_normal(n); st.add_vertex(q)
	return st.commit()
