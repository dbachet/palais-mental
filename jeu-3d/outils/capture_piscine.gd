extends "res://outils/capture.gd"
## Captures des retours iPad à la piscine : comme capture.gd (mêmes options), avec en plus
##   piscine=toboggan       la joueuse devant le petit toboggan de la pataugeoire, qui glisse (« Glisser » ;
##                          capture « apres » s plus tard : environ 1,5 s pour monter, puis la glissade)
##   piscine=chaise         devant la chaise du maître-nageur, qui y monte et s'y assoit (« S'asseoir » ;
##                          environ 2,4 s) ; « descendre=1 » : puis « Descendre » (capture « apres » s plus tard)
##   piscine=echelle_bas    sur la plage devant l'échelle du sud, qui la descend (« Descendre l'échelle »)
##   piscine=echelle_haut   dans l'eau au pied de l'échelle du sud, qui la monte (« Monter l'échelle »)
## Utilisation : CAPTURE=capture_piscine.gd IMAGES_FIXES=1 ./outils/capture.sh piscine=chaise apres=3 enfants=0
## (« echelle=1 » : l'échelle du nord ; « cote », « lacet », « distance », « tangage » comme d'habitude).


func _initialize() -> void:
	_options["descendre"] = "0"
	_options["echelle"] = "0"
	super()


func _a_la_piscine(principal: Node) -> void:
	if not _options["piscine"] in ["toboggan", "chaise", "echelle_bas", "echelle_haut"]:
		await super(principal)
		return
	# Sans type : Piscine dépend d'autoloads qui n'existent pas encore quand ce script est compilé.
	var piscine = principal.piscine
	var joueuse: Joueuse = principal.joueuse
	var camera: CameraSuivi = principal.camera
	camera.recentrage_auto = false
	var k := int(_options["echelle"])
	var place := Vector3.ZERO
	var regard := 0.0
	var geste := 0
	match _options["piscine"]:
		"toboggan":
			place = piscine.acces_toboggan() + Vector3(0.0, 0.05, -0.4)
			geste = 4  # Piscine.GLISSER
		"chaise":
			place = piscine.acces_chaise() + Vector3(0.0, 0.05, 0.3)
			regard = PI
			geste = 5  # Piscine.CHAISE
		"echelle_bas":
			place = piscine.point_plage(k) + Vector3(0.0, 0.05, 0.3 * float(piscine.ECHELLES[k][2]))
			regard = atan2(0.0, -float(piscine.ECHELLES[k][2]))
			geste = 7  # Piscine.DESCENDRE_ECHELLE
		"echelle_haut":
			place = piscine.point_eau(k) - Vector3(0.0, 0.0, 0.5 * float(piscine.ECHELLES[k][2]))
			regard = atan2(0.0, float(piscine.ECHELLES[k][2]))
			geste = 8  # Piscine.MONTER_ECHELLE
	joueuse.global_position = piscine.to_global(place)
	joueuse.rotation.y = regard
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	camera.placer_immediatement()
	camera.lacet = wrapf(regard + PI + deg_to_rad(float(_options["cote"])), -PI, PI) if _options["lacet"] == "" \
			else deg_to_rad(float(_options["lacet"]))
	principal.compagnons.replacer()
	await _attendre_jeu(0.4)
	if not principal.agir_piscine(geste):
		print("ÉCHEC : rien ne commence (%s)" % _options["piscine"])
	if _options["descendre"] == "1":
		await _attendre_jeu(3.0)
		if not principal.agir_piscine(6):  # Piscine.DESCENDRE
			print("ÉCHEC : elle ne descend pas de la chaise")
	await _attendre_jeu(float(_options["apres"]))
