class_name MiroirMagique
extends Node3D
## Le miroir de la Boutique d'habits (lot 8 de la feuille de route 2) : un grand miroir sur pied où
## elle se voit de face, avec la tenue qu'elle essaie.
##
## Un vrai reflet plan demanderait une caméra oblique et une deuxième image entière ; ici c'est un
## « miroir magique », plus simple et plus lisible pour l'enfant : une petite caméra derrière le verre
## (les murs sont des faces simples, invisibles de dehors) la filme de face, dans un SubViewport de
## 256 × 512, et l'image est retournée de gauche à droite sur le verre (comme un miroir). Le cadre et
## le verre sont sur la couche visuelle 2, que cette caméra ne voit pas.
##
## Budget (PLAN §7) : l'image n'est recalculée que quand elle est à moins de PORTEE devant lui ; sinon
## le verre garde la dernière image (aucun dessin de plus).

## Le miroir regarde vers +Z local ; son pied est en (0, 0, 0).
const TAILLE_VERRE := Vector2(0.75, 1.5)
const CENTRE_VERRE := 0.97
## Taille de l'image (pixels) : même rapport que le verre.
const IMAGE := Vector2i(256, 512)
## La caméra : derrière le verre (m), à cette hauteur, et son champ vertical (degrés).
const RECUL_CAMERA := 1.25
const HAUTEUR_CAMERA := 0.56
const CHAMP := 36.0
## Distance (m, au sol) en dessous de laquelle l'image suit ce qui se passe devant lui.
const PORTEE := 3.2
## Couche visuelle du cadre et du verre (la caméra du miroir ne la voit pas).
const COUCHE_MIROIR := 2

var vue: SubViewport
var camera: Camera3D
var verre: MeshInstance3D
## Qui il regarde (la joueuse) : null, il ne se met jamais à jour.
var joueuse: Node3D


## Un miroir de cadre `couleur_cadre`.
static func creer(couleur_cadre: Color) -> MiroirMagique:
	var m := MiroirMagique.new()
	m.name = "MiroirMagique"
	m._construire(couleur_cadre)
	return m


func _construire(couleur_cadre: Color) -> void:
	var a := Assembleur.new()
	var cadre := BoxMesh.new()
	cadre.size = Vector3(0.95, 1.75, 0.08)
	a.ajouter_forme(cadre, Transform3D(Basis(), Vector3(0, CENTRE_VERRE - 0.02, 0)), couleur_cadre)
	var pied := BoxMesh.new()
	pied.size = Vector3(0.7, 0.08, 0.4)
	a.ajouter_forme(pied, Transform3D(Basis(), Vector3(0, 0.04, 0)), couleur_cadre)
	# Un petit cœur en haut du cadre.
	var coeur := SphereMesh.new()
	coeur.radius = 0.06
	coeur.height = 0.12
	coeur.radial_segments = 10
	coeur.rings = 5
	for cote in [-1.0, 1.0]:
		a.ajouter_forme(coeur, Transform3D(Basis(), Vector3(cote * 0.045, 1.86, 0.03)), couleur_cadre.darkened(0.12))
	var mi := a.instance("Cadre")
	mi.layers = 1 << (COUCHE_MIROIR - 1)
	add_child(mi)
	vue = SubViewport.new()
	vue.name = "Vue"
	vue.size = IMAGE
	vue.msaa_3d = Viewport.MSAA_DISABLED
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vue)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = CHAMP
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.3
	camera.far = 20.0
	camera.cull_mask = 0xFFFFF & ~(1 << (COUCHE_MIROIR - 1))
	vue.add_child(camera)
	var quad := QuadMesh.new()
	quad.size = TAILLE_VERRE
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.albedo_texture = vue.get_texture()
	# Retournée de gauche à droite, comme dans un vrai miroir ; un voile bleuté très léger.
	matiere.uv1_scale = Vector3(-1, 1, 1)
	matiere.uv1_offset = Vector3(1, 0, 0)
	matiere.albedo_color = Color(0.93, 0.97, 1.0)
	verre = MeshInstance3D.new()
	verre.name = "Verre"
	verre.mesh = quad
	verre.material_override = matiere
	verre.position = Vector3(0, CENTRE_VERRE, 0.045)
	verre.layers = 1 << (COUCHE_MIROIR - 1)
	verre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(verre)
	# Un reflet blanc en biais, par-dessus l'image.
	var reflet := MeshInstance3D.new()
	reflet.name = "Reflet"
	var barre := QuadMesh.new()
	barre.size = Vector2(0.05, 0.7)
	reflet.mesh = barre
	var blanc := StandardMaterial3D.new()
	blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blanc.albedo_color = Color(1, 1, 1, 0.35)
	reflet.material_override = blanc
	reflet.position = Vector3(-0.22, 1.32, 0.05)
	reflet.rotation.z = 0.5
	reflet.layers = 1 << (COUCHE_MIROIR - 1)
	add_child(reflet)


func _ready() -> void:
	_placer_camera()


## La caméra derrière le verre, qui regarde vers +Z (devant le miroir).
func _placer_camera() -> void:
	if camera == null or not is_inside_tree():
		return
	var base := global_basis
	camera.global_transform = Transform3D(base * Basis(Vector3.UP, PI),
			global_position + base * Vector3(0, HAUTEUR_CAMERA, -RECUL_CAMERA))


## Vrai si `p` (monde) est devant le miroir, à moins de PORTEE.
func voit(p: Vector3) -> bool:
	var local := to_local(p)
	return local.z > 0.1 and Vector2(local.x, local.z).length() < PORTEE


func _process(_delta: float) -> void:
	if vue == null:
		return
	var actif := joueuse != null and is_instance_valid(joueuse) and voit(joueuse.global_position)
	if actif:
		vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif vue.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		vue.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Vrai quand l'image du miroir est recalculée à chaque image (elle est devant lui).
func actif() -> bool:
	return vue != null and vue.render_target_update_mode == SubViewport.UPDATE_ALWAYS
