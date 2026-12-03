extends SceneTree
## Dessine une fois les vignettes des compagnons (lot 4) : assets/genere/compagnons/<espèce>_<couleur>.png
## (128 px, fond transparent, de trois quarts), pour chaque espèce et chaque couleur de Compagnon.COULEURS.
## À relancer si une espèce ou une couleur change :
##   xvfb-run -a .outils/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method gl_compatibility \
##       -s res://outils/vignettes_compagnons.gd
## (une fenêtre est nécessaire : le rendu sans écran ne dessine rien.) Puis relancer l'import.
## Arguments (après « -- ») : dossier=build/captures/compagnons cote=400 : de grandes vignettes
## ailleurs (pour les regarder), sans toucher aux assets.

const DOSSIER := "res://assets/genere/compagnons/"

var _options := {"dossier": DOSSIER, "cote": "128"}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var m := argument.split("=", true, 1)
		if m.size() == 2:
			_options[m[0]] = m[1]
	_dessiner.call_deferred()


func _dessiner() -> void:
	var dossier := str(_options["dossier"])
	if not dossier.begins_with("res://"):
		dossier = "res://" + dossier
	if not dossier.ends_with("/"):
		dossier += "/"
	var cote := int(_options["cote"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dossier))
	var vue := SubViewport.new()
	vue.size = Vector2i(cote * 2, cote * 2)
	vue.transparent_bg = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vue.own_world_3d = true
	root.add_child(vue)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.95)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var monde := WorldEnvironment.new()
	monde.environment = env
	vue.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-40, 30, 0)
	soleil.light_energy = 0.75
	vue.add_child(soleil)
	var camera := Camera3D.new()
	camera.fov = 30.0
	vue.add_child(camera)
	var n := 0
	for espece: String in Compagnon.ESPECES:
		for couleur: String in Compagnon.couleurs_de(espece):
			var c := Compagnon.new()
			c.espece = espece
			c.couleur = couleur
			c.etincelles = false
			c.anime = false
			c.altitude = 0.0
			c.rotation.y = deg_to_rad(28.0)
			vue.add_child(c)
			c.poser(0.25)
			c.get_node("Ombre").visible = false
			# Le lapin et la fée ont des oreilles ou une antenne : on vise un peu plus haut.
			var haut := 0.04 if espece in ["lapin", "fee"] else 0.012
			var recul := 0.86 if espece in ["lapin", "fee"] else 0.74
			camera.look_at_from_position(Vector3(0, 0.1 + haut, recul), Vector3(0, haut, 0))
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var image := vue.get_texture().get_image()
			image.resize(cote, cote, Image.INTERPOLATE_LANCZOS)
			image.save_png(ProjectSettings.globalize_path(dossier + "%s_%s.png" % [espece, couleur]))
			vue.remove_child(c)
			c.free()
			n += 1
	print("Vignettes : %d dans %s" % [n, dossier])
	quit(0)
