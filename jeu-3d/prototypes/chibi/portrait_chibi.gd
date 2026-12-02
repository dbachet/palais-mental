extends SceneTree
## Prototype « vraie chibi » (images seulement, rien du jeu n'est modifié) : la fille du jeu
## (ModelePersonnage + GardeRobe), puis, par-dessus, sans toucher aux fichiers du jeu :
##   - tête sphérique construite par code (tete_chibi.gd), visage kawaii projeté dessus ;
##   - échelles d'os absolues (modificateur_proto.gd) : corps d'environ 2,7 têtes, cou caché ;
##   - cheveux du pack regonflés autour de la grosse tête, couettes.
## Rendu comme outils/portrait.gd :
##   xvfb-run -a "$GODOT" --path . --rendering-method gl_compatibility --resolution 1180x820 \
##       -s res://prototypes/chibi/portrait_chibi.gd -- sortie=prototypes/chibi/captures/x.png cadrage=tete angle=90
## Arguments : sortie, cadrage=tete|buste|pied, angle, animation, temps, coiffure (pack),
##   couettes=1|0, gonfle=1.12, echelle=0.72, sol=1, tenue=<id>

const TeteChibi := preload("res://prototypes/chibi/tete_chibi.gd")
const Modif := preload("res://prototypes/chibi/modificateur_proto.gd")

var _options := {"sortie": "prototypes/chibi/captures/proto.png", "cadrage": "buste", "angle": "0",
		"animation": "Idle", "temps": "0.6", "coiffure": "chignons", "couettes": "1", "gonfle": "1.12",
		"echelle": "0.72", "sol": "1", "tenue": "", "chauve": "0"}

## Caméra : distance, hauteur (m, sol à 0) ; « tete » et « buste » visent la tête (hauteur relative).
const CADRAGES := {
	"tete": {"distance": 0.95, "hauteur": 0.67, "fov": 30.0},
	"buste": {"distance": 1.45, "hauteur": 0.56, "fov": 32.0},
	"pied": {"distance": 2.6, "hauteur": 0.58, "fov": 32.0},  # comme outils/portrait.gd (comparaison)
	"pied_proche": {"distance": 2.0, "hauteur": 0.47, "fov": 32.0},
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
	if _options["sol"] == "1":
		var sol := MeshInstance3D.new()
		var disque := CylinderMesh.new()
		disque.top_radius = 0.45
		disque.bottom_radius = 0.45
		disque.height = 0.002
		sol.mesh = disque
		var ms := StandardMaterial3D.new()
		ms.albedo_color = Color(0.93, 0.84, 0.82)
		ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sol.material_override = ms
		sol.position.y = -0.001
		monde.add_child(sol)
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
	tenue["coiffure"] = _options["coiffure"]
	GardeRobe.appliquer(p, tenue)
	_chibifier(p)
	p.lecteur.play(_options["animation"])
	p.lecteur.seek(float(_options["temps"]), true)
	p.lecteur.pause()
	for i in 4:
		await process_frame
	var c: Dictionary = CADRAGES.get(_options["cadrage"], CADRAGES["buste"])
	var camera := Camera3D.new()
	camera.fov = c["fov"]
	monde.add_child(camera)
	camera.look_at_from_position(Vector3(0, c["hauteur"], c["distance"]), Vector3(0, c["hauteur"] - 0.02, 0))
	camera.make_current()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)


func _centre_tete(p: PersonnageQuaternius) -> Vector3:
	var sq := p.squelette
	var i := sq.find_bone("Head")
	return sq.global_transform * sq.get_bone_global_pose(i) * sq.get_bone_global_rest(i).affine_inverse() * TeteChibi.C


func _chibifier(p: PersonnageQuaternius) -> void:
	var sq := p.squelette
	p.modificateur.active = false
	var modif := Modif.new()
	modif.name = "ModificateurProto"
	sq.add_child(modif)
	var tete := sq.get_node("Tete") as MeshInstance3D
	# Coordonnée de peau : celle de la joue de la tête d'origine (zone unie de la texture).
	var tab := tete.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = tab[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = tab[Mesh.ARRAY_TEX_UV]
	var meilleur := 0
	for v in sommets.size():
		if sommets[v].distance_to(Vector3(0.07, 1.60, 0.03)) < sommets[meilleur].distance_to(Vector3(0.07, 1.60, 0.03)):
			meilleur = v
	tete.mesh = TeteChibi.construire(tete.skin, uvs[meilleur])
	var cheveux := sq.get_node("Cheveux") as MeshInstance3D
	var materiau_cheveux := cheveux.get_surface_override_material(0)
	cheveux.mesh = TeteChibi.regonfler(cheveux.mesh, float(_options["gonfle"]))
	cheveux.set_surface_override_material(0, materiau_cheveux)
	cheveux.visible = _options["chauve"] != "1"
	if _options["couettes"] == "1" and cheveux.visible:
		var couettes := MeshInstance3D.new()
		couettes.name = "Couettes"
		couettes.mesh = TeteChibi.couettes(tete.skin)
		sq.add_child(couettes)
		couettes.skeleton = NodePath("..")
		couettes.skin = tete.skin
		# Sans la texture du pack (ses mèches, mal plaquées sur un tube, faisaient des plumes).
		var unie := materiau_cheveux.duplicate() as StandardMaterial3D
		unie.albedo_texture = null
		unie.albedo_color = unie.albedo_color * 0.85
		couettes.set_surface_override_material(0, unie)
	# Jambes à 0,5 : les pieds remontent de la moitié de la hauteur des hanches.
	var jambes: float = modif.cibles["thigh_l"]
	p.corps.position.y = PersonnageQuaternius.SOULEVEMENT * jambes - (1.0 - jambes) * PersonnageQuaternius.HAUTEUR_HANCHES
	p.scale = Vector3.ONE * float(_options["echelle"])
