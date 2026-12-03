class_name Village
extends Node3D
## Le village, assemblé par code depuis donnees/village.cfg (PLAN §3 et §4) :
## ciel et soleil, pré, place et fontaine, chemins, mare, 6 maisons et 2 magasins (MaisonExterieure, lot 8),
## arbres, buissons, rochers, fleurs, herbe, lanternes, bancs, transats, clôtures, murs invisibles.
##
## Demande de l'enfant (2 déc. 2026) : on s'assoit sur les bancs de la place et on s'allonge sur
## les transats (près de la mare, dans le jardin de Ma maison). `sieges` les décrit pour
## ActionsMaison.creer_village() (même logique que les sièges de Ma maison). Les transats sont faits
## de quelques boîtes (aucun modèle de transat dans les packs), fusionnés avec les objets de la ville.
##
## Budget (PLAN §7) :
## - le décor de la nature est fusionné par « tranches » de 15 × 15 m (Assembleur : un appel
##   de dessin par tranche), chaque tranche disparaît au-delà de 45 m (visibility_range_end) ;
## - herbe et fleurs en MultiMesh, eux aussi par tranche (herbe jusqu'à 30 m) ;
## - les pièces du Fantasy Town Kit hors maisons (fontaine, lanternes, bancs, clôtures) ne font
##   qu'un maillage ; sol, place, chemins et mare n'en font qu'un autre (couleurs des sommets) ;
## - collisions simples : boîtes et cylindres, jamais de trimesh (sauf le sol, une boîte).
##
## `obstacles` décrit les mêmes collisions en 2D (vue de dessus) : la grille de navigation
## des tests s'en sert pour vérifier que chaque porte est atteignable depuis la place.
##
## La nuit (lot 7, demande de l'enfant : « nuit avec monstres ») : `cycle` (CycleJour) fait passer le
## ciel, les lumières et le décor de la nuit (DecorNuit : étoiles, lune, lanternes, fenêtres, lucioles)
## du jour à la nuit ; les animaux vont dormir et les petits monstres gentils (MonstresNuit, section
## [monstres] de village.cfg) sortent. `abris` : les buissons, arbres et rochers où ils se cachent.
##
## L'aire de jeux (lot 9, demande de l'enfant : « enfants (balançoire, toboggan) ») : AireDeJeux (section
## [aire_de_jeux]), au bout d'un chemin au sud-est, et les enfants qui y jouent (EnfantsVillage, section
## [enfants]) ; la nuit, ils rentrent chez eux.
##
## La piscine (lot 10, demande de l'enfant : « piscine ») : un portail dans la clôture du nord (section
## [piscine]), au bout d'un chemin ; la piscine elle-même est un lieu à part (Piscine, chargée comme une
## maison). Le jour, les battants sont ouverts ; la nuit, ils sont fermés et un panneau dit « Fermée la nuit ».
##
## La montagne (lot 11, demande de l'enfant : « montagne + feu de camp ») : un portail de bois toujours
## ouvert dans la clôture de l'ouest (section [montagne]), le chemin qui s'enfonce entre les sapins, des
## montagnes au loin ; la montagne elle-même est un lieu à part (Montagne, chargée comme la piscine).

const FICHIER := "res://donnees/village.cfg"
const DOSSIER_VILLE := "res://assets/kenney/fantasy-town-kit/"
const TAILLE_TRANCHE := 15.0
const PORTEE_ARBRES := 45.0
const PORTEE_HERBE := 30.0
## Saut (retour de l'enfant) : hauteurs des collisions « pour sauter seulement », sur la couche
## Joueuse.COUCHE_SAUT, que la caméra et les rayons ignorent. Une clôture et la fontaine restent
## infranchissables : même debout sur un banc (0,6 m), le saut (0,9 m) n'y arrive pas.
const HAUTEUR_CLOTURE_SAUT := 2.5
const HAUTEUR_FONTAINE_SAUT := 1.9
## Un transat (m) : longueur, largeur, hauteur du matelas.
## Lot 10 : la demi-largeur du passage du portail de la piscine (m).
const DEMI_PORTAIL := 1.55
const TRANSAT := {"longueur": 1.85, "largeur": 0.66, "dessus": 0.38}
## Son coussin : épaisseur et longueur (y, z), hauteur de son centre au-dessus du matelas (x),
## et sa pente (radians, autour de x) : il part du matelas et monte vers la tête, comme l'oreiller du
## lit, pour que la tête de la fille allongée s'y pose (ActionsMaison.pose_allongee()).
const COUSSIN := Vector3(0.005, 0.07, 0.28)
const PENTE_COUSSIN := 0.25
## Hauteur du milieu du verre des lanternes, en unités du modèle (lantern.glb : verre de 1,286 à 1,486).
const VERRE_LANTERNE := 1.386

## La mare où l'on peut entrer (lot 5 de la feuille de route 2, « pouvoir aller dans la mare ») : la
## surface de l'eau est à `niveau` (m) ; autour du bord, une rive en pente douce sur `rive` m ; dans
## l'eau, `bord` m de profondeur au bord, un replat où l'on patauge (jusqu'à `replat_bas` m de profondeur,
## sur `replat` m), puis une pente sur `pente` m jusqu'au fond (`fond` m sous la surface), où l'on nage.
## Le creux est un carré de `marge` m de plus que le rayon, de chaque côté (sol en maillage et en collision).
const MARE := {"niveau": -0.08, "rive": 0.6, "bord": 0.06, "replat": 1.1, "replat_bas": 0.4, "pente": 0.9,
		"fond": 0.95, "marge": 0.9, "pas": 0.2}
const COULEURS_MARE := {"galets": Color(0.86, 0.84, 0.92), "sable": Color(0.93, 0.86, 0.72),
		"fond": Color(0.6, 0.8, 0.74)}

## Palette pastel du décor : remplace les couleurs des matériaux Kenney (par nom).
const PALETTE := {
	"leafsGreen": Color(0.56, 0.83, 0.52),
	"leafsDark": Color(0.45, 0.74, 0.54),
	"leafsFall": Color(1.0, 0.74, 0.82),
	"woodBark": Color(0.7, 0.53, 0.44),
	"woodBarkDark": Color(0.62, 0.47, 0.4),
	"woodBirch": Color(0.96, 0.92, 0.88),
	"woodInner": Color(0.98, 0.88, 0.72),
	"wood": Color(0.9, 0.74, 0.58),
	"woodDark": Color(0.76, 0.6, 0.48),
	"grass": Color(0.5, 0.79, 0.46),
	"dirt": Color(0.84, 0.82, 0.9),
	"dirtDark": Color(0.74, 0.72, 0.82),
	"stone": Color(0.86, 0.85, 0.92),
	"stoneDark": Color(0.74, 0.73, 0.82),
	"colorRed": Color(1.0, 0.6, 0.7),
	"colorRedDark": Color(0.9, 0.45, 0.55),
	"colorYellow": Color(1.0, 0.9, 0.5),
	"colorPurple": Color(0.78, 0.65, 1.0),
	"colorWhite": Color(1.0, 1.0, 1.0),
	"colorTan": Color(0.95, 0.85, 0.7),
}

var cote := 60.0
var depart := Vector3(0, 0.05, 5.0)
var regard_depart := 180.0
var maisons: Array[MaisonExterieure] = []
## Collisions vues de dessus : {"type": "cercle", "centre": Vector2, "rayon": float}
## ou {"type": "boite", "centre": Vector2, "demi": Vector2, "angle": float (radians)}.
var obstacles: Array[Dictionary] = []
## Ce sur quoi on s'assoit ou s'allonge (ActionsMaison) : [{ id (« banc:N », « transat:N »),
## action (« s_asseoir », « s_allonger »), modele, boite (AABB, repère du village), devant, tete,
## dessus (hauteur de l'assise), taille (Vector2 : largeur, profondeur ou longueur), objet: -1 ; bancs : chemin et
## modele_transformation, leur modèle tel que posé, pour le dessus réel de l'assise) }].
var sieges: Array[Dictionary] = []

var _cfg := ConfigFile.new()
var _alea := RandomNumberGenerator.new()
var _tranches_nature := {}
var _points_herbe := {}
var _points_fleurs := {}
var _decor_ville: Assembleur
var _sol: Assembleur
var _collisions: StaticBody3D
## Collisions que seule la joueuse voit (couche Joueuse.COUCHE_SAUT) : clôtures et fontaine rehaussées.
var _collisions_saut: StaticBody3D
var _traces: Array = []
var _largeur_chemin := 2.0
var _rayon_place := 7.0
var _mare_centre := Vector2.ZERO
var _mare_rayon := 0.0
## La mare (ZoneEau), si village.cfg en a une.
var mare: ZoneEau
## Les animaux qui se promènent (lot 6), si village.cfg en a (section « animaux »).
var animaux: AnimauxVillage
## Lot 7 : le jour et la nuit, le décor de la nuit et les petits monstres (section « monstres »).
var cycle: CycleJour
var decor_nuit: DecorNuit
var monstres: MonstresNuit
## Où l'on peut se cacher (cache-cache des monstres) : [{ centre: Vector2, rayon: float, type: « buisson »,
## « arbre » ou « rocher » }].
var abris: Array[Dictionary] = []
## Les lanternes (x, z), allumées la nuit.
var lanternes: Array[Vector2] = []
## Lot 9 : l'aire de jeux (balançoires, toboggan, tape-cul, bac à sable) et les enfants qui y jouent.
var aire: AireDeJeux
var enfants: EnfantsVillage
## Lot 10 : le portail de la piscine (x, z sur la clôture du nord ; Vector2.INF sans piscine).
var portail_piscine := Vector2.INF
## Lot 11 : le portail de la montagne (x, z sur la clôture de l'ouest ; Vector2.INF sans montagne).
var portail_montagne := Vector2.INF
var _battants: Array[Node3D] = []
var _panneau_ferme: Node3D
var _environnement: Environment
var _ciel: ProceduralSkyMaterial
var _soleil: DirectionalLight3D


func _ready() -> void:
	var erreur := _cfg.load(FICHIER)
	if erreur != OK:
		push_error("Village : impossible de lire %s (%s)" % [FICHIER, error_string(erreur)])
		return
	cote = _cfg.get_value("village", "cote", 60.0)
	_alea.seed = _cfg.get_value("village", "graine", 7)
	depart = _cfg.get_value("village", "depart", depart)
	regard_depart = _cfg.get_value("village", "regard_depart", regard_depart)
	_collisions = StaticBody3D.new()
	_collisions.name = "Collisions"
	add_child(_collisions)
	_collisions_saut = StaticBody3D.new()
	_collisions_saut.name = "CollisionsSaut"
	_collisions_saut.collision_layer = Joueuse.COUCHE_SAUT
	_collisions_saut.collision_mask = 0
	add_child(_collisions_saut)
	_decor_ville = Assembleur.new()
	_sol = Assembleur.new()
	_construire_ciel_et_soleil()
	_construire_sol()
	_construire_place_et_chemins()
	_construire_maisons()
	_construire_panneau_ecole()
	_construire_aire_de_jeux()
	_construire_vegetation()
	_construire_objets_de_ville()
	_construire_portail_piscine()
	_construire_portail_montagne()
	_construire_murs_invisibles()
	_finir()
	_construire_animaux()
	_construire_enfants()
	_construire_nuit()
	# Les listes des maisons 1 à 5 (autoload Listes) : tout de suite, puis à chaque mise à jour.
	appliquer_listes()
	Listes.listes_pretes.connect(appliquer_listes)
	# Étape 5 : une liste devient Ninja -> sa maison devient dorée.
	Listes.progression_changee.connect(func(_n: int) -> void: appliquer_listes())


## Chaque maison qui a une liste affiche son nom et son type ; les autres sont « bientôt ».
func appliquer_listes() -> void:
	for m in maisons:
		if m.perso or m.magasin != "" or m.ecole:
			continue
		var liste = Listes.liste_de_maison(m.numero)
		if liste == null:
			m.afficher_liste("", "")
			m.definir_ninja(false)
		else:
			m.afficher_liste(liste["nom"], liste["type"])
			m.definir_ninja(Listes.est_ninja(m.numero))


## La maison numéro `numero` (null si absente).
func maison(numero: int) -> MaisonExterieure:
	for m in maisons:
		if m.numero == numero:
			return m
	return null


## Hauteur du sol (m) en `p` (x, z) : la place et les chemins sont de fines couches au-dessus du pré,
## la mare est creusée (les animaux s'y posent sans s'enfoncer ni flotter).
func hauteur_sol(p: Vector2) -> float:
	if aire and aire.sur_le_sol(p):
		return 0.02
	if _mare_rayon > 0.0 and p.distance_to(_mare_centre) < _mare_rayon + MARE["rive"]:
		return sol_mare(p.distance_to(_mare_centre), _mare_rayon)
	var r := p.length()
	if r < _rayon_place + 0.35:
		if r < 3.7:
			return 0.034
		if r < 4.3:
			return 0.03
		return 0.026 if r < _rayon_place else 0.018
	for trace: Array in _traces:
		for i in trace.size() - 1:
			var proche := Geometry2D.get_closest_point_to_segment(p, trace[i], trace[i + 1])
			if p.distance_to(proche) < _largeur_chemin * 0.5:
				return 0.022
	return 0.0


## Les animaux (lot 6, demande de l'enfant), après tout le décor (ils évitent ses obstacles).
func _construire_animaux() -> void:
	if not _cfg.has_section("animaux"):
		return
	animaux = AnimauxVillage.new()
	animaux.name = "Animaux"
	add_child(animaux)
	animaux.construire(self, _cfg.get_value("animaux", "liste", []))


## Lot 9 (demande de l'enfant : « enfants (balançoire, toboggan) ») : l'aire de jeux, avant la végétation
## (ni herbe ni fleurs sur son sol souple) et avant la fusion des objets de la ville.
func _construire_aire_de_jeux() -> void:
	if not _cfg.has_section("aire_de_jeux"):
		return
	aire = AireDeJeux.new()
	add_child(aire)
	aire.construire(self, _cfg)


## Lot 9 : les enfants qui jouent sur l'aire (après les animaux : même carte des passages).
func _construire_enfants() -> void:
	if not _cfg.has_section("enfants") or aire == null:
		return
	enfants = EnfantsVillage.new()
	enfants.name = "Enfants"
	add_child(enfants)
	enfants.construire(self, animaux.carte if animaux else CartePassage.depuis_village(self), _cfg.get_value("enfants", "liste", []))


## Lot 7 : la nuit (cycle, décor, monstres), réglée tout de suite comme dans la sauvegarde.
func _construire_nuit() -> void:
	cycle = CycleJour.new()
	cycle.name = "CycleJour"
	cycle.environnement = _environnement
	cycle.ciel = _ciel
	cycle.soleil = _soleil
	add_child(cycle)
	decor_nuit = DecorNuit.new()
	decor_nuit.name = "DecorNuit"
	add_child(decor_nuit)
	var fenetres: Array[Transform3D] = []
	for m in maisons:
		for f in MaisonExterieure.fenetres_locales():
			fenetres.append(m.transform * f)
	var coins: Array[Vector2] = []
	for a in abris:
		if a["type"] == "buisson":
			coins.append(a["centre"])
	for massif: Array in _cfg.get_value("fleurs", "massifs", []):
		coins.append(Vector2(massif[0], massif[1]))
	decor_nuit.construire(lanternes, VERRE_LANTERNE * float(_cfg.get_value("lanternes", "echelle", 2.0)), fenetres, coins,
			hauteur_sol)
	cycle.decor = decor_nuit
	if _cfg.has_section("monstres"):
		monstres = MonstresNuit.new()
		monstres.name = "Monstres"
		add_child(monstres)
		monstres.construire(self, animaux.carte if animaux else CartePassage.depuis_village(self), _cfg.get_value("monstres", "liste", []))
	cycle.nuit_changee.connect(_nuit_changee)
	var nuit := false
	var sauvegarde := get_node_or_null("/root/Sauvegarde")
	if sauvegarde:
		nuit = bool(sauvegarde.reglage("nuit", false))
	cycle.regler(nuit, true)


## La nuit choisie (ou le matin) : les animaux vont dormir (se réveillent), les monstres sortent (rentrent).
func _nuit_changee(nuit: bool) -> void:
	if animaux:
		animaux.regler_nuit(nuit)
	if enfants:
		enfants.regler_nuit(nuit, cycle.nuit == cycle.cible)
	if monstres:
		monstres.regler_nuit(nuit, cycle.nuit == cycle.cible)
	_regler_portail(nuit)


# --- Ciel, sol, place, chemins --------------------------------------------------

func _construire_ciel_et_soleil() -> void:
	var noeuds := ciel_et_soleil()
	var monde := noeuds[0] as WorldEnvironment
	add_child(monde)
	_environnement = monde.environment
	_ciel = _environnement.sky.sky_material as ProceduralSkyMaterial
	_soleil = noeuds[1] as DirectionalLight3D
	add_child(_soleil)


## Le ciel du jour et le soleil du village : [WorldEnvironment « Environnement », DirectionalLight3D
## « Soleil »], à ajouter au lieu (la piscine du lot 10 a les mêmes, sans la nuit).
static func ciel_et_soleil() -> Array:
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Color(0.5, 0.72, 0.95)
	ciel.sky_horizon_color = Color(0.88, 0.91, 0.98)
	ciel.ground_horizon_color = Color(0.88, 0.91, 0.98)
	ciel.ground_bottom_color = Color(0.62, 0.78, 0.6)
	ciel.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = ciel
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.83, 0.95)
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# Tonalité linéaire : même rendu en Mobile (iPad) et en Compatibility (captures du cloud).
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# Rien de coûteux (PLAN §7) : pas de SSAO, SSR, SSIL, SDFGI, brouillard volumétrique, lueur.
	env.glow_enabled = false
	var monde := WorldEnvironment.new()
	monde.name = "Environnement"
	monde.environment = env
	var soleil := DirectionalLight3D.new()
	soleil.name = "Soleil"
	soleil.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	soleil.light_color = Color(1.0, 0.96, 0.9)
	soleil.light_energy = 0.5
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL  # une seule cascade
	soleil.directional_shadow_max_distance = 30.0
	soleil.shadow_blur = 1.5
	soleil.shadow_opacity = 0.7
	return [monde, soleil]


func _construire_sol() -> void:
	var herbe: Color = _cfg.get_value("village", "herbe", Color(0.6, 0.83, 0.5))
	if _cfg.has_section("mare"):
		_mare_centre = _cfg.get_value("mare", "centre", Vector2.ZERO)
		_mare_rayon = _cfg.get_value("mare", "rayon", 3.0)
	# Le pré : un plan, ou (s'il y a une mare) quatre rectangles autour du creux de la mare.
	var demi := cote * 0.5
	var trou := Rect2()
	if _mare_rayon > 0.0:
		var h: float = _mare_rayon + MARE["marge"]
		trou = Rect2(_mare_centre - Vector2(h, h), Vector2(h, h) * 2.0)
	var sol := MeshInstance3D.new()
	sol.name = "Pre"
	sol.mesh = _plan_troue(Rect2(-demi, -demi, cote, cote), trou, 0.0)
	sol.material_override = _matiere(herbe)
	add_child(sol)
	# Collision du sol : une boîte (épaisse d'un mètre), ou quatre autour du creux de la mare.
	var large := Rect2(-demi - 2.0, -demi - 2.0, cote + 4.0, cote + 4.0)
	for r in _rectangles_autour(large, trou):
		var boite := BoxShape3D.new()
		boite.size = Vector3(r.size.x, 1.0, r.size.y)
		_forme(boite, Vector3(r.get_center().x, -0.5, r.get_center().y))
	if _mare_rayon > 0.0:
		_construire_mare(trou, herbe)
	# Pré lointain, au-delà de la clôture, pour que l'horizon ne soit pas vide (autour du village
	# seulement : dessous, il cacherait le fond de la mare).
	var loin := MeshInstance3D.new()
	loin.name = "PreLointain"
	loin.mesh = _plan_troue(Rect2(-100.0, -100.0, 200.0, 200.0), Rect2(-demi, -demi, cote, cote), -0.02)
	loin.material_override = _matiere(_cfg.get_value("village", "herbe_loin", herbe.darkened(0.08)))
	loin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(loin)


## Les rectangles (au plus 4) qui couvrent `tout` sauf `trou` (vu de dessus, x et z).
static func _rectangles_autour(tout: Rect2, trou: Rect2) -> Array[Rect2]:
	var r: Array[Rect2] = []
	if trou.size == Vector2.ZERO:
		r.append(tout)
		return r
	r.append(Rect2(tout.position.x, tout.position.y, trou.position.x - tout.position.x, tout.size.y))
	r.append(Rect2(trou.end.x, tout.position.y, tout.end.x - trou.end.x, tout.size.y))
	r.append(Rect2(trou.position.x, tout.position.y, trou.size.x, trou.position.y - tout.position.y))
	r.append(Rect2(trou.position.x, trou.end.y, trou.size.x, tout.end.y - trou.end.y))
	return r


## Un plan horizontal à la hauteur `y` qui couvre `tout` sauf `trou` (un maillage, normales vers le haut).
## Lot 7 : les triangles tournent dans le sens des aiguilles d'une montre vus du ciel (face avant de
## Godot) ; dans l'autre sens (lot 5 et 6), le pré était éliminé comme une face arrière et l'on voyait à
## sa place le « sol » du ciel procédural, sans lumière ni ombre (plus sombre en rendu Mobile).
static func _plan_troue(tout: Rect2, trou: Rect2, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for r in _rectangles_autour(tout, trou):
		var a := Vector3(r.position.x, y, r.position.y)
		var b := Vector3(r.end.x, y, r.position.y)
		var c := Vector3(r.end.x, y, r.end.y)
		var d := Vector3(r.position.x, y, r.end.y)
		for v in [a, b, d, b, c, d]:
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	return st.commit()


## Hauteur du sol (m) à la distance `r` du centre d'une mare de rayon `rayon` (MARE) : le pré (0) loin
## du bord, la rive qui descend jusqu'à l'eau, le replat où l'on patauge, la pente, puis le fond.
static func sol_mare(r: float, rayon: float) -> float:
	var niveau: float = MARE["niveau"]
	var bord: float = niveau - MARE["bord"]
	if r >= rayon:
		return lerpf(bord, 0.0, smoothstep(rayon, rayon + MARE["rive"], r))
	var debut_pente: float = rayon - MARE["replat"]
	var bas_replat: float = niveau - MARE["replat_bas"]
	if r >= debut_pente:
		return lerpf(bas_replat, bord, (r - debut_pente) / MARE["replat"])
	var fond: float = niveau - MARE["fond"]
	return lerpf(fond, bas_replat, smoothstep(debut_pente - MARE["pente"], debut_pente, r))


## Le creux de la mare (lot 5) : un carré de sol en grille dont la hauteur suit sol_mare() (galets sur
## la rive, sable puis vert d'eau au fond), sa collision (la même grille), et l'eau (ZoneEau).
func _construire_mare(carre: Rect2, herbe: Color) -> void:
	var pas: float = MARE["pas"]
	var n := int(round(carre.size.x / pas))
	var hauteur := func(x: float, z: float) -> float:
		return sol_mare(Vector2(x, z).distance_to(_mare_centre), _mare_rayon)
	var couleur := func(x: float, z: float) -> Color:
		var r := Vector2(x, z).distance_to(_mare_centre)
		if r >= _mare_rayon:
			# Galets clairs au bord de l'eau, puis l'herbe.
			return COULEURS_MARE["galets"].lerp(herbe, smoothstep(_mare_rayon + 0.25, _mare_rayon + 0.55, r))
		var profond := clampf((_mare_rayon - r) / (MARE["replat"] + MARE["pente"]), 0.0, 1.0)
		var c: Color = COULEURS_MARE["galets"].lerp(COULEURS_MARE["sable"], smoothstep(0.0, 0.12, profond))
		return c.lerp(COULEURS_MARE["fond"], smoothstep(0.3, 1.0, profond))
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	for i in n + 1:
		for k in n + 1:
			var x := carre.position.x + i * pas
			var z := carre.position.y + k * pas
			var y: float = hauteur.call(x, z)
			points.append(Vector3(x, y, z))
			var dx: float = hauteur.call(x + 0.05, z) - hauteur.call(x - 0.05, z)
			var dz: float = hauteur.call(x, z + 0.05) - hauteur.call(x, z - 0.05)
			normales.append(Vector3(-dx / 0.1, 1.0, -dz / 0.1).normalized())
			couleurs.append(couleur.call(x, z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in n:
		for k in n:
			var a := i * (n + 1) + k
			var b := a + n + 1
			for v in [a, a + 1, b, b, a + 1, b + 1]:
				st.set_color(couleurs[v])
				st.set_normal(normales[v])
				st.add_vertex(points[v])
				faces.append(points[v])
	var creux := MeshInstance3D.new()
	creux.name = "CreuxMare"
	creux.mesh = st.commit()
	var matiere := _matiere(Color.WHITE)
	matiere.vertex_color_use_as_albedo = true
	matiere.vertex_color_is_srgb = true
	creux.material_override = matiere
	creux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(creux)
	var forme := ConcavePolygonShape3D.new()
	forme.set_faces(faces)
	forme.backface_collision = true
	_forme(forme, Vector3.ZERO)
	# L'eau : la joueuse y patauge puis y nage (Joueuse), les compagnons volent au-dessus.
	mare = ZoneEau.cercle(Vector3(_mare_centre.x, MARE["niveau"], _mare_centre.y), _mare_rayon, MARE["fond"])
	mare.name = "Mare"
	var eau: Color = _cfg.get_value("mare", "couleur", Color(0.6, 0.84, 0.97))
	mare.couleur_bord = eau.lightened(0.15)
	mare.couleur_fond = _cfg.get_value("mare", "couleur_fond", Color(0.36, 0.7, 0.92))
	add_child(mare)
	var rayon := _mare_rayon
	var niveau: float = MARE["niveau"]
	var surface := mare.construire_surface(func(p: Vector3) -> float:
		return niveau - sol_mare(Vector2(p.x, p.z).distance_to(_mare_centre), rayon))
	var soleil := get_node_or_null("Soleil") as DirectionalLight3D
	if soleil:
		(surface.material_override as ShaderMaterial).set_shader_parameter("soleil", soleil.transform.basis.z.normalized())


func _construire_place_et_chemins() -> void:
	_rayon_place = _cfg.get_value("place", "rayon", 7.0)
	var couleur_place: Color = _cfg.get_value("place", "couleur", Color(0.97, 0.9, 0.8))
	_disque(_sol, Vector2.ZERO, _rayon_place + 0.35, 0.018, _cfg.get_value("place", "bordure", Color(0.86, 0.82, 0.92)), 48)
	_disque(_sol, Vector2.ZERO, _rayon_place, 0.026, couleur_place, 48)
	# Motif de la place : une couronne autour de la fontaine et une ronde de pastilles.
	var motif: Color = _cfg.get_value("place", "motif", couleur_place.darkened(0.1))
	_disque(_sol, Vector2.ZERO, 4.3, 0.03, motif, 40)
	_disque(_sol, Vector2.ZERO, 3.7, 0.034, couleur_place, 40)
	for i in 12:
		var angle := TAU * (i + 0.5) / 12.0
		_disque(_sol, Vector2(cos(angle), sin(angle)) * 5.6, 0.3, 0.03, motif, 12)
	_largeur_chemin = _cfg.get_value("chemins", "largeur", 2.0)
	var couleur_chemin: Color = _cfg.get_value("chemins", "couleur", couleur_place)
	_traces = _cfg.get_value("chemins", "traces", [])
	for trace: Array in _traces:
		for i in trace.size():
			var a: Vector2 = trace[i]
			_disque(_sol, a, _largeur_chemin * 0.5, 0.022, couleur_chemin, 16)
			if i + 1 < trace.size():
				_bande(_sol, a, trace[i + 1], _largeur_chemin, 0.022, couleur_chemin)
	# Fontaine au centre (pièce du kit, 2 × 2 unités).
	var echelle: float = _cfg.get_value("place", "echelle_fontaine", 2.3)
	var chemin_fontaine := DOSSIER_VILLE + "fountain-round-detail.glb"
	_garder_matieres(chemin_fontaine)
	_decor_ville.ajouter_modele(chemin_fontaine, Transform3D(Basis.from_scale(Vector3.ONE * echelle), Vector3.ZERO))
	var rayon := 1.0 * echelle
	_cylindre(Vector2.ZERO, rayon, 1.2)
	# Saut : plus haute que la vasque pour la joueuse seule (on ne grimpe pas dedans, même depuis un banc).
	var haute := CylinderShape3D.new()
	haute.radius = rayon
	haute.height = HAUTEUR_FONTAINE_SAUT
	_forme_saut(haute, Vector3(0.0, HAUTEUR_FONTAINE_SAUT * 0.5, 0.0))


func _construire_maisons() -> void:
	for section in _cfg.get_sections():
		if not section.begins_with("maison_"):
			continue
		var m := MaisonExterieure.depuis_config(_cfg, section)
		add_child(m)
		maisons.append(m)
		var demi := MaisonExterieure.demi_emprise() + Vector2(0.1, 0.1)
		obstacles.append({"type": "boite", "centre": Vector2(m.position.x, m.position.z), "demi": demi,
				"angle": m.rotation.y})
		# Deux petits massifs de fleurs de part et d'autre de la porte.
		for cote_porte in [-1.0, 1.0]:
			var p := m.transform * Vector3(cote_porte * 2.0, 0.0, MaisonExterieure.demi_emprise().y + 0.75)
			_massif(Vector2(p.x, p.z), 0.6, 4)
	maisons.sort_custom(func(a: MaisonExterieure, b: MaisonExterieure) -> bool: return a.numero < b.numero)


## Lot 12 : le panneau « École » au bord du chemin de l'école ([ecole] de village.cfg), comme celui de
## l'aire de jeux : un poteau, une planche crème bordée de bleu, le mot écrit dessus.
func _construire_panneau_ecole() -> void:
	if not _cfg.has_section("ecole"):
		return
	var p: Vector2 = _cfg.get_value("ecole", "panneau", Vector2.ZERO)
	var base := Basis(Vector3.UP, deg_to_rad(float(_cfg.get_value("ecole", "angle_panneau", 0.0))))
	var poteau := CylinderMesh.new()
	poteau.top_radius = 0.045
	poteau.bottom_radius = 0.045
	poteau.height = 1.3
	poteau.radial_segments = 8
	poteau.rings = 1
	_decor_ville.ajouter_forme(poteau, Transform3D(Basis(), Vector3(p.x, 0.65, p.y)), Color(0.96, 0.82, 0.62))
	var cadre := BoxMesh.new()
	cadre.size = Vector3(1.0, 0.42, 0.05)
	_decor_ville.ajouter_forme(cadre, Transform3D(base, Vector3(p.x, 1.2, p.y)), Color(0.5, 0.66, 0.92))
	var planche := BoxMesh.new()
	planche.size = Vector3(0.9, 0.32, 0.07)
	_decor_ville.ajouter_forme(planche, Transform3D(base, Vector3(p.x, 1.2, p.y)), Color(1.0, 0.97, 0.9))
	var texte := Label3D.new()
	texte.name = "PanneauEcole"
	texte.text = "École"
	texte.font_size = 56
	texte.pixel_size = 0.0045
	texte.modulate = Color(0.36, 0.3, 0.55)
	texte.outline_size = 0
	texte.transform = Transform3D(base, Vector3(p.x, 1.2, p.y) + base.z * 0.04)
	texte.visibility_range_end = 25.0
	texte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(texte)
	_cylindre(p, 0.08, 1.3)


# --- Végétation ---------------------------------------------------------------

func _construire_vegetation() -> void:
	for groupe in ["arbres", "buissons", "rochers", "petits"]:
		if not _cfg.has_section(groupe):
			continue
		var dossier: String = _cfg.get_value(groupe, "dossier", "res://assets/kenney/nature-kit/")
		var echelle: float = _cfg.get_value(groupe, "echelle", 1.0)
		for element: Array in _cfg.get_value(groupe, "liste", []):
			var chemin := dossier + str(element[0]) + ".glb"
			var p := Vector2(element[1], element[2])
			var taille: float = echelle * float(element[4])
			# Les nénuphars flottent sur l'eau de la mare (lot 5 : elle est creusée sous le pré).
			var y := 0.0
			if str(element[0]).begins_with("lily") and _mare_rayon > 0.0 and p.distance_to(_mare_centre) < _mare_rayon:
				y = MARE["niveau"] + 0.035 * taille  # le modèle est descendu de 0,05 (unités Kenney) : à moitié dans l'eau
			var t := Transform3D(Basis(Vector3.UP, deg_to_rad(element[3])).scaled(Vector3.ONE * taille),
					Vector3(p.x, y, p.y))
			_ajouter_nature(chemin, t)
			match groupe:
				"arbres":
					_cylindre(p, 0.4 * taille / 3.0, 3.0)
					abris.append({"centre": p, "rayon": 0.4 * taille / 3.0, "type": "arbre", "haut": 3.0})
				"rochers":
					var boite := Assembleur.boite_modele(chemin)
					var rayon := maxf(boite.size.x, boite.size.z) * 0.5 * taille * 0.85
					_cylindre(p, rayon, boite.size.y * taille)
					abris.append({"centre": p, "rayon": rayon, "type": "rocher", "haut": boite.size.y * taille})
				"buissons":
					# Retours iPad (cache-cache) : sa vraie taille, pour savoir ce qu'il cache (Cachettes).
					var feuillage := Assembleur.boite_modele(chemin)
					abris.append({"centre": p, "rayon": 0.3 * taille / 3.0, "type": "buisson",
							"rayon_vu": minf(feuillage.size.x, feuillage.size.z) * 0.5 * taille * 0.8, "haut": feuillage.end.y * taille * 0.92})
	_construire_bordure_arbres()
	_construire_fleurs_et_herbe()


func _construire_bordure_arbres() -> void:
	var pas: float = _cfg.get_value("arbres", "bordure_pas", 0.0)
	if pas <= 0.0:
		return
	var modeles: Array = _cfg.get_value("arbres", "bordure_modeles", ["tree_default"])
	var dossier: String = _cfg.get_value("arbres", "dossier", "res://assets/kenney/nature-kit/")
	var echelle: float = _cfg.get_value("arbres", "echelle", 3.0)
	var ecart: float = _cfg.get_value("arbres", "bordure_ecart", 3.0)
	var demi := cote * 0.5
	var t := -demi - ecart
	while t <= demi + ecart:
		for bord in [-1.0, 1.0]:
			for rangee in 2:
				var distance: float = demi + ecart + rangee * 3.2 + _alea.randf_range(-0.6, 0.6)
				var le_long := t + _alea.randf_range(-1.0, 1.0) + rangee * pas * 0.5
				for sens in 2:
					var p := Vector2(le_long, bord * distance) if sens == 0 else Vector2(bord * distance, le_long)
					var modele: String = modeles[_alea.randi() % modeles.size()]
					var taille := echelle * _alea.randf_range(0.85, 1.25)
					var tr := Transform3D(Basis(Vector3.UP, _alea.randf() * TAU).scaled(Vector3.ONE * taille),
							Vector3(p.x, 0.0, p.y))
					# Lot 11 : le chemin de la montagne passe entre les arbres, derrière son portail.
					if not _sur_le_chemin_montagne(p):
						_ajouter_nature(dossier + modele + ".glb", tr)
		t += pas


func _construire_fleurs_et_herbe() -> void:
	for massif: Array in _cfg.get_value("fleurs", "massifs", []):
		_massif(Vector2(massif[0], massif[1]), massif[2], massif[3])
	var demi := cote * 0.5 - 1.5
	var voulues: int = _cfg.get_value("fleurs", "eparpillees", 0)
	var essais := 0
	var posees := 0
	while posees < voulues and essais < voulues * 20:
		essais += 1
		var p := Vector2(_alea.randf_range(-demi, demi), _alea.randf_range(-demi, demi))
		if _libre(p, 0.6):
			_ajouter_point(_points_fleurs, p)
			posees += 1
	voulues = _cfg.get_value("fleurs", "herbe", 0)
	essais = 0
	posees = 0
	while posees < voulues and essais < voulues * 20:
		essais += 1
		var p := Vector2(_alea.randf_range(-demi, demi), _alea.randf_range(-demi, demi))
		if _libre(p, 0.3):
			_ajouter_point(_points_herbe, p)
			posees += 1


func _massif(centre: Vector2, rayon: float, nombre: int) -> void:
	for i in nombre:
		var angle := _alea.randf() * TAU
		var r := sqrt(_alea.randf()) * rayon
		_ajouter_point(_points_fleurs, centre + Vector2(cos(angle), sin(angle)) * r)


## Vrai si le point n'est ni sur la place, ni sur un chemin, ni dans une maison, ni dans la mare.
func _libre(p: Vector2, marge: float) -> bool:
	if p.length() < _rayon_place + 0.5 + marge:
		return false
	if aire and aire.sur_le_sol(p, 0.4 + marge):
		return false
	if _mare_rayon > 0.0 and p.distance_to(_mare_centre) < _mare_rayon + 0.5 + marge:
		return false
	for trace: Array in _traces:
		for i in trace.size() - 1:
			var proche := Geometry2D.get_closest_point_to_segment(p, trace[i], trace[i + 1])
			if p.distance_to(proche) < _largeur_chemin * 0.5 + marge:
				return false
	for o in obstacles:
		if GrilleNavigation.dans_obstacle(o, p, marge + 0.3):
			return false
	return true


func _ajouter_point(table: Dictionary, p: Vector2) -> void:
	var cle := _cle_tranche(p)
	if not table.has(cle):
		table[cle] = []
	table[cle].append(p)


# --- Objets de la ville : lanternes, bancs, clôtures --------------------------

func _construire_objets_de_ville() -> void:
	var lanterne := DOSSIER_VILLE + "lantern.glb"
	var echelle: float = _cfg.get_value("lanternes", "echelle", 2.0)
	for l: Array in _cfg.get_value("lanternes", "liste", []):
		var p := Vector2(l[0], l[1])
		lanternes.append(p)
		_decor_ville.ajouter_modele(lanterne, Transform3D(Basis.from_scale(Vector3.ONE * echelle), Vector3(p.x, 0, p.y)))
		_cylindre(p, 0.2, 3.0)
	var banc := DOSSIER_VILLE + "stall-bench.glb"
	echelle = _cfg.get_value("bancs", "echelle", 2.4)
	var boite_banc := Assembleur.boite_modele(banc)
	for b: Array in _cfg.get_value("bancs", "liste", []):
		var p := Vector2(b[0], b[1])
		# Le X local du banc pointe vers la fontaine.
		var vers := -p.normalized()
		var angle := atan2(-vers.y, vers.x)
		var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle)
		var centre_modele := boite_banc.get_center() * Vector3(1, 0, 1)
		_decor_ville.ajouter_modele(banc, Transform3D(base, Vector3(p.x, 0, p.y) - base * centre_modele))
		var demi := Vector2(boite_banc.size.x, boite_banc.size.z) * echelle * 0.5
		_boite(p, demi, angle, 0.6)
		# On s'y assoit face à la fontaine (le X local du banc pointe vers elle).
		var devant := Vector3(vers.x, 0.0, vers.y)
		var t_banc := Transform3D(base, Vector3(p.x, 0, p.y) - base * centre_modele)
		# « chemin », « modele_transformation » : le dessus réel du banc (ActionsMaison.pose_assise()).
		sieges.append({"id": "banc:%d" % sieges.size(), "action": "s_asseoir", "modele": "banc", "objet": -1,
				"sur_meuble": false, "boite": t_banc * boite_banc, "chemin": banc, "modele_transformation": t_banc,
				"devant": devant, "tete": -devant, "dessus": boite_banc.end.y * echelle,
				"taille": Vector2(boite_banc.size.z, boite_banc.size.x) * echelle})
	for t: Array in _cfg.get_value("transats", "liste", []):
		_transat(Vector2(t[0], t[1]), deg_to_rad(float(t[2])), _cfg.get_value("transats", "couleur", Color(0.6, 0.85, 0.95)))
	echelle = _cfg.get_value("clotures", "echelle", 2.2)
	if _cfg.get_value("clotures", "bordure", false):
		var d := cote * 0.5 - 0.15
		var cotes := [[Vector2(d, -d), Vector2(d, d)], [Vector2(d, d), Vector2(-d, d)]]
		# À l'ouest, la clôture s'ouvre pour le portail de la montagne (lot 11).
		var portail_ouest: Vector2 = _cfg.get_value("montagne", "portail", Vector2.INF)
		if portail_ouest != Vector2.INF:
			cotes.append([Vector2(-d, d), Vector2(-d, portail_ouest.y + DEMI_PORTAIL + 0.2)])
			cotes.append([Vector2(-d, portail_ouest.y - DEMI_PORTAIL - 0.2), Vector2(-d, -d)])
		else:
			cotes.append([Vector2(-d, d), Vector2(-d, -d)])
		# Au nord, la clôture s'ouvre pour le portail de la piscine (lot 10).
		var portail: Vector2 = _cfg.get_value("piscine", "portail", Vector2.INF)
		if portail != Vector2.INF:
			cotes.append([Vector2(-d, -d), Vector2(portail.x - DEMI_PORTAIL - 0.2, -d)])
			cotes.append([Vector2(portail.x + DEMI_PORTAIL + 0.2, -d), Vector2(d, -d)])
		else:
			cotes.append([Vector2(-d, -d), Vector2(d, -d)])
		for s: Array in cotes:
			_cloture(s[0], s[1], echelle, false)
	for s: Array in _cfg.get_value("clotures", "segments", []):
		_cloture(Vector2(s[0], s[1]), Vector2(s[2], s[3]), echelle, true)



# --- Lot 10 : le portail de la piscine ------------------------------------------------

## Le portail de la piscine dans la clôture du nord (section [piscine]) : deux piliers blancs, une arche
## bleue « Piscine », deux battants à barreaux (ouverts le jour, fermés la nuit avec le panneau
## « Fermée la nuit »), un seuil carrelé de l'autre côté ; la zone qu'on touche pour entrer.
func _construire_portail_piscine() -> void:
	if not _cfg.has_section("piscine"):
		return
	portail_piscine = _cfg.get_value("piscine", "portail", Vector2.INF)
	if portail_piscine == Vector2.INF:
		return
	var p := Vector3(portail_piscine.x, 0.0, portail_piscine.y)
	var blanc := Color(1.0, 0.99, 0.97)
	var bleu := Color(0.55, 0.82, 0.95)
	for cote_portail: float in [-1.0, 1.0]:
		var pilier := BoxMesh.new()
		pilier.size = Vector3(0.4, 2.6, 0.4)
		_decor_ville.ajouter_forme(pilier, Transform3D(Basis.IDENTITY, p + Vector3(cote_portail * (DEMI_PORTAIL + 0.2), 1.3, 0)), blanc)
		var boule := SphereMesh.new()
		boule.radial_segments = 8
		boule.rings = 4
		boule.radius = 0.2
		boule.height = 0.4
		_decor_ville.ajouter_forme(boule, Transform3D(Basis.IDENTITY, p + Vector3(cote_portail * (DEMI_PORTAIL + 0.2), 3.15, 0)), bleu)
		_boite(Vector2(p.x + cote_portail * (DEMI_PORTAIL + 0.2), p.z), Vector2(0.2, 0.2), 0.0, 2.6)
	var arche := BoxMesh.new()
	arche.size = Vector3(DEMI_PORTAIL * 2.0 + 0.8, 0.5, 0.3)
	_decor_ville.ajouter_forme(arche, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.75, 0)), bleu)
	for k in 5:
		var vague := SphereMesh.new()
		vague.radial_segments = 8
		vague.rings = 4
		vague.radius = 0.09
		vague.height = 0.12
		_decor_ville.ajouter_forme(vague, Transform3D(Basis.IDENTITY, p + Vector3(-1.2 + k * 0.6, 3.05, 0)), blanc)
	var enseigne := Label3D.new()
	enseigne.name = "EnseignePiscine"
	enseigne.text = "Piscine"
	enseigne.font_size = 64
	enseigne.pixel_size = 0.006
	enseigne.modulate = Color(1.0, 1.0, 1.0)
	enseigne.outline_modulate = Color(0.3, 0.5, 0.75)
	enseigne.outline_size = 12
	enseigne.position = p + Vector3(0, 2.75, 0.17)
	enseigne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(enseigne)
	# Le seuil carrelé de l'autre côté (on l'aperçoit par le portail ouvert).
	for i in 7:
		for k in 3:
			var x0 := p.x - DEMI_PORTAIL + i * DEMI_PORTAIL * 2.0 / 7.0
			var z0 := p.z - 0.05 - (k + 1) * 0.5
			var c := Color(1.0, 0.92, 0.9) if (i + k) % 2 == 0 else Color(0.99, 0.82, 0.86)
			_sol.ajouter_quad(Vector3(x0, 0.02, z0), Vector3(x0, 0.02, z0 + 0.5), Vector3(x0 + DEMI_PORTAIL * 2.0 / 7.0, 0.02, z0 + 0.5),
					Vector3(x0 + DEMI_PORTAIL * 2.0 / 7.0, 0.02, z0), c)
	# Les deux battants (un maillage chacun, tournés autour de leur pilier).
	for cote_portail: float in [-1.0, 1.0]:
		var a := Assembleur.new()
		var largeur := DEMI_PORTAIL
		for y: float in [0.25, 1.45]:
			var barre := BoxMesh.new()
			barre.size = Vector3(largeur, 0.08, 0.06)
			a.ajouter_forme(barre, Transform3D(Basis.IDENTITY, Vector3(-cote_portail * largeur * 0.5, y, 0)), bleu)
		for k in 6:
			var barreau := CylinderMesh.new()
			barreau.top_radius = 0.025
			barreau.bottom_radius = 0.025
			barreau.height = 1.35
			barreau.radial_segments = 6
			barreau.rings = 1
			a.ajouter_forme(barreau, Transform3D(Basis.IDENTITY, Vector3(-cote_portail * (0.1 + k * (largeur - 0.15) / 5.0), 0.85, 0)), blanc)
		var battant := Node3D.new()
		battant.name = "Battant%s" % ("Ouest" if cote_portail < 0.0 else "Est")
		battant.position = p + Vector3(cote_portail * DEMI_PORTAIL, 0, 0)
		battant.add_child(a.instance("Barreaux"))
		add_child(battant)
		_battants.append(battant)
	# Le panneau « Fermée la nuit », accroché aux battants fermés.
	_panneau_ferme = Node3D.new()
	_panneau_ferme.name = "PanneauFerme"
	_panneau_ferme.position = p + Vector3(0, 1.0, 0.07)
	var planche := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = Vector3(2.0, 0.42, 0.04)
	planche.mesh = boite
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.97, 0.9)
	planche.material_override = m
	_panneau_ferme.add_child(planche)
	var texte := Label3D.new()
	texte.name = "Texte"
	texte.text = "Fermée la nuit"
	texte.font_size = 44
	texte.pixel_size = 0.005
	texte.modulate = Color(0.45, 0.3, 0.55)
	texte.outline_size = 0
	texte.position = Vector3(0, 0, 0.03)
	texte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_panneau_ferme.add_child(texte)
	add_child(_panneau_ferme)
	var zone_portail := Area3D.new()
	zone_portail.name = "PortailPiscine"
	zone_portail.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	zone_portail.collision_mask = 0
	zone_portail.monitoring = false
	zone_portail.monitorable = false
	zone_portail.set_meta("maison", Piscine.NUMERO)
	var forme := CollisionShape3D.new()
	var boite_zone := BoxShape3D.new()
	boite_zone.size = Vector3(DEMI_PORTAIL * 2.0, 2.4, 0.6)
	forme.shape = boite_zone
	forme.position = p + Vector3(0, 1.2, 0.2)
	zone_portail.add_child(forme)
	add_child(zone_portail)
	_regler_portail(false)


## Le portail ouvert (le jour) ou fermé avec son panneau (la nuit).
func _regler_portail(nuit: bool) -> void:
	for i in _battants.size():
		var cote_portail := -1.0 if i == 0 else 1.0
		_battants[i].rotation.y = 0.0 if nuit else cote_portail * deg_to_rad(-100.0)
	if _panneau_ferme:
		_panneau_ferme.visible = nuit


## Vrai si la piscine est ouverte (il y a un portail, et il fait jour).
func piscine_ouverte() -> bool:
	return portail_piscine != Vector2.INF and not (cycle and cycle.est_nuit())


## Le point du portail (au sol, côté village) : « Entrer » à moins de principal.DISTANCE_PORTE.
func point_portail() -> Vector3:
	return Vector3(portail_piscine.x, 0.0, portail_piscine.y + 0.6)


## Où elle revient en sortant de la piscine, et la direction où elle regarde (vers le village).
func point_devant_portail() -> Vector3:
	return Vector3(portail_piscine.x, 0.05, portail_piscine.y + 1.9)

# --- Lot 11 : le portail de la montagne ------------------------------------------------

## Le portail de la montagne dans la clôture de l'ouest (section [montagne]) : deux poteaux de bois, une
## planche « Montagne » surmontée de trois petits sommets enneigés, toujours ouvert (le jour comme la
## nuit) ; derrière, le chemin s'enfonce entre les sapins vers les montagnes, au loin ; la zone qu'on
## touche pour entrer.
func _construire_portail_montagne() -> void:
	portail_montagne = _cfg.get_value("montagne", "portail", Vector2.INF)
	if portail_montagne == Vector2.INF:
		return
	var p := Vector3(portail_montagne.x, 0.0, portail_montagne.y)
	var bois := Color(0.78, 0.6, 0.47)
	var planche := Color(0.98, 0.9, 0.76)
	var tourne := Basis(Vector3.UP, PI * 0.5)  # la planche face au village (vers l'est)
	for cote_portail: float in [-1.0, 1.0]:
		var pied := p + Vector3(0, 0, cote_portail * (DEMI_PORTAIL + 0.15))
		AireDeJeux._tube(_decor_ville, pied - Vector3(0, 0.1, 0), pied + Vector3(0, 3.0, 0), 0.13, bois)
		_boite(Vector2(pied.x, pied.z), Vector2(0.16, 0.16), 0.0, 3.0)
	var arche := BoxMesh.new()
	arche.size = Vector3(DEMI_PORTAIL * 2.0 + 0.8, 0.55, 0.14)
	_decor_ville.ajouter_forme(arche, Transform3D(tourne, p + Vector3(0, 2.7, 0)), planche)
	# Trois petits sommets (verts, la pointe blanche) posés sur la planche.
	for k in 3:
		var sommet := CylinderMesh.new()
		sommet.top_radius = 0.0
		sommet.bottom_radius = 0.34 if k == 1 else 0.26
		sommet.height = 0.55 if k == 1 else 0.4
		sommet.radial_segments = 6
		sommet.rings = 1
		var y := 2.98 + sommet.height * 0.5
		_decor_ville.ajouter_forme(sommet, Transform3D(Basis.IDENTITY, p + Vector3(0, y, (k - 1) * 0.62)), Color(0.55, 0.78, 0.66))
		var neige := CylinderMesh.new()
		neige.top_radius = 0.0
		neige.bottom_radius = sommet.bottom_radius * 0.42
		neige.height = sommet.height * 0.42
		neige.radial_segments = 6
		neige.rings = 1
		_decor_ville.ajouter_forme(neige, Transform3D(Basis.IDENTITY, p + Vector3(0, y + sommet.height * 0.5 - neige.height * 0.5 + 0.01, (k - 1) * 0.62)),
				Color(1.0, 1.0, 1.0))
	var enseigne := Label3D.new()
	enseigne.name = "EnseigneMontagne"
	enseigne.text = "Montagne"
	enseigne.font_size = 60
	enseigne.pixel_size = 0.006
	enseigne.modulate = Color(0.45, 0.3, 0.4)
	enseigne.outline_size = 0
	enseigne.position = p + Vector3(0.08, 2.7, 0)
	enseigne.rotation.y = PI * 0.5
	enseigne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(enseigne)
	# Le chemin continue de l'autre côté, entre les sapins.
	var terre := Color(0.86, 0.72, 0.56)
	_sol.ajouter_quad(Vector3(p.x - 14.0, 0.0, p.z - 1.0), Vector3(p.x - 14.0, 0.0, p.z + 1.0), Vector3(p.x + 0.2, 0.0, p.z + 1.0),
			Vector3(p.x + 0.2, 0.0, p.z - 1.0), terre)
	# Au loin à l'ouest, les montagnes (deux grands cônes doux, la pointe enneigée).
	for m: Array in [[Vector2(-118.0, -8.0), 46.0, 44.0], [Vector2(-104.0, -48.0), 32.0, 30.0], [Vector2(-112.0, 34.0), 28.0, 24.0]]:
		var centre: Vector2 = m[0]
		var rayon: float = m[1]
		var haut: float = m[2]
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rayon
		cone.height = haut
		cone.radial_segments = 9
		cone.rings = 1
		_decor_ville.ajouter_forme(cone, Transform3D(Basis.IDENTITY, Vector3(centre.x, haut * 0.5 - 0.5, centre.y)), Color(0.62, 0.74, 0.72))
		var calotte := CylinderMesh.new()
		calotte.top_radius = 0.0
		calotte.bottom_radius = rayon * 0.3
		calotte.height = haut * 0.3
		calotte.radial_segments = 9
		calotte.rings = 1
		_decor_ville.ajouter_forme(calotte, Transform3D(Basis.IDENTITY, Vector3(centre.x, haut - haut * 0.15 - 0.45, centre.y)),
				Color(0.98, 0.98, 1.0))
	var zone_portail := Area3D.new()
	zone_portail.name = "PortailMontagne"
	zone_portail.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	zone_portail.collision_mask = 0
	zone_portail.monitoring = false
	zone_portail.monitorable = false
	zone_portail.set_meta("maison", Montagne.NUMERO)
	zone_portail.position = p
	var forme := CollisionShape3D.new()
	var boite_zone := BoxShape3D.new()
	boite_zone.size = Vector3(0.6, 2.6, DEMI_PORTAIL * 2.0)
	forme.shape = boite_zone
	forme.position = Vector3(0.2, 1.3, 0)
	zone_portail.add_child(forme)
	add_child(zone_portail)


## Vrai si `p` (x, z) est sur le chemin de la montagne, derrière son portail (pas d'arbre là).
func _sur_le_chemin_montagne(p: Vector2) -> bool:
	var portail: Vector2 = _cfg.get_value("montagne", "portail", Vector2.INF)
	return portail != Vector2.INF and p.x < portail.x + 0.5 and absf(p.y - portail.y) < 3.2


## Vrai s'il y a un portail de la montagne (il est toujours ouvert).
func montagne_ouverte() -> bool:
	return portail_montagne != Vector2.INF


## Le point du portail de la montagne (au sol, côté village) : « Entrer » à moins de principal.DISTANCE_PORTE.
func point_portail_montagne() -> Vector3:
	return Vector3(portail_montagne.x + 0.6, 0.0, portail_montagne.y)


## Où elle revient en sortant de la montagne (elle regarde alors vers le village, à l'est).
func point_devant_portail_montagne() -> Vector3:
	return Vector3(portail_montagne.x + 1.9, 0.05, portail_montagne.y)


## Un transat (chaise longue de jardin, à plat) en quelques boîtes : pieds, cadre de bois blanc,
## matelas à rayures de `couleur` et de blanc, petit coussin relevé côté tête. `p` : centre au sol ;
## `angle` : direction de la tête (0 = vers le nord, -z ; en radians, sens trigonométrique vu du ciel).
func _transat(p: Vector2, angle: float, couleur: Color) -> void:
	sieges.append(transat(_decor_ville, p, angle, couleur, "transat:%d" % sieges.size()))
	_boite(p, Vector2(TRANSAT["largeur"], TRANSAT["longueur"]) * 0.5, angle, TRANSAT["dessus"])


## Le transat dans l'assembleur `a` (repère du lieu) ; renvoie le siège pour ActionsMaison (identifiant
## `id`). La collision (une boîte de TRANSAT, haute de son dessus) est à poser par le lieu (le village, la
## piscine du lot 10).
static func transat(a: Assembleur, p: Vector2, angle: float, couleur: Color, id: String) -> Dictionary:
	var base := Basis(Vector3.UP, angle)
	var centre := Vector3(p.x, 0.0, p.y)
	var bois := Color(1.0, 0.97, 0.92)
	var boite := BoxMesh.new()
	var ajouter := func(taille: Vector3, position_locale: Vector3, c: Color, penche := 0.0) -> void:
		var b := boite.duplicate() as BoxMesh
		b.size = taille
		a.ajouter_forme(b, Transform3D(base * Basis(Vector3.RIGHT, penche), centre + base * position_locale), c)
	# Le repère local : x en largeur, -z vers la tête.
	var demi_l: float = TRANSAT["longueur"] * 0.5
	var demi_w: float = TRANSAT["largeur"] * 0.5
	for x: float in [-demi_w + 0.05, demi_w - 0.05]:
		for z: float in [-demi_l + 0.1, demi_l - 0.1]:
			ajouter.call(Vector3(0.06, 0.26, 0.06), Vector3(x, 0.13, z), bois)
	ajouter.call(Vector3(TRANSAT["largeur"], 0.06, TRANSAT["longueur"]), Vector3(0, 0.29, 0), bois)
	# Matelas à rayures (6 bandes).
	var bandes := 6
	var pas: float = (TRANSAT["longueur"] - 0.08) / bandes
	for k in bandes:
		var z := -demi_l + 0.04 + pas * (k + 0.5)
		ajouter.call(Vector3(TRANSAT["largeur"] - 0.06, TRANSAT["dessus"] - 0.32, pas), Vector3(0, (TRANSAT["dessus"] + 0.32) * 0.5, z),
				couleur if k % 2 == 0 else Color(1.0, 1.0, 1.0))
	# Le petit coussin, côté tête, qui monte vers le bout (comme l'oreiller du lit : la tête s'y pose).
	ajouter.call(Vector3(TRANSAT["largeur"] - 0.14, COUSSIN.y, COUSSIN.z), Vector3(0, TRANSAT["dessus"] + COUSSIN.x, -demi_l + 0.2),
			couleur.lightened(0.35), PENTE_COUSSIN)
	var tete := base * Vector3.FORWARD
	return {"id": id, "action": "s_allonger", "modele": "transat", "objet": -1,
			"sur_meuble": false, "boite": Transform3D(base, centre) * AABB(Vector3(-demi_w, 0, -demi_l), Vector3(demi_w * 2.0, TRANSAT["dessus"], demi_l * 2.0)),
			"devant": -tete, "tete": tete, "dessus": TRANSAT["dessus"], "taille": Vector2(TRANSAT["largeur"], TRANSAT["longueur"]),
			"profil": profil_transat()}


## Le dessus réel d'un transat le long de son milieu, des pieds à la tête, tous les
## ActionsMaison.PAS_PROFIL : le matelas, puis le coussin penché (coupe de la boîte tournée).
static func profil_transat() -> PackedFloat32Array:
	var longueur: float = TRANSAT["longueur"]
	var centre := Vector2(longueur * 0.5 - 0.2, TRANSAT["dessus"] + COUSSIN.x)  # (vers la tête, hauteur)
	var coins: Array[Vector2] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		# Coin (z, y) du coussin dans le repère du transat (« vers la tête » = -z), tourné autour de x.
		var z := -c.x * COUSSIN.z * 0.5
		var y := c.y * COUSSIN.y * 0.5
		var zr := y * sin(PENTE_COUSSIN) + z * cos(PENTE_COUSSIN)
		var yr := y * cos(PENTE_COUSSIN) - z * sin(PENTE_COUSSIN)
		coins.append(centre + Vector2(-zr, yr))
	var profil := PackedFloat32Array()
	for k in int(floor(longueur / ActionsMaison.PAS_PROFIL)) + 1:
		var a := -longueur * 0.5 + k * ActionsMaison.PAS_PROFIL
		var h: float = TRANSAT["dessus"]
		for i in 4:
			var p: Vector2 = coins[i]
			var q: Vector2 = coins[(i + 1) % 4]
			if absf(q.x - p.x) > 0.0001 and a >= minf(p.x, q.x) and a <= maxf(p.x, q.x):
				h = maxf(h, lerpf(p.y, q.y, (a - p.x) / (q.x - p.x)))
		profil.append(h)
	return profil


## Clôture du kit le long d'un segment (pièces étirées pour tomber juste).
func _cloture(a: Vector2, b: Vector2, echelle: float, collision: bool) -> void:
	var longueur := a.distance_to(b)
	if longueur < 0.1:
		return
	var d := (b - a) / longueur
	var n := maxi(1, int(round(longueur / echelle)))
	var etirement := longueur / (n * echelle)
	var angle := atan2(d.x, d.y)  # le Z local suit le segment
	var base := Basis(Vector3.UP, angle)
	for i in n:
		var milieu := a + d * (i + 0.5) * (longueur / n)
		# Le modèle est sur le bord +X de sa tuile (x ≈ 0,46) : on le ramène sur la ligne.
		var t := Transform3D(base * Basis.from_scale(Vector3(echelle, echelle, echelle * etirement)),
				Vector3(milieu.x, 0, milieu.y) - base * Vector3(0.46 * echelle, 0, 0))
		_decor_ville.ajouter_modele(DOSSIER_VILLE + "fence.glb", t)
	if collision:
		_boite((a + b) * 0.5, Vector2(0.15, longueur * 0.5), angle, 1.0)
		# Saut : une boîte invisible bien plus haute, pour la joueuse seule (on ne saute jamais par-dessus).
		var haute := BoxShape3D.new()
		haute.size = Vector3(0.3, HAUTEUR_CLOTURE_SAUT, longueur)
		_forme_saut(haute, Vector3((a.x + b.x) * 0.5, HAUTEUR_CLOTURE_SAUT * 0.5, (a.y + b.y) * 0.5), angle)


func _construire_murs_invisibles() -> void:
	var demi := cote * 0.5
	for c in 4:
		var boite := BoxShape3D.new()
		boite.size = Vector3(cote + 2.0, 6.0, 1.0)
		var forme := CollisionShape3D.new()
		forme.shape = boite
		forme.rotation.y = c * PI * 0.5
		forme.position = Basis(Vector3.UP, c * PI * 0.5) * Vector3(0, 3.0, demi + 0.2)
		_collisions.add_child(forme)


# --- Fin : fusion des tranches -------------------------------------------------

func _finir() -> void:
	var sol := _sol.instance("PlaceEtChemins")
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sol)
	var ville := _decor_ville.instance("ObjetsDeVille")
	if ville:
		add_child(ville)
	var nature := Node3D.new()
	nature.name = "Nature"
	add_child(nature)
	for cle: Vector2i in _tranches_nature:
		var centre := _centre_tranche(cle)
		var mi: MeshInstance3D = (_tranches_nature[cle] as Assembleur).instance("Tranche_%d_%d" % [cle.x, cle.y])
		mi.position = centre
		mi.visibility_range_end = PORTEE_ARBRES
		nature.add_child(mi)
	var touffe := _maillage_touffe_fleurs()
	var brin := _maillage_herbe()
	for cle: Vector2i in _points_fleurs:
		nature.add_child(_multimesh("Fleurs_%d_%d" % [cle.x, cle.y], touffe, _points_fleurs[cle], cle, PORTEE_ARBRES, 0.8, 1.25))
	for cle: Vector2i in _points_herbe:
		nature.add_child(_multimesh("Herbe_%d_%d" % [cle.x, cle.y], brin, _points_herbe[cle], cle, PORTEE_HERBE, 0.8, 1.4))


func _cle_tranche(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TAILLE_TRANCHE), floori(p.y / TAILLE_TRANCHE))


func _centre_tranche(cle: Vector2i) -> Vector3:
	return Vector3((cle.x + 0.5) * TAILLE_TRANCHE, 0.0, (cle.y + 0.5) * TAILLE_TRANCHE)


func _ajouter_nature(chemin: String, t: Transform3D) -> void:
	var cle := _cle_tranche(Vector2(t.origin.x, t.origin.z))
	if not _tranches_nature.has(cle):
		var assembleur := Assembleur.new()
		assembleur.couleurs = PALETTE
		_tranches_nature[cle] = assembleur
	(_tranches_nature[cle] as Assembleur).ajouter_modele(chemin, t.translated(-_centre_tranche(cle)))


## Une touffe de trois fleurs de couleurs différentes, en un seul maillage (couleurs des sommets).
static func _maillage_touffe_fleurs() -> Mesh:
	var dossier := "res://assets/kenney/nature-kit/"
	var assembleur := Assembleur.new()
	assembleur.couleurs = PALETTE
	var echelle := 2.2
	assembleur.ajouter_modele(dossier + "flower_redA.glb", Transform3D(Basis.from_scale(Vector3.ONE * echelle), Vector3(0.0, 0, 0.0)))
	assembleur.ajouter_modele(dossier + "flower_yellowB.glb", Transform3D(Basis(Vector3.UP, 1.3).scaled(Vector3.ONE * echelle), Vector3(0.25, 0, 0.15)))
	assembleur.ajouter_modele(dossier + "flower_purpleA.glb", Transform3D(Basis(Vector3.UP, 2.4).scaled(Vector3.ONE * echelle), Vector3(-0.1, 0, 0.3)))
	return assembleur.construire()


static func _maillage_herbe() -> Mesh:
	var assembleur := Assembleur.new()
	assembleur.couleurs = PALETTE
	assembleur.ajouter_modele("res://assets/kenney/nature-kit/grass.glb", Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3.ZERO))
	return assembleur.construire()


func _multimesh(nom: String, maillage: Mesh, points: Array, cle: Vector2i, portee: float, taille_min: float,
		taille_max: float) -> MultiMeshInstance3D:
	var centre := _centre_tranche(cle)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = maillage
	multi.instance_count = points.size()
	for i in points.size():
		var p: Vector2 = points[i]
		var base := Basis(Vector3.UP, _alea.randf() * TAU).scaled(Vector3.ONE * _alea.randf_range(taille_min, taille_max))
		multi.set_instance_transform(i, Transform3D(base, Vector3(p.x, 0.0, p.y) - centre))
	var instance := MultiMeshInstance3D.new()
	instance.name = nom
	instance.multimesh = multi
	instance.position = centre
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = portee
	return instance


# --- Outils -------------------------------------------------------------------

func _garder_matieres(chemin: String) -> void:
	for m: Assembleur.Morceau in Assembleur.morceaux(chemin):
		if m.matiere:
			_decor_ville.garder_matiere(m.matiere.resource_name, m.matiere)


func _matiere(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = 0.95
	return matiere


func _disque(assembleur: Assembleur, centre: Vector2, rayon: float, y: float, couleur: Color, segments: int) -> void:
	var c := Vector3(centre.x, y, centre.y)
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * rayon
		var p1 := c + Vector3(cos(a1), 0, sin(a1)) * rayon
		# Triangle vu d'en haut (quad dégénéré : deux sommets confondus).
		assembleur.ajouter_quad(c, p1, p0, p0, couleur)


func _bande(assembleur: Assembleur, a: Vector2, b: Vector2, largeur: float, y: float, couleur: Color) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * largeur * 0.5
	var p := func(v: Vector2) -> Vector3: return Vector3(v.x, y, v.y)
	assembleur.ajouter_quad(p.call(a - n), p.call(a + n), p.call(b + n), p.call(b - n), couleur)


func _forme(forme: Shape3D, position_locale: Vector3, angle := 0.0) -> void:
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = position_locale
	noeud.rotation.y = angle
	_collisions.add_child(noeud)


func _forme_saut(forme: Shape3D, position_locale: Vector3, angle := 0.0) -> void:
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = position_locale
	noeud.rotation.y = angle
	_collisions_saut.add_child(noeud)


func _cylindre(centre: Vector2, rayon: float, hauteur: float) -> void:
	var forme := CylinderShape3D.new()
	forme.radius = rayon
	forme.height = hauteur
	_forme(forme, Vector3(centre.x, hauteur * 0.5, centre.y))
	obstacles.append({"type": "cercle", "centre": centre, "rayon": rayon})


func _boite(centre: Vector2, demi: Vector2, angle: float, hauteur: float) -> void:
	var forme := BoxShape3D.new()
	forme.size = Vector3(demi.x * 2.0, hauteur, demi.y * 2.0)
	_forme(forme, Vector3(centre.x, hauteur * 0.5, centre.y), angle)
	obstacles.append({"type": "boite", "centre": centre, "demi": demi, "angle": angle})
