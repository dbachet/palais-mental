class_name ActionsMaison
extends Node3D
## Utiliser les objets de Ma maison (jeu libre ; retour iPad : « ajouter animations pour manger,
## ou utiliser un objet »).
##
## Près d'un objet (2 m ou moins, comme « Regarder »), le gros bouton d'action propose de s'en
## servir ; toucher l'objet à l'écran fait pareil (principal.gd : cible « utiliser ») :
## - gourmandise : « Manger » ; elle la prend (elle disparaît de sa place), la porte à la bouche
##   (animation Manger, AnimationManger), trois bouchées avec un petit « croc » doux, la
##   gourmandise diminue dans sa main ; puis elle revient à sa place : rien n'est perdu ;
## - chaise, fauteuil, chaise longue, pouf : « S'asseoir » (Sitting_Idle avec la pose PoseAssise :
##   les cuisses sur le siège, les mollets qui pendent devant son bord ; place, hauteur et avancée
##   des mollets prises sur le dessus réel du siège : pose_assise()) ;
## - lit : « S'allonger » (couchée sur le dos, la tête sur l'oreiller, Idle ralenti avec la pose
##   PoseAllongee : dos et jambes à plat ; place et hauteur prises au profil réel du lit : pose_allongee()) ;
## - lampe : « Allumer » / « Éteindre » (Interact, une lumière chaude s'allume ; 3 au plus, 2 dans
##   Ma maison à deux pièces : avec les plafonniers, 4 lumières au plus) ;
## - les autres objets (sauf les tapis) : « Toucher » (Interact, petit son).
## Assise ou allongée, le bouton devient « Se lever » ; pousser le joystick ou « Sauter » la fait
## aussi se lever (Joueuse.veut_bouger). Pendant une action, la joueuse est « occupée » : elle ne
## bouge pas, ne tombe pas, ne saute pas.
## Rien n'est écrit dans la sauvegarde (lampes allumées comprises : c'est du jeu libre). Figer le
## monde (décorer, atelier, panneau du temps…) ou sortir arrête l'action en cours (arreter()).
## Le nœud est un enfant de l'intérieur, sans transformation : ses positions sont celles de la pièce.
##
## Demandes de l'enfant (2 déc. 2026) : la même logique sert aussi
## - dans le village (creer_village()) : s'asseoir sur les bancs de la place (« S'asseoir », face à
##   la fontaine) et s'allonger sur les transats (près de la mare et dans le jardin de Ma maison) ;
##   le nœud est alors un enfant du village (repère du monde) ;
## - pour les bonbonnières (Interieur.bonbonniere) : « Prendre un bonbon » (animation Manger, un
##   bonbon dans la main, son doux « bonbon »), dans Ma maison et dans les maisons de révision
##   qui en ont une (creer_maison() : seulement la bonbonnière, rien d'autre ne change dans la
##   révision). Rien n'est écrit, rien ne change dans le sac ni dans la révision.
##   Demande du parent (3 déc. 2026) : celle de Ma maison est un objet de Décorer (« deco:bonbonniere ») :
##   « Prendre un bonbon » là où elle est posée (au sol, ou sur un meuble : elle se place devant le
##   meuble), et dans le village quand elle l'a sortie de son sac (definir_dehors(), ObjetsDehors).
## Se lever (retour iPad : sur une chaise face au mur, elle se relevait dans le mur et tombait
## dans le vide) : la place où elle se relève est cherchée au moment de se lever (place_debout()),
## devant le siège, puis sur les côtés, derrière, puis là où elle était avant de s'asseoir, et
## enfin en cercles autour ; chaque place est dans la pièce et vérifiée par une requête physique
## (la capsule de la joueuse contre les murs et les meubles).
##
## Lot « Sac à dos, valise, cuisine et salle de bain » : les objets de Décorer de la cuisine et de la
## salle de bain (CatalogueDeco) ont leurs actions (EffetsMaison pour l'eau, la vapeur, la mousse) :
## - évier, lavabo : « Se laver les mains » (Interact deux fois, un filet d'eau et des gouttes) ;
## - cuisinière : « Cuisiner » (une marmite sur le feu, de la vapeur, le petit « crépite ») ;
## - frigo : « Ouvrir le frigo » (le « clac » du coffre, puis elle mange une glace à l'eau) ;
## - douche : « Prendre une douche » (elle entre, une pluie douce 3 s, elle ressort devant) ;
## - toilettes : « Tirer la chasse » (Interact, « plouf ») ;
## - baignoire : « Prendre un bain » : elle s'assoit au fond, les jambes allongées, dans la mousse
##   (qui cache ses jambes) ; le bouton devient « Sortir du bain » ;
## - les gourmandises de la cuisine (CatalogueDeco.A_MANGER) : « Manger », comme les autres.
##
## Demande du parent (3 déc. 2026, « une fois sortis, on doit pouvoir soit utiliser (manger, jouer,
## petite animation) soit les remettre dans le sac ») : les objets sortis du sac dans le village, à la
## piscine et à la montagne (ObjetsDehors.elements_actions(), definir_dehors()) ont la même action que
## dans Ma maison (action_de()) :
## - « Manger » : comme dans Ma maison, la gourmandise revient à sa place après (elle n'est pas
##   mangée pour de bon : rien ne se perd) ; l'élément dit qui la cache (« cacheur ») ;
## - radio, enceintes : « Jouer de la musique » (Interact, le petit air « reveler », des notes de
##   musique qui montent en se balançant pendant 3 s, EffetsMaison.notes()), partout ;
## - lampe : « Allumer » / « Éteindre » ; bonbonnière : « Prendre un bonbon » ;
## - le reste : « Toucher », avec de petites paillettes qui s'envolent (EffetsMaison.paillettes()).

## Les actions, et le texte du gros bouton.
const LIBELLES := {"manger": "Manger", "s_asseoir": "S'asseoir", "s_allonger": "S'allonger",
		"allumer": "Allumer", "eteindre": "Éteindre", "toucher": "Toucher", "se_lever": "Se lever",
		"bonbon": "Prendre un bonbon", "laver": "Se laver les mains", "cuisiner": "Cuisiner",
		"frigo": "Ouvrir le frigo", "douche": "Prendre une douche", "chasse": "Tirer la chasse",
		"bain": "Prendre un bain", "sortir_du_bain": "Sortir du bain", "musique": "Jouer de la musique"}
## Les actions qui passent avant le meuble qui porte l'objet (gros bouton) : PRIORITE.
const AVANT_LE_MEUBLE: PackedStringArray = ["manger", "bonbon"]
## Distance (m, à plat) à l'objet en dessous de laquelle le bouton apparaît.
const PORTEE := 2.0
## Dehors (bancs, transats) : plus près, pour que « S'asseoir » ne s'affiche pas dès qu'on traverse
## la place (le départ est à 1,7 m d'un banc).
const PORTEE_DEHORS := 1.3
## Avance (m) donnée aux gourmandises et aux objets posés sur un meuble pour le gros bouton.
const PRIORITE := 0.4
## Les modèles (Furniture Kit) de chaque action ; les tapis n'en ont pas.
const SIEGES: PackedStringArray = ["chairCushion", "loungeChairRelax", "loungeChair", "loungeSofaOttoman",
		"loungeSofa", "loungeDesignChair", "chair", "chairDesk", "chairRounded", "stoolBar"]
const LITS: PackedStringArray = ["bedSingle", "bedDouble", "bedBunk"]
const LAMPES: PackedStringArray = ["lampRoundTable", "lampSquareTable", "lampRoundFloor", "lampSquareFloor", "lampWall"]
const MUSIQUE: PackedStringArray = ["radio", "speakerSmall", "speaker", "televisionVintage", "televisionModern"]
## Parmi eux, ceux qui jouent de la musique (« Jouer de la musique ») ; les télévisions : « Toucher ».
const JOUE_MUSIQUE: PackedStringArray = ["radio", "speakerSmall", "speaker"]
const SANS_ACTION: PackedStringArray = ["rugRound", "rugSquare", "rugRectangle", "rugRounded", "rugDoormat"]
## Les actions où elle reste (jusqu'à « Se lever ») ; les autres finissent seules.
const TENUES: PackedStringArray = ["s_asseoir", "s_allonger", "bain"]
## Les actions des objets de la cuisine et de la salle de bain (modèle du Furniture Kit -> action).
const ACTIONS_DECO := {"kitchenSink": "laver", "bathroomSinkSquare": "laver", "kitchenStove": "cuisiner",
		"kitchenFridge": "frigo", "shower": "douche", "toilet": "chasse", "bathtub": "bain", "bonbonniere": "bonbon"}
## Durée (s) des actions d'un coup de la cuisine et de la salle de bain ; les autres : FIN_INTERAGIR.
const DUREES := {"laver": 2.6, "cuisiner": 3.4, "frigo": 0.8 + AnimationManger.DUREE, "douche": 3.6, "chasse": 1.6,
		"musique": 3.4}
## Le frigo : elle l'ouvre (Interact) puis mange une glace à l'eau sortie du frigo (à cet instant, s).
const FRIGO_MANGER := 0.8
## Le bain : le dessous des fesses est à tant au-dessus du fond de la baignoire (m), le bassin à tant
## du milieu de la baignoire, vers sa tête (m), les mollets allongés devant elle (PoseAssise.mollets) ;
## la mousse est à tant sous le bord.
const BAIN := {"fond": 0.012, "recul": 0.16, "mollets": 1.5, "mousse": 0.045}
## Fille chibi assise (Sitting_Idle et PoseAssise), mesurée sur PersonnageQuaternius (m, repère du
## modèle : z vers son devant, y au-dessus de ses pieds debout ; retour iPad « les jambes passent à
## travers le banc ou le fauteuil ») : « fesses » : le dessous des fesses et des cuisses ; « genou »,
## « cheville » : (z, y) des articulations (le mollet tourne autour du genou, PoseAssise.mollets) ;
## « recul » : le bassin est à tant derrière la position de la joueuse.
## Mesurées sur la « vraie chibi » (lot 2 : tenues paysanne et exploratrice, couettes et chignons),
## tous les sommets skinnés, boîtes élargies de 5 mm.
const ASSISE := {"fesses": 0.178, "genou": Vector2(0.006, 0.206), "cheville": Vector2(0.011, 0.039), "recul": 0.136}
## Le corps assis en boîtes (repère du modèle) : [z de l'arrière, z de l'avant, y du bas, demi-largeur] :
## cuisses et fesses (la première : elle repose sur le siège), bas du dos, dos, épaules, bras,
## avant-bras, mains, tête et cheveux, mèches sous la tête, puis les couettes (la dernière boîte).
## Rien du siège ne doit monter dans ces boîtes.
## Le 5e nombre : de combien la demi-largeur diminue, par sinus de l'angle des bras rapprochés
## (PoseAssise.bras ; mesuré : bras, avant-bras, mains).
const CORPS_ASSIS := [[-0.191, 0.013, 0.174, 0.131, 0.0], [-0.186, -0.057, 0.257, 0.092, 0.0],
		[-0.156, -0.034, 0.3, 0.067, 0.0], [-0.149, -0.017, 0.368, 0.104, 0.0], [-0.143, -0.061, 0.327, 0.123, 0.1],
		[-0.14, 0.01, 0.234, 0.123, 0.11], [-0.05, 0.064, 0.232, 0.093, 0.19], [-0.239, 0.135, 0.514, 0.252, 0.0],
		[-0.129, 0.113, 0.392, 0.151, 0.0], [-0.226, -0.001, 0.203, 0.242, 0.0]]
## Les bras essayés (radians, PoseAssise.bras) : comme dans Sitting_Idle, puis un peu rapprochés du
## corps (entre les accoudoirs serrés de la chaise longue).
const BRAS_ASSIS: Array[float] = [0.0, 0.15]
## Les couettes essayées (PersonnageQuaternius.couettes_devant) : elles pendent (dernière boîte de
## CORPS_ASSIS), puis, entre des accoudoirs serrés, ramenées devant les épaules (cette boîte-ci).
const COUETTES_ASSISES: Array[float] = [0.0, 1.0]
const COUETTES_DEVANT_ASSISE := [-0.116, 0.081, 0.204, 0.136, 0.0]
## Le bas des jambes (repère du modèle, Sitting_Idle) : points du mollet (z, y), tournés autour du genou,
## et du pied (z, y), qui suit la cheville en restant à plat (enveloppes mesurées, élargies de 4 mm) ;
## demi-largeur des deux jambes.
const MOLLETS_ASSIS: Array[Vector2] = [Vector2(-0.029, 0.064), Vector2(-0.01, 0.03), Vector2(0.024, 0.029),
		Vector2(0.047, 0.045), Vector2(0.051, 0.193), Vector2(0.014, 0.228), Vector2(-0.019, 0.207), Vector2(-0.039, 0.177)]
const PIEDS_ASSIS: Array[Vector2] = [Vector2(-0.015, 0.046), Vector2(-0.014, 0.012), Vector2(0.062, 0.001),
		Vector2(0.099, 0.009), Vector2(0.097, 0.024), Vector2(0.038, 0.071), Vector2(0.027, 0.07), Vector2(-0.012, 0.051)]
const LARGEUR_JAMBES := 0.145
## Pas (m) de la carte du dessus d'un siège (assise), et sa demi-largeur autour du milieu du siège.
const PAS_CARTE := 0.01
const DEMI_CARTE := 0.24
## Jeu (m) gardé entre le corps et le siège, au-dessus et en arrière (dossier), et au-dessus du sol.
const JEU_ASSISE := 0.006
## Les mollets avancent au plus de tant (radians), par pas de PAS_MOLLETS.
const MOLLETS_MAX := 1.5
const PAS_MOLLETS := 0.0873
## Allongée (PoseAllongee : dos et jambes droits), mesurés sur la vraie chibi couchée (lot 2, m ; repère
## du modèle couché : « s » le long du corps, des pieds vers la tête, « u » au-dessus du plan du dos) :
## « dos » : hauteur du repère du modèle (ses pieds) au-dessus du matelas pour que le dos, les jambes
## et les talons le frôlent ; « marge » : entre le haut de la tête et le bout du lit (ou son
## dossier) ; « dossier » : un dessus plus haut que le matelas d'autant est le dossier du lit (la tête
## s'arrête avant) ; « jeu » : marge gardée sous le haut du corps et la tête.
const ALLONGEE := {"dos": 0.1, "marge": 0.03, "dossier": 0.12, "jeu": 0.01}
## La grosse tête dépasse de 9 cm sous le plan du dos : couchée à plat, elle passerait dans le matelas.
## Le haut du corps se relève donc (PoseAllongee.relever_dos : l'os spine_01 tourne autour de son
## origine PIVOT_ALLONGEE, (s, u)), juste assez pour que la tête repose sur l'oreiller (ou le haut du
## transat) : comme une enfant calée sur son oreiller. HAUT_ALLONGE : le dessous du haut du corps
## (os spine_01 et ses enfants : dos, bras, tête, cheveux, couettes ramenées sur sa poitrine,
## PersonnageQuaternius.couettes_devant : sinon, le haut du corps relevé, elles passeraient sous
## elle), (s, u) tous les 3 cm, et son point le plus loin vers la tête (le haut des cheveux).
const PIVOT_ALLONGEE := Vector2(0.424, 0.083)
const HAUT_ALLONGE: Array[Vector2] = [Vector2(0.36, 0.141), Vector2(0.39, 0.104), Vector2(0.414, 0.017),
		Vector2(0.425, 0.03), Vector2(0.48, 0.045), Vector2(0.507, 0.043), Vector2(0.54, 0.039), Vector2(0.568, 0.025),
		Vector2(0.599, 0.017), Vector2(0.614, 0.014), Vector2(0.657, -0.006), Vector2(0.686, -0.049), Vector2(0.712, -0.054),
		Vector2(0.734, -0.067), Vector2(0.775, -0.079), Vector2(0.795, -0.081), Vector2(0.835, -0.092), Vector2(0.854, -0.09),
		Vector2(0.877, -0.076), Vector2(0.903, -0.013), Vector2(0.931, 0.082), Vector2(0.935, 0.089)]
## Le haut du corps se relève au plus de tant (radians), par pas de PAS_RELEVER.
const RELEVER_MAX := 0.7
const PAS_RELEVER := 0.025
## Pas (m) du profil des lits et des transats : la hauteur réelle de leur dessus le long de leur
## milieu, d'un bout (pieds) à l'autre (tête). Clé « profil » des éléments « s_allonger ».
const PAS_PROFIL := 0.025
## Où elle se tient devant un objet (m), et la durée du petit déplacement pour s'y mettre (s).
const DISTANCE_OBJET := 0.45
const DUREE_PLACEMENT := 0.3
## Se lever : écart (m) entre le bord du siège ou du lit et la place où elle se relève, et marge
## gardée le long des murs (rayon de sa capsule et un peu plus).
const ECART_LEVER := 0.4
const MARGE_MUR := 0.3
## Interact (lampe, toucher) : instant où la main touche l'objet, et fin du geste (s, rythme compris).
const INSTANT_TOUCHER := 0.55
const FIN_INTERAGIR := 1.35
## La gourmandise revient à sa place ce temps après la dernière bouchée (s).
const RETOUR_GOURMANDISE := 1.2
## Taille de la gourmandise dans sa main (m), et ce qu'il en reste après chaque bouchée.
const TAILLE_EN_MAIN := 0.095
const RESTE_BOUCHEES: Array[float] = [0.72, 0.48, 0.25]
## Lumières ponctuelles dans une maison (PLAN §7 : 4 au plus) : les plafonniers (un par pièce) et
## les lampes allumées ; avec une seule pièce, 3 lampes.
const LUMIERES_MAX := 4
const COULEUR_LAMPE := Color(1.0, 0.8, 0.52)

## Ma maison (objets posés et meubles fixes), ou null (maison de révision, village).
var ma_maison: MaMaison
## La pièce (null dans le village).
var interieur: Interieur
var joueuse: Joueuse
## Où elle peut se relever (x, z dans le repère du nœud) : la pièce moins une marge le long des
## murs, ou le village moins une marge le long de ses bords.
var zone := Rect2()
## Les éléments donnés de l'extérieur (bancs et transats du village), même format que `elements`.
var externes: Array[Dictionary] = []
## Les objets sortis dans le lieu (village, piscine, montagne) dont on se sert (ObjetsDehors.elements_actions()).
var dehors: Array[Dictionary] = []
## Distance (m) en dessous de laquelle le gros bouton apparaît (PORTEE, PORTEE_DEHORS dans le village).
var portee := PORTEE
## Lot 11 (la montagne) : la hauteur du sol en (x, z) du repère du nœud, Callable(Vector2) -> float ;
## sans elle, le sol est à 0 partout (maisons, village, piscine). Les places où elle se relève et leur
## vérification suivent alors le relief.
var sol_lieu := Callable()
## Ce dont on peut se servir : [{ id, action, modele, boite (AABB, repère de la pièce), devant,
## tete (direction de l'oreiller, lit), dessus (hauteur du siège, du lit), objet (indice dans
## ma_maison.objets, -1 pour un meuble fixe), et pour certains : taille (Vector2 : largeur sur le
## côté, profondeur vers le devant ; lit et transat : largeur, longueur vers la tête ; pour un
## meuble tourné, la boîte alignée sur les axes serait trop grande), support (AABB du meuble qui
## porte la bonbonnière : elle se place devant lui) ; sièges : chemin et modele_transformation (leur
## modèle tel que posé, pour le dessus réel : carte_siege()), et carte, calculée à la première assise }].
var elements: Array[Dictionary] = []
## L'action en cours (« manger », « s_asseoir »…, "" : aucune) et son élément.
var action := ""
var element := {}
## Les lampes allumées : id de l'élément -> OmniLight3D.
var lampes := {}

var _debout := Vector3.ZERO
## Où elle était (repère de la pièce) quand elle s'est assise ou allongée.
var _avant := Vector3.ZERO
var _temps := 0.0
var _bouchees := 0
var _touche := false
var _commence := false
## Temps (s) avant que la gourmandise mangée revienne à sa place (négatif : rien à faire).
var _retour := -1.0
var _en_main: Node3D
var _cachee := ""
## Qui cache la gourmandise mangée : ma_maison.cacher, ou ObjetsDehors.cacher (un objet sorti).
var _cacheur := Callable()
var _tween: Tween
## Bonbons pris depuis l'entrée dans la pièce (tests ; la couleur du suivant en dépend).
var bonbons_pris := 0


## Les actions de Ma maison `m`, pour la joueuse `j`.
static func creer(m: MaMaison, j: Joueuse) -> ActionsMaison:
	var a := ActionsMaison.new()
	a.name = "ActionsMaison"
	a.ma_maison = m
	a.interieur = m.interieur
	a.joueuse = j
	a._zone_piece()
	a._construire_elements()
	m.change.connect(a._objets_changes)
	return a


## Les actions d'une maison de révision : seulement sa bonbonnière (null s'il n'y en a pas).
static func creer_maison(i: Interieur, j: Joueuse) -> ActionsMaison:
	if i == null or i.bonbonniere.is_empty():
		return null
	var a := ActionsMaison.new()
	a.name = "ActionsMaison"
	a.interieur = i
	a.joueuse = j
	a._zone_piece()
	a._construire_elements()
	return a


## Les actions du village : les bancs et les transats (Village.sieges), repère du village.
static func creer_village(v: Village, j: Joueuse) -> ActionsMaison:
	var a := ActionsMaison.new()
	a.name = "ActionsVillage"
	a.joueuse = j
	var demi := v.cote * 0.5 - 1.0
	a.zone = Rect2(-demi, -demi, demi * 2.0, demi * 2.0)
	a.portee = PORTEE_DEHORS
	for e: Dictionary in v.sieges:
		a.externes.append(e.duplicate())
	a._construire_elements()
	return a


## Les actions d'un lieu du dehors fait de sièges donnés (la piscine du lot 10 : ses transats), repère du
## lieu ; `zone` : où elle peut se relever ; `sol` (lot 11, la montagne) : la hauteur du sol du lieu.
static func creer_lieu(sieges: Array[Dictionary], zone_lieu: Rect2, j: Joueuse, sol := Callable()) -> ActionsMaison:
	var a := ActionsMaison.new()
	a.name = "ActionsLieu"
	a.joueuse = j
	a.zone = zone_lieu
	a.portee = PORTEE_DEHORS
	a.sol_lieu = sol
	for e: Dictionary in sieges:
		a.externes.append(e.duplicate())
	a._construire_elements()
	return a


## Où elle peut se relever : toutes les pièces (le rectangle qui les contient ; place_libre() vérifie
## aussi qu'elle est bien dans une pièce, loin de ses murs).
func _zone_piece() -> void:
	zone = interieur.emprise().grow(-MARGE_MUR)


## Combien de lampes peuvent être allumées à la fois (3 dans une pièce, 2 dans Ma maison à deux pièces).
func lampes_max() -> int:
	var plafonniers := maxi(1, interieur.salles.size()) if interieur else 1
	return maxi(1, LUMIERES_MAX - plafonniers)


func _enter_tree() -> void:
	if is_instance_valid(joueuse) and not joueuse.veut_bouger.is_connected(terminer):
		joueuse.veut_bouger.connect(terminer)


func _exit_tree() -> void:
	arreter(true)
	if is_instance_valid(joueuse) and joueuse.veut_bouger.is_connected(terminer):
		joueuse.veut_bouger.disconnect(terminer)


# ---------------------------------------------------------------------------------------
# Ce dont on peut se servir
# ---------------------------------------------------------------------------------------

## L'action d'un objet : genre (« objet » pour une gourmandise, sinon un meuble) et modèle.
static func action_de(genre: String, modele: String) -> String:
	if genre == "objet":
		return "manger"
	if genre == "deco":
		if CatalogueDeco.A_MANGER.has(modele):
			return "manger"
		if ACTIONS_DECO.has(modele):
			return ACTIONS_DECO[modele]
	if SANS_ACTION.has(modele):
		return ""
	if SIEGES.has(modele):
		return "s_asseoir"
	if LITS.has(modele):
		return "s_allonger"
	if LAMPES.has(modele):
		return "allumer"
	if JOUE_MUSIQUE.has(modele):
		return "musique"
	return "toucher"


func _construire_elements() -> void:
	elements.clear()
	if ma_maison:
		_elements_ma_maison()
	if interieur and not interieur.bonbonniere.is_empty():
		var bb: Dictionary = interieur.bonbonniere
		elements.append({"id": "bonbonniere", "action": "bonbon", "modele": "bonbonniere", "objet": -1, "sur_meuble": true,
				"boite": bb["boite"], "support": bb["support"], "devant": _horizontal(bb["devant"]),
				"tete": -_horizontal(bb["devant"]), "dessus": (bb["boite"] as AABB).end.y})
	for e in externes:
		elements.append(e)
	for e in dehors:
		elements.append(e)


## Les objets sortis dans le lieu changent (ObjetsDehors) : leurs éléments sont refaits.
func definir_dehors(liste: Array[Dictionary]) -> void:
	dehors = liste
	_objets_changes()


## Les objets posés et les meubles fixes de Ma maison.
func _elements_ma_maison() -> void:
	for i in ma_maison.objets.size():
		var o: Dictionary = ma_maison.objets[i]
		var gi := MaMaison.decouper(o["cle"])
		var a := action_de(gi[0], gi[1])
		if a == "":
			continue
		var t := ma_maison.transformation_de(i)
		var e := {"id": MaMaison.cle_cache(o), "action": a, "modele": gi[1], "objet": i, "cle": o["cle"], "sur_meuble": bool(o["dessus"]),
				"boite": t * Assembleur.boite_modele(MaMaison.chemin_modele(o["cle"])), "devant": _horizontal(t.basis.z)}
		e["tete"] = -e["devant"]
		e["dessus"] = (e["boite"] as AABB).end.y
		if a == "bain" or a == "cuisiner" or a == "laver" or a == "douche":
			e["chemin"] = MaMaison.chemin_modele(o["cle"])
			e["modele_transformation"] = t
		if a == "s_asseoir":
			e["dessus"] = ma_maison.hauteur_dessus_meuble(o["cle"]) + (ma_maison.hauteur_dessus(o["case"]) if o["dessus"] else 0.0)
			e["chemin"] = MaMaison.chemin_modele(o["cle"])
			e["modele_transformation"] = t
		if a == "bonbon" and o["dessus"]:
			# La bonbonnière sur un meuble : elle se place devant le meuble, pas dedans.
			var support := _support_de_case(o["case"])
			if support.size != Vector3.ZERO:
				e["support"] = support
		elements.append(e)
	for m: Dictionary in interieur.meubles:
		if not interieur.bonbonniere.is_empty() and m["boite"] == interieur.bonbonniere["support"]:
			continue  # la table de la bonbonnière : c'est la bonbonnière qu'on utilise
		var a := action_de("meuble", str(m["modele"]))
		if a == "":
			continue
		var t: Transform3D = m["transformation"]
		var boite: AABB = m["boite"]
		var e := {"id": "fixe:" + str(m["id"]), "action": a, "modele": str(m["modele"]), "objet": -1, "sur_meuble": false,
				"boite": boite, "devant": _horizontal(t.basis.z), "tete": -_horizontal(t.basis.z), "dessus": boite.end.y}
		if a == "s_allonger" or a == "s_asseoir":
			e["dessus"] = _dessus_fixe(boite)
		if a == "s_allonger":
			e["profil"] = _profil_fixe(e, str(m["modele"]), t)
		if a == "s_asseoir":
			e["chemin"] = Interieur.DOSSIER_MEUBLES + str(m["modele"]) + ".glb"
			e["modele_transformation"] = m["modele_transformation"]
		elements.append(e)


## La boîte du meuble (posé au sol ou fixe) de la case `c` de Ma maison, ou une boîte vide.
func _support_de_case(c: Vector2i) -> AABB:
	var i := ma_maison.objet_en(c)
	if i >= 0:
		return ma_maison.transformation_de(i) * Assembleur.boite_modele(MaMaison.chemin_modele(ma_maison.objets[i]["cle"]))
	var p := ma_maison.centre_case(c)
	for m: Dictionary in interieur.meubles:
		var b: AABB = m["boite"]
		if p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z:
			return b
	return AABB()


## Largeur et profondeur de l'élément `e` (Vector2) : sa « taille » quand il est tourné (banc,
## transat), sinon sa boîte vue depuis son devant (siège) ou depuis sa tête (lit : largeur, longueur).
static func dimensions(e: Dictionary) -> Vector2:
	if e.has("taille"):
		return e["taille"]
	var b: AABB = e["boite"]
	var axe: Vector3 = e["tete"] if e["action"] == "s_allonger" else e["devant"]
	var cote := axe.cross(Vector3.UP).normalized()
	return Vector2(absf(cote.x) * b.size.x + absf(cote.z) * b.size.z, absf(axe.x) * b.size.x + absf(axe.z) * b.size.z)


## Hauteur du dessus d'un meuble fixe (le matelas du lit) : celle des cases de la grille qu'il couvre.
func _dessus_fixe(boite: AABB) -> float:
	var h := 0.0
	for c: Vector2i in ma_maison.dessus_fixes:
		var p := ma_maison.centre_case(c)
		if p.x > boite.position.x and p.x < boite.end.x and p.z > boite.position.z and p.z < boite.end.z:
			h = maxf(h, float(ma_maison.dessus_fixes[c]))
	return h if h > 0.0 else boite.size.y * 0.5


## Profil d'un lit fixe (PAS_PROFIL) : le dessus réel de son modèle (les triangles, comme les cases
## de Décorer) le long de son milieu, du pied à la tête. `t` : rotation et place du meuble ; son
## échelle se déduit de sa boîte.
func _profil_fixe(e: Dictionary, modele: String, t: Transform3D) -> PackedFloat32Array:
	var chemin := Interieur.DOSSIER_MEUBLES + modele + ".glb"
	var boite_modele := Assembleur.boite_modele(chemin)
	var boite: AABB = e["boite"]
	var base := t.basis.orthonormalized().scaled(Vector3.ONE * boite.size.y / maxf(boite_modele.size.y, 0.001))
	var centre_bas := Vector3(boite_modele.get_center().x, boite_modele.position.y, boite_modele.get_center().z)
	var inverse := Transform3D(base, t.origin - base * centre_bas).affine_inverse()
	var tete: Vector3 = e["tete"]
	var longueur := dimensions(e).y
	var centre := Vector3(boite.get_center().x, 0.0, boite.get_center().z)
	var profil := PackedFloat32Array()
	for k in int(floor(longueur / PAS_PROFIL)) + 1:
		var p := centre + tete * (-longueur * 0.5 + k * PAS_PROFIL)
		var local := inverse * p
		var d := MaMaison.dessus_local(chemin, local.x, local.z)
		profil.append(0.0 if is_nan(d.x) else (inverse.affine_inverse() * Vector3(local.x, d.x, local.z)).y)
	return profil


## Hauteur réelle du dessus de l'élément `e` à `a` m de son milieu vers la tête (son profil, ou à
## défaut son « dessus »).
static func hauteur_profil(e: Dictionary, a: float) -> float:
	var profil: PackedFloat32Array = e.get("profil", PackedFloat32Array())
	if profil.is_empty():
		return float(e["dessus"])
	var k := clampi(int(round((a + dimensions(e).y * 0.5) / PAS_PROFIL)), 0, profil.size() - 1)
	return profil[k]


## Où et comment elle s'allonge sur `e` (repère de la pièce) : `pieds` (au sol, sous ses pieds),
## `dessus` (le matelas sous son dos et ses jambes), `relever` (haut du corps relevé, PoseAllongee),
## `soulever` (m : tout le corps plus haut, si relever ne suffit pas) et `sommet` (distance au milieu
## du meuble du haut de la tête, vers la tête). Le haut de la tête va contre le bout (ou le dossier) ;
## les jambes et les fesses reposent sur la partie la plus haute du matelas sous elles ; le haut du
## corps se relève juste assez pour que la grosse tête repose sur l'oreiller sans y entrer.
static func pose_allongee(e: Dictionary) -> Dictionary:
	var tete: Vector3 = e["tete"]
	var longueur := dimensions(e).y
	var b: AABB = e["boite"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	# Le matelas : le plus haut de la moitié du milieu ; le dossier, où le dessus le dépasse de beaucoup.
	var milieu := 0.0
	var a := -longueur * 0.25
	while a <= longueur * 0.25:
		milieu = maxf(milieu, hauteur_profil(e, a))
		a += PAS_PROFIL
	var bout := longueur * 0.5
	a = 0.0
	while a <= longueur * 0.5:
		if hauteur_profil(e, a) > milieu + ALLONGEE["dossier"]:
			bout = a
			break
		a += PAS_PROFIL
	var pivot := PIVOT_ALLONGEE
	var meilleur := {}
	var r := 0.0
	while r <= RELEVER_MAX + 0.001:
		# Le haut du corps tourné de r autour du pivot (vers le haut) ; le plus loin vers la tête.
		var points: Array[Vector2] = []
		var plus_loin := -INF
		for p in HAUT_ALLONGE:
			var q := pivot + (p - pivot).rotated(r)
			points.append(q)
			plus_loin = maxf(plus_loin, q.x)
		# Les pieds : le haut de la tête contre le bout, sans sortir du lit par les pieds.
		var pieds := maxf(bout - ALLONGEE["marge"] - plus_loin, -longueur * 0.5)
		# Le matelas sous les jambes et les fesses (jusqu'au pivot) : sa partie la plus haute.
		var dessus := 0.0
		a = pieds
		while a <= pieds + pivot.x:
			dessus = maxf(dessus, hauteur_profil(e, a))
			a += PAS_PROFIL
		# Ce qu'il manque au haut du corps (relevé) pour passer au-dessus du dessus réel.
		var manque := 0.0
		for q in points:
			manque = maxf(manque, hauteur_profil(e, pieds + q.x) + ALLONGEE["jeu"] - (dessus + q.y))
		if meilleur.is_empty() or manque < float(meilleur["soulever"]) - 0.002:
			meilleur = {"pieds": centre + tete * pieds, "dessus": dessus, "relever": r, "soulever": manque,
					"sommet": pieds + plus_loin}
		if manque <= 0.0:
			break
		r += PAS_RELEVER
	meilleur["soulever"] = maxf(float(meilleur["soulever"]), 0.0)
	return meilleur


## La carte du dessus réel du siège `e` (ses triangles, comme les cases de Décorer), dans son propre
## repère : rangées le long de son devant (du dos vers le devant), colonnes sur le côté (DEMI_CARTE de
## part et d'autre du milieu), tous les PAS_CARTE ; 0 là où il n'y a rien (le sol).
## { carte (PackedFloat32Array), rangees, colonnes, debut (distance au milieu de la 1re rangée) }.
## Calculée une fois par siège (gardée dans `e`).
static func carte_siege(e: Dictionary) -> Dictionary:
	if e.has("carte"):
		return e["carte"]
	var devant: Vector3 = e["devant"]
	var cote := devant.cross(Vector3.UP).normalized()
	var b: AABB = e["boite"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	var profondeur := dimensions(e).y
	var debut := -profondeur * 0.5 - PAS_CARTE
	var rangees := int(ceil((profondeur + PAS_CARTE * 2.0) / PAS_CARTE)) + 1
	var colonnes := int(round(DEMI_CARTE * 2.0 / PAS_CARTE)) + 1
	var carte := PackedFloat32Array()
	carte.resize(rangees * colonnes)
	carte.fill(0.0)
	var tris := MaMaison._triangles_modele(str(e.get("chemin", "")))
	var t: Transform3D = e.get("modele_transformation", Transform3D.IDENTITY)
	# Chaque triangle, dans le repère du siège (a : vers le devant, c : sur le côté), est tramé sur
	# les cases qu'il couvre (le plus haut l'emporte).
	for k in range(0, tris.size() - 2, 3):
		var p: Array[Vector3] = []
		for q in 3:
			var monde := t * tris[k + q]
			var v := monde - centre
			p.append(Vector3(v.dot(devant), monde.y, v.dot(cote)))
		var a0 := int(floor((minf(p[0].x, minf(p[1].x, p[2].x)) - debut) / PAS_CARTE))
		var a1 := int(ceil((maxf(p[0].x, maxf(p[1].x, p[2].x)) - debut) / PAS_CARTE))
		var c0 := int(floor((minf(p[0].z, minf(p[1].z, p[2].z)) + DEMI_CARTE) / PAS_CARTE))
		var c1 := int(ceil((maxf(p[0].z, maxf(p[1].z, p[2].z)) + DEMI_CARTE) / PAS_CARTE))
		if a1 < 0 or a0 >= rangees or c1 < 0 or c0 >= colonnes:
			continue
		var v0 := Vector2(p[1].x - p[0].x, p[1].z - p[0].z)
		var v1 := Vector2(p[2].x - p[0].x, p[2].z - p[0].z)
		var den := v0.x * v1.y - v1.x * v0.y
		if absf(den) < 1e-9:
			continue
		for ia in range(maxi(a0, 0), mini(a1, rangees - 1) + 1):
			for ic in range(maxi(c0, 0), mini(c1, colonnes - 1) + 1):
				var v2 := Vector2(debut + ia * PAS_CARTE - p[0].x, -DEMI_CARTE + ic * PAS_CARTE - p[0].z)
				var u := (v2.x * v1.y - v1.x * v2.y) / den
				var w := (v0.x * v2.y - v2.x * v0.y) / den
				if u < -1e-4 or w < -1e-4 or u + w > 1.0001:
					continue
				var y := p[0].y + u * (p[1].y - p[0].y) + w * (p[2].y - p[0].y)
				var i := ia * colonnes + ic
				carte[i] = maxf(carte[i], y)
	var resultat := {"carte": carte, "rangees": rangees, "colonnes": colonnes, "debut": debut}
	e["carte"] = resultat
	return resultat


## Le profil du siège (carte_siege()) sur une bande de `demi` m de part et d'autre de son milieu : la
## hauteur la plus haute de chaque rangée.
static func _bande(carte: Dictionary, demi: float) -> PackedFloat32Array:
	var colonnes: int = carte["colonnes"]
	var milieu := colonnes / 2
	var n := mini(int(ceil(demi / PAS_CARTE)), milieu)
	var c: PackedFloat32Array = carte["carte"]
	var bande := PackedFloat32Array()
	bande.resize(int(carte["rangees"]))
	for ia in bande.size():
		var h := 0.0
		for ic in range(milieu - n, milieu + n + 1):
			h = maxf(h, c[ia * colonnes + ic])
		bande[ia] = h
	return bande


## Le plus haut du profil `bande` entre `a0` et `a1` (m, vers le devant du siège) ; 0 hors du siège.
static func _plus_haut(carte: Dictionary, bande: PackedFloat32Array, a0: float, a1: float) -> float:
	var debut: float = carte["debut"]
	var i0 := maxi(int(floor((a0 - debut) / PAS_CARTE)), 0)
	var i1 := mini(int(ceil((a1 - debut) / PAS_CARTE)), bande.size() - 1)
	var h := 0.0
	for i in range(i0, i1 + 1):
		h = maxf(h, bande[i])
	return h


## Le plus bas du profil `bande` entre `a0` et `a1` (m) ; 0 hors du siège.
static func _plus_bas(carte: Dictionary, bande: PackedFloat32Array, a0: float, a1: float) -> float:
	var debut: float = carte["debut"]
	var i0 := int(floor((a0 - debut) / PAS_CARTE))
	var i1 := int(ceil((a1 - debut) / PAS_CARTE))
	var h := INF
	for i in range(i0, i1 + 1):
		h = minf(h, bande[i] if i >= 0 and i < bande.size() else 0.0)
	return h


## Comment elle s'assoit sur `e` (repère de la pièce) : `place` (au sol, sous ses pieds debout),
## `hauteur` (du modèle : ses pieds debout), `mollets` et `bras` (PoseAssise), `couettes` (PersonnageQuaternius.couettes_devant), `assise` (le dessus
## sous ses cuisses) et `ecart` (m : le plus qu'une partie du corps entre dans le siège ; 0 ou moins :
## rien). Sur la carte du dessus réel du siège, on cherche la pose la plus simple (couettes qui
## pendent, puis ramenées devant les épaules ; bras comme dans Sitting_Idle, puis rapprochés ; mollets
## verticaux si possible, puis avancés), puis la plus au fond :
## les cuisses posées sur l'assise (pas sur le dossier), le dos devant le dossier, les bras au-dessus
## des accoudoirs ou entre eux, les mollets devant le bord du siège (ou au-dessus d'un repose-jambes),
## les pieds au-dessus du sol.
static func pose_assise(e: Dictionary) -> Dictionary:
	var carte := carte_siege(e)
	var bandes := {}
	var meilleur := {}
	for couettes: float in COUETTES_ASSISES:
		for bras: float in BRAS_ASSIS:
			var trouvee := _pose_assise_essai(e, carte, bandes, couettes, bras, meilleur)
			if not trouvee.is_empty():
				return _pose_assise_trouvee(e, trouvee)
	if meilleur.is_empty():
		# Rien qui ressemble à une assise (ne devrait pas arriver) : l'ancienne place, au milieu.
		meilleur = {"s": ASSISE["recul"], "hauteur": float(e["dessus"]) - ASSISE["fesses"], "mollets": 0.0, "bras": 0.0,
				"couettes": 0.0, "assise": float(e["dessus"]), "ecart": 0.0}
	return _pose_assise_trouvee(e, meilleur)


## Un essai de pose_assise() avec ces couettes et ces bras : la pose sans écart la plus simple puis la
## plus au fond, ou {} (`meilleur` garde la pose au plus petit écart vue jusque-là).
static func _pose_assise_essai(e: Dictionary, carte: Dictionary, bandes: Dictionary, couettes: float, bras: float,
		meilleur: Dictionary) -> Dictionary:
	var jambes := _bande(carte, LARGEUR_JAMBES)
	var milieu := _bande(carte, 0.1)
	# L'assise : le dessus au milieu du siège (pas le haut du dossier ni des accoudoirs).
	var niveau := _plus_haut(carte, milieu, -0.1, 0.1)
	var profondeur := dimensions(e).y
	var cuisses: Array = CORPS_ASSIS[0]
	var cuisses_bande := _bande(carte, cuisses[3])
	# Les boîtes du haut du corps (bras rapprochés : moins larges) et le profil sous chacune.
	var boites: Array = []
	for k in range(1, CORPS_ASSIS.size()):
		var boite: Array = CORPS_ASSIS[k] if k < CORPS_ASSIS.size() - 1 or couettes == 0.0 else COUETTES_DEVANT_ASSISE
		var demi: float = snappedf(boite[3] - boite[4] * sin(bras), 0.001)
		if not bandes.has(demi):
			bandes[demi] = _bande(carte, demi)
		boites.append([boite[0], boite[1], boite[2], bandes[demi]])
	var mollets := 0.0
	while mollets <= MOLLETS_MAX + 0.001:
		var points := _bas_des_jambes(mollets)
		var s := -profondeur * 0.5
		while s <= profondeur * 0.5 + 0.3:
			var assise := _plus_haut(carte, cuisses_bande, s + cuisses[0], s + cuisses[1])
			var bassin := _plus_bas(carte, milieu, s - ASSISE["recul"] - 0.05, s - ASSISE["recul"] + 0.03)
			# Assise sur le siège : son dessus partout sous les fesses, pas plus haut que l'assise du milieu.
			if assise > 0.1 and assise <= niveau + 0.03 and bassin >= assise - 0.02:
				var hauteur: float = assise - ASSISE["fesses"] + JEU_ASSISE * 0.5
				var ecart := -INF
				for boite: Array in boites:
					var h := _plus_haut(carte, boite[3], s + boite[0] - JEU_ASSISE, s + boite[1])
					ecart = maxf(ecart, h + JEU_ASSISE - (hauteur + boite[2]))
				for p in points:
					# Le sol sous les jambes : 0, ou celui du lieu (lot 11 : le banc du belvédère, en haut).
					var h := maxf(_plus_haut(carte, jambes, s + p.x - JEU_ASSISE, s + p.x + JEU_ASSISE), float(e.get("sol", 0.0)))
					ecart = maxf(ecart, h + JEU_ASSISE - (hauteur + p.y))
				if meilleur.is_empty() or ecart < meilleur["ecart"] - 0.001:
					meilleur.merge({"s": s, "hauteur": hauteur, "mollets": mollets, "bras": bras, "couettes": couettes,
							"assise": assise, "ecart": ecart}, true)
				if ecart <= 0.0:
					return meilleur
			s += 0.01
		mollets += PAS_MOLLETS
	return {}


## Les points du bas des jambes (repère du modèle, (z, y)) quand les mollets avancent de `mollets`
## radians autour du genou (PoseAssise) : le mollet tourne, le pied suit la cheville en restant à plat.
static func _bas_des_jambes(mollets: float) -> Array[Vector2]:
	var genou: Vector2 = ASSISE["genou"]
	var cheville: Vector2 = ASSISE["cheville"]
	var points: Array[Vector2] = []
	for p in MOLLETS_ASSIS:
		points.append(genou + (p - genou).rotated(mollets))
	var cheville_tournee := genou + (cheville - genou).rotated(mollets)
	for p in PIEDS_ASSIS:
		points.append(cheville_tournee + p - cheville)
	return points


static func _pose_assise_trouvee(e: Dictionary, m: Dictionary) -> Dictionary:
	var b: AABB = e["boite"]
	var r := m.duplicate()
	r["place"] = Vector3(b.get_center().x, 0.0, b.get_center().z) + (e["devant"] as Vector3) * float(m["s"])
	return r


static func _horizontal(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.001 else Vector3.BACK


func _objets_changes() -> void:
	var avant := str(element.get("id", ""))
	_construire_elements()
	# Les lampes qui n'existent plus (rangées, déplacées) s'éteignent ; les autres suivent.
	for id: String in lampes.keys():
		var k := indice(id)
		if k < 0:
			(lampes[id] as Node).queue_free()
			lampes.erase(id)
		else:
			(lampes[id] as Node3D).position = _place_lumiere(elements[k])
	if action != "" and indice(avant) < 0:
		arreter()


## L'indice de l'élément `id`, ou -1.
func indice(id: String) -> int:
	for k in elements.size():
		if elements[k]["id"] == id:
			return k
	return -1


## Le texte du gros bouton pour l'élément `k` (-1 : « Se lever »).
func libelle(k: int) -> String:
	if k < 0 or k >= elements.size():
		return LIBELLES["se_lever"]
	# Lot 11 : un élément peut avoir son propre texte (le sac de couchage : « Dormir près du feu »).
	if elements[k].has("texte"):
		return elements[k]["texte"]
	var a: String = elements[k]["action"]
	if a == "allumer" and lampes.has(elements[k]["id"]):
		return LIBELLES["eteindre"]
	return LIBELLES[a]


## L'élément le plus proche de `position` (repère du monde) à moins de PORTEE, à plat :
## { indice, distance, texte, rang } (une gourmandise, ou un objet posé sur un meuble, passe avant
## le meuble : PRIORITE). Assise ou allongée : { indice: -1, texte: « Se lever » }. Pendant
## une action qui finit seule : {} (pas de bouton).
func cible_proche(position_monde: Vector3) -> Dictionary:
	if action in TENUES:
		return {"indice": -1, "distance": 0.0, "texte": LIBELLES["sortir_du_bain" if action == "bain" else "se_lever"]}
	if action != "":
		return {}
	var p := to_local(position_monde)
	var meilleur := {}
	for k in elements.size():
		var d := distance_a(elements[k], p)
		if d >= portee or not _proposable(elements[k], p):
			continue
		# Une gourmandise ou un petit objet posé sur un meuble passe avant le meuble qui le porte
		# (sa boîte est dans celle du meuble, qui serait toujours aussi proche).
		var rang := d - (PRIORITE if elements[k]["action"] in AVANT_LE_MEUBLE or elements[k]["sur_meuble"] else 0.0)
		if meilleur.is_empty() or rang < meilleur["rang"]:
			meilleur = {"indice": k, "distance": d, "texte": libelle(k), "rang": rang}
	return meilleur


## Montagne agrandie : un élément qui a un « dedans » (la tente : Callable(p) -> bool) n'est proposé
## que si elle y est (`p`, repère du nœud) ; on ne s'assoit pas sous la tente à travers la toile.
static func _proposable(e: Dictionary, p: Vector3) -> bool:
	return not e.has("dedans") or bool((e["dedans"] as Callable).call(p))


## Distance à plat de `p` (repère du nœud) à l'élément `e` : à sa boîte, ou, s'il est tourné (banc,
## transat : « taille »), à son rectangle dans son propre repère.
static func distance_a(e: Dictionary, p: Vector3) -> float:
	var b: AABB = e["boite"]
	if e.has("taille"):
		var axe: Vector3 = e["tete"] if e["action"] == "s_allonger" else e["devant"]
		var cote := axe.cross(Vector3.UP).normalized()
		var v := Vector3(p.x - b.get_center().x, 0.0, p.z - b.get_center().z)
		var demi: Vector2 = (e["taille"] as Vector2) * 0.5
		return Vector2(maxf(absf(v.dot(cote)) - demi.x, 0.0), maxf(absf(v.dot(axe)) - demi.y, 0.0)).length()
	var dx := maxf(maxf(b.position.x - p.x, p.x - b.end.x), 0.0)
	var dz := maxf(maxf(b.position.z - p.z, p.z - b.end.z), 0.0)
	return Vector2(dx, dz).length()


## Les cibles à toucher à l'écran : [{ type « utiliser », indice, position (repère de la pièce) }].
## Rien pendant une action.
func cibles() -> Array:
	var liste: Array = []
	if action != "":
		return liste
	var p := to_local(joueuse.global_position) if is_instance_valid(joueuse) and joueuse.is_inside_tree() and is_inside_tree() \
			else Vector3.INF
	for k in elements.size():
		if p != Vector3.INF and not _proposable(elements[k], p):
			continue
		var b: AABB = elements[k]["boite"]
		var centre := b.get_center()
		if elements[k]["action"] == "s_allonger":
			centre.y = elements[k]["dessus"]
		liste.append({"type": "utiliser", "indice": k, "position": centre})
	return liste


func en_cours() -> bool:
	return action != ""


# ---------------------------------------------------------------------------------------
# Agir
# ---------------------------------------------------------------------------------------

## Se sert de l'élément `k` (-1 : se lever). Faux si rien n'a commencé.
func utiliser(k: int) -> bool:
	if k < 0:
		terminer()
		return true
	if action != "" or k >= elements.size() or not is_instance_valid(joueuse):
		return false
	element = elements[k]
	action = element["action"]
	joueuse.occupee = true
	joueuse.velocity = Vector3.ZERO
	# L'action d'un coup commence après le petit déplacement (_process).
	_temps = -DUREE_PLACEMENT
	_bouchees = 0
	_touche = false
	_commence = false
	var b: AABB = element["boite"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	var sol := to_local(joueuse.global_position).y
	_avant = to_local(joueuse.global_position)
	match action:
		"s_asseoir":
			var pose := pose_assise(element)
			var place: Vector3 = pose["place"]
			# Lot 3 : assise sur sa jupe ou sa robe (le tissu sous les cuisses), un peu plus haut.
			var dessous := _personnage().epaisseur_dessous() if _personnage() else 0.0
			_placer(Vector3(place.x, sol, place.z), element["devant"], Vector3(0, float(pose["hauteur"]) + dessous - sol, 0), 0.0)
			_animer("assise")
			var personnage := _personnage()
			if personnage and personnage.pose_assise:
				personnage.pose_assise.mollets = pose["mollets"]
				personnage.pose_assise.bras = pose["bras"]
				personnage.ramener_couettes(pose["couettes"])
			_jouer("bouton")
		"s_allonger":
			var tete: Vector3 = element["tete"]
			var pose := pose_allongee(element)
			var pieds: Vector3 = pose["pieds"]
			# La place où elle se relèvera est cherchée au moment de se lever (place_debout()).
			_placer(Vector3(pieds.x, sol, pieds.z), -tete,
					Vector3(0, float(pose["dessus"]) + float(pose["soulever"]) + ALLONGEE["dos"] - sol
						+ (_personnage().epaisseur_dessous() if _personnage() else 0.0), 0), -PI * 0.5)
			_animer("allongee")
			var personnage := _personnage()
			if personnage and personnage.pose_allongee:
				personnage.pose_allongee.relever_dos = pose["relever"]
				personnage.pose_allongee.relever_tete = 0.0
				personnage.ramener_couettes(1.0)
			_jouer("bouton")
		"bain":
			_entrer_dans_le_bain(sol)
		_:
			# Devant l'objet, du côté d'où elle vient, tournée vers lui. La bonbonnière : devant le
			# meuble qui la porte (pas dedans), tournée vers le bocal.
			if element.has("support"):
				b = element["support"]
				centre = Vector3(b.get_center().x, 0.0, b.get_center().z)
			var vers := _horizontal(to_local(joueuse.global_position) - centre)
			if (to_local(joueuse.global_position) - centre).length() < 0.05:
				vers = element["devant"]
			var rayon := maxf(b.size.x, b.size.z) * 0.5
			var place := centre + vers * (rayon + DISTANCE_OBJET * 0.6)
			_debout = Vector3(place.x, sol, place.z)
			if action == "douche":
				# Elle entre sous la douche, tournée vers son ouverture ; elle ressortira en _debout. La
				# cabine devient transparente le temps de la douche (on la voit sous la pluie).
				_placer(Vector3(centre.x, sol, centre.z), element["devant"], Vector3.ZERO, 0.0)
				_cabine_transparente()
			else:
				_placer(_debout, -vers, Vector3.ZERO, 0.0)
	return true


## Fin voulue (« Se lever », joystick, « Sauter ») : assise ou allongée, elle se relève en douceur ;
## une action d'un coup s'arrête tout de suite.
func terminer() -> void:
	if action == "":
		return
	if not action in TENUES:
		arreter()
		return
	var personnage := _personnage()
	if personnage:
		personnage.finir_action()
	_debout = place_debout()
	action = "se_lever"
	# Tournée vers où elle va : à l'opposé du meuble.
	var b: AABB = element["boite"]
	_placer(_debout, _horizontal(_debout - Vector3(b.get_center().x, _debout.y, b.get_center().z)), Vector3.ZERO, 0.0)
	_tween.finished.connect(_liberer)


## Arrête tout de suite l'action en cours (monde figé, sortie, objet rangé) : la joueuse est debout,
## libre, la gourmandise revient à sa place. Les lampes restent comme elles sont. `sortie` : la
## pièce est en train d'être retirée (rien n'est reconstruit).
func arreter(sortie := false) -> void:
	if action == "" and _cachee == "":
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	var personnage := _personnage()
	if personnage and personnage.en_action():
		personnage.finir_action()
	if is_instance_valid(joueuse):
		var modele := joueuse.get_node_or_null("Modele") as Node3D
		if modele:
			modele.position = Vector3.ZERO
			modele.rotation.x = 0.0
		# À la fermeture du jeu, la joueuse peut déjà avoir quitté l'arbre : rien à replacer.
		var dans_le_monde := is_inside_tree() and joueuse.is_inside_tree()
		if action in TENUES and dans_le_monde:
			_debout = place_debout()
		if (action in TENUES or action == "se_lever" or action == "douche") and dans_le_monde:
			joueuse.global_position = to_global(_debout)
			joueuse.velocity = Vector3.ZERO
			joueuse.reset_physics_interpolation()
	_lacher_gourmandise()
	if sortie:
		_cachee = ""
		_cacheur = Callable()
	_remettre_gourmandise()
	_retour = -1.0
	_liberer()


func _liberer() -> void:
	_retirer_effets()
	action = ""
	element = {}
	if is_instance_valid(joueuse):
		joueuse.occupee = false
		joueuse.velocity = Vector3.ZERO


# ---------------------------------------------------------------------------------------
# Se lever : une place libre dans la pièce
# ---------------------------------------------------------------------------------------

## Les places où elle peut se relever, dans l'ordre de préférence (repère de la pièce, au sol) :
## assise, devant le siège, ses côtés, les coins de devant, derrière, puis où elle était avant ;
## allongée, le côté d'où elle est venue, l'autre côté, le pied du lit, puis où elle était.
func places_pour_se_lever() -> Array[Vector3]:
	var places: Array[Vector3] = []
	if element.is_empty():
		return places
	var b: AABB = element["boite"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	var avant := Vector3(_avant.x, 0.0, _avant.z)
	if element["action"] == "s_allonger":
		var tete: Vector3 = element["tete"]
		var cote := tete.cross(Vector3.UP).normalized()
		if cote.dot(avant - centre) < 0.0:
			cote = -cote
		var largeur := dimensions(element).x
		var longueur := dimensions(element).y
		for k: float in [0.0, -0.35, 0.35]:
			places.append(centre + cote * (largeur * 0.5 + ECART_LEVER) - tete * k)
		for k: float in [0.0, -0.35, 0.35]:
			places.append(centre - cote * (largeur * 0.5 + ECART_LEVER) - tete * k)
		places.append(centre - tete * (longueur * 0.5 + ECART_LEVER))
	else:
		var devant: Vector3 = element["devant"]
		var cote := devant.cross(Vector3.UP).normalized()
		var profondeur := dimensions(element).y
		var largeur := dimensions(element).x
		var avancee := maxf(ASSISE["recul"] + ECART_LEVER, profondeur * 0.5 + ECART_LEVER * 0.6)
		places.append(centre + devant * avancee)
		places.append(centre + cote * (largeur * 0.5 + ECART_LEVER))
		places.append(centre - cote * (largeur * 0.5 + ECART_LEVER))
		places.append(centre + devant * avancee + cote * (largeur * 0.5 + ECART_LEVER * 0.6))
		places.append(centre + devant * avancee - cote * (largeur * 0.5 + ECART_LEVER * 0.6))
		places.append(centre - devant * (profondeur * 0.5 + ECART_LEVER))
	places.append(avant)
	if sol_lieu.is_valid():
		for i in places.size():
			places[i].y = hauteur_sol(places[i])
	return places


## La hauteur du sol sous `p` (repère du nœud) : 0, ou celle du lieu (sol_lieu, lot 11).
func hauteur_sol(p: Vector3) -> float:
	return float(sol_lieu.call(Vector2(p.x, p.z))) if sol_lieu.is_valid() else 0.0


## Vrai si la joueuse peut se tenir debout en `place` (repère de la pièce, au sol) : dans la pièce,
## loin des murs (ou dans le village, loin de ses bords : `zone`), et sa capsule ne touche ni mur ni meuble (requête physique). `objets_poses` : les
## objets posés de Ma maison, sans collision, sont aussi évités (on ne se relève pas dans une table).
func place_libre(place: Vector3, objets_poses := true) -> bool:
	if not is_instance_valid(joueuse) or not is_inside_tree() or not joueuse.is_inside_tree():
		return false
	if not zone.has_point(Vector2(place.x, place.z)):
		return false
	if interieur and not interieur.dans_la_piece(Vector3(place.x, 0.0, place.z), MARGE_MUR):
		return false
	# Sous la tente (montagne agrandie) : elle se relève sous la toile.
	if element.has("dedans") and not _proposable(element, place):
		return false
	if objets_poses:
		for e: Dictionary in elements:
			if e.get("sur_meuble", false) or str(e["id"]) == str(element.get("id", "")):
				continue
			var boite: AABB = e["boite"]
			if place.x > boite.position.x - 0.2 and place.x < boite.end.x + 0.2 \
					and place.z > boite.position.z - 0.2 and place.z < boite.end.z + 0.2:
				return false
	var forme := joueuse.get_node_or_null("Forme") as CollisionShape3D
	if forme == null or forme.shape == null:
		return true
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = forme.shape
	requete.collision_mask = joueuse.collision_mask
	requete.exclude = [joueuse.get_rid()]
	# Quelques centimètres au-dessus du sol : le sol lui-même ne compte pas.
	var pied := to_global(Vector3(place.x, hauteur_sol(place) + 0.04, place.z))
	requete.transform = Transform3D(forme.global_basis, pied + joueuse.global_basis * forme.position)
	return get_world_3d().direct_space_state.intersect_shape(requete, 1).is_empty()


## Où elle se relève (repère de la pièce, au sol) : la première place libre de places_pour_se_lever(),
## sinon la plus proche libre sur des cercles autour du meuble, en évitant d'abord les objets posés ;
## en dernier recours, là où elle était avant de s'asseoir.
func place_debout() -> Vector3:
	var places := places_pour_se_lever()
	if places.is_empty():
		return Vector3(_avant.x, hauteur_sol(_avant), _avant.z)
	var b: AABB = element["boite"]
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	for objets_poses: bool in [true, false]:
		for p in places:
			if place_libre(p, objets_poses):
				return p
		var rayon := maxf(b.size.x, b.size.z) * 0.5 + ECART_LEVER
		while rayon < 3.0:
			for i in 16:
				var angle := TAU * i / 16.0
				var p := centre + Vector3(sin(angle), 0.0, cos(angle)) * rayon
				p.y = hauteur_sol(p)
				if place_libre(p, objets_poses):
					return p
			rayon += 0.25
	return places[-1]


## Déplace doucement la joueuse en `place` (repère de la pièce), regard vers `regard`, et son modèle
## en `decalage` (au-dessus d'elle : assise, allongée), penché de `bascule` radians (allongée).
func _placer(place: Vector3, regard: Vector3, decalage: Vector3, bascule: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	var modele := joueuse.get_node_or_null("Modele") as Node3D
	var depart := to_local(joueuse.global_position)
	var lacet_depart := joueuse.rotation.y
	var lacet := atan2(regard.x, regard.z)
	var decalage_depart := modele.position if modele else Vector3.ZERO
	var bascule_depart := modele.rotation.x if modele else 0.0
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(joueuse):
			return
		var u := smoothstep(0.0, 1.0, t)
		joueuse.global_position = to_global(depart.lerp(place, u))
		joueuse.rotation.y = lerp_angle(lacet_depart, lacet, u)
		if modele:
			modele.position = decalage_depart.lerp(decalage, u)
			modele.rotation.x = lerpf(bascule_depart, bascule, u), 0.0, 1.0, DUREE_PLACEMENT)


func _process(delta: float) -> void:
	if _retour >= 0.0 and action == "":
		_retour -= delta
		if _retour < 0.0:
			_remettre_gourmandise(true)
	if action == "" or action == "se_lever" or action in TENUES:
		return
	_temps += delta
	if _temps < 0.0:
		return
	if not _commence:
		_commence = true
		if action == "manger":
			_commencer_manger()
		elif action == "bonbon":
			_commencer_bonbon()
		else:
			_animer("interagir")
			_commencer_effet()
	if action == "bonbon":
		var instants_bonbon := AnimationManger.BOUCHEES
		if _bouchees < instants_bonbon.size() and _temps >= instants_bonbon[_bouchees]:
			if is_instance_valid(_en_main):
				_en_main.scale = _en_main.get_meta("echelle") * RESTE_BOUCHEES[_bouchees]
			_bouchees += 1
		if _temps >= AnimationManger.DUREE - 0.45:
			_lacher_gourmandise()
		if _temps >= AnimationManger.DUREE:
			_liberer()
		return
	if action == "manger":
		var instants := AnimationManger.BOUCHEES
		if _bouchees < instants.size() and _temps >= instants[_bouchees]:
			_jouer("croquer")
			if is_instance_valid(_en_main):
				_en_main.scale = _en_main.get_meta("echelle") * RESTE_BOUCHEES[_bouchees]
			_bouchees += 1
		if _temps >= AnimationManger.DUREE - 0.45:
			_lacher_gourmandise()
		if _temps >= AnimationManger.DUREE:
			_liberer()
			_retour = RETOUR_GOURMANDISE
		return
	if DUREES.has(action):
		_suivre_effet()
		return
	if not _touche and _temps >= INSTANT_TOUCHER:
		_touche = true
		if action == "allumer":
			basculer_lampe(element["id"])
		else:
			_jouer("reveler" if MUSIQUE.has(element["modele"]) else "bouton")
			# De petites paillettes s'envolent de l'objet touché.
			var b: AABB = element["boite"]
			_ajouter_effet(EffetsMaison.paillettes(Vector3(b.get_center().x, b.end.y, b.get_center().z), FIN_INTERAGIR - INSTANT_TOUCHER))
	if _temps >= FIN_INTERAGIR:
		_liberer()


func _animer(nom: String) -> void:
	var personnage := _personnage()
	if personnage:
		personnage.jouer_action(nom)


func _personnage() -> PersonnageQuaternius:
	if not is_instance_valid(joueuse):
		return null
	var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
	return modele.personnage if modele else null


func _jouer(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)


# ---------------------------------------------------------------------------------------
# Manger
# ---------------------------------------------------------------------------------------

func _commencer_manger() -> void:
	# Dans Ma maison, l'objet posé (`objet`) ; dehors, l'objet sorti (`cle`, caché par son « cacheur »).
	var cle := str(element.get("cle", ""))
	var i: int = element["objet"]
	if element.has("cacheur"):
		_cacheur = element["cacheur"]
	elif is_instance_valid(ma_maison) and i >= 0 and i < ma_maison.objets.size():
		_cacheur = ma_maison.cacher
		cle = ma_maison.objets[i]["cle"]
	else:
		return
	_cachee = element["id"]
	_cacheur.call(_cachee, true)
	_animer("manger")
	var personnage := _personnage()
	if personnage == null:
		return
	# Une copie de la gourmandise dans la main droite (os hand_r), qui diminue à chaque bouchée.
	var chemin := MaMaison.chemin_modele(cle)
	var boite := Assembleur.boite_modele(chemin)
	var a := Assembleur.new()
	var palette := ObjetsATrouver.palette()
	if palette == null and ObjetsATrouver.matiere():
		a.garder_matiere(ObjetsATrouver.matiere().resource_name, ObjetsATrouver.matiere())
	a.ajouter_modele(chemin, Transform3D(Basis.IDENTITY, -boite.get_center()), Color.WHITE, palette)
	var gourmandise := a.instance("Gourmandise")
	if gourmandise == null:
		return
	gourmandise.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Taille dans le monde : TAILLE_EN_MAIN, quelle que soit l'échelle de l'os.
	_en_main = _dans_la_main(personnage, gourmandise, maxf(boite.size.x, maxf(boite.size.y, boite.size.z)), 1.0)


## Prendre un bonbon : le petit « tinc » du couvercle, un bonbon de couleur dans la main droite,
## porté à la bouche (animation Manger) ; il fond un peu à chaque « bouchée ». Le bocal reste plein.
func _commencer_bonbon() -> void:
	_jouer("bonbon")
	bonbons_pris += 1
	_animer("manger")
	var personnage := _personnage()
	if personnage == null:
		return
	var couleur := Bonbonniere.COULEURS[(bonbons_pris - 1) % Bonbonniere.COULEURS.size()]
	_en_main = _dans_la_main(personnage, Bonbonniere.bonbon(couleur), Bonbonniere.RAYON_EN_MAIN * 2.0, 0.42)


## Pose `objet` (centré sur son origine, de taille `taille` dans son repère) dans la main droite
## (os hand_r), à `taille_monde` × TAILLE_EN_MAIN dans le monde. Renvoie le nœud porteur.
func _dans_la_main(personnage: PersonnageQuaternius, objet: Node3D, taille: float, taille_monde: float) -> Node3D:
	var sq := personnage.squelette
	var attache := BoneAttachment3D.new()
	attache.name = "EnMain"
	attache.bone_name = "hand_r"
	sq.add_child(attache)
	var main := sq.find_bone("hand_r")
	var doigt := sq.find_bone("middle_01_r")
	var repos_main := sq.get_bone_global_rest(main)
	var porte := Node3D.new()
	porte.position = repos_main.affine_inverse() * sq.get_bone_global_rest(doigt).origin * 0.9
	attache.add_child(porte)
	porte.add_child(objet)
	var echelle_os := sq.global_basis.get_scale().x * personnage.echelle_buste
	var echelle := Vector3.ONE * TAILLE_EN_MAIN * taille_monde / maxf(taille * maxf(echelle_os, 0.01), 0.001)
	porte.scale = echelle
	porte.set_meta("echelle", echelle)
	return porte


func _lacher_gourmandise() -> void:
	if is_instance_valid(_en_main):
		var attache := _en_main.get_parent()
		attache.get_parent().remove_child(attache)
		attache.queue_free()
	_en_main = null


## La gourmandise mangée revient à sa place (`son` : avec un petit « bloup »).
func _remettre_gourmandise(son := false) -> void:
	if _cachee == "":
		return
	if _cacheur.is_valid():
		_cacheur.call(_cachee, false)
	_cacheur = Callable()
	_cachee = ""
	if son:
		_jouer("trouve")


# ---------------------------------------------------------------------------------------
# Lampes
# ---------------------------------------------------------------------------------------

## Allume (ou éteint) la lampe `id`. 3 lampes au plus : la plus ancienne s'éteint.
func basculer_lampe(id: String) -> void:
	var k := indice(id)
	if k < 0:
		return
	if lampes.has(id):
		(lampes[id] as Node).queue_free()
		lampes.erase(id)
		_jouer("lampe")
		return
	if lampes.size() >= lampes_max():
		var ancienne: String = lampes.keys()[0]
		(lampes[ancienne] as Node).queue_free()
		lampes.erase(ancienne)
	var lumiere := OmniLight3D.new()
	lumiere.name = "Lampe"
	lumiere.light_color = COULEUR_LAMPE
	lumiere.light_energy = 1.1
	lumiere.omni_range = 3.2
	lumiere.omni_attenuation = 1.2
	lumiere.shadow_enabled = false
	lumiere.position = _place_lumiere(elements[k])
	add_child(lumiere)
	lampes[id] = lumiere
	_jouer("lampe")


func lampe_allumee(id: String) -> bool:
	return lampes.has(id)


func _place_lumiere(e: Dictionary) -> Vector3:
	var b: AABB = e["boite"]
	return Vector3(b.get_center().x, b.end.y - minf(0.12, b.size.y * 0.2), b.get_center().z)


# ---------------------------------------------------------------------------------------
# Cuisine et salle de bain (lot « Sac à dos, valise, cuisine et salle de bain »)
# ---------------------------------------------------------------------------------------

## Les effets en cours (eau, vapeur, mousse, la marmite sur le feu) : retirés à la fin de l'action.
var _effets: Array[Node3D] = []
## La douche cachée pendant qu'on la montre transparente (clé de cache, "" : aucune).
var _cabine := ""
## Le geste refait une fois (se laver les mains, cuisiner).
var _deuxieme := false


func _ajouter_effet(n: Node3D) -> void:
	add_child(n)
	_effets.append(n)


func _retirer_effets() -> void:
	for n in _effets:
		if is_instance_valid(n):
			n.queue_free()
	_effets.clear()
	if _cabine != "" and is_instance_valid(ma_maison):
		ma_maison.cacher(_cabine, false)
	_cabine = ""


## La douche, le temps de s'en servir : l'objet posé est caché et remplacé par une copie transparente.
func _cabine_transparente() -> void:
	if not is_instance_valid(ma_maison) or int(element.get("objet", -1)) < 0 or not element.has("chemin"):
		return
	var a := Assembleur.new()
	a.couleurs = Interieur.PALETTE_MEUBLES
	a.ajouter_modele(str(element["chemin"]), element["modele_transformation"], Color.WHITE)
	var mi := a.instance("Cabine")
	if mi == null:
		return
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cabine = str(element["id"])
	ma_maison.cacher(_cabine, true)
	_ajouter_effet(mi)


## Le centre du dessus de l'élément, avancé de `vers_devant` m vers son devant (repère de la pièce).
func _sur_le_dessus(vers_devant: float, sous_le_haut := 0.0) -> Vector3:
	var b: AABB = element["boite"]
	var devant: Vector3 = element["devant"]
	return Vector3(b.get_center().x, b.end.y - sous_le_haut, b.get_center().z) + devant * vers_devant


## Le dessus réel du modèle de l'élément (ses triangles) en `p` (repère de la pièce), ou `defaut`.
func _dessus_reel(p: Vector3, defaut: float, e: Dictionary = {}) -> float:
	if e.is_empty():
		e = element
	if not e.has("chemin"):
		return defaut
	var t: Transform3D = e["modele_transformation"]
	var local := t.affine_inverse() * p
	var d := MaMaison.dessus_local(str(e["chemin"]), local.x, local.z)
	return defaut if is_nan(d.x) else (t * Vector3(local.x, d.x, local.z)).y


## Le début d'une action d'un coup de la cuisine ou de la salle de bain (après le petit déplacement).
func _commencer_effet() -> void:
	_deuxieme = false
	var b: AABB = element["boite"]
	var devant: Vector3 = element["devant"]
	match action:
		"laver":
			# Le robinet : au fond du bac, un peu sous le haut du meuble ; l'eau tombe jusqu'au fond.
			var robinet := _sur_le_dessus(-dimensions(element).y * 0.22, b.size.y * 0.08)
			var fond := _dessus_reel(_sur_le_dessus(0.0), robinet.y - 0.15)
			_ajouter_effet(EffetsMaison.eau(robinet, clampf(robinet.y - fond, 0.06, 0.3), DUREES["laver"] - 0.3))
		"cuisiner":
			# Une marmite (Food Kit) sur le feu de devant, et sa vapeur.
			var feu := _sur_le_dessus(dimensions(element).y * 0.12)
			feu.y = _dessus_reel(feu, b.end.y)
			var marmite := _marmite()
			if marmite:
				marmite.position = feu
				_ajouter_effet(marmite)
				feu.y += (marmite.get_meta("hauteur") as float)
			_ajouter_effet(EffetsMaison.vapeur(feu, DUREES["cuisiner"] - 0.2))
			_jouer("crepite")
		"frigo":
			_jouer("coffre")
		"douche":
			# La pomme de douche : en haut, au milieu ; la pluie tombe autour d'elle.
			var haut := Vector3(b.get_center().x, minf(b.end.y - 0.08, 1.35), b.get_center().z) - devant * 0.03
			_ajouter_effet(EffetsMaison.douche(haut, minf(b.size.x, b.size.z) * 0.22, 0.02, DUREES["douche"] - 0.6))
			_jouer("plouf")
		"chasse":
			pass
		"musique":
			# Des notes de musique qui montent au-dessus de la radio, et son petit air.
			_ajouter_effet(EffetsMaison.notes(Vector3(b.get_center().x, b.end.y + 0.05, b.get_center().z), DUREES["musique"] - 0.5))


## La suite d'une action d'un coup de la cuisine ou de la salle de bain (chaque image).
func _suivre_effet() -> void:
	var fin: float = DUREES[action]
	match action:
		"laver", "cuisiner":
			if not _touche and _temps >= INSTANT_TOUCHER:
				_touche = true
				_jouer("plouf" if action == "laver" else "bouton")
			if not _deuxieme and _temps >= FIN_INTERAGIR:
				_deuxieme = true
				_animer("interagir")
		"frigo":
			if not _deuxieme and _temps >= FRIGO_MANGER:
				_deuxieme = true
				_glace_a_l_eau()
			if _bouchees < AnimationManger.BOUCHEES.size() and _temps >= FRIGO_MANGER + AnimationManger.BOUCHEES[_bouchees]:
				_jouer("croquer")
				if is_instance_valid(_en_main):
					_en_main.scale = _en_main.get_meta("echelle") * RESTE_BOUCHEES[_bouchees]
				_bouchees += 1
			if _temps >= fin - 0.45:
				_lacher_gourmandise()
		"chasse":
			if not _touche and _temps >= INSTANT_TOUCHER:
				_touche = true
				_jouer("plouf")
		"musique":
			if not _touche and _temps >= INSTANT_TOUCHER:
				_touche = true
				_jouer("reveler")
		"douche":
			if _temps >= fin:
				# Elle ressort devant la douche.
				_retirer_effets()
				action = "se_lever"
				_placer(_debout, element["devant"], Vector3.ZERO, 0.0)
				_tween.finished.connect(_liberer)
				return
	if _temps >= fin:
		_lacher_gourmandise()
		_liberer()


## Une glace à l'eau sortie du frigo, dans sa main droite (animation Manger).
func _glace_a_l_eau() -> void:
	_animer("manger")
	var personnage := _personnage()
	if personnage == null:
		return
	var chemin := ObjetsATrouver.chemin("popsicle")
	var boite := Assembleur.boite_modele(chemin)
	var a := Assembleur.new()
	var palette := ObjetsATrouver.palette()
	if palette == null and ObjetsATrouver.matiere():
		a.garder_matiere(ObjetsATrouver.matiere().resource_name, ObjetsATrouver.matiere())
	a.ajouter_modele(chemin, Transform3D(Basis.IDENTITY, -boite.get_center()), Color.WHITE, palette)
	var glace := a.instance("Glace")
	if glace == null:
		return
	glace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_en_main = _dans_la_main(personnage, glace, maxf(boite.size.x, maxf(boite.size.y, boite.size.z)), 1.5)


## La marmite qui mijote sur la cuisinière (Food Kit « pot-stew »), à la taille des gourmandises
## posées (méta « hauteur » : son haut au-dessus du feu, m).
func _marmite() -> Node3D:
	var chemin := ObjetsATrouver.chemin("pot-stew")
	if not ResourceLoader.exists(chemin):
		return null
	var boite := Assembleur.boite_modele(chemin)
	var echelle := 0.2 / maxf(maxf(boite.size.x, boite.size.z), 0.001)
	var a := Assembleur.new()
	var palette := ObjetsATrouver.palette()
	if palette == null and ObjetsATrouver.matiere():
		a.garder_matiere(ObjetsATrouver.matiere().resource_name, ObjetsATrouver.matiere())
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	a.ajouter_modele(chemin, Transform3D(Basis.from_scale(Vector3.ONE * echelle), -centre_bas * echelle), Color.WHITE, palette)
	var m := a.instance("Marmite")
	if m == null:
		return null
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var porte := Node3D.new()
	porte.name = "Marmite"
	porte.add_child(m)
	porte.set_meta("hauteur", boite.size.y * echelle)
	return porte


## Le fond de la baignoire, sa mousse et l'endroit où elle s'assoit : { fond (hauteur du fond, m),
## axe (sa longueur, de ses pieds vers sa tête), place (au sol, sous elle debout), mousse (centre de la
## mousse), base, demi (demi-longueur et demi-largeur de l'intérieur) }.
func pose_bain(e: Dictionary) -> Dictionary:
	var b: AABB = e["boite"]
	var t: Transform3D = e.get("modele_transformation", Transform3D(Basis.IDENTITY, b.get_center()))
	var base := t.basis.orthonormalized()
	var axe := _horizontal(base.x)
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().z)
	var fond := _dessus_reel(centre + Vector3(0, b.end.y, 0), b.position.y + b.size.y * 0.25, e)
	var echelle := t.basis.get_scale()
	var boite_modele := Assembleur.boite_modele(str(e.get("chemin", "")))
	var demi := Vector2(boite_modele.size.x * echelle.x, boite_modele.size.z * echelle.z) * 0.5 * 0.82
	if e.get("chemin", "") == "":
		demi = Vector2(b.size.x, b.size.z) * 0.4
	var bassin := centre - axe * BAIN["recul"]
	return {"fond": fond, "axe": axe, "place": bassin + axe * ASSISE["recul"],
			"mousse": Vector3(centre.x, b.end.y - BAIN["mousse"], centre.z), "base": base, "demi": demi}


## « Prendre un bain » : elle s'assoit au fond de la baignoire, les jambes allongées vers son bout,
## dans la mousse ; le bouton devient « Sortir du bain ».
func _entrer_dans_le_bain(sol: float) -> void:
	var pose := pose_bain(element)
	var place: Vector3 = pose["place"]
	var dessous := _personnage().epaisseur_dessous() if _personnage() else 0.0
	_placer(Vector3(place.x, sol, place.z), pose["axe"],
			Vector3(0, float(pose["fond"]) + BAIN["fond"] - ASSISE["fesses"] + dessous - sol, 0), 0.0)
	_animer("assise")
	var personnage := _personnage()
	if personnage and personnage.pose_assise:
		personnage.pose_assise.mollets = BAIN["mollets"]
		personnage.pose_assise.bras = 0.0
		personnage.ramener_couettes(0.0)
	_ajouter_effet(EffetsMaison.mousse(pose["mousse"], pose["base"], pose["demi"]))
	_jouer("plouf")
