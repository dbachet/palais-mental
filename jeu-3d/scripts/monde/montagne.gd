class_name Montagne
extends Interieur
## La montagne et le feu de camp (lot 11 de la feuille de route 2, demande de l'enfant : « montagne + feu
## de camp ») : un lieu à part en plein air, chargé comme la piscine (principal.gd : le village est retiré
## de l'arbre, la montagne est construite, puis libérée en sortant). On y va par le portail « Montagne »
## de la clôture ouest du village (Village, section [montagne] de village.cfg), le jour comme la nuit.
##
## Tout est fait par code dans le style doux du village :
## - un terrain lisse (une grille de 1 m, couleurs des sommets) : l'entrée en bas, une pente douce, la
##   clairière du camp (à plat), une autre pente, le belvédère en haut ; des crêtes de chaque côté et, au
##   bout du belvédère, la falaise sur la vallée (une barrière de bois, des murs invisibles : on ne tombe
##   jamais) ; au loin, la vallée, un lac, des sommets enneigés et le village tout petit ;
## - un sentier qui serpente (un ruban de terre claire), des sapins, des rochers, des fleurs et de l'herbe ;
## - un petit étang où l'on patauge (ZoneEau, jamais assez profond pour nager), sa cascade sur une butte ;
## - le camp : la tente, le sac de couchage (« Dormir près du feu »), trois bûches autour du feu (on s'y
##   assoit ; deux enfants sont déjà assis sur les deux autres, EnfantsCamp), un tas de bois ;
## - le feu de camp (FeuDeCamp) : « Allumer le feu », puis « Faire griller une guimauve » (elle s'assoit
##   sur la bûche libre, tend son bâton au-dessus des flammes, la guimauve dore, elle la croque : toujours
##   réussi) ; assise sur la bûche, le bouton au-dessus du gros bouton propose une autre guimauve ;
## - « Dormir près du feu » : elle s'allonge dans le sac de couchage, la nuit tombe doucement (étoiles,
##   lune, lucioles, le feu qui éclaire le camp), puis le matin revient et elle se relève ;
## - le banc du belvédère (on s'y assoit face à la vallée), une longue-vue ;
## - des animaux de montagne (AnimauxVillage sur une CartePassage de la montagne : marmottes, chamois,
##   mésanges, donnees/montagne.cfg).
## La nuit (bouton « Nuit ») : un cycle du jour à elle (CycleJour, DecorNuit), réglé comme celui du village
## en entrant ; le village prend celui de la montagne en sortant. La nuit, le feu s'allume tout seul.
##
## Repère : le nœud est posé à DECALAGE m de haut, pour que l'entrée soit à y = 0 dans le monde et le camp à
## y = 0 dans son repère (ActionsMaison s'y assoit et s'y allonge comme au village).
## Budget (PLAN §7) : le terrain un appel (sans ombre portée), le lointain deux, le sentier et le décor
## quelques-uns ; les arbres et les rochers en tranches fusionnées de 24 m ; l'herbe et les fleurs en
## MultiMesh par tranche (visibles de près) ; collisions : un seul maillage pour le terrain où l'on marche.

const NUMERO := 10
const NOM := "Montagne"
const FICHIER := "res://donnees/montagne.cfg"
## Hauteur du nœud dans le monde (m) : l'entrée (BAS) arrive à 0.
const DECALAGE := 5.5
## La grille du terrain (x, z, pas de 1 m) et le rectangle où l'on marche (murs invisibles autour).
const GRILLE := Rect2(-36.0, -44.0, 72.0, 88.0)
const MARCHE := Rect2(-23.0, -39.4, 46.0, 78.3)
## Joueuse.limite_terrain dans la montagne.
const LIMITE := 45.0
## Le relief le long de z : l'entrée (BAS), la pente, le camp à plat (0), la pente, le sommet (SOMMET), la
## falaise au-delà de Z_BORD (CHUTE m plus bas, la vallée).
const Z_ENTREE := 29.0
const Z_CAMP_SUD := 7.0
const Z_CAMP_NORD := -8.0
const Z_SOMMET := -32.0
const Z_BORD := -40.5
const BAS := -5.5
const SOMMET := 5.0
const CHUTE := 30.0
const CRETES := 9.0
## La butte de la cascade, et l'étang (centre, rayon, profondeur, niveau de l'eau).
const BUTTE := Vector2(-22.5, 0.5)
const HAUTEUR_BUTTE := 4.5
const LARGEUR_BUTTE := 2.5
const ETANG := Vector2(-15.0, 0.8)
const RAYON_ETANG := 2.4
const FOND_ETANG := 0.36
const NIVEAU_ETANG := -0.05
## Le feu (au sol), le milieu de la clairière et son rayon.
const FEU := Vector3(2.0, 0.0, -1.0)
const CLAIRIERE := Vector2(2.4, -0.6)
const RAYON_CLAIRIERE := 6.5
## La porte de sortie (au sud, en bas) et l'entrée.
const PORTE := Vector3(0.0, BAS, 38.6)
## Le sentier : deux traces (de l'entrée au camp, du camp au belvédère), lissées.
const SENTIER_BAS := [Vector2(0.0, 38.5), Vector2(0.0, 33.0), Vector2(-6.0, 28.5), Vector2(-11.0, 24.5), Vector2(-8.0, 20.5),
		Vector2(2.0, 17.5), Vector2(9.0, 14.0), Vector2(7.0, 10.5), Vector2(2.6, 6.4)]
const SENTIER_HAUT := [Vector2(-2.6, -5.4), Vector2(-5.0, -8.0), Vector2(-10.0, -12.5), Vector2(-8.0, -16.5), Vector2(3.0, -19.5),
		Vector2(10.0, -23.0), Vector2(8.0, -27.0), Vector2(1.0, -30.0), Vector2(-1.0, -34.0), Vector2(0.0, -37.0)]
const LARGEUR_SENTIER := 1.6
## Les bûches autour du feu : centre (x, z), devant (vers le feu) ; les deux premières sont aux enfants.
const BUCHES := [[Vector2(-0.1, -1.0), Vector2(1.0, 0.0)], [Vector2(4.1, -1.0), Vector2(-1.0, 0.0)], [Vector2(2.0, -3.1), Vector2(0.0, 1.0)]]
const ECHELLE_BUCHE := 2.2
## Le sac de couchage : centre (x, z), direction de la tête, taille (largeur, longueur), épaisseur.
const SAC := {"centre": Vector2(3.9, 1.6), "tete": Vector2(0.6, 0.8), "taille": Vector2(0.72, 1.5), "dessus": 0.09}
## La tente (centre, largeur, profondeur, hauteur).
const TENTE := {"centre": Vector2(8.2, -4.4), "largeur": 2.4, "profondeur": 2.6, "hauteur": 1.75}
## Le banc du belvédère (il regarde la vallée, au nord) et la longue-vue.
const BANC := Vector2(-1.0, -37.9)
const LONGUE_VUE := Vector2(2.6, -38.5)
const Z_BARRIERE := -39.75
## Le village au loin (dans la vallée, au nord) et le lac.
const VILLAGE_LOIN := Vector2(-10.0, -122.0)
const LAC := Vector2(24.0, -100.0)
const RAYON_LAC := 13.0
## Taille des tranches du décor (m) et portées (m) des arbres, des fleurs et de l'herbe.
const TRANCHE := 24.0
const PORTEE_ARBRES := 120.0
const PORTEE_FLEURS := 45.0
const PORTEE_HERBE := 30.0
## Gestes : portée (m, à plat, au feu) du gros bouton et durées (s).
const PORTEE_FEU := 2.6
## Retours iPad (« on passe à travers la bûche ») : hauteur (m, au-dessus du pied) des collisions « pour
## sauter seulement » du décor, sur la couche Joueuse.COUCHE_SAUT que la caméra et les rayons ignorent
## (comme les clôtures du village) : même d'un saut (0,9 m), elle ne monte ni sur une bûche, ni dans le
## feu, ni sur le tas de bois, le banc ou un rocher.
const HAUTEUR_SAUT := 1.7
const TEXTES := {"allumer": "Allumer le feu", "guimauve": "Faire griller une guimauve"}
const ALLUMER := 0
const GUIMAUVE := 1
const DUREES := {"allumer": 1.4, "flamme": 0.5, "griller": 3.0, "porter": 0.5, "bouchee": 0.4, "miam": 1.6, "endort": 1.2,
		"nuit": 3.5}
## Ce qui reste de la guimauve après chaque bouchée.
const RESTE_BOUCHEES: Array[float] = [0.7, 0.4, 0.0]
const COULEURS := {
	"herbe": Color(0.6, 0.82, 0.5), "herbe_b": Color(0.54, 0.78, 0.52), "herbe_haut": Color(0.58, 0.8, 0.62),
	"roche": Color(0.78, 0.76, 0.86), "neige": Color(0.97, 0.97, 1.0), "terre": Color(0.8, 0.76, 0.6),
	"sable": Color(0.9, 0.85, 0.72), "sentier": Color(0.87, 0.74, 0.58), "bois": Color(0.78, 0.6, 0.47),
	"bois_clair": Color(0.92, 0.78, 0.62), "tente": Color(1.0, 0.66, 0.6), "tente_b": Color(1.0, 0.82, 0.72),
	"tente_dedans": Color(0.76, 0.56, 0.64), "sac": Color(0.5, 0.58, 0.95), "sac_b": Color(0.68, 0.74, 1.0),
	"oreiller": Color(1.0, 0.98, 0.95), "panneau": Color(0.98, 0.9, 0.76), "lac": Color(0.6, 0.84, 0.97),
	"sapin_loin": Color(0.42, 0.66, 0.54), "toits": [Color(1.0, 0.6, 0.7), Color(0.72, 0.62, 0.95), Color(0.55, 0.8, 0.95), Color(1.0, 0.8, 0.5)],
	"murs": Color(1.0, 0.96, 0.9), "longue_vue": Color(0.62, 0.72, 0.95),
}
const GUIMAUVE_CRUE := Color(1.0, 0.99, 0.96)
const GUIMAUVE_DOREE := Color(0.93, 0.66, 0.36)

## Le feu, le cycle du jour, le décor de la nuit, les animaux, les enfants, l'étang.
var feu: FeuDeCamp
var cycle: CycleJour
var decor_nuit: DecorNuit
var animaux: AnimauxVillage
var enfants: EnfantsCamp
var etang: ZoneEau
var joueuse: Joueuse
## Les actions du lieu (posées par principal.gd) : la guimauve s'y assoit, le sommeil s'y allonge.
var actions: ActionsMaison
## Ce sur quoi elle s'assoit ou s'allonge (format de Village.sieges) : la bûche libre, le banc du
## belvédère, le sac de couchage ; et les bûches des enfants (EnfantsCamp).
var sieges: Array[Dictionary] = []
var buches_enfants: Array[Dictionary] = []
## Retours iPad : ce qu'on ne traverse pas (tests) : { nom, obstacle } (format de Interieur.obstacles),
## chacun avec sa collision « pour sauter seulement ».
var bloquants: Array[Dictionary] = []
## Les deux traces du sentier, lissées (x, z).
var sentier: Array = []
## Ce qu'elle fait : « » (rien), « allumer », « guimauve », « dormir » ; la phase et son temps.
var geste := ""
var phase := ""
var temps_phase := 0.0
## Ce qui s'est passé (tests) : guimauves mangées, nuits dormies.
var guimauves := 0
var nuits := 0

var _decor: Assembleur
var _sol: Assembleur
var _collisions_saut: StaticBody3D
## Les rochers ajustés à leur modèle : des obstacles ajoutés après la nature (ils ne changent pas où
## elle a été posée).
var _obstacles_rochers: Array[Dictionary] = []
var _hauteurs := PackedFloat32Array()
var _faces := PackedVector3Array()
var _tranches := {}
var _herbe := {}
var _fleurs := {}
var _hasard := RandomNumberGenerator.new()
var _matiere_cascade: ShaderMaterial
var _baton: Node3D
var _cuisson := 0.0
var _bouchees := 0
var _bulle: Label3D
var _temps_bulle := 0.0
var _zzz: Label3D
var _nuit_par_sommeil := false
var _temps := 0.0


## Construit la montagne.
static func creer_montagne() -> Montagne:
	var m := Montagne.new()
	m.name = "Montagne"
	m.charger(NUMERO)
	return m


func charger(n: int) -> bool:
	numero = n
	nom = NOM
	position = Vector3(0.0, DECALAGE, 0.0)
	taille = Vector3(MARCHE.size.x, 30.0, MARCHE.size.y)
	salles = [{"section": "montagne", "nom": NOM, "centre": Vector3(MARCHE.get_center().x, 0.0, MARCHE.get_center().y),
			"taille": taille, "ouvertures": []}]
	point_porte = PORTE
	point_entree = Vector3(0.0, BAS + 0.05, PORTE.z - 3.0)
	regard_entree = PI
	_hasard.seed = 1111
	_collisions = StaticBody3D.new()
	_collisions.name = "Collisions"
	add_child(_collisions)
	_collisions_saut = StaticBody3D.new()
	_collisions_saut.name = "CollisionsSaut"
	_collisions_saut.collision_layer = Joueuse.COUCHE_SAUT
	_collisions_saut.collision_mask = 0
	add_child(_collisions_saut)
	_decor = Assembleur.new()
	_decor.couleurs = Village.PALETTE
	_sol = Assembleur.new()
	var ciel := Village.ciel_et_soleil()
	for noeud in ciel:
		add_child(noeud)
	sentier = [_lisser(SENTIER_BAS), _lisser(SENTIER_HAUT)]
	_construire_terrain()
	_construire_lointain()
	_construire_sentier()
	_construire_etang()
	_construire_camp()
	_construire_belvedere()
	_construire_porte()
	_construire_panneaux()
	_construire_nature()
	obstacles.append_array(_obstacles_rochers)
	_construire_murs()
	_finir()
	_construire_nuit(ciel[0] as WorldEnvironment, ciel[1] as DirectionalLight3D)
	enfants = EnfantsCamp.new()
	enfants.name = "Enfants"
	add_child(enfants)
	enfants.construire(self)
	_construire_bulles()
	return true


## Les animaux, une fois dans l'arbre (la carte des passages lit l'étang dans le monde).
func _ready() -> void:
	if animaux == null:
		_construire_animaux()


## Un point est « dans la montagne » s'il est dans le rectangle où l'on marche (pas de plafond).
func piece_de(p: Vector3, marge := 0.0) -> int:
	return 0 if MARCHE.grow(-marge).has_point(Vector2(p.x, p.z)) and p.y > BAS - 2.0 and p.y < 30.0 else -1


func montrer_murs(_p: Vector3) -> void:
	pass


# ---------------------------------------------------------------------------------------
# Le relief
# ---------------------------------------------------------------------------------------

## Hauteur lisse du terrain (m, repère de la montagne) en (x, z) : la forme que suit la grille.
static func hauteur_base(x: float, z: float) -> float:
	var h := 0.0
	if z >= Z_ENTREE:
		h = BAS
	elif z >= Z_CAMP_SUD:
		h = BAS * _rampe((z - Z_CAMP_SUD) / (Z_ENTREE - Z_CAMP_SUD))
	elif z >= Z_CAMP_NORD:
		h = 0.0
	elif z >= Z_SOMMET:
		h = SOMMET * _rampe((Z_CAMP_NORD - z) / (Z_CAMP_NORD - Z_SOMMET))
	else:
		h = SOMMET
	if z < Z_BORD:
		h -= CHUTE * smoothstep(0.0, 1.0, (Z_BORD - z) / 6.0)
	# Les crêtes de chaque côté (elles s'ouvrent sur la vallée, loin au nord).
	h += CRETES * smoothstep(0.0, 1.0, (absf(x) - 20.0) / 14.0) * smoothstep(-80.0, -50.0, z)
	# Des ondulations douces, sur les pentes seulement.
	h += 0.45 * _pente(z) * sin(x * 0.29 + z * 0.13) * sin(z * 0.21 - x * 0.07)
	# La butte de la cascade, et le creux de l'étang.
	h += HAUTEUR_BUTTE * exp(-Vector2(x, z).distance_squared_to(BUTTE) / (2.0 * LARGEUR_BUTTE * LARGEUR_BUTTE))
	var r := Vector2(x, z).distance_to(ETANG)
	if r < RAYON_ETANG:
		h -= FOND_ETANG * smoothstep(RAYON_ETANG, RAYON_ETANG - 1.0, r)
	return h


## Une rampe douce de 0 à 1 (moitié droite, moitié en S : on ne sent pas les raccords).
static func _rampe(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return lerpf(t, smoothstep(0.0, 1.0, t), 0.5)


## 1 au milieu d'une pente, 0 sur les replats (l'entrée, le camp, le sommet).
static func _pente(z: float) -> float:
	if z > Z_CAMP_SUD and z < Z_ENTREE:
		return sin(PI * (z - Z_CAMP_SUD) / (Z_ENTREE - Z_CAMP_SUD))
	if z < Z_CAMP_NORD and z > Z_SOMMET:
		return sin(PI * (Z_CAMP_NORD - z) / (Z_CAMP_NORD - Z_SOMMET))
	return 0.0


## Le relief au loin (hors de la grille) : la même forme, plus les montagnes autour, les sommets au nord
## et des collines au sud ; la vallée au nord, à plat, autour du lac et du village.
static func hauteur_loin(x: float, z: float) -> float:
	var h := hauteur_base(x, z)
	h += 34.0 * smoothstep(42.0, 120.0, absf(x)) * (0.75 + 0.25 * sin(z * 0.045 + x * 0.02))
	h += 48.0 * smoothstep(-145.0, -182.0, z) * (0.6 + 0.4 * sin(x * 0.05 + 0.7))
	h += 12.0 * smoothstep(50.0, 120.0, z) * (0.7 + 0.3 * sin(x * 0.06))
	if z < -50.0:
		var calme := smoothstep(RAYON_LAC + 4.0, RAYON_LAC + 14.0, Vector2(x, z).distance_to(LAC)) \
				* smoothstep(18.0, 30.0, Vector2(x, z).distance_to(VILLAGE_LOIN))
		h += 1.2 * sin(x * 0.11) * sin(z * 0.09) * calme * smoothstep(-50.0, -70.0, z)
	return h


## Hauteur du sol (m, repère de la montagne) en (x, z) : exactement celle du maillage (et des collisions).
func hauteur_sol(p: Vector2) -> float:
	var fx := p.x - GRILLE.position.x
	var fz := p.y - GRILLE.position.y
	var nx := int(GRILLE.size.x)
	var nz := int(GRILLE.size.y)
	if _hauteurs.is_empty() or fx < 0.0 or fz < 0.0 or fx >= nx or fz >= nz:
		return hauteur_base(p.x, p.y)
	var i := int(fx)
	var k := int(fz)
	fx -= i
	fz -= k
	var h00 := _hauteurs[k * (nx + 1) + i]
	var h10 := _hauteurs[k * (nx + 1) + i + 1]
	var h01 := _hauteurs[(k + 1) * (nx + 1) + i]
	var h11 := _hauteurs[(k + 1) * (nx + 1) + i + 1]
	# Les deux triangles de la case : la diagonale va de (0, 0) à (1, 1).
	if fz >= fx:
		return h00 + fz * (h01 - h00) + fx * (h11 - h01)
	return h00 + fx * (h10 - h00) + fz * (h11 - h10)


## La hauteur du sol dans le monde sous (x, z) du monde (les compagnons).
func sol_monde(p: Vector2) -> float:
	return hauteur_sol(p) + global_position.y if is_inside_tree() else hauteur_sol(p) + DECALAGE


## Distance (m, à plat) au sentier le plus proche.
func distance_sentier(p: Vector2) -> float:
	var d := INF
	for trace: Array in sentier:
		for i in trace.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, trace[i], trace[i + 1])
			d = minf(d, p.distance_to(q))
	return d


static func _lisser(points: Array) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for i in points.size() - 1:
		var p0: Vector2 = points[maxi(i - 1, 0)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[i + 1]
		var p3: Vector2 = points[mini(i + 2, points.size() - 1)]
		var n := maxi(2, int(ceil(p1.distance_to(p2) / 0.5)))
		for k in n:
			var t := float(k) / n
			r.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
					+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	r.append(points[-1])
	return r


## La normale lisse du relief en (x, z) (différences de `pas` m) : celui de la grille, ou du lointain.
static func _normale(x: float, z: float, pas: float, loin := false) -> Vector3:
	if loin:
		return Vector3(hauteur_loin(x - pas, z) - hauteur_loin(x + pas, z), 2.0 * pas,
				hauteur_loin(x, z - pas) - hauteur_loin(x, z + pas)).normalized()
	return Vector3(hauteur_base(x - pas, z) - hauteur_base(x + pas, z), 2.0 * pas,
			hauteur_base(x, z - pas) - hauteur_base(x, z + pas)).normalized()


# ---------------------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------------------

## Le terrain : une grille de 1 m (normales lisses, couleurs des sommets), et son maillage de collision là
## où l'on marche.
func _construire_terrain() -> void:
	var nx := int(GRILLE.size.x)
	var nz := int(GRILLE.size.y)
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for k in nz + 1:
		for i in nx + 1:
			var x := GRILLE.position.x + i
			var z := GRILLE.position.y + k
			var h := hauteur_base(x, z)
			_hauteurs.append(h)
			var n := _normale(x, z, 1.0)
			sommets.append(Vector3(x, h, z))
			normales.append(n)
			couleurs.append(_couleur_sol(x, z, h, n))
	for k in nz:
		for i in nx:
			var a := k * (nx + 1) + i
			var b := a + 1
			var c := a + nx + 2
			var d := a + nx + 1
			indices.append_array([a, b, c, a, c, d])
			var x := GRILLE.position.x + i
			var z := GRILLE.position.y + k
			if MARCHE.grow(2.0).has_point(Vector2(x + 0.5, z + 0.5)):
				_faces.append_array([sommets[a], sommets[b], sommets[c], sommets[a], sommets[c], sommets[d]])
	var mi := _instance_maillage("Terrain", sommets, normales, couleurs, indices)
	add_child(mi)


func _couleur_sol(x: float, z: float, h: float, n: Vector3) -> Color:
	var p := Vector2(x, z)
	var c: Color = (COULEURS["herbe"] as Color).lerp(COULEURS["herbe_b"], 0.5 + 0.5 * sin(x * 0.37 + z * 0.23) * sin(z * 0.31))
	c = c.lerp(COULEURS["herbe_haut"], smoothstep(2.0, 9.0, h))
	c = c.lerp(COULEURS["roche"], smoothstep(0.82, 0.62, n.y))
	c = c.lerp(COULEURS["terre"], smoothstep(RAYON_CLAIRIERE, RAYON_CLAIRIERE - 2.2, p.distance_to(CLAIRIERE)) * 0.55)
	c = c.lerp(COULEURS["sable"], smoothstep(RAYON_ETANG + 0.9, RAYON_ETANG, p.distance_to(ETANG)))
	return c


func _instance_maillage(nom_noeud: String, sommets: PackedVector3Array, normales: PackedVector3Array, couleurs: PackedColorArray,
		indices: PackedInt32Array) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sommets
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_COLOR] = couleurs
	arrays[Mesh.ARRAY_INDEX] = indices
	var maillage := ArrayMesh.new()
	maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	maillage.surface_set_material(0, Assembleur.matiere_couleurs())
	var mi := MeshInstance3D.new()
	mi.name = nom_noeud
	mi.mesh = maillage
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Le lointain : une grille large aux mailles qui grandissent (elle passe un peu sous le terrain sur ses
## bords, pour ne laisser aucune fente), la vallée, le lac, des sapins et le village tout petit.
func _construire_lointain() -> void:
	var xs := _coordonnees(GRILLE.position.x, GRILLE.end.x, -190.0, 190.0)
	var zs := _coordonnees(GRILLE.position.y, GRILLE.end.y, -185.0, 150.0)
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	var dedans := GRILLE.grow(-4.0)
	for z: float in zs:
		for x: float in xs:
			var h := hauteur_loin(x, z)
			if x > GRILLE.position.x + 0.01 and x < GRILLE.end.x - 0.01 and z > GRILLE.position.y + 0.01 and z < GRILLE.end.y - 0.01:
				h -= 0.6
			var n := _normale(x, z, 2.0, true)
			sommets.append(Vector3(x, h, z))
			normales.append(n)
			var c := _couleur_sol(x, z, h, n)
			c = c.lerp(COULEURS["roche"], smoothstep(12.0, 22.0, h) * 0.8)
			c = c.lerp(COULEURS["neige"], smoothstep(24.0, 30.0, h))
			couleurs.append(c)
	var nx := xs.size()
	for k in zs.size() - 1:
		for i in nx - 1:
			if xs[i] >= dedans.position.x and xs[i + 1] <= dedans.end.x and zs[k] >= dedans.position.y and zs[k + 1] <= dedans.end.y:
				continue
			var a := k * nx + i
			indices.append_array([a, a + 1, a + nx + 1, a, a + nx + 1, a + nx])
	add_child(_instance_maillage("Lointain", sommets, normales, couleurs, indices))
	# Le lac, des sapins sur les pentes, le village au fond de la vallée.
	var loin := Assembleur.new()
	var lac := CylinderMesh.new()
	lac.top_radius = RAYON_LAC
	lac.bottom_radius = RAYON_LAC
	lac.height = 0.1
	lac.radial_segments = 28
	lac.rings = 1
	loin.ajouter_forme(lac, Transform3D(Basis.IDENTITY, Vector3(LAC.x, SOMMET - CHUTE + 0.15, LAC.y)), COULEURS["lac"])
	var sapin := CylinderMesh.new()
	sapin.top_radius = 0.0
	sapin.bottom_radius = 1.7
	sapin.height = 5.5
	sapin.radial_segments = 6
	sapin.rings = 1
	var poses := 0
	var essais := 0
	while poses < 300 and essais < 4000:
		essais += 1
		var p := Vector2(_hasard.randf_range(-150.0, 150.0), _hasard.randf_range(-165.0, 120.0))
		if GRILLE.grow(2.0).has_point(p) or p.distance_to(LAC) < RAYON_LAC + 3.0 or p.distance_to(VILLAGE_LOIN) < 22.0:
			continue
		var h := hauteur_loin(p.x, p.y)
		if h > 18.0:
			continue
		var t := _hasard.randf_range(0.8, 1.4)
		loin.ajouter_forme(sapin, Transform3D(Basis.from_scale(Vector3.ONE * t), Vector3(p.x, h + 2.6 * t, p.y)),
				(COULEURS["sapin_loin"] as Color).darkened(_hasard.randf() * 0.12))
		poses += 1
	_village_lointain(loin)
	var mi := loin.instance("LointainDecor")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Les lignes de la grille du lointain : tous les 4 m sur la grille du terrain, puis de plus en plus loin.
static func _coordonnees(debut: float, fin: float, loin_debut: float, loin_fin: float) -> Array[float]:
	var r: Array[float] = []
	var v := debut
	while v <= fin + 0.01:
		r.append(v)
		v += 4.0
	var pas := 4.0
	v = debut
	while v > loin_debut:
		pas = minf(pas * 1.22, 24.0)
		v -= pas
		r.push_front(v)
	pas = 4.0
	v = fin
	while v < loin_fin:
		pas = minf(pas * 1.22, 24.0)
		v += pas
		r.append(v)
	return r


## Le village vu de très loin : une place, la fontaine, des maisons pastel aux toits pointus, des arbres.
func _village_lointain(a: Assembleur) -> void:
	var c := VILLAGE_LOIN
	var y := hauteur_loin(c.x, c.y)
	var place := CylinderMesh.new()
	place.top_radius = 8.0
	place.bottom_radius = 8.0
	place.height = 0.3
	place.radial_segments = 16
	place.rings = 1
	a.ajouter_forme(place, Transform3D(Basis.IDENTITY, Vector3(c.x, y + 0.1, c.y)), Color(0.86, 0.8, 0.7))
	var fontaine := CylinderMesh.new()
	fontaine.top_radius = 1.6
	fontaine.bottom_radius = 1.9
	fontaine.height = 1.2
	fontaine.radial_segments = 10
	fontaine.rings = 1
	a.ajouter_forme(fontaine, Transform3D(Basis.IDENTITY, Vector3(c.x, y + 0.6, c.y)), Color(0.86, 0.88, 0.98))
	var toits: Array = COULEURS["toits"]
	for k in 8:
		var angle := TAU * k / 8.0 + 0.3
		var p := c + Vector2(cos(angle), sin(angle)) * 14.0
		var hp := hauteur_loin(p.x, p.y)
		var corps := BoxMesh.new()
		corps.size = Vector3(5.0, 4.0, 5.0)
		var tourne := Basis(Vector3.UP, -angle)
		a.ajouter_forme(corps, Transform3D(tourne, Vector3(p.x, hp + 2.0, p.y)), COULEURS["murs"])
		var toit := CylinderMesh.new()
		toit.top_radius = 0.0
		toit.bottom_radius = 4.3
		toit.height = 3.0
		toit.radial_segments = 4
		toit.rings = 1
		a.ajouter_forme(toit, Transform3D(tourne * Basis(Vector3.UP, PI * 0.25), Vector3(p.x, hp + 5.5, p.y)), toits[k % toits.size()])
	var arbre := SphereMesh.new()
	arbre.radius = 2.0
	arbre.height = 3.6
	arbre.radial_segments = 8
	arbre.rings = 4
	for k in 10:
		var angle := TAU * k / 10.0
		var p := c + Vector2(cos(angle), sin(angle)) * 23.0
		a.ajouter_forme(arbre, Transform3D(Basis.IDENTITY, Vector3(p.x, hauteur_loin(p.x, p.y) + 1.5, p.y)), Color(0.56, 0.83, 0.52))


## Le sentier : un ruban de terre claire posé sur le terrain (trois sommets de large).
func _construire_sentier() -> void:
	for trace: Array in sentier:
		var rangs: Array = []
		for i in trace.size():
			var p: Vector2 = trace[i]
			var t: Vector2 = (trace[mini(i + 1, trace.size() - 1)] - trace[maxi(i - 1, 0)]).normalized()
			var n := Vector2(-t.y, t.x) * LARGEUR_SENTIER * 0.5
			var rang: Array[Vector3] = []
			for q: Vector2 in [p + n, p, p - n]:
				rang.append(Vector3(q.x, hauteur_sol(q) + 0.04, q.y))
			rangs.append(rang)
		for i in rangs.size() - 1:
			for j in 2:
				_quad(_sol, rangs[i][j], rangs[i + 1][j], rangs[i + 1][j + 1], rangs[i][j + 1], COULEURS["sentier"], Vector3.UP)


## L'étang (on y patauge) et sa cascade, qui descend de la butte.
func _construire_etang() -> void:
	etang = ZoneEau.cercle(Vector3(ETANG.x, NIVEAU_ETANG, ETANG.y), RAYON_ETANG, FOND_ETANG + 0.1)
	etang.name = "Etang"
	etang.couleur_bord = Color(0.66, 0.9, 0.98)
	etang.couleur_fond = Color(0.42, 0.76, 0.94)
	add_child(etang)
	var surface := etang.construire_surface(func(p: Vector3) -> float: return NIVEAU_ETANG - hauteur_sol(Vector2(p.x, p.z)))
	(surface.material_override as ShaderMaterial).set_shader_parameter("ecume", 0.08)
	# La cascade : un ruban sur la pente de la butte, du haut jusqu'à l'eau.
	var haut := Vector2(-20.9, 0.65)
	var bas := Vector2(-17.25, 0.78)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var cote := Vector2(-(bas - haut).normalized().y, (bas - haut).normalized().x)
	var rangs: Array = []
	for k in n + 1:
		var s := float(k) / n
		var p := haut.lerp(bas, s)
		var largeur := lerpf(0.55, 0.95, s)
		var y_eau := maxf(hauteur_sol(p) + 0.07, NIVEAU_ETANG + 0.02)
		rangs.append([Vector3(p.x + cote.x * largeur * 0.5, y_eau, p.y + cote.y * largeur * 0.5),
				Vector3(p.x - cote.x * largeur * 0.5, y_eau, p.y - cote.y * largeur * 0.5), s])
	for k in n:
		for v: Array in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]:
			var r: Array = rangs[v[0]]
			st.set_uv(Vector2(float(v[1]), r[2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(r[v[1]])
	var cascade := MeshInstance3D.new()
	cascade.name = "Cascade"
	cascade.mesh = st.commit()
	_matiere_cascade = ShaderMaterial.new()
	_matiere_cascade.shader = preload("res://scripts/monde/cascade.gdshader")
	cascade.material_override = _matiere_cascade
	cascade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cascade)
	# Des pierres de chaque côté de la cascade, et autour de la source.
	for p: Vector2 in [Vector2(-20.6, -0.2), Vector2(-20.5, 1.5), Vector2(-18.8, -0.1), Vector2(-18.6, 1.6), Vector2(-21.7, 0.6)]:
		var angle := _hasard.randf() * TAU
		var t := Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * _hasard.randf_range(1.8, 2.6)), Vector3(p.x, hauteur_sol(p) - 0.08, p.y))
		_decor.ajouter_modele("res://assets/kenney/nature-kit/rock_smallA.glb", t)
		_rocher("res://assets/kenney/nature-kit/rock_smallA.glb", t, angle)


## Le camp : le foyer, les trois bûches, la tente, le sac de couchage, un tas de bois.
func _construire_camp() -> void:
	FeuDeCamp.decor(_decor, FEU)
	feu = FeuDeCamp.new()
	feu.name = "FeuDeCamp"
	feu.position = FEU
	add_child(feu)
	_cylindre(Vector2(FEU.x, FEU.z), FeuDeCamp.RAYON_PIERRES + 0.12, 0.5)
	_rehausser("le feu")
	# Les bûches (log.glb couché, le long de z) : on s'y assoit face au feu.
	var chemin := "res://assets/kenney/nature-kit/log.glb"
	var boite := Assembleur.boite_modele(chemin)
	for k in BUCHES.size():
		var c: Vector2 = BUCHES[k][0]
		var vers: Vector2 = BUCHES[k][1]
		var devant := Vector3(vers.x, 0.0, vers.y)
		# Le long axe du modèle (z) en travers du regard.
		var angle := 0.0 if absf(vers.x) > 0.5 else PI * 0.5
		var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * ECHELLE_BUCHE)
		var centre_modele := boite.get_center() * Vector3(1, 0, 1)
		var t := Transform3D(base, Vector3(c.x, 0.0, c.y) - base * centre_modele)
		_decor.ajouter_modele(chemin, t, Color(1.0, 0.97, 0.94))
		var demi := Vector2(boite.size.x, boite.size.z) * ECHELLE_BUCHE * 0.5
		_boite(c, demi, angle, (boite.end.y) * ECHELLE_BUCHE)
		_rehausser("la bûche %d" % k)
		var e := {"id": "buche:%d" % k, "action": "s_asseoir", "modele": "buche", "objet": -1, "sur_meuble": false,
				"boite": t * boite, "chemin": chemin, "modele_transformation": t, "devant": devant, "tete": -devant,
				"dessus": boite.end.y * ECHELLE_BUCHE, "taille": Vector2(boite.size.z, boite.size.x) * ECHELLE_BUCHE}
		if k < 2:
			buches_enfants.append(e)
		else:
			sieges.append(e)
	_construire_sac()
	_construire_tente()
	# Un petit tas de bois près de la tente.
	var bout := CylinderMesh.new()
	bout.top_radius = 0.07
	bout.bottom_radius = 0.07
	bout.height = 0.8
	bout.radial_segments = 6
	bout.rings = 1
	var tas := Vector2(6.0, -6.6)
	for k in 5:
		var y := 0.08 + (0.13 if k >= 3 else 0.0)
		var dx := -0.15 * 1.5 + (k % 3) * 0.15 + (0.075 if k >= 3 else 0.0)
		_decor.ajouter_forme(bout, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(tas.x + dx, y, tas.y)),
				COULEURS["bois"] if k % 2 == 0 else COULEURS["bois_clair"])
	_boite(tas, Vector2(0.4, 0.3), 0.0, 0.3)
	_rehausser("le tas de bois")


## Le sac de couchage (on s'y allonge : « Dormir près du feu ») : le sac, son rabat ouvert, l'oreiller.
func _construire_sac() -> void:
	var c: Vector2 = SAC["centre"]
	var tete := Vector3(SAC["tete"].x, 0.0, SAC["tete"].y).normalized()
	var taille_sac: Vector2 = SAC["taille"]
	var dessus: float = SAC["dessus"]
	var base := Basis(Vector3.UP, atan2(tete.x, tete.z))
	var centre := Vector3(c.x, 0.0, c.y)
	var ajouter := func(t: Vector3, p: Vector3, couleur: Color) -> void:
		var b := BoxMesh.new()
		b.size = t
		_decor.ajouter_forme(b, Transform3D(base, centre + base * p), couleur)
	ajouter.call(Vector3(taille_sac.x, dessus, taille_sac.y), Vector3(0, dessus * 0.5, 0), COULEURS["sac"])
	ajouter.call(Vector3(taille_sac.x * 0.96, 0.03, taille_sac.y * 0.55), Vector3(0, dessus + 0.012, -taille_sac.y * 0.2), COULEURS["sac_b"])
	ajouter.call(Vector3(taille_sac.x * 0.75, 0.08, 0.28), Vector3(0, dessus + 0.035, taille_sac.y * 0.5 - 0.2), COULEURS["oreiller"])
	# Le profil du dessus (du pied à la tête, ActionsMaison.PAS_PROFIL) : l'oreiller au bout.
	var profil := PackedFloat32Array()
	var longueur := taille_sac.y
	for k in int(floor(longueur / ActionsMaison.PAS_PROFIL)) + 1:
		var a := -longueur * 0.5 + k * ActionsMaison.PAS_PROFIL
		profil.append(dessus + (0.075 if a > longueur * 0.5 - 0.34 else 0.0))
	var demi := Vector3(taille_sac.x * 0.5, 0.0, taille_sac.y * 0.5)
	var boite := AABB(centre - Vector3(maxf(demi.x, demi.z), 0.0, maxf(demi.x, demi.z)),
			Vector3(maxf(demi.x, demi.z) * 2.0, dessus, maxf(demi.x, demi.z) * 2.0))
	sieges.append({"id": "sac", "action": "s_allonger", "modele": "sac", "objet": -1, "sur_meuble": false, "boite": boite,
			"devant": -tete, "tete": tete, "dessus": dessus, "taille": taille_sac, "profil": profil, "texte": "Dormir près du feu"})


## La tente, tournée vers le feu : deux pans, le fond, l'entrée ouverte (deux rabats relevés), un tapis.
func _construire_tente() -> void:
	var c: Vector2 = TENTE["centre"]
	var vers := (Vector2(FEU.x, FEU.z) - c).normalized()
	var base := Basis(Vector3.UP, atan2(vers.x, vers.y))
	var o := Vector3(c.x, 0.0, c.y)
	var l: float = TENTE["largeur"] * 0.5
	var p: float = TENTE["profondeur"] * 0.5
	var h: float = TENTE["hauteur"]
	var pt := func(x: float, y: float, z: float) -> Vector3:
		return o + base * Vector3(x, y, z)
	# Les deux pans (le long de z local, l'entrée en +z, vers le feu).
	_quad(_decor, pt.call(-l, 0.02, p), pt.call(-l, 0.02, -p), pt.call(0, h, -p), pt.call(0, h, p), COULEURS["tente"], base * Vector3(-1, 1, 0))
	_quad(_decor, pt.call(l, 0.02, p), pt.call(0, h, p), pt.call(0, h, -p), pt.call(l, 0.02, -p), COULEURS["tente"], base * Vector3(1, 1, 0))
	# Le dedans des pans (on voit l'intérieur par l'entrée), un peu plus sombre.
	_quad(_decor, pt.call(-l + 0.02, 0.03, p), pt.call(0, h - 0.03, p), pt.call(0, h - 0.03, -p), pt.call(-l + 0.02, 0.03, -p),
			COULEURS["tente_dedans"], base * Vector3(1, -1, 0))
	_quad(_decor, pt.call(l - 0.02, 0.03, p), pt.call(l - 0.02, 0.03, -p), pt.call(0, h - 0.03, -p), pt.call(0, h - 0.03, p),
			COULEURS["tente_dedans"], base * Vector3(-1, -1, 0))
	# Le fond fermé (dehors et dedans), le tapis de sol.
	_quad(_decor, pt.call(-l, 0.02, -p), pt.call(l, 0.02, -p), pt.call(0, h, -p), pt.call(0, h, -p), COULEURS["tente_b"], base * Vector3(0, 0, -1))
	_quad(_decor, pt.call(-l, 0.02, -p + 0.02), pt.call(0, h, -p + 0.02), pt.call(l, 0.02, -p + 0.02), pt.call(l, 0.02, -p + 0.02),
			COULEURS["tente_dedans"], base * Vector3(0, 0, 1))
	_quad(_decor, pt.call(-l + 0.1, 0.03, p), pt.call(l - 0.1, 0.03, p), pt.call(l - 0.1, 0.03, -p), pt.call(-l + 0.1, 0.03, -p),
			COULEURS["sac_b"], Vector3.UP)
	# Les rabats de l'entrée, relevés de chaque côté, et le bourrelet du faîte.
	for s: float in [-1.0, 1.0]:
		_quad(_decor, pt.call(0, h, p), pt.call(s * l, 0.02, p), pt.call(s * l * 1.15, 0.35, p + 0.35), pt.call(s * 0.25, h * 0.8, p + 0.3),
				COULEURS["tente_b"], base * Vector3(0, 0, 1))
		_quad(_decor, pt.call(0, h, p), pt.call(s * 0.25, h * 0.8, p + 0.3), pt.call(s * l * 1.15, 0.35, p + 0.35), pt.call(s * l, 0.02, p),
				COULEURS["tente_b"].darkened(0.08), base * Vector3(0, 0, -1))
	AireDeJeux._tube(_decor, pt.call(0, h, -p - 0.05), pt.call(0, h, p + 0.05), 0.035, COULEURS["tente_b"])
	for z: float in [-p - 0.08, p + 0.08]:
		AireDeJeux._tube(_decor, pt.call(0, 0.0, z), pt.call(0, h + 0.15, z), 0.025, COULEURS["bois"])
	_boite(c, Vector2(l, p), atan2(vers.x, vers.y), h)
	bloquants.append({"nom": "la tente", "obstacle": obstacles[obstacles.size() - 1]})


## Le belvédère, en haut : le banc face à la vallée, la longue-vue, la barrière de bois au bord.
func _construire_belvedere() -> void:
	var banc := Village.DOSSIER_VILLE + "stall-bench.glb"
	_garder_matieres(banc)
	var echelle := 2.0
	var boite_banc := Assembleur.boite_modele(banc)
	var vers := Vector2(0.0, -1.0)
	var angle := atan2(-vers.y, vers.x)
	var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle)
	var sol := hauteur_sol(BANC)
	var centre_modele := boite_banc.get_center() * Vector3(1, 0, 1)
	var t := Transform3D(base, Vector3(BANC.x, sol, BANC.y) - base * centre_modele)
	_decor.ajouter_modele(banc, t)
	_boite(BANC, Vector2(boite_banc.size.x, boite_banc.size.z) * echelle * 0.5, angle, 0.6, sol)
	_rehausser("le banc", sol)
	var devant := Vector3(vers.x, 0.0, vers.y)
	sieges.append({"id": "banc:0", "action": "s_asseoir", "modele": "banc", "objet": -1, "sur_meuble": false,
			"boite": t * boite_banc, "chemin": banc, "modele_transformation": t, "devant": devant, "tete": -devant,
			"dessus": sol + boite_banc.end.y * echelle, "taille": Vector2(boite_banc.size.z, boite_banc.size.x) * echelle, "sol": sol})
	# La longue-vue : trois pieds, la lunette tournée vers la vallée.
	var pied := Vector3(LONGUE_VUE.x, hauteur_sol(LONGUE_VUE), LONGUE_VUE.y)
	var tete := pied + Vector3(0, 1.05, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		AireDeJeux._tube(_decor, pied + Vector3(cos(a) * 0.32, 0.0, sin(a) * 0.32), tete, 0.025, COULEURS["bois"])
	var lunette := CylinderMesh.new()
	lunette.top_radius = 0.06
	lunette.bottom_radius = 0.09
	lunette.height = 0.7
	lunette.radial_segments = 10
	lunette.rings = 1
	_decor.ajouter_forme(lunette, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.25), tete + Vector3(0, 0.1, -0.1)), COULEURS["longue_vue"])
	_cylindre(LONGUE_VUE, 0.3, 1.3, pied.y)
	_rehausser("la longue-vue", pied.y)
	# La barrière au bord de la falaise : des poteaux et deux lisses, tout le long.
	var x := MARCHE.position.x
	var precedent := Vector3.INF
	while x <= MARCHE.end.x + 0.01:
		var p := Vector3(x, hauteur_sol(Vector2(x, Z_BARRIERE)), Z_BARRIERE)
		AireDeJeux._tube(_decor, p - Vector3(0, 0.1, 0), p + Vector3(0, 1.0, 0), 0.06, COULEURS["bois"])
		if precedent != Vector3.INF:
			for y: float in [0.45, 0.85]:
				AireDeJeux._tube(_decor, precedent + Vector3(0, y, 0), p + Vector3(0, y, 0), 0.04, COULEURS["bois_clair"])
		precedent = p
		x += 2.3


## La porte de sortie, en bas : deux poteaux de bois, une planche « Village » ; la zone qu'on touche.
func _construire_porte() -> void:
	var p := PORTE
	for dx: float in [-1.5, 1.5]:
		AireDeJeux._tube(_decor, p + Vector3(dx, -0.1, 0), p + Vector3(dx, 2.7, 0), 0.12, COULEURS["bois"])
		_boite(Vector2(p.x + dx, p.z), Vector2(0.15, 0.15), 0.0, 2.7, p.y)
	var planche := BoxMesh.new()
	planche.size = Vector3(3.5, 0.5, 0.12)
	_decor.ajouter_forme(planche, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.55, 0)), COULEURS["panneau"])
	_texte("Village", p + Vector3(0, 2.55, -0.07), PI, 64)
	porte = Area3D.new()
	porte.name = "Porte"
	porte.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	porte.collision_mask = 0
	porte.monitoring = false
	porte.monitorable = false
	porte.position = p
	var zone := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(3.0, 2.5, 0.6)
	zone.shape = boite
	zone.position = Vector3(0, 1.25, 0)
	porte.add_child(zone)
	add_child(porte)


## Les panneaux du sentier (tournés vers qui monte) : « Montagne », « Camp » et « Belvédère ».
func _construire_panneaux() -> void:
	_pancarte(Vector2(5.9, 8.4), "Camp", 0.0)
	_pancarte(Vector2(-4.2, -4.6), "Belvédère", 0.6)
	_pancarte(Vector2(1.8, 35.0), "Montagne", 0.0)


func _pancarte(p: Vector2, texte: String, angle: float) -> void:
	var sol := hauteur_sol(p)
	var base := Basis(Vector3.UP, angle)
	var pied := Vector3(p.x, sol, p.y)
	AireDeJeux._tube(_decor, pied - Vector3(0, 0.1, 0), pied + Vector3(0, 1.6, 0), 0.05, COULEURS["bois"])
	var planche := BoxMesh.new()
	planche.size = Vector3(1.3, 0.38, 0.06)
	_decor.ajouter_forme(planche, Transform3D(base, pied + Vector3(0, 1.45, 0)), COULEURS["panneau"])
	_texte(texte, pied + Vector3(0, 1.45, 0) + base * Vector3(0, 0, 0.04), angle, 44)
	_cylindre(p, 0.12, 1.6, sol)
	_rehausser("la pancarte « %s »" % texte, sol)


func _texte(texte: String, p: Vector3, angle: float, taille_police: int) -> void:
	var l := Label3D.new()
	l.name = "Panneau_" + texte.to_lower().replace("é", "e")
	l.text = texte
	l.font_size = taille_police
	l.pixel_size = 0.005
	l.modulate = Color(0.45, 0.3, 0.4)
	l.outline_size = 0
	l.position = p
	l.rotation.y = angle
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)


## Les sapins, les rochers, les fleurs et l'herbe : en tranches de TRANCHE m. Les arbres où l'on marche
## ont une collision (et un obstacle pour les animaux) ; tout autour, une forêt plus serrée cache les murs.
func _construire_nature() -> void:
	var dossier := "res://assets/kenney/nature-kit/"
	var arbres := ["tree_cone", "tree_pineRoundC", "tree_cone", "tree_default", "tree_cone", "tree_fat"]
	var pas := 3.2
	var z := GRILLE.position.y + 1.0
	while z < GRILLE.end.y - 0.5:
		var x := GRILLE.position.x + 1.0
		while x < GRILLE.end.x - 0.5:
			var p := Vector2(x + _hasard.randf_range(-1.2, 1.2), z + _hasard.randf_range(-1.2, 1.2))
			var dedans := MARCHE.grow(-0.5).has_point(p)
			var chance := 0.2 if dedans else 0.8
			if p.y < Z_BORD - 1.0:
				chance = 0.0  # la falaise
			if _hasard.randf() < chance and _place_decor(p, 2.4 if dedans else 1.2):
				var modele: String = arbres[_hasard.randi() % arbres.size()]
				var echelle := _hasard.randf_range(2.6, 3.5)
				var t := Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * echelle),
						Vector3(p.x, hauteur_sol(p) - 0.08, p.y))
				_ajouter_nature(dossier + modele + ".glb", t)
				if MARCHE.grow(1.0).has_point(p):
					_cylindre(p, 0.3, 3.0, hauteur_sol(p))
					bloquants.append({"nom": "un arbre", "obstacle": obstacles[obstacles.size() - 1]})
			x += pas
		z += pas
	# Des rochers : petits au bord du sentier (sans collision), gros sur les pentes.
	var rochers := ["rock_largeA", "rock_largeC", "rock_tallB", "rock_smallG"]
	var poses := 0
	var essais := 0
	while poses < 34 and essais < 2000:
		essais += 1
		var p := Vector2(_hasard.randf_range(GRILLE.position.x + 2.0, GRILLE.end.x - 2.0), _hasard.randf_range(Z_BORD + 1.0, GRILLE.end.y - 2.0))
		if not _place_decor(p, 2.0):
			continue
		var gros := poses % 2 == 0
		var modele: String = rochers[_hasard.randi() % rochers.size()] if gros else ["rock_smallA", "rock_smallG"][(poses >> 1) & 1]
		var echelle := _hasard.randf_range(2.2, 3.2) if gros else _hasard.randf_range(1.4, 2.2)
		var angle := _hasard.randf() * TAU
		var t := Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle), Vector3(p.x, hauteur_sol(p) - 0.15, p.y))
		_ajouter_nature(dossier + modele + ".glb", t)
		if gros and MARCHE.grow(1.0).has_point(p):
			_cylindre(p, 0.35 * echelle, 1.2, hauteur_sol(p))
		# Retours iPad : chaque rocher (petits compris) bloque à la taille de son modèle, même d'un saut.
		if MARCHE.grow(1.0).has_point(p):
			_rocher(dossier + modele + ".glb", t, angle, 0.35 * echelle if gros else 0.0)
		poses += 1
	# Les fleurs et l'herbe (MultiMesh), sur les prés.
	poses = 0
	essais = 0
	while poses < 280 and essais < 6000:
		essais += 1
		var p := Vector2(_hasard.randf_range(MARCHE.position.x, MARCHE.end.x), _hasard.randf_range(MARCHE.position.y, MARCHE.end.y))
		if _place_decor(p, 0.9) and distance_sentier(p) > LARGEUR_SENTIER:
			_ajouter_point(_fleurs, p)
			poses += 1
	poses = 0
	essais = 0
	while poses < 700 and essais < 8000:
		essais += 1
		var p := Vector2(_hasard.randf_range(MARCHE.position.x, MARCHE.end.x), _hasard.randf_range(MARCHE.position.y, MARCHE.end.y))
		if _place_decor(p, 0.4) and distance_sentier(p) > LARGEUR_SENTIER * 0.6:
			_ajouter_point(_herbe, p)
			poses += 1


## Vrai si rien n'empêche d'y poser un arbre ou un rocher (à `marge` m près) : ni le sentier, ni la
## clairière, ni l'étang et sa butte, ni le belvédère, ni l'entrée, ni un obstacle déjà posé.
func _place_decor(p: Vector2, marge: float) -> bool:
	if not GRILLE.grow(-0.5).has_point(p):
		return false
	if distance_sentier(p) < LARGEUR_SENTIER * 0.5 + marge:
		return false
	if p.distance_to(CLAIRIERE) < RAYON_CLAIRIERE + marge * 0.5:
		return false
	if p.distance_to(ETANG) < RAYON_ETANG + 1.0 + marge * 0.5 or p.distance_to(Vector2(-19.5, 0.7)) < 3.0 + marge * 0.5:
		return false
	if p.y < Z_SOMMET - 2.0 and absf(p.x) < 12.0:
		return false
	if p.y > Z_ENTREE + 3.0 and absf(p.x) < 6.0:
		return false
	for o in obstacles:
		if GrilleNavigation.dans_obstacle(o, p, marge * 0.4):
			return false
	return true


func _cle(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TRANCHE), floori(p.y / TRANCHE))


func _centre_tranche(cle: Vector2i) -> Vector3:
	return Vector3((cle.x + 0.5) * TRANCHE, 0.0, (cle.y + 0.5) * TRANCHE)


func _ajouter_nature(chemin: String, t: Transform3D) -> void:
	var cle := _cle(Vector2(t.origin.x, t.origin.z))
	if not _tranches.has(cle):
		var a := Assembleur.new()
		a.couleurs = Village.PALETTE
		_tranches[cle] = a
	(_tranches[cle] as Assembleur).ajouter_modele(chemin, t.translated(-_centre_tranche(cle)))


func _ajouter_point(table: Dictionary, p: Vector2) -> void:
	var cle := _cle(p)
	if not table.has(cle):
		table[cle] = []
	table[cle].append(Vector3(p.x, hauteur_sol(p), p.y))


## Retours iPad : la collision « pour sauter seulement » du dernier obstacle posé (`nom` pour les tests),
## de `y0` à y0 + HAUTEUR_SAUT : même empreinte, plus haute que le saut.
func _rehausser(nom_bloquant: String, y0 := 0.0) -> void:
	var o: Dictionary = obstacles[obstacles.size() - 1]
	_forme_saut(o, y0)
	bloquants.append({"nom": nom_bloquant, "obstacle": o})


## Un rocher (le modèle `chemin` posé en `t`, tourné de `angle`) : une boîte à la taille de son modèle (un
## peu moins : il est arrondi), seulement pour la joueuse (couche du saut), et un obstacle pour les animaux.
## `rayon` : son cylindre de collision (les gros), rehaussé lui aussi (on ne grimpe pas sur son bord).
func _rocher(chemin: String, t: Transform3D, angle: float, rayon := 0.0) -> void:
	var boite := Assembleur.boite_modele(chemin)
	var echelle := t.basis.get_scale().x
	var centre := t * (boite.get_center() * Vector3(1, 0, 1))
	var o := {"type": "boite", "centre": Vector2(centre.x, centre.z), "demi": Vector2(boite.size.x, boite.size.z) * echelle * 0.45,
			"angle": angle}
	# Sur une pente, le haut de la collision se compte depuis le côté le plus haut du rocher.
	var haut := t.origin.y
	for coin: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var q := Basis(Vector3.UP, angle) * Vector3(coin.x * o["demi"].x, 0.0, coin.y * o["demi"].y)
		haut = maxf(haut, hauteur_sol(Vector2(centre.x + q.x, centre.z + q.z)))
		if rayon > 0.0:
			haut = maxf(haut, hauteur_sol(Vector2(t.origin.x, t.origin.z) + coin.normalized() * rayon))
	_forme_saut(o, t.origin.y - 0.3, haut - t.origin.y + 0.3 + HAUTEUR_SAUT)
	if rayon > 0.0:
		_forme_saut({"type": "cercle", "centre": Vector2(t.origin.x, t.origin.z), "rayon": rayon}, t.origin.y - 0.3,
				haut - t.origin.y + 0.3 + HAUTEUR_SAUT)
	_obstacles_rochers.append(o)
	bloquants.append({"nom": "un rocher", "obstacle": o})


func _forme_saut(o: Dictionary, y0: float, hauteur := HAUTEUR_SAUT) -> void:
	var forme: Shape3D
	if o["type"] == "cercle":
		var cylindre := CylinderShape3D.new()
		cylindre.radius = o["rayon"]
		cylindre.height = hauteur
		forme = cylindre
	else:
		var b := BoxShape3D.new()
		b.size = Vector3(o["demi"].x * 2.0, hauteur, o["demi"].y * 2.0)
		forme = b
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = Vector3(o["centre"].x, y0 + hauteur * 0.5, o["centre"].y)
	noeud.rotation.y = o.get("angle", 0.0)
	_collisions_saut.add_child(noeud)


## Les murs invisibles autour du rectangle où l'on marche.
func _construire_murs() -> void:
	var c := MARCHE.get_center()
	for cote: Array in [[Vector3(MARCHE.size.x + 2.0, 40.0, 1.0), Vector3(c.x, 5.0, MARCHE.position.y - 0.5)],
			[Vector3(MARCHE.size.x + 2.0, 40.0, 1.0), Vector3(c.x, 5.0, MARCHE.end.y + 0.5)],
			[Vector3(1.0, 40.0, MARCHE.size.y + 2.0), Vector3(MARCHE.position.x - 0.5, 5.0, c.y)],
			[Vector3(1.0, 40.0, MARCHE.size.y + 2.0), Vector3(MARCHE.end.x + 0.5, 5.0, c.y)]]:
		var boite := BoxShape3D.new()
		boite.size = cote[0]
		_forme(boite, cote[1])


func _finir() -> void:
	var sol := _sol.instance("Sentier")
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sol)
	add_child(_decor.instance("Decor"))
	var nature := Node3D.new()
	nature.name = "Nature"
	add_child(nature)
	for cle: Vector2i in _tranches:
		var mi: MeshInstance3D = (_tranches[cle] as Assembleur).instance("Tranche_%d_%d" % [cle.x, cle.y])
		mi.position = _centre_tranche(cle)
		mi.visibility_range_end = PORTEE_ARBRES
		nature.add_child(mi)
	var touffe := Village._maillage_touffe_fleurs()
	var brin := Village._maillage_herbe()
	for cle: Vector2i in _fleurs:
		nature.add_child(_multimesh("Fleurs_%d_%d" % [cle.x, cle.y], touffe, _fleurs[cle], cle, PORTEE_FLEURS, 0.8, 1.2))
	for cle: Vector2i in _herbe:
		nature.add_child(_multimesh("Herbe_%d_%d" % [cle.x, cle.y], brin, _herbe[cle], cle, PORTEE_HERBE, 0.8, 1.4))
	var forme := ConcavePolygonShape3D.new()
	forme.set_faces(_faces)
	forme.backface_collision = true
	_forme(forme, Vector3.ZERO)


func _multimesh(nom_noeud: String, maillage: Mesh, points: Array, cle: Vector2i, portee: float, taille_min: float,
		taille_max: float) -> MultiMeshInstance3D:
	var centre := _centre_tranche(cle)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = maillage
	multi.instance_count = points.size()
	for i in points.size():
		var p: Vector3 = points[i]
		var base := Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * _hasard.randf_range(taille_min, taille_max))
		multi.set_instance_transform(i, Transform3D(base, p - centre))
	var instance := MultiMeshInstance3D.new()
	instance.name = nom_noeud
	instance.multimesh = multi
	instance.position = centre
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = portee
	return instance


## La nuit de la montagne : son cycle du jour (le ciel, le soleil), les étoiles, la lune, les lucioles
## autour de l'étang, des fleurs et du camp (la lumière du camp, c'est le feu).
func _construire_nuit(monde: WorldEnvironment, soleil: DirectionalLight3D) -> void:
	cycle = CycleJour.new()
	cycle.name = "CycleJour"
	cycle.environnement = monde.environment
	cycle.ciel = monde.environment.sky.sky_material as ProceduralSkyMaterial
	cycle.soleil = soleil
	add_child(cycle)
	decor_nuit = DecorNuit.new()
	decor_nuit.name = "DecorNuit"
	add_child(decor_nuit)
	var lanternes: Array[Vector2] = []
	var coins: Array[Vector2] = [ETANG + Vector2(0, 3.2), ETANG + Vector2(3.0, -1.5), CLAIRIERE + Vector2(-6.5, 3.0),
			CLAIRIERE + Vector2(6.0, 4.0), Vector2(-6.0, 14.0), Vector2(8.0, -14.0), Vector2(-3.0, -26.0)]
	var fenetres: Array[Transform3D] = []
	decor_nuit.construire(lanternes, 0.0, fenetres, coins, hauteur_sol)
	cycle.decor = decor_nuit
	cycle.nuit_changee.connect(_nuit_changee)
	cycle.avance.connect(_nuit_avance)
	cycle.appliquer()


func _nuit_changee(nuit: bool) -> void:
	if animaux:
		animaux.regler_nuit(nuit)
	# La nuit, le feu s'allume tout seul (le camp n'est jamais dans le noir).
	if nuit and feu and not feu.allume:
		feu.allumer(cycle.nuit == cycle.cible)
		if enfants and geste != "dormir":
			enfants.dire_evenement("soir")


func _nuit_avance(v: float) -> void:
	if feu:
		feu.regler_nuit(v)
	if _matiere_cascade:
		_matiere_cascade.set_shader_parameter("lumiere", lerpf(1.0, 0.45, v))


## Les animaux de la montagne (donnees/montagne.cfg) sur leur carte des passages.
func _construire_animaux() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER) != OK:
		push_error("Montagne : impossible de lire %s" % FICHIER)
		return
	var carte := CartePassage.new(MARCHE.grow(1.0), 0.25)
	carte.bloquer_hors_de(MARCHE.grow(-0.8))
	for o in obstacles:
		carte.ajouter_obstacle(o, 0.3)
	# Le feu et les bûches des enfants, et la butte de la cascade : personne ne s'y promène.
	carte.ajouter_obstacle({"type": "cercle", "centre": Vector2(FEU.x, FEU.z), "rayon": 2.6}, 0.0)
	carte.ajouter_obstacle({"type": "cercle", "centre": Vector2(-20.5, 0.6), "rayon": 2.4}, 0.0)
	carte.ajouter_obstacle({"type": "cercle", "centre": SAC["centre"], "rayon": 1.0}, 0.0)
	animaux = AnimauxVillage.new()
	animaux.name = "Animaux"
	add_child(animaux)
	animaux.eau = etang
	carte.ajouter_eau(etang, 0.45, 0.55)
	animaux.construire_lieu(carte, hauteur_sol, cfg.get_value("animaux", "liste", []))


## La bulle « Miam ! » au-dessus d'elle, et les « z » quand elle dort.
func _construire_bulles() -> void:
	_bulle = Label3D.new()
	_bulle.name = "Miam"
	_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bulle.font_size = 44
	_bulle.pixel_size = 0.0045
	_bulle.modulate = Color(0.36, 0.22, 0.36)
	_bulle.outline_modulate = Color(1.0, 0.98, 0.95)
	_bulle.outline_size = 22
	_bulle.no_depth_test = true
	_bulle.render_priority = 2
	_bulle.visible = false
	add_child(_bulle)
	_zzz = Label3D.new()
	_zzz.name = "Zzz"
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.text = "z Z z"
	_zzz.font_size = 48
	_zzz.pixel_size = 0.0045
	_zzz.modulate = Color(0.82, 0.78, 1.0)
	_zzz.outline_modulate = Color(0.42, 0.34, 0.62)
	_zzz.outline_size = 14
	_zzz.no_depth_test = true
	_zzz.render_priority = 2
	_zzz.visible = false
	add_child(_zzz)


# ---------------------------------------------------------------------------------------
# Outils de construction
# ---------------------------------------------------------------------------------------

## Un quadrilatère qui regarde vers `normale` (l'ordre des coins est retourné s'il le faut), dans `a`.
func _quad(a: Assembleur, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, couleur: Color, normale: Vector3) -> void:
	if (p1 - p0).cross(p2 - p0).dot(normale) < 0.0:
		var t := p1
		p1 = p3
		p3 = t
	a.ajouter_quad(p0, p1, p2, p3, couleur)


func _garder_matieres(chemin: String) -> void:
	for m: Assembleur.Morceau in Assembleur.morceaux(chemin):
		if m.matiere:
			_decor.garder_matiere(m.matiere.resource_name, m.matiere)


func _forme(forme: Shape3D, position_locale: Vector3, angle := 0.0) -> void:
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = position_locale
	noeud.rotation.y = angle
	_collisions.add_child(noeud)


func _cylindre(centre: Vector2, rayon: float, hauteur: float, y0 := 0.0) -> void:
	var forme := CylinderShape3D.new()
	forme.radius = rayon
	forme.height = hauteur
	_forme(forme, Vector3(centre.x, y0 + hauteur * 0.5, centre.y))
	obstacles.append({"type": "cercle", "centre": centre, "rayon": rayon})


func _boite(centre: Vector2, demi: Vector2, angle: float, hauteur: float, y0 := 0.0) -> void:
	var forme := BoxShape3D.new()
	forme.size = Vector3(demi.x * 2.0, hauteur, demi.y * 2.0)
	_forme(forme, Vector3(centre.x, y0 + hauteur * 0.5, centre.y), angle)
	obstacles.append({"type": "boite", "centre": centre, "demi": demi, "angle": angle})


# ---------------------------------------------------------------------------------------
# Ce qu'elle peut faire : allumer le feu, griller une guimauve, dormir près du feu
# ---------------------------------------------------------------------------------------

## La caméra (les enfants et les animaux s'animent de près, le ciel la suit) et l'oreille du feu.
func regler_camera(camera: Camera3D) -> void:
	if enfants:
		enfants.camera = camera
	if animaux:
		animaux.camera = camera
		animaux.joueuse = joueuse
	if decor_nuit:
		decor_nuit.camera = camera
	if feu:
		feu.oreille = camera


## Vrai pendant un geste qui l'occupe (allumer, la guimauve, dormir).
func en_cours() -> bool:
	return geste != ""


## Vrai si elle est assise sur une bûche du camp (ActionsMaison).
func assise_au_camp() -> bool:
	return actions != null and is_instance_valid(actions) and actions.action == "s_asseoir" \
			and str(actions.element.get("id", "")).begins_with("buche")


## Ce que le gros bouton propose depuis `p` (monde), près du feu : « Allumer le feu », puis « Faire
## griller une guimauve » ; { indice, distance, texte } ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	if joueuse == null or geste != "" or joueuse.occupee or joueuse.etat_eau != "":
		return {}
	var l := to_local(p)
	var d := Vector2(l.x, l.z).distance_to(Vector2(FEU.x, FEU.z))
	# Feu allumé, tout près de sa bûche (même par derrière) : la guimauve plutôt que « S'asseoir ».
	var k := _buche_libre()
	if feu.allume and k >= 0 and ActionsMaison.distance_a(sieges[k], l) < ActionsMaison.PORTEE_DEHORS:
		return {"indice": GUIMAUVE, "distance": -0.01, "texte": TEXTES["guimauve"]}
	if d > PORTEE_FEU:
		return {}
	# Comptée depuis un peu au-delà des pierres : le foyer passe avant le sac de couchage voisin.
	d = maxf(0.0, d - FeuDeCamp.RAYON_PIERRES - 0.6)
	if not feu.allume:
		return {"indice": ALLUMER, "distance": d, "texte": TEXTES["allumer"]}
	if k >= 0:
		return {"indice": GUIMAUVE, "distance": d, "texte": TEXTES["guimauve"]}
	return {}


## Le texte du bouton au-dessus du gros bouton : assise sur une bûche, le feu allumé, une guimauve.
func bouton_secondaire() -> String:
	return TEXTES["guimauve"] if geste == "" and feu and feu.allume and assise_au_camp() else ""


## Les cibles qu'on peut toucher (repère de la montagne) : le feu.
func cibles() -> Array:
	if geste != "" or joueuse == null:
		return []
	if not feu.allume or _buche_libre() >= 0:
		return [{"type": "montagne", "indice": ALLUMER if not feu.allume else GUIMAUVE, "position": FEU + Vector3(0, 0.4, 0)}]
	return []


## Fait le geste `k` (ALLUMER, GUIMAUVE). Faux si rien n'a commencé.
func agir(k: int) -> bool:
	if joueuse == null or not is_instance_valid(joueuse):
		return false
	match k:
		ALLUMER:
			return allumer_feu()
		GUIMAUVE:
			return griller_guimauve()
	return false


## La bûche libre (indice dans `sieges`) la plus proche d'elle, ou -1.
func _buche_libre() -> int:
	var meilleur := -1
	var d_min := INF
	var l := to_local(joueuse.global_position) if joueuse and joueuse.is_inside_tree() else Vector3.ZERO
	for k in sieges.size():
		if str(sieges[k]["id"]).begins_with("buche"):
			var d := ActionsMaison.distance_a(sieges[k], l)
			if d < d_min:
				d_min = d
				meilleur = k
	return meilleur


## « Allumer le feu » : elle se tourne vers le foyer, fait le geste, et le feu prend.
func allumer_feu() -> bool:
	if geste != "" or feu.allume or joueuse.occupee:
		return false
	geste = "allumer"
	temps_phase = 0.0
	joueuse.occupee = true
	joueuse.velocity = Vector3.ZERO
	_tourner_vers(to_global(FEU))
	var personnage := _personnage()
	if personnage:
		personnage.jouer_action("interagir")
	return true


## « Faire griller une guimauve » : elle s'assoit sur la bûche libre (si elle n'y est pas déjà), tend
## son bâton au-dessus des flammes ; la guimauve dore, puis elle la croque. Toujours réussi.
func griller_guimauve() -> bool:
	if geste != "" or not feu.allume or actions == null:
		return false
	if not assise_au_camp():
		var k := _buche_libre()
		if k < 0 or actions.action != "" or not actions.utiliser(actions.indice(str(sieges[k]["id"]))):
			return false
	geste = "guimauve"
	phase = "assise"
	temps_phase = 0.0
	_cuisson = 0.0
	_bouchees = 0
	return true


## Arrête tout de suite (monde figé, sortie) : le bâton rangé, la nuit du sommeil finie.
func arreter() -> void:
	if geste == "allumer" and joueuse and is_instance_valid(joueuse):
		joueuse.occupee = false
		if not feu.allume:
			feu.allumer()
	if geste == "dormir" and _nuit_par_sommeil and cycle.est_nuit():
		cycle.regler(false, true)
	_ranger_baton()
	_zzz.visible = false
	geste = ""
	phase = ""


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s : le geste en cours, le sommeil, les bulles.
func avancer(delta: float) -> void:
	_temps += delta
	if joueuse == null or not is_instance_valid(joueuse) or not joueuse.is_inside_tree():
		return
	temps_phase += delta
	match geste:
		"allumer":
			_avancer_allumer()
		"guimauve":
			_avancer_guimauve()
		"", "dormir":
			_avancer_sommeil()
	if _temps_bulle > 0.0:
		_temps_bulle -= delta
		_bulle.global_position = _point_tete() + Vector3(0, 0.45, 0)
		if _temps_bulle <= 0.0:
			_bulle.visible = false


func _avancer_allumer() -> void:
	if temps_phase >= DUREES["flamme"] and not feu.allume:
		feu.allumer()
		_son("feu")
		if enfants:
			enfants.dire_evenement("feu")
	if temps_phase >= DUREES["allumer"]:
		joueuse.occupee = false
		geste = ""
		var personnage := _personnage()
		if personnage and personnage.en_action():
			personnage.finir_action()


func _avancer_guimauve() -> void:
	if not assise_au_camp():
		# Elle s'est relevée : le bâton est rangé.
		_ranger_baton()
		geste = ""
		phase = ""
		return
	match phase:
		"assise":
			if temps_phase >= ActionsMaison.DUREE_PLACEMENT + 0.1:
				_baton = creer_baton()
				add_child(_baton)
				cuire(_baton, 0.0)
				_son("bouton")
				phase = "griller"
				temps_phase = 0.0
		"griller":
			_cuisson = clampf(temps_phase / DUREES["griller"], 0.0, 1.0)
			cuire(_baton, _cuisson)
			_orienter_sur_le_feu()
			if _cuisson >= 1.0:
				phase = "manger"
				temps_phase = 0.0
				if enfants:
					enfants.dire_evenement("guimauve")
		"manger":
			var u := smoothstep(0.0, 1.0, clampf(temps_phase / DUREES["porter"], 0.0, 1.0))
			var main := _main()
			var bout := _bout_au_feu(main).lerp(_bouche(), u)
			orienter_baton(_baton, main, bout)
			var t := temps_phase - DUREES["porter"]
			var voulues := clampi(int(floor(t / DUREES["bouchee"])) + 1, 0, RESTE_BOUCHEES.size()) if t >= 0.0 else 0
			while _bouchees < voulues:
				var reste: float = RESTE_BOUCHEES[_bouchees]
				(_baton.get_node("Guimauve") as Node3D).scale = Vector3.ONE * maxf(reste, 0.001)
				(_baton.get_node("Guimauve") as Node3D).visible = reste > 0.0
				_bouchees += 1
				_son("croquer")
			if _bouchees >= RESTE_BOUCHEES.size() and t >= DUREES["bouchee"] * RESTE_BOUCHEES.size():
				guimauves += 1
				_dire("Miam !")
				_ranger_baton()
				geste = ""
				phase = ""


## Le sommeil : allongée dans le sac de couchage, elle s'endort, la nuit tombe, puis le matin revient et
## elle se relève ; si elle se relève avant, le matin revient tout de suite.
func _avancer_sommeil() -> void:
	var allongee := actions != null and is_instance_valid(actions) and actions.action == "s_allonger" \
			and str(actions.element.get("id", "")) == "sac"
	if geste == "":
		if allongee:
			geste = "dormir"
			phase = "endort"
			temps_phase = 0.0
			_nuit_par_sommeil = false
			if enfants:
				enfants.dire_evenement("bonne_nuit")
		return
	if not allongee:
		if phase != "matin" and _nuit_par_sommeil and cycle.est_nuit():
			cycle.regler(false)
		_zzz.visible = false
		geste = ""
		phase = ""
		return
	_zzz.visible = phase in ["endort", "nuit"]
	if _zzz.visible:
		var u := fmod(_temps * 0.5, 1.0)
		_zzz.global_position = _point_tete() + Vector3(0.15, 0.25 + u * 0.35, 0)
		_zzz.modulate.a = sin(u * PI)
		_zzz.outline_modulate.a = sin(u * PI)
	match phase:
		"endort":
			if temps_phase >= DUREES["endort"]:
				if not cycle.est_nuit():
					cycle.regler(true)
					_nuit_par_sommeil = true
				phase = "nuit"
				temps_phase = 0.0
		"nuit":
			if cycle.en_transition():
				temps_phase = 0.0
			elif temps_phase >= DUREES["nuit"]:
				cycle.regler(false)
				phase = "matin"
				temps_phase = 0.0
		"matin":
			if not cycle.en_transition():
				nuits += 1
				if enfants:
					enfants.dire_evenement("matin")
				phase = "debout"
				actions.terminer()


# --- Le bâton et la guimauve ---

## Un bâton (de la main au bout) avec une guimauve piquée au bout.
static func creer_baton() -> Node3D:
	var b := Node3D.new()
	b.name = "Baton"
	b.top_level = true
	var tige := MeshInstance3D.new()
	tige.name = "Tige"
	var c := CylinderMesh.new()
	c.top_radius = 0.009
	c.bottom_radius = 0.013
	c.height = 1.0
	c.radial_segments = 5
	c.rings = 1
	tige.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.56, 0.44)
	tige.material_override = m
	tige.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(tige)
	var g := MeshInstance3D.new()
	g.name = "Guimauve"
	var forme := CylinderMesh.new()
	forme.top_radius = 0.034
	forme.bottom_radius = 0.034
	forme.height = 0.075
	forme.radial_segments = 10
	forme.rings = 1
	g.mesh = forme
	var mg := StandardMaterial3D.new()
	mg.albedo_color = GUIMAUVE_CRUE
	mg.roughness = 0.8
	g.material_override = mg
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(g)
	return b


## Oriente le bâton `b` de `main` (monde) à `bout` (monde) : la guimauve au bout.
static func orienter_baton(b: Node3D, main: Vector3, bout: Vector3) -> void:
	var v := bout - main
	var l := maxf(v.length(), 0.05)
	var y := v / l
	var x := y.cross(Vector3.UP)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	var z := x.cross(y)
	b.global_transform = Transform3D(Basis(x, y, z), main)
	var tige := b.get_node("Tige") as Node3D
	tige.scale = Vector3(1.0, l + 0.08, 1.0)
	tige.position = Vector3(0.0, (l + 0.08) * 0.5 - 0.08, 0.0)
	(b.get_node("Guimauve") as Node3D).position = Vector3(0.0, l - 0.03, 0.0)


## La guimauve de `b`, de crue (0) à dorée (1).
static func cuire(b: Node3D, cuisson: float) -> void:
	var m := (b.get_node("Guimauve") as MeshInstance3D).material_override as StandardMaterial3D
	m.albedo_color = GUIMAUVE_CRUE.lerp(GUIMAUVE_DOREE, smoothstep(0.0, 1.0, cuisson))


## Le bout du bâton au-dessus des flammes, du côté de `main` (monde).
func _bout_au_feu(main: Vector3) -> Vector3:
	var f := to_global(FEU)
	var vers := Vector3(main.x - f.x, 0.0, main.z - f.z)
	vers = vers.normalized() if vers.length() > 0.01 else Vector3.BACK
	return f + vers * 0.3 + Vector3(0, 0.42 + 0.02 * sin(_temps * 3.0), 0)


func _orienter_sur_le_feu() -> void:
	var main := _main()
	orienter_baton(_baton, main, _bout_au_feu(main))


func _ranger_baton() -> void:
	if is_instance_valid(_baton):
		_baton.queue_free()
	_baton = null


## Le point d'un os du personnage `p` (monde) : « hand_r », « Head »…
static func point_os(p: PersonnageQuaternius, os: String) -> Vector3:
	if p == null or p.squelette == null:
		return Vector3.ZERO
	var i := p.squelette.find_bone(os)
	if i < 0:
		return p.global_position
	return p.squelette.global_transform * p.squelette.get_bone_global_pose(i).origin


func _main() -> Vector3:
	var p := _personnage()
	return point_os(p, "hand_r") if p else joueuse.global_position + Vector3(0, 0.4, 0)


func _point_tete() -> Vector3:
	var p := _personnage()
	return point_os(p, "Head") + Vector3(0, 0.2, 0) if p else joueuse.global_position + Vector3(0, 1.0, 0)


func _bouche() -> Vector3:
	var p := _personnage()
	if p == null:
		return joueuse.global_position + Vector3(0, 0.8, 0)
	return point_os(p, "Head") + joueuse.global_basis.z * 0.17 + Vector3(0, 0.07, 0)


func _dire(texte: String) -> void:
	_bulle.text = texte
	_bulle.visible = true
	_temps_bulle = DUREES["miam"]
	_bulle.global_position = _point_tete() + Vector3(0, 0.45, 0)


func _tourner_vers(cible: Vector3) -> void:
	var vers := cible - joueuse.global_position
	if Vector2(vers.x, vers.z).length() < 0.05:
		return
	var angle := atan2(vers.x, vers.z)
	var depart := joueuse.rotation.y
	var t := create_tween()
	t.tween_method(func(u: float) -> void:
		if is_instance_valid(joueuse):
			joueuse.rotation.y = lerp_angle(depart, angle, u), 0.0, 1.0, 0.25)


func _personnage() -> PersonnageQuaternius:
	var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
	return modele.personnage if modele else null


func _son(n: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(n)
