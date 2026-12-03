class_name EffetsEau
extends Node3D
## Les effets de l'eau autour de la joueuse (lot 5 de la feuille de route 2, la mare ; resservira à la
## piscine) : enfant de Joueuse, qu'il écoute (signal `plouf`) et regarde (`etat_eau`).
## - Des ronds dans l'eau autour d'elle (un carré à plat sur la surface, shader ronds_eau.gdshader) :
##   doux quand elle patauge, plus nets quand elle nage, plus vifs quand elle avance. Cachés au sec.
## - Une éclaboussure à chaque « plouf » (entrée dans l'eau, petit bond, retombée) : GOUTTES petites
##   gouttes rondes qui jaillissent en couronne et retombent en pâlissant (un MultiMesh de petites
##   sphères, déplacées ici : un appel de dessin, caché le reste du temps).
## - Un petit son doux (« plouf », outils/sons.py) ; les petites éclaboussures pas plus d'une toutes
##   les ECART_SONS secondes.
## Tout est placé dans _process avec la position affichée (physique interpolée) : aucun tremblement.

const SHADER_RONDS := preload("res://scripts/monde/ronds_eau.gdshader")
## Côté du carré des ronds (m).
const TAILLE_RONDS := 1.5
## Nombre de gouttes, leur rayon (m), leur durée (s), la pesanteur qu'elles subissent (m/s²).
const GOUTTES := 18
const RAYON_GOUTTE := 0.035
const DUREE_GOUTTES := 0.8
const PESANTEUR := 9.0
## Intervalle minimal entre deux petits sons (s).
const ECART_SONS := 0.35

var joueuse: Joueuse
## Les ronds dans l'eau et les gouttes (tests, captures).
var ronds: MeshInstance3D
var gouttes: MultiMeshInstance3D
## Nombre d'éclaboussures depuis le début (tests).
var ploufs := 0

var _intensite := 0.0
var _depuis_son := 10.0
## Hauteur de la dernière surface d'eau (les ronds s'effacent sur place en sortant de l'eau).
var _niveau := NAN
## Gouttes : position et vitesse de chacune, temps écoulé depuis l'éclaboussure.
var _positions: Array[Vector3] = []
var _vitesses: Array[Vector3] = []
var _age := INF
var _alea := RandomNumberGenerator.new()


func _ready() -> void:
	name = "EffetsEau" if name.is_empty() else name
	# Hors du repère de la joueuse : les gouttes et les ronds sont placés dans le repère du monde.
	top_level = true
	transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	joueuse = get_parent() as Joueuse
	_alea.seed = 5
	ronds = MeshInstance3D.new()
	ronds.name = "Ronds"
	var plan := PlaneMesh.new()
	plan.size = Vector2(TAILLE_RONDS, TAILLE_RONDS)
	ronds.mesh = plan
	var m := ShaderMaterial.new()
	m.shader = SHADER_RONDS
	ronds.material_override = m
	ronds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ronds.visible = false
	add_child(ronds)
	gouttes = _creer_gouttes()
	add_child(gouttes)
	if joueuse:
		joueuse.plouf.connect(eclabousser)


func _creer_gouttes() -> MultiMeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = RAYON_GOUTTE
	sphere.height = RAYON_GOUTTE * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	sphere.material = m
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = sphere
	multi.instance_count = GOUTTES
	multi.visible_instance_count = 0
	var instance := MultiMeshInstance3D.new()
	instance.name = "Gouttes"
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visible = false
	return instance


## Une éclaboussure de force 0 à 1 au point `ou` de la surface, et le petit son.
func eclabousser(force: float, ou: Vector3) -> void:
	ploufs += 1
	_positions.clear()
	_vitesses.clear()
	var n := clampi(8 + int(round(10.0 * force)), 1, GOUTTES)
	for i in n:
		var angle := TAU * (i + _alea.randf() * 0.6) / n
		var rayon := _alea.randf_range(0.12, 0.28)
		var dehors := Vector3(cos(angle), 0.0, sin(angle))
		_positions.append(ou + dehors * rayon + Vector3.UP * 0.02)
		var montee := _alea.randf_range(lerpf(1.4, 2.2, force), lerpf(2.0, 3.2, force))
		_vitesses.append(dehors * _alea.randf_range(0.3, 0.7) + Vector3.UP * montee)
	_age = 0.0
	gouttes.multimesh.visible_instance_count = n
	gouttes.visible = true
	_poser_gouttes()
	_intensite = maxf(_intensite, 1.0)
	# Les petites éclaboussures (elle entre dans l'eau en marchant…) ne sonnent pas trop souvent ;
	# un bond ou une retombée sonne toujours.
	if _depuis_son >= ECART_SONS or force >= 0.6:
		_depuis_son = 0.0
		# Par le chemin : ce script est aussi compilé par des outils qui n'ont pas les autoloads.
		var sons := get_node_or_null("/root/Sons")
		if sons:
			sons.jouer("plouf")


## Avance les gouttes de `delta` secondes (appelé par _process, ou par les tests).
func avancer_gouttes(delta: float) -> void:
	if not gouttes.visible:
		return
	_age += delta
	if _age >= DUREE_GOUTTES:
		gouttes.visible = false
		gouttes.multimesh.visible_instance_count = 0
		return
	for i in _positions.size():
		_vitesses[i].y -= PESANTEUR * delta
		_positions[i] += _vitesses[i] * delta
	_poser_gouttes()


func _poser_gouttes() -> void:
	var u := clampf(_age / DUREE_GOUTTES, 0.0, 1.0)
	# Elles grossissent un peu en jaillissant, puis rapetissent et pâlissent en retombant.
	var taille := lerpf(0.8, 1.2, smoothstep(0.0, 0.2, u)) * lerpf(1.0, 0.5, smoothstep(0.4, 1.0, u))
	var couleur := Color(0.94, 0.98, 1.0, 0.9 * (1.0 - smoothstep(0.5, 1.0, u)))
	for i in _positions.size():
		gouttes.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * taille), _positions[i]))
		gouttes.multimesh.set_instance_color(i, couleur)


func _process(delta: float) -> void:
	_depuis_son += delta
	avancer_gouttes(delta)
	if joueuse == null or not is_instance_valid(joueuse):
		return
	var dans_l_eau := joueuse.etat_eau != "" and joueuse.zone_eau != null
	var voulu := 0.0
	if dans_l_eau:
		var vitesse := Vector2(joueuse.velocity.x, joueuse.velocity.z).length()
		voulu = (0.55 if joueuse.etat_eau == "nage" else 0.35) + clampf(vitesse, 0.0, 1.0) * 0.35
		_niveau = joueuse.zone_eau.niveau()
	_intensite = lerpf(_intensite, voulu, 1.0 - exp(-3.0 * delta))
	ronds.visible = _intensite > 0.02 and not is_nan(_niveau)
	if not ronds.visible:
		return
	var t := joueuse.get_global_transform_interpolated() if joueuse.is_inside_tree() and get_tree().physics_interpolation \
			else joueuse.global_transform
	ronds.global_position = Vector3(t.origin.x, _niveau + 0.012, t.origin.z)
	(ronds.material_override as ShaderMaterial).set_shader_parameter("intensite", _intensite)
