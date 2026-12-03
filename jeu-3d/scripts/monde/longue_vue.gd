class_name LongueVue
extends Node3D
## La longue-vue du belvédère (retours iPad : « possibilité de regarder dans la lunette en haut de la
## montagne (juste le geste) »). « Regarder dans la longue-vue » : elle va se placer derrière l'oculaire, se
## penche, et l'image glisse doucement jusque dans la lunette (un rond noir autour, le champ qui se resserre)
## vers le village au fond de la vallée, puis balaie lentement les sommets ; au bout de quelques secondes, ou
## sur « Arrêter » (ou le joystick), l'image revient à la caméra de suivi et elle se redresse.
##
## Une caméra à elle (`camera`), rendue courante le temps du regard ; le rond noir est un voile (CanvasLayer
## sous l'interface). Repère : celui de la montagne. Rien ne bouge sans `avancer()` (la montagne l'appelle).

## Hauteur de l'oculaire au-dessus du sol (m) ; où elle se tient, derrière (m, depuis le pied).
const HAUTEUR_OCULAIRE := 0.92
const RECUL := 0.66
## Portée (m, à plat, depuis le bord du pied) du bouton « Regarder dans la longue-vue ».
const PORTEE := 1.3
## Durées (s) : aller se placer (au plus), se pencher, glisser dans la lunette, regarder (tout compris), revenir.
const DUREE_APPROCHE_MAX := 1.6
const VITESSE_APPROCHE := 1.2
const DUREE_PENCHER := 0.6
const DUREE_ZOOM := 1.8
const DUREE_REGARD := 7.0
const DUREE_RETOUR := 1.2
## Elle se penche de tant (rad) ; le champ dans la lunette (degrés) ; le balayage (rad, de part et d'autre).
const BASCULE := 0.2
const FOV_LUNETTE := 24.0
const BALAYAGE := 0.16
const TEXTE := "Regarder dans la longue-vue"
const COULEURS := {"pied": Color(0.78, 0.6, 0.47), "tube": Color(0.62, 0.72, 0.95), "cuivre": Color(1.0, 0.8, 0.45),
		"noir": Color(0.2, 0.2, 0.24)}
const SHADER_VOILE := "shader_type canvas_item;
uniform float force = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV - vec2(0.5);
	uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r = length(uv);
	float noir = smoothstep(0.36, 0.42, r);
	float bord = smoothstep(0.30, 0.36, r) * (1.0 - noir) * 0.35;
	COLOR = vec4(0.02, 0.025, 0.04, clamp(noir + bord, 0.0, 1.0) * force);
}"

var montagne: Montagne
## Le pied (au sol), la direction de la lunette (à plat), le point regardé au loin (repère de la montagne).
var pied := Vector3.ZERO
var vers := Vector3.FORWARD
var cible := Vector3.ZERO
## « » (rien), « approche », « pencher », « regarde », « retour » ; depuis quand ; combien de regards (tests).
var phase := ""
var temps := 0.0
var regards := 0
## La caméra de la lunette (courante pendant le regard).
var camera: Camera3D

var _camera_jeu: Camera3D
var _voile: CanvasLayer
var _matiere_voile: ShaderMaterial
var _depart := Vector3.ZERO
var _duree_approche := 0.0
var _de := Transform3D.IDENTITY
var _fov_de := 60.0
var _force := 0.0


## Construit la longue-vue de `m` en `p` (à plat), tournée vers `loin` : le trépied et la lunette (dans le
## décor fusionné), son pied solide, sa caméra et son voile.
func construire(m: Montagne, p: Vector2, loin: Vector3) -> void:
	montagne = m
	name = "LongueVue"
	pied = Vector3(p.x, m.hauteur_sol(p), p.y)
	cible = loin
	vers = Vector3(loin.x - pied.x, 0.0, loin.z - pied.z).normalized()
	var d := m._decor
	var tete := pied + Vector3(0, HAUTEUR_OCULAIRE - 0.06, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		AireDeJeux._tube(d, pied + Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), tete, 0.025, COULEURS["pied"])
	var axe := axe_lunette()
	var oculaire := oculaire_lunette()
	var objectif := oculaire + axe * 0.72
	var tube := CylinderMesh.new()
	tube.top_radius = 0.085
	tube.bottom_radius = 0.05
	tube.height = 0.72
	tube.radial_segments = 10
	tube.rings = 1
	var b := Basis.looking_at(axe, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
	d.ajouter_forme(tube, Transform3D(b, (oculaire + objectif) * 0.5), COULEURS["tube"])
	for bague: Array in [[0.04, 0.09, COULEURS["cuivre"]], [0.7, 0.1, COULEURS["cuivre"]], [-0.02, 0.04, COULEURS["noir"]]]:
		var anneau := CylinderMesh.new()
		anneau.top_radius = bague[1]
		anneau.bottom_radius = bague[1]
		anneau.height = 0.04
		anneau.radial_segments = 10
		anneau.rings = 1
		d.ajouter_forme(anneau, Transform3D(b, oculaire + axe * float(bague[0])), bague[2])
	var rotule := SphereMesh.new()
	rotule.radius = 0.05
	rotule.height = 0.1
	rotule.radial_segments = 8
	rotule.rings = 4
	d.ajouter_forme(rotule, Transform3D(Basis.IDENTITY, tete), COULEURS["noir"])
	m._cylindre(p, 0.3, 1.1, pied.y)
	m._rehausser("la longue-vue", pied.y)
	camera = Camera3D.new()
	camera.name = "CameraLunette"
	camera.current = false
	add_child(camera)
	_voile = CanvasLayer.new()
	_voile.name = "Voile"
	_voile.layer = -1
	_voile.visible = false
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER_VOILE
	_matiere_voile = ShaderMaterial.new()
	_matiere_voile.shader = shader
	rect.material = _matiere_voile
	_voile.add_child(rect)
	add_child(_voile)


## L'axe de la lunette (vers le loin, à peine incliné) et le point de l'oculaire (repère de la montagne).
func axe_lunette() -> Vector3:
	var tete := pied + Vector3(0, HAUTEUR_OCULAIRE, 0)
	var v := cible - tete
	var pente := clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.2, 0.12)
	return (vers * cos(pente) + Vector3.UP * sin(pente)).normalized()


func oculaire_lunette() -> Vector3:
	return pied + Vector3(0, HAUTEUR_OCULAIRE, 0) - vers * 0.3


## Où elle se tient pour regarder (au sol, repère de la montagne).
func place() -> Vector3:
	var q := pied - vers * RECUL
	q.y = montagne.hauteur_sol(Vector2(q.x, q.z))
	return q


## La caméra de suivi (sa Camera3D) : l'image part d'elle et y revient.
func regler_camera(c: Camera3D) -> void:
	_camera_jeu = c


## Distance (m, à plat) de `p` (repère de la montagne) au bord du pied.
func distance(p: Vector3) -> float:
	return maxf(0.0, Vector2(p.x - pied.x, p.z - pied.z).length() - 0.3)


## Vrai si « Regarder dans la longue-vue » est proposé depuis `p`.
func peut_regarder(p: Vector3) -> bool:
	return phase == "" and distance(p) < PORTEE


## Vrai pendant le geste (aller se placer, se pencher, regarder) : « Arrêter » est proposé.
func en_cours() -> bool:
	return phase != ""


## « Regarder dans la longue-vue » : elle va se placer derrière l'oculaire. Faux si rien n'a commencé.
func regarder() -> bool:
	var j := montagne.joueuse
	if phase != "" or j == null or not is_instance_valid(j) or j.occupee or not j.is_inside_tree():
		return false
	_depart = montagne.to_local(j.global_position)
	var q := place()
	_duree_approche = clampf(Vector2(q.x - _depart.x, q.z - _depart.z).length() / VITESSE_APPROCHE, 0.25, DUREE_APPROCHE_MAX)
	phase = "approche"
	temps = 0.0
	j.occupee = true
	j.allure_menee = true
	j.velocity = Vector3.ZERO
	if not j.veut_bouger.is_connected(arreter_regard):
		j.veut_bouger.connect(arreter_regard)
	return true


## « Arrêter » (ou le joystick) : l'image revient tout de suite, en douceur, à la caméra de suivi.
func arreter_regard() -> void:
	match phase:
		"approche", "pencher":
			_finir()
		"regarde":
			_commencer_retour()


## Arrête tout de suite (sortie du lieu, monde figé) : la caméra de suivi, elle debout et libre.
func arreter() -> void:
	if phase != "":
		_finir()


## Un pas de `delta` s du geste.
func avancer(delta: float) -> void:
	if phase == "":
		return
	var j := montagne.joueuse
	if j == null or not is_instance_valid(j) or not j.is_inside_tree():
		return
	temps += delta
	var modele := j.get_node_or_null("Modele") as Node3D
	match phase:
		"approche":
			var u := clampf(temps / _duree_approche, 0.0, 1.0)
			var q := _depart.lerp(place(), u)
			q.y = montagne.hauteur_sol(Vector2(q.x, q.z)) + 0.02
			j.global_position = montagne.to_global(q)
			var angle := atan2(vers.x, vers.z)
			j.rotation.y = lerp_angle(j.rotation.y, angle, 1.0 - exp(-10.0 * delta))
			if modele and modele.has_method("definir_vitesse"):
				modele.definir_vitesse(0.0 if u >= 1.0 else VITESSE_APPROCHE)
			if u >= 1.0:
				j.rotation.y = angle
				phase = "pencher"
				temps = 0.0
		"pencher":
			var u := smoothstep(0.0, 1.0, temps / DUREE_PENCHER)
			if modele:
				modele.rotation.x = BASCULE * u
			if temps >= DUREE_PENCHER:
				_commencer_regard()
		"regarde":
			var u := smoothstep(0.0, 1.0, temps / DUREE_ZOOM)
			camera.global_transform = _de.interpolate_with(_dans_la_lunette(), u)
			camera.fov = lerpf(_fov_de, FOV_LUNETTE, u)
			_force = u
			if modele:
				modele.visible = u < 0.6
			if temps >= DUREE_REGARD:
				_commencer_retour()
		"retour":
			var u := smoothstep(0.0, 1.0, temps / DUREE_RETOUR)
			if _camera_jeu and is_instance_valid(_camera_jeu):
				camera.global_transform = _de.interpolate_with(_camera_jeu.global_transform, u)
				camera.fov = lerpf(_fov_de, _camera_jeu.fov, u)
			_force = minf(_force, 1.0 - u)
			if modele:
				modele.visible = u > 0.3
				modele.rotation.x = BASCULE * (1.0 - u)
			if temps >= DUREE_RETOUR:
				_finir()
	_matiere_voile.set_shader_parameter("force", _force)
	_voile.visible = _force > 0.001


## Où est la caméra dans la lunette (repère du monde) : un peu devant l'objectif, au-dessus de la barrière
## (rien de proche ne cache la vue), vers le village, puis elle balaie lentement la vallée et les sommets.
func _dans_la_lunette() -> Transform3D:
	var o := montagne.to_global(oculaire_lunette() + axe_lunette() * 2.0 + Vector3(0, 0.3, 0))
	var balayage := sin(maxf(temps - DUREE_ZOOM, 0.0) * 0.45) * BALAYAGE
	var regard := Basis(Vector3.UP, balayage) * (montagne.to_global(cible) - o)
	return Transform3D(Basis.looking_at(regard.normalized(), Vector3.UP), o)


func _commencer_regard() -> void:
	phase = "regarde"
	temps = 0.0
	regards += 1
	_de = _camera_jeu.global_transform if _camera_jeu and is_instance_valid(_camera_jeu) else _dans_la_lunette()
	_fov_de = _camera_jeu.fov if _camera_jeu and is_instance_valid(_camera_jeu) else 60.0
	camera.global_transform = _de
	camera.fov = _fov_de
	camera.near = 0.05
	camera.far = 500.0
	if _camera_jeu and is_instance_valid(_camera_jeu):
		camera.environment = _camera_jeu.environment
		camera.attributes = _camera_jeu.attributes
	camera.make_current()


func _commencer_retour() -> void:
	phase = "retour"
	temps = 0.0
	_de = camera.global_transform
	_fov_de = camera.fov


## Fin du geste : la caméra de suivi reprend, elle se redresse, libre.
func _finir() -> void:
	phase = ""
	temps = 0.0
	_force = 0.0
	if _matiere_voile:
		_matiere_voile.set_shader_parameter("force", 0.0)
	if _voile:
		_voile.visible = false
	if camera and camera.current and _camera_jeu and is_instance_valid(_camera_jeu):
		_camera_jeu.make_current()
	var j := montagne.joueuse
	if j == null or not is_instance_valid(j):
		return
	if j.veut_bouger.is_connected(arreter_regard):
		j.veut_bouger.disconnect(arreter_regard)
	var modele := j.get_node_or_null("Modele") as Node3D
	if modele:
		modele.rotation.x = 0.0
		modele.visible = true
		if modele.has_method("definir_vitesse"):
			modele.definir_vitesse(0.0)
	j.occupee = false
	j.allure_menee = false
	j.velocity = Vector3.ZERO
