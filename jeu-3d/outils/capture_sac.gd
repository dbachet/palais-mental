extends "res://outils/capture.gd"
## Captures du lot « Sac à dos, valise, cuisine et salle de bain » : comme capture.gd (mêmes options), avec
## en plus :
##   amenager=1        Ma maison avec une cuisine (contre le mur ouest du séjour : frigo, cuisinière avec
##                     sa casserole, évier, meuble et micro-ondes, table, chaise, tasse) et une salle de
##                     bain (au nord de la chambre : baignoire, lavabo, toilettes, douche, machine à laver)
##   porter=sac,valise les bagages qu'elle porte (« sac », « valise » ou les deux)
##   contenu=N         N objets dans le sac (puis la valise)
##   vue=coin          devant le coin des bagages de Ma maison ; « cuisine », « bain » : devant la cuisine,
##                     la salle de bain ; « dos » : de dos dans le séjour (le sac, la valise) ; « marche » :
##                     elle marche (la valise roule derrière elle)
##   mettre=1          près de la tasse, « Mettre dans le sac » (capture « apres » s plus tard)
##   panneau=1         le panneau « Mon sac » ouvert ; « choisir_sac=sac_a_dos:0 » : un objet choisi
##   sortir=1          « Sortir » le premier objet du sac (capture « apres » s plus tard)
##   dehors=N          dans le village : N objets sortis par terre devant elle
##   bonbonniere=1     la bonbonnière de Ma maison est dans la valise (en premier), pas sur sa table ;
##                     « dehors= » sort alors de la valise (demande du parent : la bonbonnière dans la valise)
##   lieu=montagne     (avec dehors=N) les objets sont sortis à la montagne (« piscine » : à la piscine), là
##                     où elle est posée (« ici=x,z,degrés », repère du lieu) ; demande du parent (3 déc. 2026)
##   geste=1           (avec dehors=N) puis elle se sert du premier objet sorti (le gros bouton : « Manger »,
##                     « Jouer de la musique »…) ; capture « apres » s plus tard
##   objets=a,b        les clés mises dans le sac (« contenu=N » : les N premières), à la place de CONTENU
##   cote_objet=40     (avec dehors=N) la caméra regarde le premier objet sorti, de ce côté (degrés)
## Les actions de la cuisine et de la salle de bain : « utiliser=laver » (cuisiner, frigo, bain, douche,
## chasse ; « siege=deco:kitchenSink » pour choisir l'objet), comme capture.gd.
## Utilisation : CAPTURE=capture_sac.gd IMAGES_FIXES=1 ./outils/capture.sh amenager=1 utiliser=bain apres=1.5

## La cuisine et la salle de bain (clé, pièce, case dans la pièce, quart de tour, sur un meuble).
const AMENAGEMENT := [
	["deco:kitchenFridge", 0, [0, 4], 1, false], ["deco:kitchenStove", 0, [0, 5], 1, false],
	["deco:kitchenSink", 0, [0, 6], 1, false], ["deco:kitchenCabinet", 0, [0, 7], 1, false],
	["deco:kitchenMicrowave", 0, [0, 7], 1, true], ["deco:table", 0, [2, 4], 0, false],
	["deco:chair", 0, [2, 3], 0, false], ["deco:cup-coffee", 0, [2, 4], 0, true],
	["deco:bathtub", 1, [0, 0], 0, false], ["deco:bathroomSinkSquare", 1, [2, 0], 0, false],
	["deco:toilet", 1, [3, 0], 0, false], ["deco:shower", 1, [4, 0], 0, false],
	["deco:washer", 1, [4, 1], 3, false], ["deco:pizza", 0, [2, 6], 0, false],
]
const CONTENU := ["objet:cupcake", "deco:pizza", "deco:glass", "offert:books", "deco:toaster", "objet:apple",
		"deco:bowl", "meuble:radio", "deco:whisk", "objet:strawberry", "deco:burger", "deco:pot"]


func _initialize() -> void:
	for cle in ["amenager", "porter", "contenu", "vue", "mettre", "panneau", "sortir", "dehors", "bonbonniere", "lieu", "ici",
			"geste", "cote_objet", "objets"]:
		_options[cle] = ""
	_options["choisir_sac"] = ""
	super()


func _jeu_libre(principal: Node, sauvegarde: Node) -> void:
	var bagages = load("res://scripts/jeu/bagages.gd")
	for b in str(_options["porter"]).split(",", false):
		bagages.porter("valise" if b == "valise" else "sac_a_dos")
	if _options["bonbonniere"] == "1":
		bagages.porter("valise")
		bagages.mettre("valise", "deco:bonbonniere")
		var restants: Array = sauvegarde.placements().filter(func(o: Dictionary) -> bool: return o["cle"] != "deco:bonbonniere")
		sauvegarde.garder_placements(restants)
	var contenu: Array = Array(str(_options["objets"]).split(",", false)) if _options["objets"] != "" else CONTENU
	for k in int(_options["contenu"]) if _options["contenu"] != "" else 0:
		bagages.mettre(bagages.pour_mettre(), contenu[k % contenu.size()])
	if _options["amenager"] == "1":
		var bruts: Array = []
		for a: Array in AMENAGEMENT:
			bruts.append({"cle": a[0], "piece": a[1], "case": a[2], "angle": a[3], "dessus": a[4]})
		sauvegarde.garder_placements(bruts)
	if _options["dehors"] != "":
		await _dehors(principal)
		return
	if _options["amenager"] == "1" or _options["vue"] != "":
		await principal.entrer(6)
		await _vue(principal)
		await _gestes_sac(principal)
		return
	await super(principal, sauvegarde)


func _placer_joueuse(principal: Node, p: Vector3, regard: float, cote := 35.0) -> void:
	var joueuse: Joueuse = principal.joueuse
	var camera: CameraSuivi = principal.camera
	joueuse.global_position = principal.interieur.to_global(p) + Vector3(0, 0.05, 0)
	joueuse.rotation.y = regard
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	camera.recentrage_auto = false
	camera.lacet = wrapf(regard + PI + deg_to_rad(cote), -PI, PI)
	camera.placer_immediatement()
	principal.compagnons.replacer()
	principal.bagages.replacer()
	await _attendre_jeu(0.3)


func _vue(principal: Node) -> void:
	var cote := float(_options["cote"])
	match _options["vue"]:
		"coin":
			await _placer_joueuse(principal, Vector3(1.75, 0, -2.0), PI * 0.8, cote)
		"cuisine":
			await _placer_joueuse(principal, Vector3(-1.2, 0, 1.4), -PI * 0.5, cote)
		"bain":
			await _placer_joueuse(principal, Vector3(5.4, 0, -1.0), PI, cote)
		"dos":
			await _placer_joueuse(principal, Vector3(0.0, 0, 0.0), PI, 180.0 + cote)
		"marche":
			await _placer_joueuse(principal, Vector3(0.5, 0, 1.0), PI, 180.0 + cote)
			var joueuse: Joueuse = principal.joueuse
			# Elle marche vers le nord pendant 1,2 s (la valise suit son chemin).
			for i in 72:
				joueuse.velocity = Vector3(0, joueuse.velocity.y, -2.0)
				joueuse.rotation.y = PI
				await physics_frame


func _gestes_sac(principal: Node) -> void:
	if _options["mettre"] == "1":
		await _placer_joueuse(principal, Vector3(-0.35, 0, 0.45), -PI * 0.5, float(_options["cote"]))
		if not principal.mettre_dans_le_sac():
			print("ÉCHEC : rien à mettre dans le sac")
		await _attendre_jeu(float(_options["apres"]))
	if _options["panneau"] == "1" or _options["sortir"] == "1":
		principal.ouvrir_sac()
		if _options["choisir_sac"] != "":
			var ik: PackedStringArray = str(_options["choisir_sac"]).split(":")
			principal.panneau_sac.choisir(ik[0], int(ik[1]))
		await process_frame
	if _options["sortir"] == "1":
		if not principal.sortir_du_sac("sac_a_dos", 0):
			print("ÉCHEC : rien n'est sorti")
		await _attendre_jeu(float(_options["apres"]))


func _dehors(principal: Node) -> void:
	var joueuse: Joueuse = principal.joueuse
	var camera: CameraSuivi = principal.camera
	var regard := 0.0
	joueuse.global_position = Vector3(0.0, 0.05, 6.0)
	if _options["lieu"] != "":
		await principal.entrer(10 if _options["lieu"] == "montagne" else 9)  # Montagne.NUMERO, Piscine.NUMERO
		var ici = principal.objets_ici()
		var v: PackedStringArray = str(_options["ici"] if _options["ici"] != "" else "3.2,6.2,180").split(",")
		var xz := Vector2(float(v[0]), float(v[1]))
		regard = deg_to_rad(float(v[2]))
		joueuse.global_position = ici.to_global(Vector3(xz.x, ici.sol(xz) + 0.05, xz.y))
	joueuse.rotation.y = regard
	joueuse.reset_physics_interpolation()
	camera.recentrage_auto = false
	camera.lacet = wrapf(PI + deg_to_rad(float(_options["cote"])), -PI, PI)
	camera.placer_immediatement()
	principal.bagages.replacer()
	await _attendre_jeu(0.3)
	var bagage := "valise" if _options["bonbonniere"] == "1" else "sac_a_dos"
	for k in int(_options["dehors"]):
		joueuse.rotation.y = regard - 0.6 + 0.6 * k
		if not principal.sortir_du_sac(bagage, 0):
			print("ÉCHEC : rien n'est sorti dehors")
		await _attendre_jeu(0.7)
	joueuse.rotation.y = regard
	if _options["cote_objet"] != "" or _options["geste"] == "1":
		# Elle se met devant le premier objet sorti, la caméra derrière elle.
		var ici = principal.objets_ici()
		if ici == null or ici.objets.is_empty():
			print("ÉCHEC : aucun objet sorti")
			return
		var xz: Vector2 = ici.objets[0]["position"]
		var pied: Vector3 = ici.to_local(joueuse.global_position)
		var vers := (Vector2(pied.x, pied.z) - xz).normalized()
		var place := xz + vers * 0.8
		joueuse.global_position = ici.to_global(Vector3(place.x, ici.sol(place) + 0.05, place.y))
		joueuse.rotation.y = atan2(-vers.x, -vers.y)
		joueuse.reset_physics_interpolation()
		camera.placer_immediatement()
		camera.lacet = wrapf(joueuse.rotation.y + PI + deg_to_rad(float(_options["cote_objet"] if _options["cote_objet"] != "" else "35")), -PI, PI)
		await _attendre_jeu(0.3)
		principal._mettre_a_jour_boutons(true)
		if _options["geste"] == "1":
			principal.bouton_action.pressed.emit()
	if _options["utiliser"] == "":
		await _attendre_jeu(float(_options["apres"]))
