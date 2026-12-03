extends SceneTree
## Dessine une fois les vignettes de ce qu'on pose dans Ma maison (étape 7) :
## assets/genere/vignettes_maison/<id>.png (128 px, fond transparent), pour les meubles offerts
## (maison_6.cfg), les meubles gagnés (Recompenses.MEUBLES), les objets de cuisine, de salle de bain
## et de chambre (CatalogueDeco) et les gourmandises (ObjetsATrouver).
## Mêmes couleurs que dans la maison. À relancer si l'une de ces listes change :
##   xvfb-run -a .outils/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method gl_compatibility \
##       -s res://outils/vignettes_maison.gd
## (une fenêtre est nécessaire : le rendu sans écran ne dessine rien.) Puis relancer l'import.

const DOSSIER := "res://assets/genere/vignettes_maison/"
const COTE := 128


## Le modèle d'un élément (comme MaMaison.chemin_modele(), que ce script ne peut pas utiliser :
## il est compilé avant les autoloads dont MaMaison dépend).
static func _chemin(cle: String) -> String:
	var gi := cle.split(":")
	if gi[0] == "deco":
		return CatalogueDeco.chemin(gi[1]) if CatalogueDeco.connu(gi[1]) else Interieur.DOSSIER_MEUBLES + gi[1] + ".glb"
	return ObjetsATrouver.chemin(gi[1]) if gi[0] == "objet" else Interieur.DOSSIER_MEUBLES + gi[1] + ".glb"


func _initialize() -> void:
	_dessiner.call_deferred()


func _dessiner() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))
	var cfg := ConfigFile.new()
	cfg.load(Interieur.chemin_config(6))
	var palette := Interieur.PALETTE_MEUBLES.duplicate()
	palette["carpet"] = cfg.get_value("rez", "accent", Color(1.0, 0.7, 0.78))
	palette["carpetBlue"] = cfg.get_value("rez", "accent2", Color(0.7, 0.82, 1.0))
	palette["carpetDarker"] = (palette["carpet"] as Color).darkened(0.15)
	var cles: Array[String] = []
	for id in cfg.get_value("meubler", "offerts", []):
		cles.append("offert:" + str(id))
	for id: String in Recompenses.MEUBLES:
		cles.append("meuble:" + id)
	for id in CatalogueDeco.catalogue():
		cles.append("deco:" + id)
	# L'onglet « Chambre » de Décorer montre un lit (on n'en pose pas : seulement sa vignette).
	cles.append("deco:bedSingle")
	for id: String in ObjetsATrouver.catalogue():
		cles.append("objet:" + id)
	# VIGNETTES=deco : seulement les objets de CatalogueDeco (les autres vignettes ne changent pas).
	if OS.get_environment("VIGNETTES") == "deco":
		cles = cles.filter(func(c: String) -> bool: return c.begins_with("deco:"))
	# VIGNETTES=deco:bonbonniere : seulement cette clé.
	elif OS.get_environment("VIGNETTES").contains(":"):
		cles = cles.filter(func(c: String) -> bool: return c == OS.get_environment("VIGNETTES"))
	var vue := SubViewport.new()
	vue.size = Vector2i(COTE * 2, COTE * 2)
	vue.transparent_bg = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vue.own_world_3d = true
	root.add_child(vue)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.94)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var monde := WorldEnvironment.new()
	monde.environment = env
	vue.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, 30, 0)
	soleil.light_energy = 0.8
	vue.add_child(soleil)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	vue.add_child(camera)
	var matiere := ObjetsATrouver.matiere()
	for cle in cles:
		var a := Assembleur.new()
		a.couleurs = palette
		if matiere:
			a.garder_matiere(matiere.resource_name, matiere)
		a.ajouter_modele(_chemin(cle), Transform3D())
		var mi := a.instance("Modele")
		if mi == null:
			print("Vignette impossible : %s" % cle)
			continue
		vue.add_child(mi)
		var boite := a.boite()
		var centre := boite.get_center()
		var rayon := boite.size.length() * 0.5
		var direction := Vector3(0.75, 0.75, 1.3).normalized()
		camera.size = rayon * 2.05
		camera.near = 0.01
		camera.far = rayon * 10.0
		camera.look_at_from_position(centre + direction * rayon * 4.0, centre)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := vue.get_texture().get_image()
		image.resize(COTE, COTE, Image.INTERPOLATE_LANCZOS)
		var chemin := ProjectSettings.globalize_path(DOSSIER + cle.split(":")[1] + ".png")
		image.save_png(chemin)
		vue.remove_child(mi)
		mi.free()
	print("Vignettes : %d dans %s" % [cles.size(), DOSSIER])
	quit(0)
