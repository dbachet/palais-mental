extends SceneTree
## Aperçu du prototype « compagnon » (images seulement). Une seule exécution produit toutes les vues.
##   ./prototypes/compagnon/rendre.sh            (RENDU=gl_compatibility pour le rendu Compatibility)
## Arguments : dossier=prototypes/compagnon/captures  vues=face,trois_quarts,pied,suivi,battement

const Compagnon := preload("res://prototypes/compagnon/compagnon.gd")
const ESPECES := ["fee", "lapin", "dragon"]

var _options := {"dossier": "prototypes/compagnon/captures", "vues": "face,trois_quarts,pied,suivi,battement"}
var _monde: Node3D


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var m := argument.split("=", true, 1)
		if m.size() == 2:
			_options[m[0]] = m[1]
	_tout.call_deferred()


func _tout() -> void:
	var vues := str(_options["vues"]).split(",")
	if "face" in vues or "trois_quarts" in vues:
		for e in ESPECES:
			if "face" in vues:
				await _gros_plan(e, 0.0, 0.3, "gros_plan_%s_face" % e)
			if "trois_quarts" in vues:
				await _gros_plan(e, 38.0, 0.3, "gros_plan_%s_trois_quarts" % e)
	if "pied" in vues:
		await _pied()
	if "suivi" in vues:
		await _suivi()
	if "battement" in vues:
		for i in 4:
			await _gros_plan("fee", 30.0, i * 0.1, "battement_%d" % i, false)
	quit(0)


# --- Décor ------------------------------------------------------------------------------

func _nouveau_monde(ciel: Color, sol: Color) -> void:
	if _monde:
		_monde.free()
	_monde = Node3D.new()
	root.add_child(_monde)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = ciel
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.96, 0.95)
	env.environment.ambient_light_energy = 0.42
	_monde.add_child(env)
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(deg_to_rad(-40), deg_to_rad(30), 0)
	soleil.light_energy = 0.72
	soleil.shadow_enabled = true
	_monde.add_child(soleil)
	var plan := PlaneMesh.new()
	plan.size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.albedo_color = sol
	m.roughness = 1.0
	var sol_mi := MeshInstance3D.new()
	sol_mi.mesh = plan
	sol_mi.material_override = m
	_monde.add_child(sol_mi)


func _compagnon(espece: String, altitude: float, phase := 0.0, anime := true) -> Node3D:
	var c: Node3D = Compagnon.new()
	c.espece = espece
	c.altitude = altitude
	c.phase = phase
	c.anime = anime
	_monde.add_child(c)
	return c


func _fille() -> ModelePersonnage:
	var modele := ModelePersonnage.new()
	_monde.add_child(modele)
	await process_frame
	var p := modele.personnage
	if p:
		GardeRobe.appliquer(p, GardeRobe.tenue_defaut())
	return modele


func _camera(position: Vector3, cible: Vector3, fov: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = fov
	_monde.add_child(cam)
	cam.look_at_from_position(position, cible)
	cam.make_current()
	return cam


func _capturer(nom: String, images := 14) -> void:
	for i in images:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://%s/%s.png" % [_options["dossier"], nom])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	print("Capture : %s (%s)" % [chemin, error_string(image.save_png(chemin))])


# --- Vues -------------------------------------------------------------------------------

## Compagnon seul, en gros plan. « angle » : rotation du compagnon (0 : de face).
func _gros_plan(espece: String, angle: float, t: float, nom: String, etincelles := true) -> void:
	_nouveau_monde(Color(0.90, 0.82, 0.95), Color(0.98, 0.84, 0.80))
	var c := _compagnon(espece, 0.24, 0.0, false)
	c.etincelles = etincelles
	c.rotation.y = deg_to_rad(angle)
	c.poser(t)
	if etincelles:
		# les étincelles ont besoin de temps : on anime un peu puis on fige la pose voulue
		c.anime = true
		for i in 40:
			await process_frame
		c.anime = false
		c.poser(t)
	_camera(Vector3(0, 0.40, 1.15), Vector3(0, 0.25, 0), 30.0)
	await _capturer(nom)


## La fille en pied, la fée-boule près de l'épaule.
func _pied() -> void:
	_nouveau_monde(Color(0.90, 0.82, 0.95), Color(0.98, 0.84, 0.80))
	var modele := await _fille()
	if modele.personnage:
		modele.personnage.lecteur.play("Idle")
		modele.personnage.lecteur.seek(0.6, true)
		modele.personnage.lecteur.pause()
	var c := _compagnon("fee", 0.86, 0.0, false)
	c.position = Vector3(0.36, 0, 0.08)
	c.rotation.y = deg_to_rad(-12)
	c.anime = true
	for i in 30:
		await process_frame
	c.anime = false
	c.poser(0.2)
	_camera(Vector3(0.18, 0.62, 2.6), Vector3(0.15, 0.6, 0), 32.0)
	await _capturer("fille_et_fee_en_pied")


## Vue caméra du jeu (derrière elle, de trois quarts) : la fille marche, trois compagnons la suivent.
func _suivi() -> void:
	_nouveau_monde(Color(0.66, 0.81, 0.97), Color(1.0, 0.95, 0.80))
	# une allée rose pâle et de l'herbe, pour situer le mouvement
	var allee := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.2, 60)
	allee.mesh = pm
	var ma := StandardMaterial3D.new()
	ma.albedo_color = Color(0.98, 0.86, 0.95)
	allee.material_override = ma
	allee.position.y = 0.003
	_monde.add_child(allee)
	for cote in [-1.0, 1.0]:
		var herbe := MeshInstance3D.new()
		var ph := PlaneMesh.new()
		ph.size = Vector2(20, 60)
		herbe.mesh = ph
		var mh := StandardMaterial3D.new()
		mh.albedo_color = Color(0.70, 0.90, 0.62)
		herbe.material_override = mh
		herbe.position = Vector3(cote * 13.0, 0.002, 0)
		_monde.add_child(herbe)
	var groupe := Node3D.new()
	_monde.add_child(groupe)
	var modele := ModelePersonnage.new()
	groupe.add_child(modele)
	await process_frame
	if modele.personnage:
		GardeRobe.appliquer(modele.personnage, GardeRobe.tenue_defaut())
		modele.personnage.lecteur.play("Walk")
	var places := [["fee", Vector3(0.7, 0, -0.2), 0.92, 0.0], ["lapin", Vector3(-0.65, 0, -0.35), 0.82, 0.5],
			["dragon", Vector3(-0.35, 0, -1.05), 1.2, 1.1]]
	for p in places:
		var c := Compagnon.new()
		c.espece = p[0]
		c.altitude = p[2]
		c.phase = p[3]
		c.position = p[1]
		groupe.add_child(c)
	# caméra du jeu : cible à 0,7 m, bras de 3,2 m (3,8 par défaut en jeu), tangage -22°, lacet 30° depuis l'arrière
	var cam := Camera3D.new()
	cam.fov = 60.0
	_monde.add_child(cam)
	cam.make_current()
	var lacet := deg_to_rad(180.0 + 30.0)
	var tangage := deg_to_rad(-22.0)
	var vitesse := 0.9  # m/s, marche
	for i in 75:
		groupe.position.z += vitesse / 30.0
		var cible := groupe.position + Vector3.UP * 0.7
		var bras := Basis(Vector3.UP, lacet) * Basis(Vector3.RIGHT, tangage) * Vector3(0, 0, 3.2)
		cam.look_at_from_position(cible + bras, cible)
		await process_frame
	await _capturer("fille_et_trois_compagnons_suivi", 1)
