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
## - le camp : la tente (on y entre), le sac de couchage (« Dormir près du feu »), trois bûches autour du feu (on s'y
##   assoit ; deux enfants sont déjà assis sur les deux autres, EnfantsCamp), un tas de bois ;
## - le feu de camp (FeuDeCamp) : « Allumer le feu », puis « Faire griller une guimauve » (elle s'assoit
##   sur la bûche libre, tend son bâton au-dessus des flammes, la guimauve dore, elle la croque : toujours
##   réussi) ; assise sur la bûche, le bouton au-dessus du gros bouton propose une autre guimauve ;
## - « Dormir près du feu » : elle s'allonge dans le sac de couchage, la nuit tombe doucement (étoiles,
##   lune, lucioles, le feu qui éclaire le camp), puis le matin revient et elle se relève ;
## - le banc du belvédère (on s'y assoit face à la vallée), une longue-vue (« Regarder dans la longue-vue ») ;
## - des animaux de montagne (AnimauxVillage sur une CartePassage de la montagne : marmottes, chamois,
##   mésanges, donnees/montagne.cfg).
## Montagne agrandie (retours iPad) : une forêt de sapins à l'est (sentier, champignons, clairière et sa
## souche) ; à l'ouest, un sentier en lacets jusqu'au sommet de la montagne blanche (neige, cairn,
## drapeau, vue) ; les rochers proches ont leur vraie forme (on y monte d'un saut), des chemins de pierres
## (sur l'étang, et jusqu'au rocher aux fleurs de la forêt, avec une petite aide à l'atterrissage) ; on
## entre sous la tente (TenteMontagne : s'asseoir, s'allonger) ; on regarde dans la longue-vue
## (LongueVue). Des murs invisibles le long des cases où l'on marche, et un filet de secours (on revient
## au dernier endroit sûr) : on ne tombe jamais.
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
## La grille du terrain (x, z, pas de 1 m) et le rectangle du premier lot (l'entrée, le camp, le belvédère),
## où l'on marche toujours ; « Montagne agrandie » : on marche aussi dans la forêt de sapins (FORET, à
## l'est) et jusqu'en haut de la montagne blanche (CIME, à l'ouest, par PASSAGE_CIME) : zone_de_marche().
const GRILLE := Rect2(-108.0, -64.0, 172.0, 108.0)
const MARCHE := Rect2(-23.0, -39.4, 46.0, 78.3)
## Joueuse.limite_terrain dans la montagne.
const LIMITE := 110.0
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
const TENTE := {"centre": Vector2(8.2, -4.4)}
## Le banc du belvédère (il regarde la vallée, au nord) et la longue-vue.
const BANC := Vector2(-1.0, -37.9)
const LONGUE_VUE := Vector2(2.6, -38.5)
const Z_BARRIERE := -39.75
## Le village au loin (dans la vallée, au nord) et le lac.
const VILLAGE_LOIN := Vector2(-10.0, -122.0)
const LAC := Vector2(24.0, -100.0)
const RAYON_LAC := 13.0
## « Montagne agrandie » (retours iPad : « agrandis un peu la partie montagne pour pouvoir aller marcher
## un peu plus loin et même pouvoir aller tout en haut des montagnes blanches et dans la forêt de sapins »).
## La forêt de sapins, à l'est du camp (la crête de l'est recule derrière elle) : où l'on marche, sa
## clairière (champignons en rond, une souche) et, sur la pente du nord, le rocher aux fleurs.
const FORET := Rect2(23.0, -22.0, 33.0, 34.0)
const CLAIRIERE_FORET := Vector2(44.0, -4.0)
const RAYON_CLAIRIERE_FORET := 5.0
## La montagne blanche, à l'ouest : un sommet arrondi (CIME, HAUTEUR_CIME m au-dessus du camp) sur un massif
## de RAYON_MASSIF m de rayon, enneigé au-dessus de NEIGE m ; on y marche dans un disque de RAYON_CIME m (au
## nord de Z_CIME_SUD), rejoint depuis le haut du sentier du belvédère par PASSAGE_CIME.
const CIME := Vector2(-70.0, -24.0)
const HAUTEUR_CIME := 24.0
const RAYON_MASSIF := 60.0
const RAYON_CIME := 33.0
const Z_CIME_SUD := -5.0
const PASSAGE_CIME := Rect2(-41.0, -37.0, 19.0, 25.0)
const NEIGE := Vector2(15.0, 19.0)
## Les nouveaux sentiers : vers la forêt (du camp à la clairière) et jusqu'au sommet (en lacets doux, depuis
## le sentier du belvédère).
const SENTIER_FORET := [Vector2(8.5, 1.5), Vector2(14.0, 3.0), Vector2(20.0, 1.0), Vector2(26.0, -2.0), Vector2(32.0, -1.0),
		Vector2(38.0, -3.5), Vector2(41.0, -4.0)]
const SENTIER_CIME := [Vector2(-9.5, -14.0), Vector2(-14.0, -20.0), Vector2(-18.5, -24.5), Vector2(-20.5, -29.0),
		Vector2(-21.5, -32.5), Vector2(-24.5, -33.0), Vector2(-29.0, -27.0), Vector2(-33.0, -20.0), Vector2(-35.0, -16.5),
		Vector2(-35.8, -21.0), Vector2(-36.3, -28.0), Vector2(-37.3, -32.8), Vector2(-40.0, -29.0), Vector2(-42.5, -21.3),
		Vector2(-46.9, -14.7), Vector2(-52.5, -9.5), Vector2(-52.0, -14.0), Vector2(-51.6, -19.5), Vector2(-53.4, -25.1),
		Vector2(-56.5, -30.0), Vector2(-61.4, -33.8), Vector2(-67.0, -35.2), Vector2(-72.4, -32.5), Vector2(-73.0, -28.0),
		Vector2(-71.5, -25.0)]
## Des gros rochers plats où grimper, au bord des sentiers : [centre, échelle, angle, modèle].
const ROCHERS_PLATS := [[Vector2(-5.5, 13.5), 2.6, 0.3, "rock_largeA"], [Vector2(13.5, -9.5), 2.4, 1.1, "rock_largeC"],
		[Vector2(-14.5, -6.5), 2.8, 2.0, "rock_largeA"], [Vector2(17.0, 8.0), 2.5, 0.7, "rock_largeC"],
		[Vector2(30.0, -9.0), 2.6, 1.6, "rock_largeA"], [Vector2(35.0, 5.0), 2.8, 0.2, "rock_largeC"],
		[Vector2(-47.0, -27.0), 2.5, 2.4, "rock_largeA"], [Vector2(14.0, -30.0), 2.4, 0.9, "rock_largeA"]]
## Les chemins de pierres : nom -> [départ (au sol), puis chaque pierre : [centre, rayon, hauteur du dessus]] ;
## la hauteur est comptée au-dessus du sol du départ (« etang » : au-dessus de l'eau). « etang » traverse
## l'étang d'est en ouest jusqu'à sa rive haute ; « fleurs » monte de 0,5 m à chaque pierre jusqu'au rocher
## aux fleurs (son dernier élément), un petit pré caché sur la pente de la forêt, trop haut pour y sauter
## depuis le sol.
const CHEMINS_PIERRES := {
	"etang": [Vector2(-11.3, 1.3), [Vector2(-12.55, 1.15), 0.42, 0.27], [Vector2(-13.75, 1.45), 0.44, 0.27],
			[Vector2(-14.95, 1.1), 0.42, 0.27]],
	"fleurs": [Vector2(44.0, -10.3), [Vector2(44.3, -11.6), 0.42, 0.5], [Vector2(43.8, -12.75), 0.42, 1.0],
			[Vector2(44.3, -13.9), 0.42, 1.5], [Vector2(43.85, -15.05), 0.44, 2.0], [Vector2(44.2, -17.3), 1.55, 2.5]],
}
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
const TEXTES := {"allumer": "Allumer le feu", "guimauve": "Faire griller une guimauve", "arreter": "Arrêter",
		"entrer": "Entrer dans la tente", "sortir": "Sortir de la tente"}
const ALLUMER := 0
const GUIMAUVE := 1
## Montagne agrandie : la longue-vue (« Regarder dans la longue-vue », « Arrêter ») et la tente.
const REGARDER := 2
const ARRETER := 3
const ENTRER := 4
const SORTIR := 5
## Le filet de secours : si elle se retrouve sous le terrain (de tant, m) ou hors de là où l'on marche,
## elle revient au dernier endroit sûr (relevé toutes les DELAI_SUR s).
const SOUS_TERRAIN := 1.5
const DELAI_SUR := 0.5
const DUREES := {"allumer": 1.4, "flamme": 0.5, "griller": 3.0, "porter": 0.5, "bouchee": 0.4, "miam": 1.6, "endort": 1.2,
		"nuit": 3.5}
## Ce qui reste de la guimauve après chaque bouchée.
const RESTE_BOUCHEES: Array[float] = [0.7, 0.4, 0.0]
const COULEURS := {
	"herbe": Color(0.6, 0.82, 0.5), "herbe_b": Color(0.54, 0.78, 0.52), "herbe_haut": Color(0.58, 0.8, 0.62),
	"roche": Color(0.78, 0.76, 0.86), "neige": Color(0.97, 0.97, 1.0), "terre": Color(0.8, 0.76, 0.6),
	"sable": Color(0.9, 0.85, 0.72), "sentier": Color(0.87, 0.74, 0.58), "bois": Color(0.78, 0.6, 0.47),
	"bois_clair": Color(0.92, 0.78, 0.62), "sac": Color(0.5, 0.58, 0.95), "sac_b": Color(0.68, 0.74, 1.0),
	"oreiller": Color(1.0, 0.98, 0.95), "panneau": Color(0.98, 0.9, 0.76), "lac": Color(0.6, 0.84, 0.97),
	"sapin_loin": Color(0.42, 0.66, 0.54), "toits": [Color(1.0, 0.6, 0.7), Color(0.72, 0.62, 0.95), Color(0.55, 0.8, 0.95), Color(1.0, 0.8, 0.5)],
	"murs": Color(1.0, 0.96, 0.9), "neige_ombre": Color(0.8, 0.86, 0.98),
	"mousse": Color(0.44, 0.68, 0.5), "pierre": Color(0.84, 0.82, 0.88), "pierre_b": Color(0.76, 0.75, 0.84),
	"drapeau": Color(1.0, 0.55, 0.62),
}
const GUIMAUVE_CRUE := Color(1.0, 0.99, 0.96)
const GUIMAUVE_DOREE := Color(0.93, 0.66, 0.36)

## Le feu, le cycle du jour, le décor de la nuit, les animaux, les enfants, l'étang.
var feu: FeuDeCamp
## Montagne agrandie : la tente (on y entre, on s'y assoit, on s'y allonge) et la longue-vue du belvédère.
var tente: TenteMontagne
var longue_vue: LongueVue
## Combien de fois le filet de secours l'a ramenée (tests) ; le dernier endroit sûr (repère de la montagne).
var secours := 0
var _dernier_sur := Vector3.INF
## La pierre plate d'où elle a sauté (-1 : d'ailleurs) : l'aide à l'atterrissage vise les autres.
var _pierre_du_saut := -1
var _temps_sur := 0.0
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
## Les traces du sentier, lissées (x, z) : de l'entrée au camp, du camp au belvédère, vers la forêt, vers
## la cime.
var sentier: Array = []
## Les bouts de sentier par case de 4 m (distance_sentier()).
var _index_sentier := {}
const PORTEE_INDEX := 6.0
## Ce qu'elle fait : « » (rien), « allumer », « guimauve », « dormir » ; la phase et son temps.
var geste := ""
var phase := ""
var temps_phase := 0.0
## Ce qui s'est passé (tests) : guimauves mangées, nuits dormies.
var guimauves := 0
var nuits := 0

## Les rochers où l'on peut monter (vraie forme en collision) : { centre, dessus (m), dessus_sol (m au-dessus
## du sol en son milieu), chemin, obstacle } ; les pierres plates des chemins de pierres : { centre, rayon
## (du dessus, un peu moins que la pierre), dessus } ; les chemins : nom -> { depart, pierres (indices) }.
var rochers: Array[Dictionary] = []
var pierres_plates: Array[Dictionary] = []
var chemins_pierres := {}

var _decor: Assembleur
var _sol: Assembleur
## Enveloppes des modèles de rochers (points uniques), les sapins de la forêt (chemin -> tranche -> poses),
## les petits sapins lointains (grande tranche -> poses), les obstacles rangés par cases de 4 m.
var _enveloppes := {}
var _sapins := {}
var _sapins_loin := {}
var _index_obstacles := {}
var _obstacles_indexes := 0
var _drapeau: MeshInstance3D
var _collisions_saut: StaticBody3D
## Les rochers ajustés à leur modèle : des obstacles ajoutés après la nature (ils ne changent pas où
## elle a été posée).
var _obstacles_rochers: Array[Dictionary] = []
var _hauteurs := PackedFloat32Array()
var _faces := PackedVector3Array()
## Les cases de 1 m de la grille où l'on marche (1) et leur distance (m) à la plus proche (_construire_cases).
var _cases_marche := PackedByteArray()
var _distance_cases := PackedFloat32Array()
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
	taille = Vector3(MARCHE.size.x, 30.0, MARCHE.size.y)  # le premier lot (le camp, le belvédère)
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
	sentier = [_lisser(SENTIER_BAS), _lisser(SENTIER_HAUT), _lisser(SENTIER_FORET), _lisser(SENTIER_CIME)]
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


## Un point est « dans la montagne » s'il est là où l'on marche (pas de plafond).
func piece_de(p: Vector3, marge := 0.0) -> int:
	var q := Vector2(p.x, p.z)
	for d: Vector2 in [Vector2.ZERO, Vector2(marge, 0), Vector2(-marge, 0), Vector2(0, marge), Vector2(0, -marge)]:
		if not zone_de_marche(q + d):
			return -1
	return 0 if p.y > BAS - 2.0 and p.y < HAUTEUR_CIME + 8.0 else -1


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
		# La falaise sur la vallée (pas sous la montagne blanche, à l'ouest).
		h -= CHUTE * smoothstep(0.0, 1.0, (Z_BORD - z) / 6.0) * smoothstep(-46.0, -32.0, x)
	# Les crêtes de chaque côté (elles s'ouvrent sur la vallée, loin au nord) ; celle de l'est recule derrière
	# la forêt de sapins.
	var nord := smoothstep(-80.0, -50.0, z)
	if x < 0.0:
		# Plus douce où le passage monte vers la montagne blanche.
		var passage := smoothstep(PASSAGE_CIME.position.y - 7.0, PASSAGE_CIME.position.y - 1.0, z) \
				* smoothstep(PASSAGE_CIME.end.y + 6.0, PASSAGE_CIME.end.y, z)
		h += CRETES * smoothstep(0.0, 1.0, (-x - 20.0) / lerpf(14.0, 26.0, passage)) * nord
	else:
		var bande := smoothstep(FORET.position.y - 8.0, FORET.position.y - 2.0, z) * smoothstep(FORET.end.y + 8.0, FORET.end.y + 2.0, z)
		h += CRETES * smoothstep(0.0, 1.0, (x - lerpf(20.0, FORET.end.x + 2.0, bande)) / 14.0) * nord
		# Le sol de la forêt ondule un peu.
		h += 0.5 * smoothstep(FORET.position.x - 2.0, FORET.position.x + 6.0, x) * bande * sin(x * 0.23 + 1.0) * sin(z * 0.19 + 0.4)
	# Des ondulations douces, sur les pentes seulement.
	h += 0.45 * _pente(z) * sin(x * 0.29 + z * 0.13) * sin(z * 0.21 - x * 0.07)
	# La butte de la cascade, et le creux de l'étang.
	h += HAUTEUR_BUTTE * exp(-Vector2(x, z).distance_squared_to(BUTTE) / (2.0 * LARGEUR_BUTTE * LARGEUR_BUTTE))
	var r := Vector2(x, z).distance_to(ETANG)
	if r < RAYON_ETANG:
		h -= FOND_ETANG * smoothstep(RAYON_ETANG, RAYON_ETANG - 1.0, r)
	# La montagne blanche, par-dessus (un maximum adouci : pas d'arête au pied).
	return _max_doux(h, hauteur_massif(x, z), 2.0)


## Le massif de la montagne blanche (m) : un dôme en cosinus (pente au plus 32°, sommet arrondi), un peu
## ridé sur ses flancs ; au-delà de son pied, il continue de descendre (vers la vallée, au nord).
static func hauteur_massif(x: float, z: float) -> float:
	var t := Vector2(x, z).distance_to(CIME) / RAYON_MASSIF
	if t >= 1.0:
		return -(t - 1.0) * RAYON_MASSIF * 1.2
	var h := HAUTEUR_CIME * 0.5 * (1.0 + cos(PI * t))
	return h + 0.6 * sin(x * 0.17 + z * 0.05) * sin(z * 0.13 - x * 0.04) * 4.0 * t * (1.0 - t)


static func _max_doux(a: float, b: float, k: float) -> float:
	var u := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(a, b, u) + k * u * (1.0 - u)


## Vrai si l'on marche en `p` (x, z) : le premier lot, la forêt, le passage et le dôme de la cime.
static func zone_de_marche(p: Vector2) -> bool:
	return MARCHE.has_point(p) or FORET.has_point(p) or PASSAGE_CIME.has_point(p) \
			or (p.distance_to(CIME) < RAYON_CIME and p.y < Z_CIME_SUD and p.x < -39.0 and (p.y > PASSAGE_CIME.position.y - 1.5 or p.x < -52.0))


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
	# Les montagnes des côtés commencent au bord de la grille (le dessus de la grille ne change pas).
	var dehors_x := maxf(GRILLE.position.x - x, x - GRILLE.end.x)
	h += 34.0 * smoothstep(0.0, 80.0, dehors_x) * (0.75 + 0.25 * sin(z * 0.045 + x * 0.02))
	h += 48.0 * smoothstep(-145.0, -182.0, z) * (0.6 + 0.4 * sin(x * 0.05 + 0.7))
	h += 12.0 * smoothstep(50.0, 120.0, z) * (0.7 + 0.3 * sin(x * 0.06))
	if z < GRILLE.position.y:
		var calme := smoothstep(RAYON_LAC + 4.0, RAYON_LAC + 14.0, Vector2(x, z).distance_to(LAC)) \
				* smoothstep(18.0, 30.0, Vector2(x, z).distance_to(VILLAGE_LOIN))
		h += 1.2 * sin(x * 0.11) * sin(z * 0.09) * calme * smoothstep(GRILLE.position.y, GRILLE.position.y - 20.0, z)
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


## Distance (m, à plat) au sentier le plus proche ; au-delà de PORTEE_INDEX m, INF (les bouts de sentier
## sont rangés par cases de 4 m : _indexer_sentier()).
func distance_sentier(p: Vector2) -> float:
	if _index_sentier.is_empty():
		_indexer_sentier()
	var d := INF
	for bout: Vector2i in _index_sentier.get(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []):
		var trace: Array = sentier[bout.x]
		var q := Geometry2D.get_closest_point_to_segment(p, trace[bout.y], trace[bout.y + 1])
		d = minf(d, p.distance_to(q))
	return d


func _indexer_sentier() -> void:
	for t in sentier.size():
		var trace: Array = sentier[t]
		for i in trace.size() - 1:
			var boite := Rect2(trace[i], Vector2.ZERO).expand(trace[i + 1]).grow(PORTEE_INDEX)
			for k in range(floori(boite.position.y / 4.0), floori(boite.end.y / 4.0) + 1):
				for j in range(floori(boite.position.x / 4.0), floori(boite.end.x / 4.0) + 1):
					var cle := Vector2i(j, k)
					if not _index_sentier.has(cle):
						_index_sentier[cle] = []
					_index_sentier[cle].append(Vector2i(t, i))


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

## Le terrain : une grille de 1 m (normales lisses, couleurs des sommets), en carreaux de TRANCHE m (ceux
## qui sont hors de l'écran ne sont pas dessinés), et son maillage de collision là où l'on marche (et 2 m
## autour). D'abord la carte des cases où l'on marche (cases de 1 m entièrement dans zone_de_marche()) et
## la distance (m) de chaque case à la plus proche.
func _construire_terrain() -> void:
	var nx := int(GRILLE.size.x)
	var nz := int(GRILLE.size.y)
	_construire_cases()
	for k in nz + 1:
		for i in nx + 1:
			_hauteurs.append(hauteur_base(GRILLE.position.x + i, GRILLE.position.y + k))
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	sommets.resize((nx + 1) * (nz + 1))
	normales.resize(sommets.size())
	couleurs.resize(sommets.size())
	for k in nz + 1:
		for i in nx + 1:
			var x := GRILLE.position.x + i
			var z := GRILLE.position.y + k
			var h := _hauteurs[k * (nx + 1) + i]
			# La normale par différences sur la grille (la même que _normale(x, z, 1.0) à l'intérieur).
			var gauche := _hauteurs[k * (nx + 1) + i - 1] if i > 0 else hauteur_base(x - 1.0, z)
			var droite := _hauteurs[k * (nx + 1) + i + 1] if i < nx else hauteur_base(x + 1.0, z)
			var haut := _hauteurs[(k - 1) * (nx + 1) + i] if k > 0 else hauteur_base(x, z - 1.0)
			var bas := _hauteurs[(k + 1) * (nx + 1) + i] if k < nz else hauteur_base(x, z + 1.0)
			var n := Vector3(gauche - droite, 2.0, haut - bas).normalized()
			sommets[k * (nx + 1) + i] = Vector3(x, h, z)
			normales[k * (nx + 1) + i] = n
			couleurs[k * (nx + 1) + i] = _couleur_sol(x, z, h, n)
	var carreau := int(TRANCHE)
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for k0 in range(0, nz, carreau):
		for i0 in range(0, nx, carreau):
			var i1 := mini(i0 + carreau, nx)
			var k1 := mini(k0 + carreau, nz)
			var s_carreau := PackedVector3Array()
			var n_carreau := PackedVector3Array()
			var c_carreau := PackedColorArray()
			var indices := PackedInt32Array()
			var largeur := i1 - i0 + 1
			for k in range(k0, k1 + 1):
				for i in range(i0, i1 + 1):
					s_carreau.append(sommets[k * (nx + 1) + i])
					n_carreau.append(normales[k * (nx + 1) + i])
					c_carreau.append(couleurs[k * (nx + 1) + i])
			for k in range(k0, k1):
				for i in range(i0, i1):
					var a := (k - k0) * largeur + (i - i0)
					indices.append_array([a, a + 1, a + largeur + 1, a, a + largeur + 1, a + largeur])
					if distance_marche(Vector2(GRILLE.position.x + i + 0.5, GRILLE.position.y + k + 0.5)) <= 2.0:
						var g := k * (nx + 1) + i
						_faces.append_array([sommets[g], sommets[g + 1], sommets[g + nx + 2], sommets[g], sommets[g + nx + 2], sommets[g + nx + 1]])
			terrain.add_child(_instance_maillage("Carreau_%d_%d" % [i0 / carreau, k0 / carreau], s_carreau, n_carreau, c_carreau, indices))


## Les cases de 1 m où l'on marche (entièrement dans zone_de_marche(), ou leur milieu dans MARCHE :
## l'entrée), et la distance (m, en chanfrein 1 et 1,41) de chaque case à la plus proche d'entre elles
## (0 dedans).
func _construire_cases() -> void:
	var nx := int(GRILLE.size.x)
	var nz := int(GRILLE.size.y)
	_cases_marche.resize(nx * nz)
	_distance_cases.resize(nx * nz)
	for k in nz:
		for i in nx:
			var x := GRILLE.position.x + i
			var z := GRILLE.position.y + k
			var dedans := zone_de_marche(Vector2(x + 0.02, z + 0.02)) and zone_de_marche(Vector2(x + 0.98, z + 0.02)) \
					and zone_de_marche(Vector2(x + 0.02, z + 0.98)) and zone_de_marche(Vector2(x + 0.98, z + 0.98)) \
					or MARCHE.has_point(Vector2(x + 0.5, z + 0.5))
			_cases_marche[k * nx + i] = 1 if dedans else 0
			_distance_cases[k * nx + i] = 0.0 if dedans else 1e6
	# Deux passages : de haut en bas, puis de bas en haut.
	for passe in 2:
		var ks := range(nz) if passe == 0 else range(nz - 1, -1, -1)
		var is_ := range(nx) if passe == 0 else range(nx - 1, -1, -1)
		var s := 1 if passe == 0 else -1
		for k: int in ks:
			for i: int in is_:
				var d := _distance_cases[k * nx + i]
				for v: Vector3 in [Vector3(-s, 0, 1.0), Vector3(0, -s, 1.0), Vector3(-s, -s, 1.414), Vector3(s, -s, 1.414)]:
					var ii := i + int(v.x)
					var kk := k + int(v.y)
					if ii >= 0 and ii < nx and kk >= 0 and kk < nz:
						d = minf(d, _distance_cases[kk * nx + ii] + v.z)
				_distance_cases[k * nx + i] = d


## Distance (m, à plat, à la case près) de `p` (x, z) à l'endroit le plus proche où l'on marche (0 dedans ;
## loin hors de la grille).
func distance_marche(p: Vector2) -> float:
	var i := floori(p.x - GRILLE.position.x)
	var k := floori(p.y - GRILLE.position.y)
	var nx := int(GRILLE.size.x)
	if _distance_cases.is_empty() or i < 0 or k < 0 or i >= nx or k >= int(GRILLE.size.y):
		return 1e6
	return _distance_cases[k * nx + i]


func _couleur_sol(x: float, z: float, h: float, n: Vector3) -> Color:
	var p := Vector2(x, z)
	var c: Color = (COULEURS["herbe"] as Color).lerp(COULEURS["herbe_b"], 0.5 + 0.5 * sin(x * 0.37 + z * 0.23) * sin(z * 0.31))
	c = c.lerp(COULEURS["herbe_haut"], smoothstep(2.0, 9.0, h))
	c = c.lerp(COULEURS["roche"], smoothstep(0.82, 0.62, n.y))
	c = c.lerp(COULEURS["terre"], smoothstep(RAYON_CLAIRIERE, RAYON_CLAIRIERE - 2.2, p.distance_to(CLAIRIERE)) * 0.55)
	c = c.lerp(COULEURS["sable"], smoothstep(RAYON_ETANG + 0.9, RAYON_ETANG, p.distance_to(ETANG)))
	# La forêt : un sol de mousse plus sombre ; sa clairière, plus claire.
	var foret := smoothstep(FORET.position.x - 4.0, FORET.position.x + 4.0, x) * smoothstep(FORET.position.y - 12.0, FORET.position.y - 2.0, z) \
			* smoothstep(FORET.end.y + 12.0, FORET.end.y + 2.0, z)
	c = c.lerp(COULEURS["mousse"], foret * 0.7 * smoothstep(RAYON_CLAIRIERE_FORET - 1.0, RAYON_CLAIRIERE_FORET + 2.0, p.distance_to(CLAIRIERE_FORET)))
	# La neige, en haut de la montagne blanche (son bord un peu ondulé).
	# Un peu bleutée dans les creux et sur les pentes à l'ombre (au nord), pour qu'on voie son relief.
	var neige := (COULEURS["neige"] as Color).lerp(COULEURS["neige_ombre"],
			clampf(0.35 + 0.35 * sin(x * 0.21 + z * 0.13) * sin(z * 0.17 - x * 0.07) - n.z * 0.9 + (1.0 - n.y) * 0.6, 0.0, 1.0))
	c = c.lerp(neige, smoothstep(NEIGE.x, NEIGE.y, h + 1.2 * sin(x * 0.31 + z * 0.17) * sin(z * 0.23 - x * 0.11)))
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
		_rocher("res://assets/kenney/nature-kit/rock_smallA.glb", t, angle, true)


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


## La tente, tournée vers le feu (TenteMontagne : on y entre, on s'y assoit, on s'y allonge).
func _construire_tente() -> void:
	var c: Vector2 = TENTE["centre"]
	tente = TenteMontagne.new()
	tente.name = "Tente"
	add_child(tente)
	tente.construire(self, c, Vector2(FEU.x, FEU.z) - c)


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
	# La longue-vue, tournée vers le village au fond de la vallée (LongueVue : on y regarde).
	longue_vue = LongueVue.new()
	add_child(longue_vue)
	longue_vue.construire(self, LONGUE_VUE, Vector3(VILLAGE_LOIN.x, hauteur_loin(VILLAGE_LOIN.x, VILLAGE_LOIN.y) + 2.0, VILLAGE_LOIN.y))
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
	_pancarte(Vector2(11.2, 4.3), "Forêt", -0.3)
	_pancarte(Vector2(-6.6, -13.6), "Sommet", 0.5)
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
	# Lisible des deux côtés (on arrive au sommet par où l'on veut).
	_texte(texte, pied + Vector3(0, 1.45, 0) + base * Vector3(0, 0, -0.04), angle + PI, 44, "_dos")
	_cylindre(p, 0.12, 1.6, sol)
	_rehausser("la pancarte « %s »" % texte, sol)


func _texte(texte: String, p: Vector3, angle: float, taille_police: int, suffixe := "") -> void:
	var l := Label3D.new()
	l.name = "Panneau_" + texte.to_lower().replace("é", "e") + suffixe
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
## ont une collision (et un obstacle pour les animaux) ; tout autour, une forêt plus serrée cache les murs ;
## plus loin (là où l'on ne va pas), de petits sapins tout simples. La forêt de sapins : des sapins en
## MultiMesh (deux modèles), des champignons, une souche et sa clairière. Les rochers proches de là où l'on
## marche ont leur vraie forme (on y grimpe d'un saut : retours iPad « c'est important de pouvoir monter
## sur les pierres »).
func _construire_nature() -> void:
	var dossier := "res://assets/kenney/nature-kit/"
	var arbres := ["tree_cone", "tree_pineRoundC", "tree_cone", "tree_default", "tree_cone", "tree_fat"]
	var sapins := ["tree_cone", "tree_pineRoundC"]
	_construire_pierres()
	_construire_cime()
	_construire_clairiere_foret()
	# Quelques gros rochers plats où grimper, au bord des sentiers (posés avant les arbres).
	for r: Array in ROCHERS_PLATS:
		var p: Vector2 = r[0]
		var t := Transform3D(Basis(Vector3.UP, float(r[2])).scaled(Vector3.ONE * float(r[1])), Vector3(p.x, hauteur_sol(p) - 0.15, p.y))
		_ajouter_nature(dossier + str(r[3]) + ".glb", t)
		_rocher(dossier + str(r[3]) + ".glb", t, float(r[2]), true)
	var pas := 3.2
	var z := GRILLE.position.y + 1.0
	while z < GRILLE.end.y - 0.5:
		var x := GRILLE.position.x + 1.0
		while x < GRILLE.end.x - 0.5:
			var p := Vector2(x + _hasard.randf_range(-1.2, 1.2), z + _hasard.randf_range(-1.2, 1.2))
			var d := distance_marche(p)
			var h := hauteur_sol(p)
			var foret := FORET.grow(12.0).has_point(p) and p.x > 18.0
			var chance := 0.0
			if d <= 0.0:
				chance = 0.55 if FORET.has_point(p) else (0.2 if MARCHE.has_point(p) else 0.12)
			elif d <= 9.0:
				chance = 0.9 if foret else 0.8
			if (p.y < Z_BORD - 1.0 and p.x > -46.0) or h > NEIGE.x - 1.0:
				chance = 0.0  # la falaise, la neige
			var tirage := _hasard.randf()
			if d > 9.0 and h < NEIGE.x - 2.0 and not (p.y < Z_BORD - 1.0 and p.x > -46.0):
				if tirage < 0.45:
					_ajouter_sapin_loin(p, h)
			elif tirage < chance and _place_decor(p, (1.7 if foret else 2.4) if d <= 0.0 else 1.2):
				var echelle := _hasard.randf_range(2.6, 3.5)
				var t := Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * echelle), Vector3(p.x, h - 0.08, p.y))
				if foret:
					_ajouter_sapin(dossier + str(sapins[_hasard.randi() % sapins.size()]) + ".glb", t)
				else:
					_ajouter_nature(dossier + str(arbres[_hasard.randi() % arbres.size()]) + ".glb", t)
				if d <= 1.0:
					_cylindre(p, 0.3, 3.0, h)
					bloquants.append({"nom": "un arbre", "obstacle": obstacles[obstacles.size() - 1]})
			x += pas
		z += pas
	# Des rochers, petits et gros, près de là où l'on marche (et sur la montagne blanche, même dans la neige).
	var modeles := ["rock_largeA", "rock_largeC", "rock_tallB", "rock_smallG", "rock_largeA", "rock_largeC"]
	var poses := 0
	var essais := 0
	while poses < 110 and essais < 5000:
		essais += 1
		var p := Vector2(_hasard.randf_range(GRILLE.position.x + 2.0, GRILLE.end.x - 2.0), _hasard.randf_range(GRILLE.position.y + 2.0, GRILLE.end.y - 2.0))
		var d := distance_marche(p)
		if d > 8.0 or (p.y < Z_BORD - 1.0 and p.x > -46.0) or not _place_decor(p, 2.0):
			continue
		var gros := poses % 3 != 2
		var modele: String = modeles[_hasard.randi() % modeles.size()] if gros else ["rock_smallA", "rock_smallG"][poses % 2]
		var echelle := _hasard.randf_range(2.2, 3.2) if gros else _hasard.randf_range(1.4, 2.2)
		var angle := _hasard.randf() * TAU
		var t := Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle), Vector3(p.x, hauteur_sol(p) - 0.15, p.y))
		_ajouter_nature(dossier + modele + ".glb", t)
		_rocher(dossier + modele + ".glb", t, angle, d <= 2.5)
		poses += 1
	# Les champignons de la forêt (sans collision), entre les sapins.
	poses = 0
	essais = 0
	while poses < 34 and essais < 1500:
		essais += 1
		var p := Vector2(_hasard.randf_range(FORET.position.x, FORET.end.x), _hasard.randf_range(FORET.position.y, FORET.end.y))
		if not _place_decor(p, 0.6):
			continue
		var t := Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * _hasard.randf_range(2.4, 3.4)),
				Vector3(p.x, hauteur_sol(p) - 0.02, p.y))
		_ajouter_nature(dossier + ("mushroom_redGroup" if poses % 3 == 0 else "mushroom_red") + ".glb", t)
		poses += 1
	# Les fleurs et l'herbe (MultiMesh), sur les prés : le camp, la forêt (sa clairière surtout), la montagne
	# blanche sous la neige.
	for zone: Array in [[MARCHE, 280, 700], [FORET, 70, 260], [Rect2(CIME - Vector2.ONE * RAYON_CIME, Vector2.ONE * RAYON_CIME * 2.0), 90, 360]]:
		var rect: Rect2 = zone[0]
		for table: Dictionary in [_fleurs, _herbe]:
			var voulues: int = zone[1] if table == _fleurs else zone[2]
			poses = 0
			essais = 0
			while poses < voulues and essais < voulues * 14:
				essais += 1
				var p := Vector2(_hasard.randf_range(rect.position.x, rect.end.x), _hasard.randf_range(rect.position.y, rect.end.y))
				if table == _fleurs and rect == FORET and _hasard.randf() < 0.6:
					p = CLAIRIERE_FORET + Vector2.from_angle(_hasard.randf() * TAU) * sqrt(_hasard.randf()) * (RAYON_CLAIRIERE_FORET + 1.0)
				if distance_marche(p) > 0.0 or hauteur_sol(p) > NEIGE.x - 0.5:
					continue
				if table == _fleurs and _place_decor(p, 0.9) and distance_sentier(p) > LARGEUR_SENTIER:
					_ajouter_point(_fleurs, p)
					poses += 1
				elif table == _herbe and _place_decor(p, 0.4) and distance_sentier(p) > LARGEUR_SENTIER * 0.6:
					_ajouter_point(_herbe, p)
					poses += 1


## Vrai si rien n'empêche d'y poser un arbre ou un rocher (à `marge` m près) : ni le sentier, ni la
## clairière, ni l'étang et sa butte, ni le belvédère, ni l'entrée, ni la clairière de la forêt, ni le haut
## de la cime, ni un chemin de pierres, ni un obstacle déjà posé.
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
	if p.distance_to(CLAIRIERE_FORET) < RAYON_CLAIRIERE_FORET + marge * 0.5 or p.distance_to(CIME) < 6.0 + marge * 0.5:
		return false
	for q: Dictionary in pierres_plates:
		if p.distance_to(q["centre"]) < float(q["rayon"]) + 0.9 + marge * 0.5:
			return false
	if _obstacles_indexes < obstacles.size() + _obstacles_rochers.size():
		_indexer_obstacles()
	for o: Dictionary in _index_obstacles.get(Vector2i(floori(p.x / 4.0), floori(p.y / 4.0)), []):
		if GrilleNavigation.dans_obstacle(o, p, marge * 0.4):
			return false
	return true


## Range les obstacles (et ceux des rochers) par cases de 4 m, pour _place_decor().
func _indexer_obstacles() -> void:
	_index_obstacles.clear()
	var tous: Array[Dictionary] = []
	tous.append_array(obstacles)
	tous.append_array(_obstacles_rochers)
	for o in tous:
		var c: Vector2 = o["centre"]
		var r: float = float(o["rayon"]) if o["type"] == "cercle" else (o["demi"] as Vector2).length()
		r += 2.0
		for k in range(floori((c.y - r) / 4.0), floori((c.y + r) / 4.0) + 1):
			for j in range(floori((c.x - r) / 4.0), floori((c.x + r) / 4.0) + 1):
				var cle := Vector2i(j, k)
				if not _index_obstacles.has(cle):
					_index_obstacles[cle] = []
				_index_obstacles[cle].append(o)
	_obstacles_indexes = tous.size()


## Les chemins de pierres (retours iPad : « des espèces de chemins de pierres pour essayer d'une pierre à
## l'autre ») : des pierres plates, chacune à un petit saut de la suivante (au plus ECART_PIERRES m de bord à
## bord, au plus MONTEE_PIERRES m plus haut) : à travers l'étang, et dans la forêt jusqu'en haut du rocher
## aux fleurs (un petit pré caché). Collisions exactes (leur maillage), sur la couche du sol.
func _construire_pierres() -> void:
	for nom: String in CHEMINS_PIERRES:
		var liste: Array = CHEMINS_PIERRES[nom]
		var indices: Array[int] = []
		var depart: Vector2 = liste[0]
		var sol_depart := hauteur_sol(depart)
		for k in range(1, liste.size()):
			var e: Array = liste[k]
			var c: Vector2 = e[0]
			var rayon: float = e[1]
			# Le dessus : au-dessus du sol du départ (l'étang : au-dessus de l'eau).
			var dessus: float = sol_depart + float(e[2]) if nom != "etang" else NIVEAU_ETANG + float(e[2])
			indices.append(pierres_plates.size())
			_pierre(c, rayon, dessus, nom == "fleurs" and k == liste.size() - 1)
		chemins_pierres[nom] = {"depart": depart, "pierres": indices}


## Une pierre plate (`gros` : le rocher aux fleurs, avec ses fleurs sur le dessus) : un prisme à 7 ou 9
## côtés un peu aplati, du dessus jusque sous le sol ; sa collision a la même forme.
func _pierre(c: Vector2, rayon: float, dessus: float, gros := false) -> void:
	var bas := INF
	for a in 8:
		bas = minf(bas, hauteur_sol(c + Vector2.from_angle(a * TAU / 8.0) * rayon))
	bas = minf(bas, hauteur_sol(c)) - 0.3
	var forme := CylinderMesh.new()
	forme.top_radius = rayon
	forme.bottom_radius = rayon * 1.12
	forme.height = dessus - bas
	forme.radial_segments = 9 if gros else 7
	forme.rings = 1
	forme.cap_bottom = false
	var aplati := Basis(Vector3.UP, _hasard.randf() * TAU) * Basis.from_scale(Vector3(1.0, 1.0, _hasard.randf_range(0.86, 0.96)))
	var t := Transform3D(aplati, Vector3(c.x, (dessus + bas) * 0.5, c.y))
	var couleur: Color = (COULEURS["pierre"] as Color).lerp(COULEURS["pierre_b"], _hasard.randf())
	_ajouter_forme_nature(forme, t, couleur)
	var points := PackedVector3Array()
	for v: Vector3 in forme.get_mesh_arrays()[Mesh.ARRAY_VERTEX]:
		points.append(t * v)
	var collision := ConvexPolygonShape3D.new()
	collision.points = points
	_forme(collision, Vector3.ZERO)
	var o := {"type": "cercle", "centre": c, "rayon": rayon}
	_obstacles_rochers.append(o)
	pierres_plates.append({"centre": c, "rayon": rayon * 0.86, "dessus": dessus})
	if gros:
		# Le petit pré caché, sur le dessus.
		for k in 9:
			var q := c + Vector2.from_angle(k * TAU / 9.0 + 0.4) * rayon * (0.35 + 0.4 * float(k % 2))
			_ajouter_point_haut(_fleurs, q, dessus)
		_ajouter_point_haut(_fleurs, c + Vector2(0.15, -0.1), dessus)


## La cime : un cairn (des pierres empilées), un drapeau qui flotte, une pancarte « Sommet ».
func _construire_cime() -> void:
	var pied := Vector2(CIME.x + 0.8, CIME.y + 1.2)
	var sol := hauteur_sol(pied)
	var y := sol - 0.05
	var galet := SphereMesh.new()
	galet.radius = 1.0
	galet.height = 2.0
	galet.radial_segments = 8
	galet.rings = 4
	for k in 6:
		var r := 0.55 - k * 0.075
		var h := r * 0.55
		var decale := Vector3(_hasard.randf_range(-0.06, 0.06), 0.0, _hasard.randf_range(-0.06, 0.06))
		_decor.ajouter_forme(galet, Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3(r, h * 0.5, r * 0.9)),
				Vector3(pied.x, y + h * 0.5, pied.y) + decale), (COULEURS["pierre"] as Color).lerp(COULEURS["pierre_b"], float(k % 2)))
		y += h * 0.82
	_cylindre(pied, 0.6, y - sol, sol)
	_rehausser("le cairn", sol)
	# Le drapeau : un mât de bois, un fanion rose (il flotte : _process).
	var mat := Vector2(CIME.x - 0.9, CIME.y + 0.6)
	var bas_mat := Vector3(mat.x, hauteur_sol(mat) - 0.1, mat.y)
	AireDeJeux._tube(_decor, bas_mat, bas_mat + Vector3(0, 2.6, 0), 0.04, COULEURS["bois"])
	_cylindre(mat, 0.12, 2.6, hauteur_sol(mat))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(COULEURS["drapeau"])
	for v: Vector3 in [Vector3(0, 0, 0), Vector3(0.9, -0.22, 0), Vector3(0, -0.5, 0)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(v)
	_drapeau = MeshInstance3D.new()
	_drapeau.name = "Drapeau"
	_drapeau.mesh = st.commit()
	var matiere := StandardMaterial3D.new()
	matiere.vertex_color_use_as_albedo = true
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	_drapeau.material_override = matiere
	_drapeau.position = bas_mat + Vector3(0, 2.55, 0)
	add_child(_drapeau)
	_pancarte(Vector2(CIME.x + 2.6, CIME.y - 1.6), "Sommet", -PI * 0.5)


## La clairière de la forêt : une souche au milieu (on peut y monter), des champignons en rond autour.
func _construire_clairiere_foret() -> void:
	var dossier := "res://assets/kenney/nature-kit/"
	var c := CLAIRIERE_FORET
	var t := Transform3D(Basis.from_scale(Vector3(3.6, 3.0, 3.6)), Vector3(c.x, hauteur_sol(c) - 0.05, c.y))
	_ajouter_nature(dossier + "stump_round.glb", t)
	var forme := CylinderShape3D.new()
	forme.radius = 0.55
	forme.height = 0.62
	_forme(forme, Vector3(c.x, hauteur_sol(c) - 0.05 + 0.31, c.y))
	_obstacles_rochers.append({"type": "cercle", "centre": c, "rayon": 0.6})
	for k in 11:
		var q := c + Vector2.from_angle(k * TAU / 11.0) * 2.3
		_ajouter_nature(dossier + "mushroom_red.glb", Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3.ONE * (2.4 + 0.4 * float(k % 3))),
				Vector3(q.x, hauteur_sol(q) - 0.02, q.y)))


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
	_ajouter_point_haut(table, p, hauteur_sol(p))


func _ajouter_point_haut(table: Dictionary, p: Vector2, y: float) -> void:
	var cle := _cle(p)
	if not table.has(cle):
		table[cle] = []
	table[cle].append(Vector3(p.x, y, p.y))


## Une forme simple (une pierre plate) dans la tranche du décor de son lieu.
func _ajouter_forme_nature(forme: Mesh, t: Transform3D, couleur: Color) -> void:
	var cle := _cle(Vector2(t.origin.x, t.origin.z))
	if not _tranches.has(cle):
		var a := Assembleur.new()
		a.couleurs = Village.PALETTE
		_tranches[cle] = a
	(_tranches[cle] as Assembleur).ajouter_forme(forme, t.translated(-_centre_tranche(cle)), couleur)


## Un sapin de la forêt (MultiMesh par modèle et par tranche).
func _ajouter_sapin(chemin: String, t: Transform3D) -> void:
	var cle := _cle(Vector2(t.origin.x, t.origin.z))
	if not _sapins.has(chemin):
		_sapins[chemin] = {}
	var table: Dictionary = _sapins[chemin]
	if not table.has(cle):
		table[cle] = []
	table[cle].append(t)


## Un petit sapin tout simple, là où l'on ne va pas (une MultiMesh par grande tranche de 2 × TRANCHE m).
func _ajouter_sapin_loin(p: Vector2, h: float) -> void:
	var cle := Vector2i(floori(p.x / (TRANCHE * 2.0)), floori(p.y / (TRANCHE * 2.0)))
	if not _sapins_loin.has(cle):
		_sapins_loin[cle] = []
	var e := _hasard.randf_range(0.9, 1.5)
	_sapins_loin[cle].append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3(e, e * _hasard.randf_range(0.9, 1.2), e)),
			Vector3(p.x, h - 0.1, p.y)))


## Retours iPad : la collision « pour sauter seulement » du dernier obstacle posé (`nom` pour les tests),
## de `y0` à y0 + HAUTEUR_SAUT : même empreinte, plus haute que le saut.
func _rehausser(nom_bloquant: String, y0 := 0.0) -> void:
	var o: Dictionary = obstacles[obstacles.size() - 1]
	_forme_saut(o, y0)
	bloquants.append({"nom": nom_bloquant, "obstacle": o})


## Un rocher (le modèle `chemin` posé en `t`, tourné de `angle`) : un obstacle à la taille de son modèle
## pour les animaux ; `solide` (près de là où l'on marche) : sa vraie forme en collision (l'enveloppe
## convexe de son maillage, sur la couche du sol : la caméra l'évite aussi). Retours iPad (« c'est
## important de pouvoir monter sur les pierres ») : elle y saute, s'y tient debout, marche sur le dessus
## et en redescend (Joueuse : floor_max_angle).
func _rocher(chemin: String, t: Transform3D, angle: float, solide := false) -> void:
	var boite := Assembleur.boite_modele(chemin)
	var echelle := t.basis.get_scale().x
	var centre := t * (boite.get_center() * Vector3(1, 0, 1))
	var o := {"type": "boite", "centre": Vector2(centre.x, centre.z), "demi": Vector2(boite.size.x, boite.size.z) * echelle * 0.45,
			"angle": angle}
	_obstacles_rochers.append(o)
	if not solide:
		return
	if not _enveloppes.has(chemin):
		var uniques := {}
		for v: Vector3 in MaMaison._triangles_modele(chemin):
			uniques[v.snappedf(0.001)] = true
		_enveloppes[chemin] = PackedVector3Array(uniques.keys())
	var points := PackedVector3Array()
	var dessus := -INF
	for v: Vector3 in _enveloppes[chemin]:
		var q := t * v
		points.append(q)
		dessus = maxf(dessus, q.y)
	var forme := ConvexPolygonShape3D.new()
	forme.points = points
	_forme(forme, Vector3.ZERO)
	rochers.append({"centre": Vector2(centre.x, centre.z), "dessus": dessus, "chemin": chemin, "obstacle": o,
			"dessus_sol": dessus - hauteur_sol(Vector2(centre.x, centre.z))})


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


## Les murs invisibles autour de là où l'on marche : le long de chaque bord entre une case où l'on marche et
## une case où l'on ne marche pas (bouts de bord voisins réunis), une boîte de 1 m d'épaisseur, côté dehors.
func _construire_murs() -> void:
	var nx := int(GRILLE.size.x)
	var nz := int(GRILLE.size.y)
	var case_ok := func(i: int, k: int) -> bool:
		return i >= 0 and k >= 0 and i < nx and k < nz and _cases_marche[k * nx + i] == 1
	# Les bords le long de x (entre la rangée k - 1 et la rangée k), puis le long de z.
	for sens in 2:
		var n_lignes := nz + 1 if sens == 0 else nx + 1
		var n_long := nx if sens == 0 else nz
		for ligne in n_lignes:
			var debut := -1
			var cote := 0
			for j in n_long + 1:
				var c := 0
				if j < n_long:
					var avant: bool = case_ok.call(j, ligne - 1) if sens == 0 else case_ok.call(ligne - 1, j)
					var apres: bool = case_ok.call(j, ligne) if sens == 0 else case_ok.call(ligne, j)
					c = 0 if avant == apres else (1 if avant else -1)
				if c != cote:
					if cote != 0:
						_mur_invisible(sens, ligne, debut, j, cote)
					debut = j
					cote = c


## Un mur le long d'un bord : `sens` 0 (le long de x, à z = ligne) ou 1 (le long de z, à x = ligne), des
## cases j0 à j1 ; `cote` 1 : on marche avant la ligne (le mur est après), -1 : l'inverse.
func _mur_invisible(sens: int, ligne: int, j0: int, j1: int, cote: int) -> void:
	var boite := BoxShape3D.new()
	var longueur := float(j1 - j0) + 1.0
	var milieu := (j0 + j1) * 0.5
	if sens == 0:
		boite.size = Vector3(longueur, 60.0, 1.0)
		_forme(boite, Vector3(GRILLE.position.x + milieu, 15.0, GRILLE.position.y + ligne + 0.5 * cote))
	else:
		boite.size = Vector3(1.0, 60.0, longueur)
		_forme(boite, Vector3(GRILLE.position.x + ligne + 0.5 * cote, 15.0, GRILLE.position.y + milieu))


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
	# Les sapins de la forêt : un MultiMesh par modèle et par tranche (le modèle fusionné en une surface).
	for chemin: String in _sapins:
		var a := Assembleur.new()
		a.couleurs = Village.PALETTE
		a.ajouter_modele(chemin, Transform3D.IDENTITY)
		var maillage := a.construire()
		for cle: Vector2i in _sapins[chemin]:
			var poses: Array = _sapins[chemin][cle]
			var centre := _centre_tranche(cle)
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = maillage
			multi.instance_count = poses.size()
			for i in poses.size():
				multi.set_instance_transform(i, (poses[i] as Transform3D).translated(-centre))
			var instance := MultiMeshInstance3D.new()
			instance.name = "Sapins_%s_%d_%d" % [chemin.get_file().get_basename(), cle.x, cle.y]
			instance.multimesh = multi
			instance.position = centre
			instance.visibility_range_end = PORTEE_ARBRES
			nature.add_child(instance)
	# Les petits sapins lointains : un cône à six côtés et son tronc, sans ombre.
	var cone := _maillage_sapin_loin()
	for cle: Vector2i in _sapins_loin:
		var poses: Array = _sapins_loin[cle]
		var centre := Vector3((cle.x + 0.5) * TRANCHE * 2.0, 0.0, (cle.y + 0.5) * TRANCHE * 2.0)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = cone
		multi.instance_count = poses.size()
		for i in poses.size():
			multi.set_instance_transform(i, (poses[i] as Transform3D).translated(-centre))
		var instance := MultiMeshInstance3D.new()
		instance.name = "SapinsLoin_%d_%d" % [cle.x, cle.y]
		instance.multimesh = multi
		instance.position = centre
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nature.add_child(instance)
	var forme := ConcavePolygonShape3D.new()
	forme.set_faces(_faces)
	forme.backface_collision = true
	_forme(forme, Vector3.ZERO)


## Un petit sapin lointain : deux cônes verts à six côtés sur un tronc, en couleurs de sommets.
static func _maillage_sapin_loin() -> ArrayMesh:
	var a := Assembleur.new()
	var tronc := CylinderMesh.new()
	tronc.top_radius = 0.12
	tronc.bottom_radius = 0.15
	tronc.height = 1.0
	tronc.radial_segments = 5
	tronc.rings = 1
	a.ajouter_forme(tronc, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Color(0.62, 0.48, 0.42))
	for etage: Vector3 in [Vector3(1.5, 2.6, 2.0), Vector3(1.05, 2.0, 3.6)]:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = etage.x
		c.height = etage.y
		c.radial_segments = 6
		c.rings = 1
		c.cap_bottom = false
		a.ajouter_forme(c, Transform3D(Basis.IDENTITY, Vector3(0, etage.z, 0)), COULEURS["sapin_loin"])
	return a.construire()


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
	# Toute la montagne où l'on marche (cases de 0,4 m) : une case est libre si sa case de 1 m et les huit
	# voisines sont des cases où l'on marche (à 1 m au moins des murs).
	var boite := Rect2(MARCHE.position, Vector2.ZERO)
	for r: Rect2 in [MARCHE, FORET, PASSAGE_CIME, Rect2(CIME - Vector2.ONE * RAYON_CIME, Vector2.ONE * RAYON_CIME * 2.0)]:
		boite = boite.merge(r)
	var carte := CartePassage.new(boite.grow(1.0), 0.4)
	var nx := int(GRILLE.size.x)
	var nz := int(GRILLE.size.y)
	for k in carte.nz:
		for i in carte.nx:
			var c := carte.centre_case(i, k)
			var ci := floori(c.x - GRILLE.position.x)
			var ck := floori(c.y - GRILLE.position.y)
			var libre := ci >= 1 and ck >= 1 and ci < nx - 1 and ck < nz - 1
			if libre:
				for dk in [-1, 0, 1]:
					for di in [-1, 0, 1]:
						if _cases_marche[(ck + dk) * nx + ci + di] == 0:
							libre = false
			if not libre:
				carte.cases[k * carte.nx + i] = CartePassage.BLOQUE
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
	if longue_vue:
		longue_vue.regler_camera(camera)
	if tente:
		var suivi: Node = camera
		while suivi and not suivi is CameraSuivi:
			suivi = suivi.get_parent()
		tente.regler_camera(suivi as CameraSuivi)


## Vrai pendant un geste qui l'occupe (allumer, la guimauve, dormir).
func en_cours() -> bool:
	return geste != ""


## Vrai si elle est assise sur une bûche du camp (ActionsMaison).
func assise_au_camp() -> bool:
	return actions != null and is_instance_valid(actions) and actions.action == "s_asseoir" \
			and str(actions.element.get("id", "")).begins_with("buche")


## Ce que le gros bouton propose depuis `p` (monde) : près du feu, « Allumer le feu », puis « Faire
## griller une guimauve » ; devant la longue-vue, « Regarder dans la longue-vue » (puis « Arrêter ») ;
## devant la tente, « Entrer dans la tente » ; { indice, distance, texte } ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	if longue_vue and longue_vue.phase in ["approche", "pencher", "regarde"]:
		return {"indice": ARRETER, "distance": -1.0, "texte": TEXTES["arreter"]}
	if joueuse == null or geste != "" or joueuse.occupee or joueuse.etat_eau != "":
		return {}
	var l := to_local(p)
	var meilleur := _cible_feu(l)
	if longue_vue and longue_vue.peut_regarder(l):
		var d := longue_vue.distance(l)
		if meilleur.is_empty() or d < float(meilleur["distance"]):
			meilleur = {"indice": REGARDER, "distance": d, "texte": LongueVue.TEXTE}
	if tente and tente.peut_entrer(l):
		var d := tente.distance_entree(l)
		if meilleur.is_empty() or d < float(meilleur["distance"]):
			meilleur = {"indice": ENTRER, "distance": d, "texte": TEXTES["entrer"]}
	return meilleur


func _cible_feu(l: Vector3) -> Dictionary:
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


## Le texte du bouton au-dessus du gros bouton : assise sur une bûche, le feu allumé, une guimauve ; sous
## la tente, debout, « Sortir de la tente ».
func bouton_secondaire() -> String:
	match indice_secondaire():
		GUIMAUVE:
			return TEXTES["guimauve"]
		SORTIR:
			return TEXTES["sortir"]
	return ""


## Ce que fait le bouton au-dessus du gros bouton (GUIMAUVE, SORTIR) ou -1.
func indice_secondaire() -> int:
	if geste != "" or joueuse == null or not is_instance_valid(joueuse):
		return -1
	if feu and feu.allume and assise_au_camp():
		return GUIMAUVE
	if tente and tente.dedans and tente.geste == "" and not joueuse.occupee:
		return SORTIR
	return -1


## Les cibles qu'on peut toucher (repère de la montagne) : le feu, la longue-vue, l'entrée de la tente.
func cibles() -> Array:
	if geste != "" or joueuse == null:
		return []
	var liste: Array = []
	if not feu.allume or _buche_libre() >= 0:
		liste.append({"type": "montagne", "indice": ALLUMER if not feu.allume else GUIMAUVE, "position": FEU + Vector3(0, 0.4, 0)})
	if longue_vue and longue_vue.phase == "":
		liste.append({"type": "montagne", "indice": REGARDER, "position": longue_vue.oculaire_lunette()})
	if tente and tente.geste == "" and not tente.dedans:
		liste.append({"type": "montagne", "indice": ENTRER, "position": tente.point(0.0, 0.9, TenteMontagne.PROFONDEUR * 0.5)})
	return liste


## Fait le geste `k` (ALLUMER, GUIMAUVE, REGARDER, ARRETER, ENTRER, SORTIR). Faux si rien n'a commencé.
func agir(k: int) -> bool:
	if joueuse == null or not is_instance_valid(joueuse):
		return false
	match k:
		ALLUMER:
			return allumer_feu()
		GUIMAUVE:
			return griller_guimauve()
		REGARDER:
			return longue_vue.regarder()
		ARRETER:
			if not longue_vue.en_cours():
				return false
			longue_vue.arreter_regard()
			return true
		ENTRER:
			return tente.entrer()
		SORTIR:
			return tente.sortir()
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
	if longue_vue:
		longue_vue.arreter()
	if tente:
		tente.arreter()


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s : le geste en cours, le sommeil, les bulles.
func avancer(delta: float) -> void:
	_temps += delta
	if _drapeau:
		# Le fanion flotte au vent.
		_drapeau.rotation = Vector3(0.0, 0.5 + sin(_temps * 1.7) * 0.35, sin(_temps * 2.3) * 0.06)
	if joueuse == null or not is_instance_valid(joueuse) or not joueuse.is_inside_tree():
		return
	if tente:
		tente.avancer(delta)
	if longue_vue:
		longue_vue.avancer(delta)
	_garder_en_securite(delta)
	_aider_atterrissage(delta)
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


## Le filet de secours (montagne agrandie : elle ne tombe jamais) : les murs invisibles et les pentes
## suffisent ; si pourtant elle se retrouve sous le terrain ou loin de là où l'on marche, elle revient au
## dernier endroit sûr (au sol, où l'on marche), sinon à l'entrée.
func _garder_en_securite(delta: float) -> void:
	if joueuse.occupee or (actions and actions.en_cours()):
		return
	var l := to_local(joueuse.global_position)
	var p := Vector2(l.x, l.z)
	var sol := hauteur_sol(p)
	var perdue := l.y < sol - SOUS_TERRAIN or (distance_marche(p) > 2.5 and not (tente and tente.sous_la_toile(l)))
	if perdue:
		var retour := _dernier_sur if _dernier_sur != Vector3.INF else point_entree
		joueuse.global_position = to_global(retour + Vector3(0, 0.05, 0))
		joueuse.velocity = Vector3.ZERO
		joueuse.reset_physics_interpolation()
		secours += 1
		return
	_temps_sur += delta
	if _temps_sur >= DELAI_SUR and joueuse.is_on_floor() and distance_marche(p) <= 0.0 and absf(l.y - sol) < 0.3:
		_temps_sur = 0.0
		_dernier_sur = Vector3(l.x, sol, l.z)


## Les chemins de pierres : un petit coup de pouce en l'air. Au-dessus d'une pierre plate (pas celle d'où
## elle a sauté), les pieds plus haut que son dessus, elle est freinée vers son milieu : même en courant
## (le joystick à fond), elle s'y pose au lieu de passer par-dessus.
func _aider_atterrissage(delta: float) -> void:
	if not joueuse.a_saute.is_connected(_a_saute):
		joueuse.a_saute.connect(_a_saute)
	if not joueuse.en_saut or joueuse.etat_eau == "nage":
		return
	var l := to_local(joueuse.global_position)
	for k in pierres_plates.size():
		var q: Dictionary = pierres_plates[k]
		var vers: Vector2 = q["centre"] - Vector2(l.x, l.z)
		if k == _pierre_du_saut or vers.length() > float(q["rayon"]) + 0.35 or l.y < float(q["dessus"]) - 0.02:
			continue
		var v := Vector2(joueuse.velocity.x, joueuse.velocity.z).lerp(vers * 3.0, 1.0 - exp(-14.0 * delta))
		joueuse.velocity.x = v.x
		joueuse.velocity.z = v.y
		return


func _a_saute() -> void:
	_pierre_du_saut = -1
	var l := to_local(joueuse.global_position)
	for k in pierres_plates.size():
		var q: Dictionary = pierres_plates[k]
		if Vector2(l.x, l.z).distance_to(q["centre"]) < float(q["rayon"]) + 0.3 and absf(l.y - float(q["dessus"])) < 0.2:
			_pierre_du_saut = k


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
