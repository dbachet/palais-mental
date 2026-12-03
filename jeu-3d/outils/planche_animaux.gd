extends SceneTree
## Planche de tous les animaux du village (lot 6), en gros plan, pour les regarder et les régler :
##   xvfb-run -a .outils/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method gl_compatibility \
##       --resolution 1180x820 -s res://outils/planche_animaux.gd -- sortie=build/captures/lot6/planche.png
## Arguments (après « -- ») :
##   sortie=…           le PNG écrit (relatif à jeu-3d/)
##   angle=30           les animaux tournés de 30° vers la droite (0 : de face)
##   geste=assis        tous font ce geste (Animal : assis, couche, renifle, toilette, picore…)
##   especes=chat:roux,chien:dore   seulement ceux-là (sinon toutes les espèces et toutes les robes)
##   vitesse=0.5        ils marchent sur place à 0,5 m/s (pattes, bonds, dandinement)
##   recul=2.6  haut=0.9            caméra

var _options := {"sortie": "build/captures/lot6/planche.png", "angle": "28", "geste": "", "especes": "", "recul": "",
		"haut": "", "temps": "0.6", "vitesse": ""}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var m := argument.split("=", true, 1)
		if m.size() == 2:
			_options[m[0]] = m[1]
	_dessiner.call_deferred()


func _dessiner() -> void:
	# Chargés ici (pas par leur nom de classe) : les scripts du jeu ont besoin des autoloads, qui
	# n'existent pas encore quand ce script est compilé.
	var AnimalScript: GDScript = load("res://scripts/animaux/animal.gd")
	var PromeneurScript: GDScript = load("res://scripts/monde/promeneur.gd")
	var Modeles: GDScript = load("res://scripts/animaux/modeles_animaux.gd")
	var monde := Node3D.new()
	root.add_child(monde)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.93, 0.98)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.83, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	monde.add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -35, 0)
	soleil.light_color = Color(1.0, 0.96, 0.9)
	soleil.light_energy = 0.5
	soleil.shadow_enabled = true
	monde.add_child(soleil)
	var sol := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(20, 20)
	sol.mesh = plan
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.83, 0.5)
	sol.material_override = m
	monde.add_child(sol)
	var liste: Array = []
	if _options["especes"] != "":
		for e in str(_options["especes"]).split(","):
			var er := e.split(":")
			liste.append([er[0], er[1] if er.size() > 1 else ""])
	else:
		for e: String in ["chat", "chien", "lapin", "poule", "poussin", "herisson", "ecureuil", "canard", "caneton"]:
			for r in Modeles.robes(e):
				liste.append([e, r])
	var par_rangee := ceili(liste.size() / 2.0) if liste.size() > 6 else liste.size()
	var rangees := ceili(float(liste.size()) / par_rangee)
	var ecart := 0.88
	var animaux: Array = []
	for i in liste.size():
		var a: Node3D = AnimalScript.new()
		a.espece = liste[i][0]
		a.robe = liste[i][1]
		var col := i % par_rangee
		var rangee := i / par_rangee
		a.position = Vector3((col - (par_rangee - 1) * 0.5) * ecart, 0.0, (rangee - (rangees - 1) * 0.5) * ecart * 1.6)
		a.rotation.y = deg_to_rad(float(_options["angle"]))
		monde.add_child(a)
		animaux.append(a)
		if _options["geste"] != "" or _options["vitesse"] != "":
			var p = PromeneurScript.new()
			p.geste = _options["geste"]
			p.vitesse = float(_options["vitesse"]) if _options["vitesse"] != "" else 0.0
			p.etat = "pause"
			p.position = Vector2(a.position.x, a.position.z)
			p.cap = a.rotation.y
			a.promeneur = p
		a.get_node("Loin").visible = false
	var camera := Camera3D.new()
	camera.fov = 32.0
	monde.add_child(camera)
	var largeur := (par_rangee - 1) * ecart + 0.7
	var recul := float(_options["recul"]) if _options["recul"] != "" else largeur * 0.5 / tan(deg_to_rad(22.0)) + rangees * 0.4
	var haut := float(_options["haut"]) if _options["haut"] != "" else recul * 0.38
	camera.look_at_from_position(Vector3(0, haut, recul), Vector3(0, 0.22, 0))
	camera.make_current()
	for k in int(float(_options["temps"]) * 60.0):
		for a in animaux:
			a.poser(1.0 / 60.0)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + str(_options["sortie"]))
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	image.save_png(chemin)
	print("Planche : %s (%d animaux)" % [chemin, liste.size()])
	quit(0)
