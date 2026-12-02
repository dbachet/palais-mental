extends SceneTree
## Capture d'écran de la scène principale (lancé par outils/capture.sh, sous xvfb).
## Arguments après « -- », tous facultatifs :
##   sortie=build/captures/village.png   fichier PNG écrit (relatif à jeu-3d/)
##   images=90                           images attendues avant la capture
##   marche=1                            simule le joystick poussé vers l'avant-droite
##   lacet=30                            angle de la caméra en degrés
##   perfs=1                             affiche le compteur de performances
##   distance=2.2  tangage=-10  hauteur=0.6   réglages de la caméra (gros plan)
##   coiffure=longs                      coiffure de la joueuse Quaternius
##   interface=0                         cache le joystick et le compteur
##   joueuse=0                           cache la joueuse (pour mesurer ce qu'elle coûte)
##   pos=-20,-20                         place la joueuse en (x, z) dans le village
##   rot=45                              rotation de la joueuse en degrés (0 : elle regarde vers +z)
##   entrer=3                            entre dans la maison 3 (sans fondu) avant la capture
##   cachettes=1                         montre les repères des cachettes (mode debug)
##   parents=calcul|panneau|editeur      ouvre l'espace parents (calcul, panneau, ou éditeur de la liste de la maison 1)
## La capture affiche aussi dans le journal les appels de dessin et les primitives de l'image.

var _options := {"sortie": "build/captures/village.png", "images": "90", "marche": "0", "lacet": "", "perfs": "0",
		"distance": "", "tangage": "", "hauteur": "", "coiffure": "", "interface": "1", "joueuse": "1",
		"pos": "", "rot": "", "entrer": "", "cachettes": "0", "parents": ""}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var morceaux := argument.split("=", true, 1)
		if morceaux.size() == 2:
			_options[morceaux[0]] = morceaux[1]
	_capturer.call_deferred()


func _capturer() -> void:
	Interieur.reperes_visibles = _options["cachettes"] == "1"
	var principal: Node = load("res://scenes/principal.tscn").instantiate()
	root.add_child(principal)
	await process_frame
	principal.duree_fondu = 0.0
	if _options["entrer"] != "":
		await principal.entrer(int(_options["entrer"]))
	if _options["pos"] != "" or _options["rot"] != "":
		var joueuse: Joueuse = principal.get_node("Joueuse")
		if _options["pos"] != "":
			var xz: PackedStringArray = str(_options["pos"]).split(",")
			joueuse.global_position = Vector3(float(xz[0]), 0.05, float(xz[1]))
		if _options["rot"] != "":
			joueuse.rotation.y = deg_to_rad(float(_options["rot"]))
		joueuse.reset_physics_interpolation()
		principal.get_node("CameraSuivi").placer_immediatement()
	var camera: CameraSuivi = principal.get_node("CameraSuivi")
	var joystick: Joystick = principal.get_node("Interface/Joystick")
	if _options["lacet"] != "":
		camera.lacet = deg_to_rad(float(_options["lacet"]))
		camera.recentrage_auto = false
	if _options["distance"] != "":
		camera.distance = float(_options["distance"])
	if _options["tangage"] != "":
		camera.tangage = deg_to_rad(float(_options["tangage"]))
		camera.recentrage_auto = false
	if _options["hauteur"] != "":
		camera.hauteur_visee = float(_options["hauteur"])
	if _options["coiffure"] != "":
		var modele: ModelePersonnage = principal.get_node("Joueuse/Modele")
		if modele.personnage:
			modele.personnage.definir_coiffure(_options["coiffure"])
	if _options["joueuse"] == "0":
		principal.get_node("Joueuse/Modele").visible = false
	if _options["interface"] == "0":
		principal.get_node("Interface").visible = false
	if _options["perfs"] == "1":
		principal.get_node("Interface/CompteurPerfs").basculer()
	if _options["marche"] == "1":
		var centre := Vector2(200, root.get_visible_rect().size.y - 200)
		joystick.toucher_debut(0, centre)
		joystick.toucher_deplace(0, centre + Vector2(45, -70))
	if _options["parents"] != "":
		# Sans type : ce script est compilé avant que l'autoload « Listes » (utilisé par l'espace) existe.
		var espace = principal.get_node("EspaceParents")
		espace.ouvrir()
		if _options["parents"] == "panneau":
			espace.afficher_panneau()
		elif _options["parents"] == "editeur":
			espace.afficher_panneau()
			espace.modifier_maison(1)
		else:
			espace.question = Vector2i(7, 8)
			espace.taper("5")
			espace.get_node("Calcul").get_child(0).get_child(1).text = "Combien font 7 × 8 ?"
	for i in int(_options["images"]):
		await process_frame
	await RenderingServer.frame_post_draw
	print("Mesure : %d appels de dessin, %d primitives, %d objets dessinés" % [
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)
