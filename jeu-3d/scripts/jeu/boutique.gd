class_name Boutique
extends Node3D
## Les magasins du village (lot 8 de la feuille de route 2, demande de l'enfant : « magasins »). Tout est
## gratuit (décision de Damien) : on y va pour choisir, comme une sortie. Aucun prix, aucune étoile.
##
## Un magasin est une maison du village (MaisonExterieure avec `magasin`) dont l'intérieur
## (donnees/maisons/maison_N.cfg) a une section [magasin] ; ce nœud, enfant de l'Interieur, y ajoute ce
## qui est à choisir, la vendeuse (Vendeuse) et, pour les habits, le miroir (MiroirMagique).
##
## - « habits » (Boutique d'habits) : des mannequins sur des socles portent les tenues complètes de la
##   garde-robe. Près d'un mannequin, le gros bouton propose « Essayer » : sa tenue passe tout de suite
##   sur elle (coiffure, accessoires et maquillage gardés), elle tourne sur elle-même et la caméra passe
##   devant elle. Puis « Garder » (près du mannequin ou du miroir) la garde pour de bon (Sauvegarde,
##   comme l'atelier) ; « Remettre ma tenue » ou sortir du magasin sans garder remet la tenue gardée.
##   Les mannequins sont le personnage du jeu habillé, une tête d'œuf lisse sur un cou, cuit une fois en
##   maillages fixes (MeshInstance3D.bake_mesh_from_current_skeleton_pose(), gardés pour les visites
##   suivantes) : aucun squelette ne tourne pour eux.
## - « meubles » (Magasin de meubles) : chaque meuble et chaque gourmandise de Décorer
##   (MaMaison.toutes_les_cles()) est exposé en vrai : les grands meubles sur des estrades, les petits
##   sur une table d'étalage, les gourmandises sur des gradins. Près de l'un d'eux, « Prendre » en
##   ajoute un exemplaire à Ma maison (Sauvegarde.prendre_au_magasin()), jusqu'à
##   Reglages.MAGASIN_MAX_PAR_OBJET par objet, avec « C'est dans ta maison ! ».
##   Lot « Sac à dos, valise, cuisine et salle de bain » : une annexe (cuisine, salle de bain, chambre),
##   et le sac à dos et la valise sur des estrades (« bagage:id ») : « Prendre » les met sur elle
##   (Bagages.porter() ; ils sont gratuits, un seul de chaque).
##
## Le nom de l'article le plus proche flotte au-dessus de lui. Toucher un article à l'écran fait comme
## le gros bouton (principal.cible_au_toucher()).
## Budget (PLAN §7) : le décor du magasin (socles, estrades, portants, étals, gradins) et les articles
## des meubles sont fusionnés (Assembleur : un appel de dessin pour tout ce qui est en couleurs de
## sommets) ; un mannequin fait 4 ou 5 appels ; la vendeuse est le seul personnage animé.

signal essai_change(id: String)

## Distance (m, au sol) au bord d'un article en dessous de laquelle le bouton le propose.
const PORTEE := 1.0
## Le point visé est un peu devant elle (m) : l'article qu'elle regarde passe avant celui d'à côté.
const DEVANT := 0.45
## Distance (m) au miroir en dessous de laquelle « Garder » est proposé pendant un essai.
const PORTEE_MIROIR := 1.6
## Taille d'un article (m) : la plus grande dimension au sol d'un meuble d'estrade (par défaut), d'un
## petit meuble d'étalage, d'une gourmandise. Agrandi au plus de ECHELLE_MAX (comme les maisons).
const PLACE_ESTRADE := 1.1
const PLACE_ETAL := 0.3
const PLACE_GOURMANDISE := 0.24
const ECHELLE_MAX := 1.7
## Hauteur des estrades, du dessus des étals, et des trois marches des gradins (m).
const HAUT_ESTRADE := 0.07
const HAUT_ETAL := 0.55
const MARCHES := [0.32, 0.56, 0.8]
const PROFONDEUR_MARCHE := 0.26
## Mannequins : hauteur du socle (m), rayon, et matière lisse de la tête et des bras.
const HAUT_SOCLE := 0.1
const RAYON_SOCLE := 0.32
const PLATRE := Color(0.98, 0.95, 0.92)
## Largeur de la tête d'un mannequin, en part de la largeur de la tête du personnage.
const TETE_MANNEQUIN := 0.52
## Durée (s) du petit message (« C'est dans ta maison ! »).
const DUREE_MESSAGE := 2.4
const COULEURS_ESTRADES := [Color(1.0, 0.86, 0.9), Color(0.86, 0.84, 1.0), Color(0.82, 0.95, 0.88), Color(1.0, 0.93, 0.78)]
const BOIS := Color(0.95, 0.8, 0.62)
const BOIS_FONCE := Color(0.82, 0.62, 0.48)

## Les mannequins cuits, gardés d'une visite à l'autre : id de tenue -> [[ArrayMesh, Transform3D, [Material]]].
static var _mannequins := {}
static var _platre: StandardMaterial3D
static var _oeuf: SphereMesh
static var _cou: CylinderMesh

var interieur: Interieur
## « habits » ou « meubles ».
var genre := ""
## Les articles : [{ cle (« tenue:id » ou une clé de Décorer), nom, position (centre du sol, repère de
## la maison), rayon (m), haut (m, pour l'étiquette et le toucher) }].
var articles: Array[Dictionary] = []
var miroir: MiroirMagique
var vendeuse: Vendeuse
## La joueuse et son modèle (pour essayer) ; donnés par la scène principale.
var joueuse: Node3D
var modele: ModelePersonnage
## La tenue essayée et pas encore gardée (id de tenue), ou "".
var essai := ""
## Les phrases de la vendeuse : bonjour, après « Garder » ou « Prendre », et quand c'est plein.
var phrases := {}
## Le dernier message montré (tests).
var dernier_message := ""

var _cfg := ConfigFile.new()
var _collisions: StaticBody3D
var _decor := Assembleur.new()
var _etiquette: Label3D
var _message: Label
var _temps_message := 0.0
var _article_montre := -1


## Le magasin de l'intérieur `i`, ou null si sa maison n'est pas un magasin (pas de section [magasin]).
## Les mannequins ne sont habillés qu'avec preparer() (il faut attendre deux images la première fois).
static func creer(i: Interieur) -> Boutique:
	var cfg := ConfigFile.new()
	if cfg.load(Interieur.chemin_config(i.numero)) != OK or not cfg.has_section("magasin"):
		return null
	var m := Boutique.new()
	m.name = "Magasin"
	m.interieur = i
	m._cfg = cfg
	m.genre = str(cfg.get_value("magasin", "genre", "meubles"))
	m.phrases = cfg.get_value("magasin", "phrases", {})
	m._construire()
	return m


static func est_magasin(numero: int) -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(Interieur.chemin_config(numero)) == OK and cfg.has_section("magasin")


func _construire() -> void:
	_collisions = StaticBody3D.new()
	_collisions.name = "Collisions"
	add_child(_collisions)
	if genre == "habits":
		_construire_habits()
	else:
		_construire_meubles()
	for p: Dictionary in _cfg.get_value("magasin", "portants", []):
		_portant(p)
	for p: Dictionary in _cfg.get_value("magasin", "piles", []):
		_piles(p)
	_construire_vendeuse()
	var mi := _decor.instance("Decor")
	if mi:
		add_child(mi)
	_construire_interface()


# --- Boutique d'habits -------------------------------------------------------------------

func _construire_habits() -> void:
	for d: Dictionary in _cfg.get_value("magasin", "mannequins", []):
		var id := str(d.get("tenue", ""))
		var e := GardeRobe.element("tenue", id)
		if e.is_empty():
			push_error("Magasin : tenue inconnue « %s »." % id)
			continue
		var p2: Vector2 = d.get("position", Vector2.ZERO)
		var angle := deg_to_rad(float(d.get("rotation", 0.0)))
		var p := Vector3(p2.x, 0.0, p2.y)
		var socle := CylinderMesh.new()
		socle.top_radius = RAYON_SOCLE
		socle.bottom_radius = RAYON_SOCLE + 0.03
		socle.height = HAUT_SOCLE
		socle.radial_segments = 24
		socle.rings = 1
		var couleur: Color = COULEURS_ESTRADES[articles.size() % COULEURS_ESTRADES.size()]
		_decor.ajouter_forme(socle, Transform3D(Basis(), p + Vector3(0, HAUT_SOCLE * 0.5, 0)), couleur)
		var lisere := CylinderMesh.new()
		lisere.top_radius = RAYON_SOCLE + 0.035
		lisere.bottom_radius = RAYON_SOCLE + 0.035
		lisere.height = 0.025
		lisere.radial_segments = 24
		lisere.rings = 1
		_decor.ajouter_forme(lisere, Transform3D(Basis(), p + Vector3(0, HAUT_SOCLE - 0.01, 0)), Color(1, 1, 1))
		var support := Node3D.new()
		support.name = "Mannequin_" + id
		support.position = p + Vector3(0, HAUT_SOCLE, 0)
		support.rotation.y = angle
		support.set_meta("tenue", id)
		add_child(support)
		articles.append({"cle": "tenue:" + id, "nom": str(e.get("nom", id)), "position": p, "rayon": RAYON_SOCLE,
				"haut": 1.18, "noeud": support})
		_cylindre(p, RAYON_SOCLE + 0.02, 1.2)
	if _cfg.has_section_key("magasin", "miroir"):
		var d: Dictionary = _cfg.get_value("magasin", "miroir")
		var p2: Vector2 = d.get("position", Vector2.ZERO)
		miroir = MiroirMagique.creer(d.get("cadre", Color(1.0, 0.78, 0.86)))
		miroir.position = Vector3(p2.x, 0, p2.y)
		miroir.rotation.y = deg_to_rad(float(d.get("rotation", 0.0)))
		add_child(miroir)
		var forme := BoxShape3D.new()
		forme.size = Vector3(0.95, 1.9, 0.4)
		var noeud := CollisionShape3D.new()
		noeud.shape = forme
		noeud.position = miroir.position + Vector3(0, 0.95, 0)
		noeud.rotation.y = miroir.rotation.y
		_collisions.add_child(noeud)
		interieur.obstacles.append({"type": "boite", "centre": p2, "demi": Vector2(0.48, 0.2), "angle": miroir.rotation.y})


## Habille les mannequins (la première fois, chaque tenue est cuite : deux images d'attente).
func preparer() -> void:
	var a_cuire: Array[String] = []
	for a in articles:
		var id := str(a["cle"]).trim_prefix("tenue:")
		if a.has("noeud") and not _mannequins.has(id) and not a_cuire.has(id):
			a_cuire.append(id)
	if not a_cuire.is_empty():
		await _cuire(a_cuire)
	for a in articles:
		if a.has("noeud") and is_instance_valid(a["noeud"]):
			_habiller(a["noeud"], str(a["cle"]).trim_prefix("tenue:"))


## Vrai quand chaque mannequin porte sa tenue.
func est_pret() -> bool:
	for a in articles:
		if a.has("noeud") and is_instance_valid(a["noeud"]) and (a["noeud"] as Node3D).get_child_count() == 0:
			return false
	return true


func _cuire(ids: Array[String]) -> void:
	var atelier := Node3D.new()
	atelier.name = "CuissonMannequins"
	atelier.visible = false
	add_child(atelier)
	var personnages: Array[PersonnageQuaternius] = []
	for id in ids:
		var p := PersonnageQuaternius.new()
		if not p.assembler():
			p.free()
			_mannequins[id] = []
			continue
		atelier.add_child(p)
		GardeRobe.appliquer(p, GardeRobe.avec_tenue_complete(GardeRobe.tenue_defaut(), id))
		p.set_meta("tenue", id)
		personnages.append(p)
	# L'animation de repos et la forme chibi (modificateur) s'appliquent à l'image suivante.
	for p in personnages:
		p.lecteur.seek(0.6, true)
	await get_tree().process_frame
	await get_tree().process_frame
	for p in personnages:
		var morceaux: Array = []
		var platre := [p.materiau("peau"), p.materiau("mains")]
		for n in p.squelette.get_children():
			var mi := n as MeshInstance3D
			if mi == null or not mi.visible or mi.mesh == null or mi.name in ["Cheveux", "Accessoires"]:
				continue
			# Sans rendu (tests sans écran), la peau n'est pas liée au squelette : la forme de repos.
			var cuit: Mesh = mi.mesh
			if mi.get_skin_reference() != null and mi.get_skin_reference().get_skeleton().is_valid():
				cuit = ArrayMesh.new()
				mi.bake_mesh_from_current_skeleton_pose(cuit)
			var place := atelier.global_transform.affine_inverse() * mi.global_transform
			if mi.name == "Tete":
				# Pas la grosse tête chibi : une tête de mannequin, un œuf lisse plus petit sur un cou.
				morceaux.append_array(tete_mannequin(place * cuit.get_aabb()))
				continue
			var matieres: Array = []
			for s in cuit.get_surface_count():
				var m := mi.get_active_material(s)
				# La tête lisse, les bras et les jambes : une matière de mannequin, sans visage.
				matieres.append(matiere_platre() if (m in platre or mi.name == "Tete") else m)
			# La place du morceau par rapport aux pieds du mannequin (échelle du personnage comprise).
			morceaux.append([cuit, place, matieres])
		_mannequins[str(p.get_meta("tenue"))] = morceaux
	remove_child(atelier)
	atelier.free()


## La tête d'un mannequin, à la place de la tête du personnage (`boite` : sa boîte, repère des pieds) :
## un œuf de plâtre lisse, plus petit, posé sur un cou, sans visage ni cheveux. Deux morceaux
## [maillage, place, [matière]] ; les maillages sont partagés par tous les mannequins.
static func tete_mannequin(boite: AABB) -> Array:
	if _oeuf == null:
		_oeuf = SphereMesh.new()
		_oeuf.radius = 0.5
		_oeuf.height = 1.0
		_oeuf.radial_segments = 20
		_oeuf.rings = 10
		_cou = CylinderMesh.new()
		_cou.top_radius = 0.5
		_cou.bottom_radius = 0.58
		_cou.height = 1.0
		_cou.radial_segments = 12
		_cou.rings = 1
		_cou.cap_top = false
	var largeur := minf(boite.size.x, boite.size.z) * TETE_MANNEQUIN
	var haut := largeur * 1.25
	var centre := boite.get_center()
	var bas := boite.position.y
	var cou_haut := largeur * 0.3
	var cou := Transform3D(Basis().scaled(Vector3(largeur * 0.36, cou_haut, largeur * 0.36)),
			Vector3(centre.x, bas + cou_haut * 0.5 - 0.02, centre.z))
	# L'œuf, un peu penché vers l'arrière comme une tête de vitrine.
	var oeuf := Transform3D(Basis(Vector3.RIGHT, -0.12).scaled(Vector3(largeur, haut, largeur * 1.05)),
			Vector3(centre.x, bas + cou_haut + haut * 0.5 - 0.03, centre.z))
	return [[_cou, cou, [matiere_platre()]], [_oeuf, oeuf, [matiere_platre()]]]


func _son(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)


static func matiere_platre() -> StandardMaterial3D:
	if _platre == null:
		_platre = StandardMaterial3D.new()
		_platre.albedo_color = PLATRE
		_platre.roughness = 0.45
	return _platre


func _habiller(support: Node3D, id: String) -> void:
	for enfant in support.get_children():
		support.remove_child(enfant)
		enfant.free()
	for m: Array in _mannequins.get(id, []):
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.transform = m[1]
		var matieres: Array = m[2]
		for s in matieres.size():
			mi.set_surface_override_material(s, matieres[s])
		support.add_child(mi)


## Les tenues des mannequins (identifiants), dans l'ordre du fichier.
func tenues() -> PackedStringArray:
	var r := PackedStringArray()
	for a in articles:
		if str(a["cle"]).begins_with("tenue:"):
			r.append(str(a["cle"]).trim_prefix("tenue:"))
	return r


## « Essayer » : la tenue `id` passe sur elle tout de suite, sans être gardée.
func essayer(id: String) -> bool:
	if modele == null or GardeRobe.element("tenue", id).is_empty():
		return false
	essai = id
	modele.essayer_tenue(tenue_essayee())
	_son("bouton")
	# Elle tourne sur elle-même, pour qu'on voie la tenue.
	if joueuse:
		var t := create_tween()
		t.tween_property(joueuse, "rotation:y", joueuse.rotation.y + TAU, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	essai_change.emit(essai)
	return true


## La tenue essayée : la tenue gardée avec les pièces, couleurs et motifs du mannequin.
func tenue_essayee() -> Dictionary:
	return GardeRobe.avec_tenue_complete(GardeRobe.tenue_portee(), essai) if essai != "" else GardeRobe.tenue_portee()


## « Garder » : la tenue essayée devient la sienne, partout (Sauvegarde, comme l'atelier).
func garder() -> bool:
	if essai == "":
		return false
	var t := tenue_essayee()
	essai = ""
	Sauvegarde.garder_tenue(t)
	_son("juste")
	montrer_message("Tu la gardes ! Elle est à toi.")
	if vendeuse:
		vendeuse.parler(str(phrases.get("garder", "Elle te va très bien !")))
	essai_change.emit(essai)
	return true


## « Remettre ma tenue » (ou sortir sans garder) : la tenue gardée revient.
func remettre() -> void:
	if essai == "":
		return
	essai = ""
	if modele:
		modele.remettre_tenue_gardee()
	essai_change.emit(essai)


# --- Magasin de meubles -------------------------------------------------------------------

func _construire_meubles() -> void:
	var palette := Interieur.PALETTE_MEUBLES.duplicate()
	palette["carpet"] = _cfg.get_value("rez", "accent", Color(1.0, 0.7, 0.78))
	palette["carpetBlue"] = _cfg.get_value("rez", "accent2", Color(0.7, 0.82, 1.0))
	palette["carpetDarker"] = (palette["carpet"] as Color).darkened(0.15)
	var objets := Assembleur.new()
	objets.couleurs = palette
	var image := ObjetsATrouver.palette()
	if image == null:
		var matiere := ObjetsATrouver.matiere()
		if matiere:
			objets.garder_matiere(matiere.resource_name, matiere)
	for d: Dictionary in _cfg.get_value("magasin", "estrades", []):
		var p2: Vector2 = d.get("position", Vector2.ZERO)
		var p := Vector3(p2.x, 0.0, p2.y)
		var cle := str(d.get("cle", ""))
		var place := float(d.get("place", PLACE_ESTRADE))
		var couleur: Color = COULEURS_ESTRADES[articles.size() % COULEURS_ESTRADES.size()]
		if cle.begins_with("bagage:"):
			_estrade_bagage(cle, p, deg_to_rad(float(d.get("rotation", 0.0))), place, couleur)
			continue
		var estrade := CylinderMesh.new()
		estrade.top_radius = place * 0.62
		estrade.bottom_radius = place * 0.62 + 0.03
		estrade.height = HAUT_ESTRADE
		estrade.radial_segments = 28
		estrade.rings = 1
		_decor.ajouter_forme(estrade, Transform3D(Basis(), p + Vector3(0, HAUT_ESTRADE * 0.5, 0)), couleur)
		var t := _poser_article(objets, cle, p + Vector3(0, HAUT_ESTRADE, 0), deg_to_rad(float(d.get("rotation", 0.0))), place, image)
		var boite := t * Assembleur.boite_modele(MaMaison.chemin_modele(cle))
		articles.append({"cle": cle, "nom": MaMaison.nom(cle), "position": p, "rayon": place * 0.62,
				"haut": maxf(boite.end.y, 0.35)})
		# Les tapis se traversent ; les autres meubles ont une boîte (on ne marche pas dedans).
		if boite.size.y > 0.12:
			_cylindre(p, place * 0.62, boite.end.y)
	for d: Dictionary in _cfg.get_value("magasin", "etals", []):
		_etal(objets, d, image)
	if _cfg.has_section_key("magasin", "gradins"):
		_gradins(objets, _cfg.get_value("magasin", "gradins"), image)
	var mi := objets.instance("Articles")
	if mi:
		add_child(mi)


## Un bagage (« bagage:sac_a_dos », « bagage:valise ») sur son estrade : son modèle fait par code
## (ModelesBagages), agrandi pour tenir dans `place` m.
func _estrade_bagage(cle: String, p: Vector3, angle: float, place: float, couleur: Color) -> void:
	var id := cle.trim_prefix("bagage:")
	var estrade := CylinderMesh.new()
	estrade.top_radius = place * 0.62
	estrade.bottom_radius = place * 0.62 + 0.03
	estrade.height = HAUT_ESTRADE
	estrade.radial_segments = 28
	estrade.rings = 1
	_decor.ajouter_forme(estrade, Transform3D(Basis(), p + Vector3(0, HAUT_ESTRADE * 0.5, 0)), couleur)
	var mesh := ModelesBagages.valise(false) if id == Bagages.VALISE else ModelesBagages.sac_a_dos(0.0)
	var mi := ModelesBagages.instance(mesh, "Bagage_" + id)
	var boite := mesh.get_aabb()
	var echelle := minf(2.2, place / maxf(maxf(boite.size.x, boite.size.z), 0.01))
	var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle)
	mi.transform = Transform3D(base, p + Vector3(0, HAUT_ESTRADE, 0) - base * Vector3(boite.get_center().x, boite.position.y, boite.get_center().z))
	add_child(mi)
	articles.append({"cle": cle, "nom": _majuscule(str(Bagages.NOMS.get(id, id))), "position": p, "rayon": place * 0.62,
			"haut": maxf(boite.size.y * echelle + HAUT_ESTRADE, 0.35)})
	_cylindre(p, place * 0.62, boite.size.y * echelle + HAUT_ESTRADE)


static func _majuscule(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


## Pose l'article `cle` (centre de sa base en `p`), tourné de `angle`, tenant dans `place` m au sol.
## Renvoie sa transformation (repère du magasin).
func _poser_article(a: Assembleur, cle: String, p: Vector3, angle: float, place: float, image: Image) -> Transform3D:
	var chemin := MaMaison.chemin_modele(cle)
	var boite := Assembleur.boite_modele(chemin)
	var echelle := minf(ECHELLE_MAX, place / maxf(maxf(boite.size.x, boite.size.z), 0.01))
	var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle)
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	var t := Transform3D(base, p - base * centre_bas)
	a.ajouter_modele(chemin, t, Color.WHITE, image if MaMaison.est_food(cle) else null)
	return t


## Une table d'étalage (bois) de `debut` à `fin` (x, z), les petits objets `cles` alignés dessus.
func _etal(objets: Assembleur, d: Dictionary, image: Image) -> void:
	var debut: Vector2 = d.get("debut", Vector2.ZERO)
	var fin: Vector2 = d.get("fin", Vector2(1, 0))
	var cles: Array = d.get("cles", [])
	var axe := (fin - debut).normalized()
	var longueur := debut.distance_to(fin)
	var angle := atan2(-axe.y, axe.x)
	var base := Basis(Vector3.UP, angle)
	var centre := (debut + fin) * 0.5
	var profondeur := 0.5
	var plateau := BoxMesh.new()
	plateau.size = Vector3(longueur + 0.3, 0.05, profondeur)
	_decor.ajouter_forme(plateau, Transform3D(base, Vector3(centre.x, HAUT_ETAL - 0.025, centre.y)), BOIS)
	var bandeau := BoxMesh.new()
	bandeau.size = Vector3(longueur + 0.3, 0.12, profondeur - 0.04)
	_decor.ajouter_forme(bandeau, Transform3D(base, Vector3(centre.x, HAUT_ETAL - 0.11, centre.y)), Color(1.0, 0.86, 0.9))
	var pied := BoxMesh.new()
	pied.size = Vector3(0.06, HAUT_ETAL - 0.05, 0.06)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var q := base * Vector3(sx * (longueur * 0.5 + 0.1), 0, sz * (profondeur * 0.5 - 0.06))
			_decor.ajouter_forme(pied, Transform3D(Basis(), Vector3(centre.x, (HAUT_ETAL - 0.05) * 0.5, centre.y) + q), BOIS_FONCE)
	_boite(Vector3(centre.x, 0, centre.y), Vector2(longueur + 0.3, profondeur) * 0.5, angle, HAUT_ETAL)
	var tourne := deg_to_rad(float(d.get("rotation", 0.0)))
	for k in cles.size():
		var u := (k + 0.5) / float(cles.size())
		var p2 := debut.lerp(fin, u)
		var p := Vector3(p2.x, HAUT_ETAL, p2.y)
		var cle := str(cles[k])
		var place := PLACE_GOURMANDISE if MaMaison.est_food(cle) else PLACE_ETAL
		var t := _poser_article(objets, cle, p, angle + tourne, place, image)
		var boite := t * Assembleur.boite_modele(MaMaison.chemin_modele(cle))
		articles.append({"cle": cle, "nom": MaMaison.nom(cle), "position": Vector3(p2.x, 0, p2.y), "rayon": 0.16,
				"haut": boite.end.y})


## Les gradins des gourmandises : trois marches de `debut` à `fin` (x, z) ; le devant regarde du côté
## de `devant` (1 ou -1 : à droite ou à gauche de l'axe) ; toutes les gourmandises (ou `cles`) en rangs.
func _gradins(objets: Assembleur, d: Dictionary, image: Image) -> void:
	var debut: Vector2 = d.get("debut", Vector2.ZERO)
	var fin: Vector2 = d.get("fin", Vector2(1, 0))
	var cles: Array = d.get("cles", [])
	if cles.is_empty():
		for id in ObjetsATrouver.catalogue():
			cles.append("objet:" + id)
	var axe := (fin - debut).normalized()
	var longueur := debut.distance_to(fin)
	var normale := Vector2(-axe.y, axe.x) * float(d.get("devant", 1.0))
	var angle := atan2(normale.x, normale.y)
	var base := Basis(Vector3.UP, angle)
	var centre := (debut + fin) * 0.5
	var n := MARCHES.size()
	var par_marche := ceili(cles.size() / float(n))
	var couleurs := [Color(1.0, 0.88, 0.92), Color(1.0, 0.95, 0.82), Color(0.88, 0.95, 1.0)]
	for m in n:
		# La marche la plus basse devant, la plus haute derrière.
		var recul := (m - (n - 1) * 0.5) * -PROFONDEUR_MARCHE
		var haut: float = MARCHES[m]
		var bloc := BoxMesh.new()
		bloc.size = Vector3(longueur + 0.2, haut, PROFONDEUR_MARCHE)
		var c := Vector3(centre.x, haut * 0.5, centre.y) + base * Vector3(0, 0, recul)
		_decor.ajouter_forme(bloc, Transform3D(base, c), couleurs[m % couleurs.size()])
		var rebord := BoxMesh.new()
		rebord.size = Vector3(longueur + 0.22, 0.03, 0.03)
		_decor.ajouter_forme(rebord, Transform3D(base, Vector3(c.x, haut, c.z) + base * Vector3(0, 0, PROFONDEUR_MARCHE * 0.5)), Color(1, 1, 1))
		for k in par_marche:
			var i := m * par_marche + k
			if i >= cles.size():
				break
			var u := (k + 0.5) / float(par_marche)
			var p2 := debut.lerp(fin, u)
			var p := Vector3(p2.x, haut, p2.y) + base * Vector3(0, 0, recul)
			var cle := str(cles[i])
			var t := _poser_article(objets, cle, p, angle + 0.3 * sin(i * 1.7), PLACE_GOURMANDISE, image)
			var boite := t * Assembleur.boite_modele(MaMaison.chemin_modele(cle))
			articles.append({"cle": cle, "nom": MaMaison.nom(cle), "position": Vector3(p.x, 0, p.z), "rayon": 0.12,
					"haut": boite.end.y, "devant": Vector3(normale.x, 0, normale.y)})
	var profond := PROFONDEUR_MARCHE * n
	_boite(Vector3(centre.x, 0, centre.y), Vector2(longueur + 0.2, profond) * 0.5, angle, MARCHES[n - 1])


## « Prendre » : un exemplaire de plus de `cle` pour Ma maison. Renvoie le nombre qu'elle en a
## maintenant à la maison, ou 0 quand elle en a déjà pris le plus possible (rien n'est écrit).
func prendre(cle: String) -> int:
	if not Sauvegarde.prendre_au_magasin(cle):
		montrer_message(str(phrases.get("plein", "Ta maison en a déjà plein !")))
		_son("bouton")
		return 0
	var total := nombre_a_la_maison(cle)
	_son("juste")
	montrer_message("C'est dans ta maison ! (tu en as %d)" % total)
	if vendeuse:
		vendeuse.parler(str(phrases.get("prendre", "Bon choix !")))
	return total


## Combien de `cle` elle a pour Ma maison (comme Décorer : offerts, gagnés, pris au magasin ; ce qui
## est dans ses sacs ou sorti dehors compte aussi : c'est toujours à elle).
static func nombre_a_la_maison(cle: String) -> int:
	var gi := MaMaison.decouper(cle)
	var n := Reglages.EXEMPLAIRES_GRATUITS
	match gi[0]:
		"meuble":
			n += Sauvegarde.nombre_meubles(gi[1])
		"objet":
			n += Sauvegarde.quantite(gi[1])
	return n + Sauvegarde.pris_au_magasin(cle)


# --- Décor commun : portants, piles d'habits, vendeuse ---------------------------------------

## Un portant d'habits : deux montants, une barre, des T-shirts de couleur sur leurs cintres.
func _portant(d: Dictionary) -> void:
	var p2: Vector2 = d.get("position", Vector2.ZERO)
	var angle := deg_to_rad(float(d.get("rotation", 0.0)))
	var longueur := float(d.get("longueur", 1.4))
	var base := Basis(Vector3.UP, angle)
	var c := Vector3(p2.x, 0, p2.y)
	var metal := Color(0.86, 0.86, 0.94)
	var montant := CylinderMesh.new()
	montant.top_radius = 0.025
	montant.bottom_radius = 0.025
	montant.height = 1.25
	montant.radial_segments = 8
	montant.rings = 1
	var pied := BoxMesh.new()
	pied.size = Vector3(0.06, 0.04, 0.45)
	for s in [-1.0, 1.0]:
		var q := c + base * Vector3(s * longueur * 0.5, 0, 0)
		_decor.ajouter_forme(montant, Transform3D(base, q + Vector3(0, 0.625, 0)), metal)
		_decor.ajouter_forme(pied, Transform3D(base, q + Vector3(0, 0.02, 0)), metal)
	var barre := CylinderMesh.new()
	barre.top_radius = 0.02
	barre.bottom_radius = 0.02
	barre.height = longueur
	barre.radial_segments = 8
	barre.rings = 1
	_decor.ajouter_forme(barre, Transform3D(base * Basis(Vector3.BACK, PI * 0.5), c + Vector3(0, 1.22, 0)), metal)
	var couleurs: Array = d.get("couleurs", [Color(1, 0.74, 0.84), Color(0.8, 0.72, 1), Color(0.7, 0.95, 0.8), Color(0.66, 0.84, 1), Color(1, 0.94, 0.58)])
	var n := couleurs.size()
	for k in n:
		var x := (k + 0.5) / n * (longueur - 0.2) - (longueur - 0.2) * 0.5
		var couleur: Color = couleurs[k]
		# Le T-shirt, de profil (on voit son côté le long de la barre) : corps, manches, cintre.
		var corps := BoxMesh.new()
		corps.size = Vector3(0.05, 0.42, 0.36)
		_decor.ajouter_forme(corps, Transform3D(base, c + base * Vector3(x, 0.93, 0)), couleur)
		var manches := BoxMesh.new()
		manches.size = Vector3(0.05, 0.12, 0.56)
		_decor.ajouter_forme(manches, Transform3D(base, c + base * Vector3(x, 1.08, 0)), couleur.darkened(0.06))
		var cintre := BoxMesh.new()
		cintre.size = Vector3(0.02, 0.06, 0.02)
		_decor.ajouter_forme(cintre, Transform3D(base, c + base * Vector3(x, 1.18, 0)), BOIS_FONCE)
	_boite(c, Vector2(longueur * 0.5 + 0.05, 0.25), angle, 1.25)


## Des piles d'habits pliés (`couleurs`, de bas en haut) posées en `position` (x, hauteur, z).
func _piles(d: Dictionary) -> void:
	var p: Vector3 = d.get("position", Vector3.ZERO)
	var angle := deg_to_rad(float(d.get("rotation", 0.0)))
	var base := Basis(Vector3.UP, angle)
	var piles: Array = d.get("piles", [])
	for k in piles.size():
		var x := (k - (piles.size() - 1) * 0.5) * 0.36
		var y := 0.0
		for couleur: Color in piles[k]:
			var plie := BoxMesh.new()
			plie.size = Vector3(0.3, 0.055, 0.26)
			_decor.ajouter_forme(plie, Transform3D(base, p + base * Vector3(x, y + 0.0275, 0)), couleur)
			y += 0.058


func _construire_vendeuse() -> void:
	if not _cfg.has_section_key("magasin", "vendeuse"):
		return
	var d: Dictionary = _cfg.get_value("magasin", "vendeuse")
	vendeuse = Vendeuse.creer(d.get("tenue", {}), str(phrases.get("bonjour", "Bonjour !")))
	var p2: Vector2 = d.get("position", Vector2.ZERO)
	var angle := deg_to_rad(float(d.get("rotation", 0.0)))
	# Une marche derrière le comptoir : elle dépasse du comptoir (visage, épaules, signe de la main).
	var haut := float(d.get("marche", 0.0))
	if haut > 0.0:
		var demi: Vector2 = d.get("marche_demi", Vector2(0.3, 0.45))
		var p_marche: Vector2 = d.get("marche_position", p2)
		var marche := BoxMesh.new()
		marche.size = Vector3(demi.x * 2.0, haut, demi.y * 2.0)
		_decor.ajouter_forme(marche, Transform3D(Basis(), Vector3(p_marche.x, haut * 0.5, p_marche.y)), BOIS_FONCE)
		var bord := BoxMesh.new()
		bord.size = Vector3(demi.x * 2.0 + 0.02, 0.025, demi.y * 2.0 + 0.02)
		_decor.ajouter_forme(bord, Transform3D(Basis(), Vector3(p_marche.x, haut - 0.0125, p_marche.y)), BOIS)
		_boite(Vector3(p_marche.x, 0, p_marche.y), demi, 0.0, haut)
	vendeuse.position = Vector3(p2.x, haut, p2.y)
	vendeuse.rotation.y = angle
	add_child(vendeuse)
	interieur.obstacles.append({"type": "cercle", "centre": p2, "rayon": Vendeuse.RAYON})


func _cylindre(p: Vector3, rayon: float, hauteur: float) -> void:
	var forme := CylinderShape3D.new()
	forme.radius = rayon
	forme.height = maxf(hauteur, 0.2)
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = p + Vector3(0, forme.height * 0.5, 0)
	_collisions.add_child(noeud)
	interieur.obstacles.append({"type": "cercle", "centre": Vector2(p.x, p.z), "rayon": rayon})


func _boite(p: Vector3, demi: Vector2, angle: float, hauteur: float) -> void:
	var forme := BoxShape3D.new()
	forme.size = Vector3(demi.x * 2.0, hauteur, demi.y * 2.0)
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = p + Vector3(0, hauteur * 0.5, 0)
	noeud.rotation.y = angle
	_collisions.add_child(noeud)
	interieur.obstacles.append({"type": "boite", "centre": Vector2(p.x, p.z), "demi": demi, "angle": angle})


# --- Ce que propose le gros bouton -------------------------------------------------------------

## Ce qu'il y a à faire près de `p` (monde), quand elle regarde vers `devant` : { indice (dans
## `articles` ; -1 : le miroir, pendant un essai), texte (« Essayer », « Garder », « Prendre »),
## distance } ou {}.
func cible_proche(p: Vector3, devant: Vector3) -> Dictionary:
	var local := to_local(p)
	var regard := Vector3(devant.x, 0, devant.z).normalized() if Vector2(devant.x, devant.z).length() > 0.01 else Vector3.ZERO
	var vise := Vector2(local.x + regard.x * DEVANT, local.z + regard.z * DEVANT)
	var ici := Vector2(local.x, local.z)
	var meilleur := -1
	var meilleur_score := INF
	var distance := INF
	for k in articles.size():
		var a := articles[k]
		var c := Vector2(a["position"].x, a["position"].z)
		var bord := ici.distance_to(c) - float(a["rayon"])
		if bord > PORTEE:
			continue
		var score := vise.distance_to(c)
		if score < meilleur_score:
			meilleur_score = score
			meilleur = k
			distance = maxf(bord, 0.0)
	if essai != "" and miroir:
		var m := Vector2(miroir.position.x, miroir.position.z)
		if ici.distance_to(m) < PORTEE_MIROIR and (meilleur < 0 or ici.distance_to(m) < distance):
			return {"indice": -1, "texte": "Garder", "distance": ici.distance_to(m)}
	if meilleur < 0:
		return {}
	return {"indice": meilleur, "texte": texte(meilleur), "distance": distance}


## Le texte du bouton pour l'article `k`.
func texte(k: int) -> String:
	if k < 0:
		return "Garder"
	var cle := str(articles[k]["cle"])
	if cle.begins_with("tenue:"):
		return "Garder" if cle.trim_prefix("tenue:") == essai else "Essayer"
	if cle.begins_with("bagage:"):
		return "Prendre " + str(Bagages.NOMS.get(cle.trim_prefix("bagage:"), ""))
	return "Prendre"


## Fait ce que propose le bouton pour l'article `k` (-1 : le miroir, « Garder »).
func agir(k: int) -> bool:
	if k < 0:
		return garder()
	if k >= articles.size():
		return false
	var cle := str(articles[k]["cle"])
	if cle.begins_with("tenue:"):
		var id := cle.trim_prefix("tenue:")
		return garder() if id == essai else essayer(id)
	if cle.begins_with("bagage:"):
		return prendre_bagage(cle.trim_prefix("bagage:"))
	return prendre(cle) > 0


## « Prendre le sac à dos » / « Prendre la valise » : elle le porte (gratuit, un seul de chaque). Déjà
## sur elle : un petit message, rien ne change.
func prendre_bagage(id: String) -> bool:
	if Bagages.porte(id):
		montrer_message("Tu l'as déjà sur toi !")
		_son("bouton")
		return false
	if not Bagages.porter(id):
		return false
	_son("juste")
	montrer_message("%s est à toi ! Touche « Mon sac » pour voir dedans." % _majuscule(str(Bagages.NOMS[id])))
	if vendeuse:
		vendeuse.parler(str(phrases.get("prendre", "Bon choix !")))
	return true


## Les articles qu'on peut toucher : [{ type: « magasin », indice, position (repère de la maison) }].
func cibles() -> Array:
	var r: Array = []
	for k in articles.size():
		var a := articles[k]
		r.append({"type": "magasin", "indice": k, "position": (a["position"] as Vector3) + Vector3(0, float(a["haut"]) * 0.6, 0)})
	return r


## Montre le nom de l'article `k` au-dessus de lui (-1 : rien).
func montrer_article(k: int) -> void:
	if k == _article_montre:
		return
	_article_montre = k
	_etiquette.visible = k >= 0
	if k >= 0:
		var a := articles[k]
		var n := str(a["nom"])
		_etiquette.text = n.left(1).to_upper() + n.substr(1)
		_etiquette.position = (a["position"] as Vector3) + Vector3(0, float(a["haut"]) + 0.28, 0)


## Sortie du magasin : une tenue essayée et pas gardée est enlevée.
func quitter() -> void:
	remettre()


# --- Petit message (« C'est dans ta maison ! ») -----------------------------------------------

func _construire_interface() -> void:
	_etiquette = Label3D.new()
	_etiquette.name = "NomArticle"
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.font_size = 44
	_etiquette.pixel_size = 0.004
	_etiquette.modulate = Color(0.36, 0.22, 0.36)
	_etiquette.outline_modulate = Color(1.0, 0.98, 0.95)
	_etiquette.outline_size = 22
	_etiquette.no_depth_test = true
	_etiquette.render_priority = 1
	_etiquette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_etiquette.visible = false
	add_child(_etiquette)
	var couche := CanvasLayer.new()
	couche.name = "Message"
	couche.layer = 3
	add_child(couche)
	_message = StyleJeu.pastille("")
	_message.name = "Texte"
	_message.add_theme_font_size_override("font_size", 34)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.offset_top = 130
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	couche.add_child(_message)


func montrer_message(texte_message: String) -> void:
	dernier_message = texte_message
	_message.text = texte_message
	_message.visible = true
	_message.modulate.a = 1.0
	_temps_message = DUREE_MESSAGE


func message_visible() -> bool:
	return _message.visible


func _process(delta: float) -> void:
	if _temps_message > 0.0:
		_temps_message -= delta
		_message.modulate.a = clampf(_temps_message / 0.4, 0.0, 1.0)
		if _temps_message <= 0.0:
			_message.visible = false
	if joueuse and is_instance_valid(joueuse):
		var c := cible_proche(joueuse.global_position, joueuse.global_basis.z)
		montrer_article(int(c.get("indice", -1)) if not c.is_empty() else -1)
