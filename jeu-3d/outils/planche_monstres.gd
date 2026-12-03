extends SceneTree
## Planche des petits monstres de la nuit (lot 7), en gros plan, sous la lumière de la nuit, pour les
## regarder et les régler :
##   xvfb-run -a .outils/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method gl_compatibility \
##       --resolution 1180x820 -s res://outils/planche_monstres.gd -- sortie=build/captures/lot7/planche.png
## Arguments (après « -- ») :
##   sortie=…           le PNG écrit (relatif à jeu-3d/)
##   angle=20           les monstres tournés de 20° vers la droite (0 : de face)
##   geste=coucou       tous font ce geste : « coucou » (elle est là : la main qui salue), « danse »,
##                      « cache » (il sort la tête de sa cachette), ou un geste du Promeneur (sautille,
##                      tourne, regarde_ciel, balance)
##   especes=fantome:lilas,pompon   seulement ceux-là (sinon toutes les espèces et toutes les couleurs)
##   temps=0.6          secondes d'animation avant l'image
##   jour=1             sous la lumière du jour (sinon celle de la nuit)

var _options := {"sortie": "build/captures/lot7/planche.png", "angle": "20", "geste": "", "especes": "", "recul": "",
		"haut": "", "temps": "0.6", "jour": "0"}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var m := argument.split("=", true, 1)
		if m.size() == 2:
			_options[m[0]] = m[1]
	_dessiner.call_deferred()


func _dessiner() -> void:
	# Chargés ici (pas par leur nom de classe) : les scripts du jeu ont besoin des autoloads, qui
	# n'existent pas encore quand ce script est compilé.
	var MonstreScript: GDScript = load("res://scripts/nuit/monstre.gd")
	var PromeneurScript: GDScript = load("res://scripts/monde/promeneur.gd")
	var Modeles: GDScript = load("res://scripts/nuit/modeles_monstres.gd")
	var Cycle: GDScript = load("res://scripts/nuit/cycle_jour.gd")
	var v := 0.0 if _options["jour"] == "1" else 1.0
	var monde := Node3D.new()
	root.add_child(monde)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Cycle.teinte("horizon", v).lerp(Cycle.teinte("haut", v), 0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Cycle.teinte("ambiante", v)
	env.ambient_light_energy = Cycle.valeur(Cycle.ENERGIE_AMBIANTE, v)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	monde.add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -35, 0)
	soleil.light_color = Cycle.teinte("soleil", v)
	soleil.light_energy = Cycle.valeur(Cycle.ENERGIE_SOLEIL, v)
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
		for e: String in Modeles.ESPECES:
			for c in Modeles.couleurs(e):
				liste.append([e, c])
	var par_rangee := 4 if liste.size() > 6 else liste.size()
	var rangees := ceili(float(liste.size()) / par_rangee)
	var ecart := 0.8
	var monstres: Array = []
	var geste := str(_options["geste"])
	for i in liste.size():
		var mo: Node3D = MonstreScript.new()
		mo.espece = liste[i][0]
		mo.couleur = liste[i][1]
		var col := i % par_rangee
		var rangee := i / par_rangee
		var pos := Vector3((col - (par_rangee - 1) * 0.5) * ecart, 0.0, (rangee - (rangees - 1) * 0.5) * ecart * 1.5)
		var p = PromeneurScript.new()
		p.etat = "regarde" if geste == "coucou" else "pause"
		p.geste = geste if not geste in ["coucou", "danse", "cache"] else ""
		p.position = Vector2(pos.x, pos.z)
		p.cap = deg_to_rad(float(_options["angle"]))
		mo.promeneur = p
		mo.apparition = 1.0
		monde.add_child(mo)
		if geste == "danse":
			mo.danser()
		elif geste == "cache":
			mo.cache = true
			mo.temps_cache = 0.3
		monstres.append(mo)
	var camera := Camera3D.new()
	camera.fov = 32.0
	monde.add_child(camera)
	var largeur := (par_rangee - 1) * ecart + 0.7
	var recul := float(_options["recul"]) if _options["recul"] != "" else largeur * 0.5 / tan(deg_to_rad(22.0)) + rangees * 0.4
	var haut := float(_options["haut"]) if _options["haut"] != "" else recul * 0.62
	camera.look_at_from_position(Vector3(0, haut, recul), Vector3(0, 0.3, 0))
	camera.make_current()
	for k in int(float(_options["temps"]) * 60.0):
		for mo in monstres:
			mo.avancer(1.0 / 60.0)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + str(_options["sortie"]))
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	image.save_png(chemin)
	print("Planche : %s (%d monstres)" % [chemin, liste.size()])
	quit(0)
