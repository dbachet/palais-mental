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

var _options := {"sortie": "build/captures/village.png", "images": "90", "marche": "0", "lacet": "", "perfs": "0",
		"distance": "", "tangage": "", "hauteur": "", "coiffure": "", "interface": "1", "joueuse": "1"}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var morceaux := argument.split("=", true, 1)
		if morceaux.size() == 2:
			_options[morceaux[0]] = morceaux[1]
	_capturer.call_deferred()


func _capturer() -> void:
	var principal: Node = load("res://scenes/principal.tscn").instantiate()
	root.add_child(principal)
	await process_frame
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
	for i in int(_options["images"]):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var chemin := ProjectSettings.globalize_path("res://" + _options["sortie"])
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : %s (%s)" % [chemin, error_string(erreur)])
	quit(0 if erreur == OK else 1)
