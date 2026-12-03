extends SceneTree
## Planche des enfants du village (lot 9), en pied, sous la lumière du jour, pour les regarder et les régler :
##   xvfb-run -a .outils/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method gl_compatibility \
##       --resolution 1180x820 -s res://outils/planche_enfants.gd -- sortie=build/captures/lot9/planche.png
## Arguments (après « -- ») :
##   sortie=…           le PNG écrit (relatif à jeu-3d/)
##   angle=15           les enfants tournés de 15° vers la droite (0 : de face)
##   geste=coucou       tous font coucou de la main (sinon ils sont au repos) ; « joie » : petits bonds
##   phrase=1           chacun dit une petite phrase (sa bulle)
##   temps=0.6          secondes d'animation avant l'image
##   lieu=piscine       les enfants de la piscine (lot 10, donnees/piscine.cfg : en tenue de bain)

var _options := {"sortie": "build/captures/lot9/planche.png", "angle": "15", "geste": "", "phrase": "0",
		"recul": "", "haut": "", "temps": "0.6", "lieu": "village"}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var m := argument.split("=", true, 1)
		if m.size() == 2:
			_options[m[0]] = m[1]
	_dessiner.call_deferred()


func _dessiner() -> void:
	# Chargés ici (pas par leur nom de classe) : les scripts du jeu ont besoin des autoloads, qui
	# n'existent pas encore quand ce script est compilé.
	var EnfantScript: GDScript = load("res://scripts/enfants/enfant.gd")
	var cfg := ConfigFile.new()
	cfg.load("res://donnees/piscine.cfg" if _options["lieu"] == "piscine" else "res://donnees/village.cfg")
	var liste: Array = cfg.get_value("enfants", "liste", [])
	var monde := Node3D.new()
	root.add_child(monde)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.93, 0.98)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.83, 0.95)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	monde.add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -35, 0)
	soleil.light_energy = 0.8
	soleil.shadow_enabled = true
	monde.add_child(soleil)
	var sol := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(20, 20)
	sol.mesh = plan
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.6, 0.58)
	sol.material_override = m
	monde.add_child(sol)
	var ecart := 0.72
	var enfants: Array = []
	for i in liste.size():
		var e: Node3D = EnfantScript.creer(liste[i])
		e.position = Vector3((i - (liste.size() - 1) * 0.5) * ecart, 0.0, 0.0)
		e.rotation.y = deg_to_rad(float(_options["angle"]))
		e.mode = "libre"
		monde.add_child(e)
		if e.personnage:
			e.personnage.definir_vitesse(0.0)
		match str(_options["geste"]):
			"coucou":
				e.saluer()
			"joie":
				e.rejouir()
		if _options["phrase"] == "1":
			e.dire(e.nom + " !")
		enfants.append(e)
	var camera := Camera3D.new()
	camera.fov = 32.0
	monde.add_child(camera)
	var largeur := (liste.size() - 1) * ecart + 0.8
	var recul := float(_options["recul"]) if _options["recul"] != "" else largeur * 0.5 / tan(deg_to_rad(25.0)) + 0.4
	var haut := float(_options["haut"]) if _options["haut"] != "" else 1.0
	camera.look_at_from_position(Vector3(0, haut, recul), Vector3(0, 0.6, 0))
	camera.make_current()
	var temps := float(_options["temps"])
	var t := 0.0
	while t < temps:
		for e in enfants:
			e.avancer(1.0 / 60.0)
		t += 1.0 / 60.0
		await process_frame
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + str(_options["sortie"]))
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	image.save_png(chemin)
	print("Planche : %s (%d enfants)" % [chemin, liste.size()])
	quit(0)
