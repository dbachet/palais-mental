class_name FeuDeCamp
extends Node3D
## Le feu de camp de la montagne (lot 11 de la feuille de route 2, demande de l'enfant : « montagne + feu
## de camp ») : des flammes douces qui dansent, des braises qui montent, une flaque de lumière chaude au
## sol et un halo, une vraie petite lumière chaude, et le crépitement (Sons.jouer_boucle, plus fort près
## du feu). Les pierres et les bûches sont dans le décor fusionné de la montagne (decor()).
##
## `allumer()` fait prendre le feu en douceur (force de 0 à 1) ; `regler_nuit(v)` (0 jour, 1 nuit) rend la
## lumière plus présente la nuit : la nuit, le camp est éclairé par le feu (et les étoiles), jamais noir.
## Toujours doux : flammes lentes et pastel, son très bas.
##
## Budget (PLAN §7) : flammes (un maillage de trois quads, un shader), halo et flaque (un appel chacun,
## lueur_nuit.gdshader), braises (CPUParticles3D), une OmniLight3D sans ombre ; rien n'est dessiné éteint.
## Repère : l'origine au sol, au milieu du foyer.

const SHADER_FLAMME := preload("res://scripts/monde/flamme.gdshader")
const SHADER_LUEUR := preload("res://scripts/nuit/lueur_nuit.gdshader")
## Les flammes : hauteur et largeur (m) ; le foyer : rayon du cercle de pierres (m).
const HAUTEUR_FLAMMES := 1.05
const LARGEUR_FLAMMES := 0.95
const RAYON_PIERRES := 0.62
## Le feu prend en tant de secondes.
const DUREE_ALLUMAGE := 1.6
const CHAUD := Color(1.0, 0.72, 0.42)
## Le crépitement : plein près du feu, plus rien au-delà de PORTEE_SON m.
const PORTEE_SON := 14.0

## Vrai quand le feu est allumé (même pendant qu'il prend).
var allume := false
## La force du feu (0 : éteint, 1 : bien pris), et la nuit (0 à 1).
var force := 0.0
var nuit := 0.0
## Où l'on écoute le feu (la caméra ou la joueuse) : le crépitement suit la distance ; null : pas de son.
var oreille: Node3D

var _flammes: MeshInstance3D
var _matiere_flammes: ShaderMaterial
var _halo: MeshInstance3D
var _flaque: MeshInstance3D
var _braises: CPUParticles3D
var _lumiere: OmniLight3D
var _matieres_lueur: Array[ShaderMaterial] = []


func _ready() -> void:
	if _flammes == null:
		construire()


func construire() -> void:
	# Les flammes : trois quads verticaux croisés (UV.y de 0 en bas à 1 en haut).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := PI * k / 3.0
		var cote := Vector3(cos(a), 0.0, sin(a)) * LARGEUR_FLAMMES * 0.5
		var n := Vector3(-sin(a), 0.0, cos(a))
		var coins := [[-cote, Vector2(0, 0)], [cote, Vector2(1, 0)], [cote + Vector3.UP * HAUTEUR_FLAMMES, Vector2(1, 1)],
				[-cote + Vector3.UP * HAUTEUR_FLAMMES, Vector2(0, 1)]]
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(n)
			st.set_uv(coins[i][1])
			st.add_vertex((coins[i][0] as Vector3) + Vector3(0, 0.08, 0))
	_flammes = MeshInstance3D.new()
	_flammes.name = "Flammes"
	_flammes.mesh = st.commit()
	_matiere_flammes = ShaderMaterial.new()
	_matiere_flammes.shader = SHADER_FLAMME
	_flammes.material_override = _matiere_flammes
	_flammes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flammes)
	# Le halo (tourné vers la caméra) et la flaque de lumière chaude au sol.
	var quad := QuadMesh.new()
	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	_halo.mesh = quad
	_halo.material_override = _matiere_lueur(true)
	_halo.scale = Vector3.ONE * 2.6
	_halo.position = Vector3(0, 0.55, 0)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	_flaque = MeshInstance3D.new()
	_flaque.name = "Flaque"
	_flaque.mesh = quad
	_flaque.material_override = _matiere_lueur(false)
	_flaque.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * 9.0), Vector3(0, 0.05, 0))
	_flaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flaque)
	# Les braises : quelques petits points orange qui montent en tournoyant.
	_braises = CPUParticles3D.new()
	_braises.name = "Braises"
	_braises.amount = 12
	_braises.lifetime = 1.8
	_braises.emitting = false
	var point := QuadMesh.new()
	point.size = Vector2.ONE * 0.045
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.74, 0.4)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_receive_shadows = true
	point.material = m
	_braises.mesh = point
	_braises.position = Vector3(0, 0.3, 0)
	_braises.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_braises.emission_sphere_radius = 0.25
	_braises.direction = Vector3.UP
	_braises.spread = 18.0
	_braises.gravity = Vector3(0, 0.35, 0)
	_braises.initial_velocity_min = 0.35
	_braises.initial_velocity_max = 0.7
	_braises.tangential_accel_min = -0.4
	_braises.tangential_accel_max = 0.4
	var rampe := Gradient.new()
	rampe.set_color(0, Color(1.0, 0.85, 0.5, 1.0))
	rampe.set_color(1, Color(1.0, 0.5, 0.45, 0.0))
	_braises.color_ramp = rampe
	_braises.local_coords = false
	add_child(_braises)
	# Une vraie petite lumière chaude, sans ombre (le camp la nuit, les visages autour du feu).
	_lumiere = OmniLight3D.new()
	_lumiere.name = "Lumiere"
	_lumiere.light_color = CHAUD
	_lumiere.omni_range = 6.5
	_lumiere.omni_attenuation = 1.2
	_lumiere.shadow_enabled = false
	_lumiere.position = Vector3(0, 0.9, 0)
	add_child(_lumiere)
	_appliquer(0.0)


func _matiere_lueur(face_camera: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_LUEUR
	m.set_shader_parameter("couleur", CHAUD)
	m.set_shader_parameter("forme", DecorNuit._disque())
	m.set_shader_parameter("face_camera", face_camera)
	m.set_shader_parameter("intensite", 1.0)
	_matieres_lueur.append(m)
	return m


## Les pierres du foyer et les bûches croisées, dans l'assembleur `a` (repère du lieu), autour de `centre`.
static func decor(a: Assembleur, centre: Vector3) -> void:
	var gris := [Color(0.74, 0.72, 0.8), Color(0.82, 0.8, 0.86), Color(0.66, 0.64, 0.74)]
	for k in 11:
		var angle := TAU * k / 11.0
		var pierre := SphereMesh.new()
		pierre.radial_segments = 7
		pierre.rings = 4
		pierre.radius = 0.15
		pierre.height = 0.2
		var t := Transform3D(Basis(Vector3.UP, angle * 1.7).scaled(Vector3(1.0, 1.0, 1.25)),
				centre + Vector3(cos(angle), 0.0, sin(angle)) * RAYON_PIERRES + Vector3(0, 0.07, 0))
		a.ajouter_forme(pierre, t, gris[k % gris.size()])
	# Un lit de braises sombres, et quatre bûches croisées en tipi bas.
	var cendres := CylinderMesh.new()
	cendres.top_radius = 0.42
	cendres.bottom_radius = 0.5
	cendres.height = 0.04
	cendres.radial_segments = 10
	cendres.rings = 1
	a.ajouter_forme(cendres, Transform3D(Basis(), centre + Vector3(0, 0.02, 0)), Color(0.5, 0.42, 0.46))
	for k in 4:
		var angle := TAU * k / 4.0 + 0.4
		var buche := CylinderMesh.new()
		buche.top_radius = 0.055
		buche.bottom_radius = 0.065
		buche.height = 0.7
		buche.radial_segments = 6
		buche.rings = 1
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var b := Basis(dir.cross(Vector3.UP).normalized(), deg_to_rad(62.0)) if k % 2 == 0 \
				else Basis(dir.cross(Vector3.UP).normalized(), deg_to_rad(-62.0))
		a.ajouter_forme(buche, Transform3D(b, centre + dir * 0.12 + Vector3(0, 0.2, 0)), Color(0.72, 0.52, 0.42) if k % 2 == 0 else Color(0.8, 0.6, 0.46))


## Le feu prend (doucement) ; `tout_de_suite` : déjà bien pris (on arrive la nuit, les enfants l'ont allumé).
func allumer(tout_de_suite := false) -> void:
	if allume and not tout_de_suite:
		return
	allume = true
	if tout_de_suite:
		force = 1.0
	_appliquer(0.0)


## La nuit (0 jour, 1 nuit) : la lumière du feu compte plus.
func regler_nuit(v: float) -> void:
	nuit = clampf(v, 0.0, 1.0)
	_appliquer(0.0)


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s : le feu qui prend, la lumière qui vacille, le son selon la distance.
func avancer(delta: float) -> void:
	if allume and force < 1.0:
		force = minf(1.0, force + delta / DUREE_ALLUMAGE)
	_appliquer(delta)


func _appliquer(_delta: float) -> void:
	if _flammes == null:
		return
	var montre := force > 0.001
	_flammes.visible = montre
	_halo.visible = montre
	_flaque.visible = montre
	_lumiere.visible = montre
	if _braises.emitting != (force > 0.5):
		_braises.emitting = force > 0.5
	_matiere_flammes.set_shader_parameter("force", force)
	var t := Time.get_ticks_msec() / 1000.0
	var vacille := 1.0 + 0.06 * sin(t * 7.3) + 0.04 * sin(t * 12.1 + 1.3)
	_lumiere.light_energy = force * lerpf(0.35, 1.5, nuit) * vacille
	(_halo.material_override as ShaderMaterial).set_shader_parameter("nuit", force * lerpf(0.18, 0.7, nuit))
	(_flaque.material_override as ShaderMaterial).set_shader_parameter("nuit", force * lerpf(0.12, 0.62, nuit) * vacille)
	_regler_son()


## Le crépitement : seulement allumé, plus fort près du feu (la distance à `oreille`).
func _regler_son() -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons == null or not is_inside_tree():
		return
	if force <= 0.001 or oreille == null or not is_instance_valid(oreille) or not oreille.is_inside_tree():
		if sons.boucle == "crepite":
			sons.arreter_boucle()
		return
	var d := oreille.global_position.distance_to(global_position)
	var f := force * clampf(1.0 - (d - 2.0) / (PORTEE_SON - 2.0), 0.0, 1.0)
	if f <= 0.01:
		if sons.boucle == "crepite":
			sons.arreter_boucle()
	elif sons.boucle != "crepite":
		sons.jouer_boucle("crepite", f)
	else:
		sons.regler_boucle(f)


func _exit_tree() -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons and sons.boucle == "crepite":
		sons.arreter_boucle()
