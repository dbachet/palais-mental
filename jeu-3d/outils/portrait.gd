extends SceneTree
## Portrait du personnage seul (sans le village), pour relire le visage et les tenues de près.
## Même rendu Compatibility que outils/capture.sh, sous xvfb :
##   xvfb-run -a "$GODOT" --path . --rendering-method gl_compatibility --resolution 1180x820 \
##       -s res://outils/portrait.gd -- sortie=build/captures/portrait.png cadrage=visage
## Arguments (tous facultatifs) :
##   sortie=build/captures/portrait.png
##   cadrage=visage|buste|pied        distance et hauteur de la caméra
##   angle=0                          rotation de la fille en degrés (0 : de face)
##   tenue=<id>                       une tenue complète de la garde-robe (donnees/garde_robe.cfg)
##   coiffure=… haut=… bas=… chaussures=… peau=… cheveux=…   pièces et couleurs de la garde-robe
##   tete=ronde|ovale|coeur|petite    forme de la tête
##   accessoires=noeud,lunettes       accessoires portés (identifiants)
##   fard=… levres=… blush=… paillettes=1   maquillage (identifiants de la garde-robe)
##   origine=1                        le visage d'origine du pack (sans le visage kawaii), pour comparer
##   animation=Idle  temps=0.5        pose : animation et instant
##   couettes=1                       couettes ramenées devant les épaules (0 à 1, comme assise entre
##                                    des accoudoirs serrés)
##   motifs=haut:pois,bas:rayures     motifs des pièces cousues (lot 3) ; couleur_motif_haut=… couleur_motif_bas=…
##   pose=assise|allongee             avec PoseAssise (mollets avancés de `mollets` rad) ou PoseAllongee
##                                    (lot 9 : tenir=, plier=, ecarter= : les mains aux chaînes ; pencher= : le buste)
##   pose=nage  redresse=0.9  releve=0.5   avec PoseNage (corps redressé, tête relevée, en radians)
##   camera=1.2:2.0:0.4               caméra à 1,2 m de haut, 2 m devant, visant 0,4 m de haut
##   eau=0.55                         une surface d'eau à cette hauteur (m) au-dessus des pieds (lot 5)

var _options := {"sortie": "build/captures/portrait.png", "cadrage": "visage", "angle": "0", "tenue": "",
		"coiffure": "", "tete": "", "haut": "", "bas": "", "chaussures": "", "peau": "", "cheveux": "", "accessoires": "",
		"fard": "", "levres": "", "blush": "", "paillettes": "", "origine": "0", "animation": "Idle", "temps": "0.6",
		"couleur_haut": "", "couleur_bas": "", "couleur_chaussures": "", "couettes": "",
		"motifs": "", "couleur_motif_haut": "", "couleur_motif_bas": "", "pose": "", "mollets": "0", "tenir": "0", "plier": "0", "ecarter": "0", "pencher": "0",
		"redresse": "", "releve": "", "eau": "", "camera": ""}

const CADRAGES := {
	"visage": {"distance": 1.15, "hauteur": 0.66, "fov": 30.0},
	"buste": {"distance": 1.45, "hauteur": 0.56, "fov": 32.0},
	"pied": {"distance": 2.2, "hauteur": 0.47, "fov": 32.0},
}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var morceaux := argument.split("=", true, 1)
		if morceaux.size() == 2:
			_options[morceaux[0]] = morceaux[1]
	_portrait.call_deferred()


func _portrait() -> void:
	var monde := Node3D.new()
	root.add_child(monde)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(1.0, 0.93, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.96, 0.95)
	env.environment.ambient_light_energy = 0.55
	monde.add_child(env)
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(deg_to_rad(-35), deg_to_rad(25), 0)
	soleil.light_energy = 0.9
	monde.add_child(soleil)
	var modele := ModelePersonnage.new()
	monde.add_child(modele)
	await process_frame
	var p := modele.personnage
	if p == null:
		print("ÉCHEC : personnage non assemblé")
		quit(1)
		return
	modele.rotation.y = deg_to_rad(float(_options["angle"]))
	var tenue := GardeRobe.tenue_defaut()
	if _options["tenue"] != "":
		tenue = GardeRobe.avec_tenue_complete(tenue, _options["tenue"])
	for cle in ["coiffure", "haut", "bas", "chaussures", "peau", "tete"]:
		if _options[cle] != "":
			tenue[cle] = _options[cle]
	if _options["cheveux"] != "":
		tenue["couleurs"]["cheveux"] = _options["cheveux"]
	for partie in ["haut", "bas", "chaussures"]:
		if _options["couleur_" + partie] != "":
			tenue["couleurs"][partie] = _options["couleur_" + partie]
	if _options["motifs"] != "":
		for m in str(_options["motifs"]).split(","):
			tenue["motifs"][m.get_slice(":", 0)] = m.get_slice(":", 1)
	for partie in ["haut", "bas"]:
		if _options["couleur_motif_" + partie] != "":
			tenue["couleurs"]["motif_" + partie] = _options["couleur_motif_" + partie]
	if _options["accessoires"] != "":
		tenue["accessoires"] = Array(str(_options["accessoires"]).split(","))
	for cle in ["fard", "levres", "blush"]:
		if _options[cle] != "":
			tenue["maquillage"][cle] = _options[cle]
	if _options["paillettes"] == "1":
		tenue["maquillage"]["paillettes"] = true
	GardeRobe.appliquer(p, tenue)
	if _options["origine"] == "1":
		_visage_origine(p)
	if _options["couettes"] != "":
		p.couettes_devant = float(_options["couettes"])
	if _options["pose"] == "assise":
		p.pose_assise.mollets = float(_options["mollets"])
		p.pose_assise.tenir = float(_options["tenir"])
		p.pose_assise.plier = float(_options["plier"])
		p.pose_assise.ecarter = float(_options["ecarter"])
		p.pose_assise.pencher = float(_options["pencher"])
		p.jouer_action("assise")
	elif _options["pose"] == "allongee":
		p.jouer_action("allongee")
	elif _options["pose"] == "nage":
		p.pose_nage.active = true
		p.pose_nage.influence = 1.0
		if _options["redresse"] != "":
			p.pose_nage.redresse = float(_options["redresse"])
		if _options["releve"] != "":
			p.pose_nage.tete = float(_options["releve"])
	if _options["eau"] != "":
		var eau := MeshInstance3D.new()
		var plan := PlaneMesh.new()
		plan.size = Vector2(3.0, 3.0)
		eau.mesh = plan
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.75, 0.95, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		eau.material_override = m
		eau.position.y = float(_options["eau"])
		monde.add_child(eau)
	p.lecteur.play(_options["animation"])
	p.lecteur.seek(float(_options["temps"]), true)
	p.lecteur.pause()
	var c: Dictionary = CADRAGES.get(_options["cadrage"], CADRAGES["visage"])
	var camera := Camera3D.new()
	camera.fov = c["fov"]
	monde.add_child(camera)
	if _options["camera"] != "":
		var v: PackedStringArray = str(_options["camera"]).split(":")
		camera.look_at_from_position(Vector3(0, float(v[0]), float(v[1])), Vector3(0, float(v[2]), 0))
	else:
		camera.look_at_from_position(Vector3(0, c["hauteur"], c["distance"]), Vector3(0, c["hauteur"] - 0.02, 0))
	camera.make_current()
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	if _options["pose"] == "nage":
		# Hauteurs (m, au-dessus des pieds au repos) de la tête et de la bouche, pour régler la flottaison.
		var poses := await p.poses_finales()
		var tete := p.etendue_verticale("Tete", poses)
		var os_tete := (p.squelette.global_transform * poses[p.squelette.find_bone("Head")]).origin
		var v := p.visage_monde(poses)
		print("Nage : tête de %.3f à %.3f m, os de la tête à %.3f m ; visage : bas %.3f, bouche %.3f, yeux %.3f" % [
				tete.x, tete.y, os_tete.y, v["bas"], v["bouche"].y, v["yeux"]])
	var mesures := p.mesures()
	print("Personnage : %d surfaces (%d avec ombre), %d triangles" % [mesures["surfaces"], mesures["ombres"], mesures["triangles"]])
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)


## Remet la tête, les yeux et les sourcils du pack (comparaison avant / après).
func _visage_origine(p: PersonnageQuaternius) -> void:
	var source := (load(PersonnageQuaternius.CORPS) as PackedScene).instantiate()
	var sq := source.get_node("Armature/Skeleton3D")
	var tete := p.squelette.get_node("Tete") as MeshInstance3D
	tete.mesh = MasqueCorps.garder_os((sq.get_node("Superhero_Female") as MeshInstance3D).mesh,
			(sq.get_node("Superhero_Female") as MeshInstance3D).skin)
	tete.set_surface_override_material(0, (sq.get_node("Superhero_Female") as MeshInstance3D).mesh.surface_get_material(0))
	for nom in ["Eyes", "Eyebrows"]:
		var n := sq.get_node(nom) as MeshInstance3D
		sq.remove_child(n)
		n.owner = null
		p.squelette.add_child(n)
		n.skeleton = NodePath("..")
	source.free()
	p.modificateur.echelle_tete = 1.35
	p.modificateur._calculer()
