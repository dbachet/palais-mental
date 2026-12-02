class_name Decouvrir
extends Node3D
## Le mode « Découvrir » dans une maison (étape 4 ; PLAN §3, « Révision : Apprendre » de l'app web) :
## sur chaque cachette utilisée par la liste, un objet du Food Kit scintille. La joueuse le trouve
## et le touche (ou « Regarder » quand elle est à 2 m ou moins) : la scène principale fige le
## monde et ouvre la carte de l'élément (CarteDecouverte). Un objet vu porte une coche verte et
## ne scintille plus. Quand tout est vu : écran « Bravo ! » et 3 étoiles (une fois par visite).
## Les images des leçons sont aussi des tableaux, accrochés près de la cachette de leur leçon.
##
## Ce nœud est un enfant de l'intérieur : il disparaît avec lui à la sortie (la visite est finie).
## Les objets de la pièce sont fusionnés en un seul maillage (un appel de dessin), le
## scintillement est un seul MultiMesh, les cadres des tableaux un seul maillage : voir le budget
## (PLAN §7, 150 appels de dessin au plus dedans).

signal compteur_change(vus: int, total: int)

## Distance (m, à plat) en dessous de laquelle « Regarder » apparaît (2 m : un objet caché par
## une table ou posé en hauteur se regarde sans tourner la caméra ; retour de Damien sur l'iPad).
const PORTEE := 2.0
## Le halo vu à travers les meubles (repere_point.gdshader), doré pour les objets pas encore vus.
const SHADER_HALO := preload("res://scripts/jeu/repere_point.gdshader")
const COULEUR_HALO := Color(1.0, 0.84, 0.4, 0.85)
## Étoiles par scintillement autour d'un objet.
const ETOILES_PAR_OBJET := 3
const TEXTURE_ETOILE := preload("res://assets/kenney/particle-pack/star_06.png")
const TEXTURE_COCHE := preload("res://assets/kenney/ui-pack/icon_checkmark.png")
const SHADER_SCINTILLEMENT := preload("res://scripts/jeu/scintillement.gdshader")
## Taille d'un tableau (image et cadre compris), en mètres, au plus.
const TABLEAU_MAX := Vector2(0.86, 0.68)
const CADRE := 0.06
const PASSE_PARTOUT := 0.035

var numero := 0
var liste: Dictionary = {}
var interieur: Interieur
## Une entrée par cachette utilisée : { cachette (0 à 11), nom, position (base de l'objet), centre,
## elements: [indices dans liste.items], objet (identifiant Food Kit), zone: Area3D, coche: Sprite3D }.
var cachettes: Array[Dictionary] = []
## Objet de chaque élément (indice dans liste.items -> identifiant Food Kit).
var objets: Array[String] = []
## Les tableaux : { element (indice), titre, chemin (image), place (indice d'emplacement),
## position, texture, zone }.
var tableaux: Array[Dictionary] = []
## Éléments vus pendant cette visite (indice -> vrai), comme AppState.faits de l'app web.
var vus := {}
## Vrai quand les étoiles de fin ont été données (une seule fois par visite).
var fini := false

var _scintillement: MultiMeshInstance3D
## Un halo par objet, visible à travers les meubles et la joueuse tant qu'il n'est pas vu.
var _halos: MultiMeshInstance3D
## Cachettes qui scintillent encore (le serveur de rendu sans écran des tests ne rend pas les données).
var _allumees := {}


## Prépare la visite de la maison `n` (liste lue par l'autoload Listes) dans `piece`.
static func creer(piece: Interieur, n: int, l: Dictionary, tableaux_demo := false) -> Decouvrir:
	var d := Decouvrir.new()
	d.name = "Decouvrir"
	d.numero = n
	d.liste = l
	d.interieur = piece
	d._construire(tableaux_demo)
	return d


func total() -> int:
	return liste.get("items", []).size()


func nombre_vus() -> int:
	return vus.size()


func tout_vu() -> bool:
	return total() > 0 and vus.size() >= total()


# --- Construction ------------------------------------------------------------------

func _construire(tableaux_demo: bool) -> void:
	var items: Array = liste.get("items", [])
	var elements: Array = liste.get("elements", [])
	var ids: Array = []
	for e: Dictionary in elements:
		ids.append(int(e["id"]))
	var par_id := Sauvegarde.objets_de(numero, ids, ObjetsATrouver.catalogue())
	objets.clear()
	for e: Dictionary in elements:
		objets.append(par_id[int(e["id"])])
	# Les cachettes utilisées. Une seule pièce est construite pour l'instant : les éléments rangés
	# dans la 2e pièce (cachettes 12 à 23) partagent la cachette de même rang de la 1re.
	var par_cachette := {}
	for i in items.size():
		var c := int(elements[i]["cachette"]) % Reglages.CACHETTES_PAR_PIECE if i < elements.size() else i % Reglages.CACHETTES_PAR_PIECE
		if c >= interieur.cachettes.size():
			continue
		if not par_cachette.has(c):
			par_cachette[c] = []
		par_cachette[c].append(i)
	var numeros := par_cachette.keys()
	numeros.sort()
	for c: int in numeros:
		var info: Dictionary = interieur.cachettes[c]
		var premier: int = par_cachette[c][0]
		var objet := objets[premier]
		var position_base: Vector3 = info["position"]
		var hauteur := ObjetsATrouver.hauteur(objet)
		cachettes.append({"cachette": c, "nom": info["nom"], "position": position_base,
				"centre": position_base + Vector3(0, hauteur * 0.5, 0), "hauteur": hauteur,
				"elements": par_cachette[c], "objet": objet})
	_construire_objets()
	_construire_scintillement()
	_construire_halos()
	_construire_tableaux(tableaux_demo)


func _construire_objets() -> void:
	var a := Assembleur.new()
	var matiere := ObjetsATrouver.matiere()
	if matiere:
		a.garder_matiere(matiere.resource_name, matiere)
	for k in cachettes.size():
		var c := cachettes[k]
		# Un petit angle propre à la cachette : les objets ne sont pas tous alignés.
		var angle := float((c["cachette"] * 37) % 360) * PI / 180.0
		a.ajouter_modele(ObjetsATrouver.chemin(c["objet"]), ObjetsATrouver.transformation(c["objet"], c["position"], angle))
		var zone := Area3D.new()
		zone.name = "Objet%d" % k
		zone.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
		zone.collision_mask = 0
		zone.monitoring = false
		zone.monitorable = false
		zone.set_meta("cachette", k)
		var forme := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.3
		forme.shape = sphere
		zone.add_child(forme)
		zone.position = c["centre"]
		add_child(zone)
		c["zone"] = zone
		var coche := Sprite3D.new()
		coche.name = "Coche%d" % k
		coche.texture = TEXTURE_COCHE
		coche.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		coche.pixel_size = 0.16 / TEXTURE_COCHE.get_width()
		coche.shaded = false
		coche.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		coche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coche.position = c["position"] + Vector3(0, c["hauteur"] + 0.14, 0)
		coche.visible = false
		add_child(coche)
		c["coche"] = coche
	var mi := a.instance("Objets")
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _construire_scintillement() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER_SCINTILLEMENT
	matiere.set_shader_parameter("etoile", TEXTURE_ETOILE)
	quad.material = matiere
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = cachettes.size() * ETOILES_PAR_OBJET
	var alea := RandomNumberGenerator.new()
	alea.seed = 4242 + numero
	for k in cachettes.size():
		_allumees[k] = true
		var c := cachettes[k]
		var r := maxf(0.16, float(c["hauteur"]) * 0.6)
		for e in ETOILES_PAR_OBJET:
			var angle := TAU * (e + alea.randf() * 0.5) / ETOILES_PAR_OBJET
			var p: Vector3 = c["centre"] + Vector3(cos(angle) * r, (alea.randf() - 0.3) * r, sin(angle) * r)
			mm.set_instance_transform(k * ETOILES_PAR_OBJET + e, Transform3D(Basis(), p))
			mm.set_instance_custom_data(k * ETOILES_PAR_OBJET + e,
					Color(alea.randf(), 0.26 + alea.randf() * 0.08, 0.9 + alea.randf() * 0.6, 0.0))
	_scintillement = MultiMeshInstance3D.new()
	_scintillement.name = "Scintillement"
	_scintillement.multimesh = mm
	_scintillement.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_scintillement)


func _construire_halos() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER_HALO
	matiere.set_shader_parameter("taille_ecran", 0.04)
	matiere.render_priority = 10
	quad.material = matiere
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = cachettes.size()
	for k in cachettes.size():
		mm.set_instance_transform(k, Transform3D(Basis(), cachettes[k]["centre"] + Vector3(0, float(cachettes[k]["hauteur"]) * 0.5 + 0.12, 0)))
		mm.set_instance_color(k, COULEUR_HALO)
	_halos = MultiMeshInstance3D.new()
	_halos.name = "Halos"
	_halos.multimesh = mm
	_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halos)


## Le halo de la cachette `k` est-il allumé (objet pas encore vu) ?
func halo_allume(k: int) -> bool:
	return _allumees.has(k)


## Les cibles à toucher, pour la sélection en espace écran (principal.gd) :
## [{ "type": "cachette" ou "tableau", "indice", "position" (repère de la pièce) }].
func cibles() -> Array:
	var resultat: Array = []
	for k in cachettes.size():
		resultat.append({"type": "cachette", "indice": k, "position": cachettes[k]["centre"]})
	for k in tableaux.size():
		resultat.append({"type": "tableau", "indice": k, "position": tableaux[k]["position"]})
	return resultat


## Vrai si l'objet de la cachette `k` scintille encore (taille de ses étoiles > 0).
func scintille(k: int) -> bool:
	return _allumees.has(k)


func _eteindre(k: int) -> void:
	_allumees.erase(k)
	_halos.multimesh.set_instance_color(k, Color(COULEUR_HALO, 0.0))
	var mm := _scintillement.multimesh
	for e in ETOILES_PAR_OBJET:
		var d := mm.get_instance_custom_data(k * ETOILES_PAR_OBJET + e)
		d.g = 0.0
		mm.set_instance_custom_data(k * ETOILES_PAR_OBJET + e, d)


# --- Tableaux (idée de Damien, PLAN §8 bis) --------------------------------------------

## Chaque image d'une leçon devient un tableau, sur la place libre la plus proche de la cachette de
## sa leçon, dans l'ordre du texte. `demo` : toutes les places reçoivent la première image (mesure
## du budget et captures).
func _construire_tableaux(demo: bool) -> void:
	var places := interieur.emplacements_tableaux
	if places.is_empty():
		return
	var items: Array = liste.get("items", [])
	var images: Dictionary = liste.get("images", {})
	var a_accrocher: Array = []
	for i in items.size():
		var it: Dictionary = items[i]
		if it.get("kind") == "lecon" and it.get("image") != null and images.has(int(it["image"])):
			a_accrocher.append(i)
	if demo and not a_accrocher.is_empty():
		while a_accrocher.size() < places.size():
			a_accrocher.append(a_accrocher[0])
	var prises := {}
	var cadres := Assembleur.new()
	for i: int in a_accrocher:
		if prises.size() >= places.size():
			push_warning("Maison %d : plus d'images que de places pour les tableaux (%d)." % [numero, places.size()])
			break
		var pres_de := _position_element(i)
		var meilleure := -1
		for p in places.size():
			if prises.has(p):
				continue
			if meilleure < 0 or (places[p]["position"] as Vector3).distance_to(pres_de) < (places[meilleure]["position"] as Vector3).distance_to(pres_de):
				meilleure = p
		prises[meilleure] = true
		var it: Dictionary = items[i]
		var chemin: String = images[int(it["image"])]
		var texture := _texture_tableau(chemin)
		if texture == null:
			continue
		var t := {"element": i, "titre": str(it.get("titre", "")), "chemin": chemin, "place": meilleure,
				"position": places[meilleure]["position"], "texture": texture}
		_accrocher(t, places[meilleure], cadres)
		tableaux.append(t)
	var mi := cadres.instance("Cadres")
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Où est rangé l'élément `i` (position de son objet), pour placer son tableau tout près.
func _position_element(i: int) -> Vector3:
	for c in cachettes:
		if c["elements"].has(i):
			return c["centre"]
	return Vector3.ZERO


## Texture de l'image pour le mur : 1024 px au plus (PLAN §7), avec mipmaps.
func _texture_tableau(chemin: String) -> Texture2D:
	var texture := Listes.charger_image(chemin)
	if texture == null:
		push_warning("Tableau : image illisible (%s)" % chemin)
		return null
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var plus_grand := maxi(image.get_width(), image.get_height())
	if plus_grand > 1024:
		image.resize(maxi(1, image.get_width() * 1024 / plus_grand), maxi(1, image.get_height() * 1024 / plus_grand), Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _accrocher(t: Dictionary, place: Dictionary, cadres: Assembleur) -> void:
	var base: Basis = place["base"]
	var centre: Vector3 = place["position"]
	var texture: Texture2D = t["texture"]
	var rapport := float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
	var interieur_max := TABLEAU_MAX - Vector2.ONE * 2.0 * (CADRE + PASSE_PARTOUT)
	var taille_image := Vector2(interieur_max.x, interieur_max.x / rapport)
	if taille_image.y > interieur_max.y:
		taille_image = Vector2(interieur_max.y * rapport, interieur_max.y)
	var demi_passe := taille_image * 0.5 + Vector2.ONE * PASSE_PARTOUT
	var demi_cadre := demi_passe + Vector2.ONE * CADRE
	var bois := Color(0.86, 0.66, 0.5)
	# Cadre, puis passe-partout crème : des faces simples tournées vers la pièce (comme les murs,
	# invisibles de dehors quand la caméra passe derrière le mur).
	_rectangle(cadres, base, centre, demi_cadre, 0.012, bois)
	_rectangle(cadres, base, centre + base * Vector3(0, demi_cadre.y - CADRE * 0.5, 0), Vector2(demi_cadre.x, CADRE * 0.5), 0.02, bois.lightened(0.18))
	_rectangle(cadres, base, centre, demi_passe, 0.018, Color(1.0, 0.97, 0.9))
	var image := MeshInstance3D.new()
	image.name = "Tableau%d" % tableaux.size()
	var quad := QuadMesh.new()
	quad.size = taille_image
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = texture
	matiere.roughness = 1.0
	matiere.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = matiere
	image.mesh = quad
	image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	image.transform = Transform3D(base, centre + base * Vector3(0, 0, 0.024))
	add_child(image)
	var zone := Area3D.new()
	zone.name = "ZoneTableau%d" % tableaux.size()
	zone.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	zone.collision_mask = 0
	zone.monitoring = false
	zone.monitorable = false
	zone.set_meta("tableau", tableaux.size())
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(demi_cadre.x * 2.0, demi_cadre.y * 2.0, 0.12)
	forme.shape = boite
	zone.add_child(forme)
	zone.transform = Transform3D(base, centre + base * Vector3(0, 0, 0.06))
	add_child(zone)
	t["zone"] = zone
	t["taille"] = demi_cadre * 2.0


func _rectangle(a: Assembleur, base: Basis, centre: Vector3, demi: Vector2, decollement: float, couleur: Color) -> void:
	a.ajouter_quad(centre + base * Vector3(-demi.x, -demi.y, decollement), centre + base * Vector3(demi.x, -demi.y, decollement),
			centre + base * Vector3(demi.x, demi.y, decollement), centre + base * Vector3(-demi.x, demi.y, decollement), couleur)


# --- Ce qui est proche, ce qu'on regarde ---------------------------------------------------

## L'objet à regarder le plus proche de `p` (à plat), à moins de `portee` :
## { "type": "cachette", "indice", "distance" }, ou {} s'il n'y a rien.
## `devant` (direction du regard de la joueuse, facultatif) : à distance presque égale, l'objet
## qui est devant elle passe avant celui qui est derrière.
func cible_proche(p: Vector3, portee := PORTEE, devant := Vector3.ZERO) -> Dictionary:
	var meilleure := {}
	var meilleur_score := INF
	for k in cachettes.size():
		var cible: Vector3 = cachettes[k]["centre"]
		var d := _a_plat(p, cible)
		if d >= portee:
			continue
		var score := d
		if devant != Vector3.ZERO and d > 0.01:
			var vers := Vector2(cible.x - p.x, cible.z - p.z).normalized()
			score = d * (1.25 - 0.5 * maxf(0.0, vers.dot(Vector2(devant.x, devant.z).normalized())))
		if score < meilleur_score:
			meilleur_score = score
			meilleure = {"type": "cachette", "indice": k, "distance": d}
	return meilleure


## Le tableau le plus proche de `p` (à plat), à moins de `portee` : son indice, ou -1.
## Il a son propre bouton : un tableau est souvent au-dessus d'un meuble qui porte un objet.
func tableau_proche(p: Vector3, portee := PORTEE) -> int:
	var meilleur := -1
	var distance := portee
	for k in tableaux.size():
		var d := _a_plat(p, tableaux[k]["position"])
		if d < distance:
			distance = d
			meilleur = k
	return meilleur


static func _a_plat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


## L'élément à montrer quand on touche la cachette `k` : le premier pas encore vu, sinon le premier
## (comme renderPieceSession() de l'app web quand plusieurs éléments partagent un objet).
func element_a_montrer(k: int) -> int:
	var elements: Array = cachettes[k]["elements"]
	for i: int in elements:
		if not vus.has(i):
			return i
	return elements[0]


## L'élément `i` vient d'être montré. Renvoie { "premiere_fois": l'objet va dans le sac,
## "objet" }. Met à jour la coche, le scintillement et le compteur.
func marquer_vu(i: int) -> Dictionary:
	vus[i] = true
	var id := int(liste["elements"][i]["id"])
	var premiere_fois := Sauvegarde.marquer_vu(numero, id)
	if premiere_fois:
		Sauvegarde.ajouter_au_sac(objets[i])
	for k in cachettes.size():
		var tous := true
		for e: int in cachettes[k]["elements"]:
			tous = tous and vus.has(e)
		if tous:
			(cachettes[k]["coche"] as Sprite3D).visible = true
			_eteindre(k)
	compteur_change.emit(vus.size(), total())
	return {"premiere_fois": premiere_fois, "objet": objets[i]}


## À appeler après la fermeture d'une carte : si tout vient d'être vu, donne les étoiles (une seule
## fois par visite, ECONOMIE.etoilesApprentissage) et renvoie leur nombre ; sinon 0.
func terminer_si_tout_vu() -> int:
	if fini or not tout_vu():
		return 0
	fini = true
	Sauvegarde.ajouter_etoiles(Reglages.ETOILES_APPRENTISSAGE)
	Sauvegarde.decouverte_finie(numero)
	return Reglages.ETOILES_APPRENTISSAGE
