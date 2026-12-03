class_name ZoneEau
extends Area3D
## Une étendue d'eau où l'on peut entrer (lot 5 de la feuille de route 2, demande de l'enfant :
## « pouvoir aller dans la mare » ; faite pour resservir à la piscine du lot 10).
##
## - L'origine du nœud est au milieu de la surface de l'eau : `niveau()` est sa hauteur dans le monde.
## - Forme vue de dessus : « cercle » (`rayon`) ou « rectangle » (`taille`, côtés en x et z). Le fond
##   n'est pas ici : c'est le décor (couche 1) qui le donne, lu par un rayon (`fond()`) ; `profondeur`
##   n'est qu'un repli (et la hauteur du volume).
## - La joueuse (Joueuse) cherche à chaque pas la zone où elle est (`zone_en()`, groupe GROUPE) et en
##   déduit si elle patauge ou nage ; rien à brancher. Aucune collision : le volume (CollisionShape3D)
##   décrit seulement l'eau, sur aucune couche (il ne gêne ni les rayons, ni la caméra, ni les compagnons).
## - La surface (`construire_surface()`) : un disque ou un rectangle découpé en anneaux, avec le
##   shader doux eau.gdshader (teinte selon la profondeur, petites vagues, liseré d'écume au bord,
##   reflets) : un appel de dessin, sans ombre, sans lecture de l'écran ni de la profondeur (rendu Mobile).

const GROUPE := "zones_eau"
const SHADER := preload("res://scripts/monde/eau.gdshader")

@export_enum("cercle", "rectangle") var forme := "cercle"
@export var rayon := 3.0
@export var taille := Vector2(8.0, 4.0)
## Profondeur de repli (m), si aucun fond n'est trouvé sous un point ; hauteur du volume.
@export var profondeur := 1.0
## Couleurs de l'eau : au bord (peu profond) et au milieu (profond).
@export var couleur_bord := Color(0.62, 0.9, 0.97)
@export var couleur_fond := Color(0.36, 0.7, 0.92)

## La surface affichée (construire_surface()).
var surface: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUPE)
	# Rien à détecter ni à heurter : la joueuse interroge la zone elle-même (contient(), fond()).
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0
	if get_node_or_null("Volume") == null:
		var volume := CollisionShape3D.new()
		volume.name = "Volume"
		if forme == "cercle":
			var cylindre := CylinderShape3D.new()
			cylindre.radius = rayon
			cylindre.height = profondeur
			volume.shape = cylindre
		else:
			var boite := BoxShape3D.new()
			boite.size = Vector3(taille.x, profondeur, taille.y)
			volume.shape = boite
		volume.position.y = -profondeur * 0.5
		add_child(volume)


## Une mare ronde : centre de la surface (monde), rayon, profondeur de repli.
static func cercle(centre: Vector3, r: float, p: float) -> ZoneEau:
	var z := ZoneEau.new()
	z.forme = "cercle"
	z.rayon = r
	z.profondeur = p
	z.position = centre
	return z


## Un bassin rectangulaire (piscine) : centre de la surface (monde), côtés (x, z), profondeur de repli.
static func rectangle(centre: Vector3, cotes: Vector2, p: float) -> ZoneEau:
	var z := ZoneEau.new()
	z.forme = "rectangle"
	z.taille = cotes
	z.profondeur = p
	z.position = centre
	return z


## La zone d'eau qui contient le point `p` (monde), ou null.
static func zone_en(arbre: SceneTree, p: Vector3) -> ZoneEau:
	if arbre == null:
		return null
	for n in arbre.get_nodes_in_group(GROUPE):
		var z := n as ZoneEau
		if z and z.is_inside_tree() and z.contient(p):
			return z
	return null


## Hauteur de la surface (monde).
func niveau() -> float:
	return global_position.y


## Distance (m) du point `p` (monde, vu de dessus) au bord de l'eau : positive dedans, négative dehors.
func distance_au_bord(p: Vector3) -> float:
	var local := to_local(p)
	if forme == "cercle":
		return rayon - Vector2(local.x, local.z).length()
	return minf(taille.x * 0.5 - absf(local.x), taille.y * 0.5 - absf(local.z))


## Vrai si `p` (monde) est au-dessus de l'eau ou dedans (vu de dessus), pas trop haut ni sous le fond.
func contient(p: Vector3) -> bool:
	if distance_au_bord(p) < 0.0:
		return false
	var h := p.y - niveau()
	return h < 1.2 and h > -profondeur - 1.0


## Hauteur (monde) du fond sous `p` : le décor de la couche 1 touché par un rayon vertical
## (`exclus` : les corps à ignorer, par ex. la joueuse) ; à défaut, niveau() - profondeur.
func fond(p: Vector3, exclus: Array[RID] = []) -> float:
	var repli := niveau() - profondeur
	if not is_inside_tree():
		return repli
	var haut := Vector3(p.x, niveau() + 0.05, p.z)
	var bas := Vector3(p.x, niveau() - profondeur - 1.0, p.z)
	var q := PhysicsRayQueryParameters3D.create(haut, bas, 1, exclus)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return (r["position"] as Vector3).y if not r.is_empty() else repli


## Profondeur de l'eau (m) au-dessus du fond sous `p`.
func profondeur_en(p: Vector3, exclus: Array[RID] = []) -> float:
	return maxf(0.0, niveau() - fond(p, exclus))


## Construit la surface de l'eau (une seule fois). `profondeur_de` (facultatif) : Callable(Vector3 monde)
## -> profondeur (m), pour teinter l'eau (plus foncée où c'est profond) ; sinon fond() au rayon.
func construire_surface(profondeur_de: Callable = Callable()) -> MeshInstance3D:
	if surface:
		return surface
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []  # repère local, à y = 0
	var anneaux := 8
	var segments := 48
	if forme == "cercle":
		# Anneaux concentriques (plus serrés au bord, où se voit l'écume), puis un centre.
		points.append(Vector3.ZERO)
		for a in anneaux:
			var r := rayon * sqrt(float(a + 1) / anneaux)
			for s in segments:
				var angle := TAU * s / segments
				points.append(Vector3(cos(angle) * r, 0.0, sin(angle) * r))
	else:
		var nx := maxi(2, int(ceil(taille.x / 0.5)))
		var nz := maxi(2, int(ceil(taille.y / 0.5)))
		for i in nx + 1:
			for k in nz + 1:
				points.append(Vector3((float(i) / nx - 0.5) * taille.x, 0.0, (float(k) / nz - 0.5) * taille.y))
	var max_profondeur := 0.01
	var profondeurs: Array[float] = []
	for pt in points:
		var monde := global_transform * pt if is_inside_tree() else position + pt
		var d: float = profondeur_de.call(monde) if profondeur_de.is_valid() else profondeur_en(monde)
		profondeurs.append(d)
		max_profondeur = maxf(max_profondeur, d)
	# UV.x : distance au bord (m) ; UV.y : profondeur relative (0 au bord, 1 au plus profond).
	var sommet := func(i: int) -> void:
		var pt: Vector3 = points[i]
		var bord := rayon - Vector2(pt.x, pt.z).length() if forme == "cercle" \
				else minf(taille.x * 0.5 - absf(pt.x), taille.y * 0.5 - absf(pt.z))
		st.set_uv(Vector2(maxf(bord, 0.0), clampf(profondeurs[i] / max_profondeur, 0.0, 1.0)))
		st.set_normal(Vector3.UP)
		st.add_vertex(pt)
	if forme == "cercle":
		for s in segments:
			for i in [0, 1 + (s + 1) % segments, 1 + s]:
				sommet.call(i)
		for a in anneaux - 1:
			for s in segments:
				var i0 := 1 + a * segments + s
				var i1 := 1 + a * segments + (s + 1) % segments
				var j0 := i0 + segments
				var j1 := i1 + segments
				for i in [i0, i1, j0, i1, j1, j0]:
					sommet.call(i)
	else:
		var nz := maxi(2, int(ceil(taille.y / 0.5)))
		var nx := maxi(2, int(ceil(taille.x / 0.5)))
		for i in nx:
			for k in nz:
				var a := i * (nz + 1) + k
				var b := a + (nz + 1)
				for v in [a, a + 1, b, b, a + 1, b + 1]:
					sommet.call(v)
	surface = MeshInstance3D.new()
	surface.name = "Surface"
	surface.mesh = st.commit()
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER
	matiere.set_shader_parameter("couleur_bord", couleur_bord)
	matiere.set_shader_parameter("couleur_fond", couleur_fond)
	surface.material_override = matiere
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	return surface
