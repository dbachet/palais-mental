class_name Piscine
extends Interieur
## La piscine municipale (lot 10 de la feuille de route 2, demande de l'enfant : « piscine ») : un lieu à
## part, chargé comme une maison (principal.gd : le village est retiré de l'arbre, la piscine est construite,
## puis libérée en sortant). On y va par le portail « Piscine » au nord-ouest du village (Village,
## section [piscine] de village.cfg), seulement le jour : la nuit, le portail est fermé (« Fermée la nuit »).
##
## Tout est fait par code dans le style doux du village (aucun modèle de piscine dans les packs) :
## - une plage de carrelage pastel (damier rose et crème) entourée de haies fleuries, une margelle blanche ;
## - le grand bassin (ZoneEau rectangulaire, 13 × 7 m) : le petit bain à l'ouest (0,38 m d'eau : on y
##   patauge, des marches pour descendre), une pente, le grand bain à l'est (1,33 m : on y nage) ; une ligne
##   d'eau sépare le couloir des longueurs ; deux échelles au grand bain ;
## - un plongeoir au bout du grand bain (escalier, planche) : « Plonger » (elle monte, s'élance et plonge
##   la tête la première dans un grand « plouf », puis remonte et nage) ;
## - une pataugeoire ronde (bord en pente douce) avec un petit toboggan : « Glisser » (elle monte sa petite
##   échelle, s'assoit en haut et glisse jusque dans l'eau de la pataugeoire) ;
## - des transats (on s'y allonge, comme au village), des parasols rayés, une chaise de maître-nageur
##   (« S'asseoir » : elle grimpe et s'assoit tout en haut, « Descendre »), des cabines, des pots de fleurs ;
## - « S'asseoir au bord » (les pieds dans l'eau, qui battent doucement), « Sortir de l'eau » (près d'un
##   bord, en nageant) ; aux échelles du grand bain, « Descendre l'échelle » (de la plage, elle descend
##   face au mur et se met à nager) et « Monter l'échelle » (de l'eau, elle grimpe sur la plage) ;
## - les enfants (EnfantsPiscine) : deux jouent au ballon dans le petit bain (« Jouer au ballon »), une
##   plonge à son tour, un fait des longueurs.
## Le jour toujours (pas de bouton « Nuit » : on ne vient que le jour). Les compagnons suivent (au-dessus de
## l'eau, comme à la mare) ; les animaux restent au village.
##
## Repère : celui de Interieur (origine au milieu, y = 0 la plage) ; la porte de sortie est au sud.
## Budget (PLAN §7) : la plage, le bassin et la pataugeoire font un maillage (couleurs des sommets), le
## décor un autre, les deux surfaces d'eau deux appels, le ballon un ; les enfants comme au village.
## Collisions : boîtes et cylindres, et un seul maillage de collision pour le creux des bassins.

const NUMERO := 9
const NOM := "Piscine"
## Le grand bassin : surface de l'eau (m), rectangle (x, z), fond du petit bain et du grand bain, pente.
const NIVEAU := -0.12
const BASSIN := Rect2(-6.5, -6.0, 13.0, 7.0)
const FOND_PETIT := -0.5
const FOND_GRAND := -1.45
const PENTE_DEBUT := -1.0
const PENTE_FIN := 1.5
## Les marches du petit bain, contre le mur ouest (une rampe en collision) : rectangle (x, z).
const MARCHES := Rect2(-6.5, -1.0, 1.6, 1.8)
## La ligne d'eau (z) et le couloir des longueurs (z, x de début et de fin).
const LIGNE_EAU := -4.45
const COULOIR := {"z": -5.25, "x0": 0.2, "x1": 5.8}
## La pataugeoire : centre (x, z), rayon, surface de l'eau, profondeur.
const PATAUGEOIRE := {"centre": Vector2(-10.0, 5.6), "rayon": 1.7, "niveau": -0.04, "fond": 0.24}
## Le plongeoir : son axe (z), le bout de la planche (x), sa base (x), sa hauteur, le pied de l'escalier
## (x), sa largeur.
const PLONGEOIR := {"z": -2.5, "bout": 5.3, "base": 8.1, "haut": 0.5, "pied": 9.5, "largeur": 0.6}
## Les échelles du grand bain (x, z sur le mur, et le côté de la plage : +1 sud, -1 nord).
const ECHELLES := [[4.4, 1.0, 1.0], [4.4, -6.0, -1.0]]
## La plage (le terrain dans les haies) et l'entrée (porte de sortie au sud).
const TERRAIN := Rect2(-14.0, -11.0, 28.0, 22.5)
const PORTE := Vector3(0.0, 0.0, 11.3)
const CARREAU := 0.5
## Le plongeon : durées (s) de l'élan, du vol et de la descente sous l'eau ; la hauteur du saut au-dessus
## de la planche ; où elle entre dans l'eau (m devant le bout) ; la profondeur où elle se relâche.
const PLONGEON := {"vitesse_marche": 1.1, "elan": 0.45, "vol": 0.8, "sous_eau": 0.4, "saut": 0.7, "portee": 1.9,
		"profondeur": 0.55}
## Assise au bord : place du corps (m en arrière du bord), hauteur des fesses (ActionsMaison.ASSISE).
const RECUL_BORD := 0.32
const FESSES := 0.178
## Portées (m) du gros bouton : au pied du plongeoir, au bord, pour sortir de l'eau.
const PORTEE_PLONGEOIR := 1.3
const PORTEE_BORD := 0.85
const PORTEE_SORTIR := 0.8
const TEXTES := {"plonger": "Plonger", "bord": "S'asseoir au bord", "se_lever": "Se lever", "sortir_eau": "Sortir de l'eau",
		"glisser": "Glisser", "chaise": "S'asseoir", "descendre": "Descendre", "descendre_echelle": "Descendre l'échelle",
		"monter_echelle": "Monter l'échelle"}
## Les gestes (indices de cible_proche() / agir()).
const PLONGER := 0
const BORD := 1
const SE_LEVER := 2
const SORTIR_EAU := 3
const GLISSER := 4
const CHAISE := 5
const DESCENDRE := 6
const DESCENDRE_ECHELLE := 7
const MONTER_ECHELLE := 8
## Retours iPad : le petit toboggan de la pataugeoire : le pied de sa tour (x, z), la hauteur de la
## plateforme, la pente (m le long de x, vers l'est) et le bout plat (sur l'eau), la largeur de la glissière ;
## son échelle monte au nord de la tour.
const TOBOGGAN := {"pied": Vector2(-12.55, 5.6), "haut": 0.75, "pente": 1.3, "bout": 0.25, "largeur": 0.42}
## La chaise du maître-nageur (tournée vers le bassin, au sud) : son pied (x, z), le dessus du siège, sa
## largeur et sa profondeur ; l'échelle est devant (au sud), ses barreaux de 0,25 à 1 m.
const CHAISE_MN := {"pied": Vector2(1.4, -7.2), "siege": 1.51, "largeur": 0.6, "profondeur": 0.5}
## Portées (m) du gros bouton : du pied de l'échelle du toboggan, du pied de la chaise, d'une échelle du
## grand bain (sur la plage ou dans l'eau).
const PORTEE_TOBOGGAN := 1.2
const PORTEE_CHAISE := 1.0
const PORTEE_ECHELLE := 0.9
## Les cibles qu'on touche (toboggan, chaise) ne se proposent que de près (m).
const PORTEE_PRES := 2.5
## Durées (s) : monter au toboggan, monter à la chaise, s'y retourner pour s'asseoir, descendre et monter
## une échelle du grand bain.
const DUREES := {"monte_toboggan": 0.9, "monte_chaise": 1.1, "tourne_chaise": 0.6, "descend_echelle": 1.7,
		"monte_echelle": 1.7}
## Une échelle du grand bain : où elle se tient dans l'eau (sous la surface, ses pieds sur un barreau) au
## bout de la descente.
const PIEDS_ECHELLE := -0.6
const COULEURS := {
	"carreau_a": Color(0.88, 0.7, 0.76), "carreau_b": Color(0.75, 0.71, 0.88), "margelle": Color(0.9, 0.9, 0.88),
	"fond": Color(0.6, 0.87, 0.96), "fond_b": Color(0.55, 0.83, 0.95), "ligne": Color(0.36, 0.62, 0.9),
	"mur": Color(0.72, 0.92, 0.98), "herbe": Color(0.6, 0.83, 0.5), "haie": Color(0.5, 0.78, 0.52),
	"planche": Color(0.55, 0.82, 0.95), "blanc": Color(1.0, 1.0, 1.0), "rouge": Color(1.0, 0.55, 0.6),
	"bois": Color(0.96, 0.82, 0.62), "chaise": Color(0.98, 0.95, 0.9),
	"cabines": [Color(0.8, 0.72, 1.0), Color(0.66, 0.9, 0.78), Color(1.0, 0.8, 0.62)],
	"parasols": [Color(1.0, 0.62, 0.7), Color(0.55, 0.82, 0.95), Color(1.0, 0.86, 0.45), Color(0.72, 0.62, 0.95)],
	"fleurs": [Color(1.0, 0.6, 0.72), Color(1.0, 0.9, 0.5), Color(0.8, 0.66, 1.0), Color(1.0, 1.0, 1.0)],
}

signal plongeon_fini

## Les bassins (ZoneEau).
var bassin: ZoneEau
var pataugeoire: ZoneEau
## Les transats (format de Village.sieges), pour ActionsMaison.creer_lieu().
var sieges: Array[Dictionary] = []
## Les enfants et leur ballon.
var enfants: EnfantsPiscine
var joueuse: Joueuse
## Les éclaboussures des enfants (une EffetsEau sans joueuse).
var effets: EffetsEau
## Ce qu'elle fait : « » (rien), « plongeon », « bord » (assise au bord), « sortie » (elle sort de l'eau).
var geste := ""
## Le plongeon en cours : sa phase (« marche », « elan », « vol », « sous_eau »), le temps dans la phase,
## les points du chemin.
var phase := ""
var temps_phase := 0.0
## Plongeons et sorties de l'eau (tests).
var plongeons := 0
var assises := 0
## Retours iPad (tests) : glissades au toboggan, montées sur la chaise, échelles descendues et montées.
var glissades := 0
var chaises := 0
var echelles_descendues := 0
var echelles_montees := 0

var _decor: Assembleur
var _sol: Assembleur
var _faces_creux := PackedVector3Array()
var _chemin: Array[Vector3] = []
var _depart := Vector3.ZERO
var _arrivee := Vector3.ZERO
var _bord := {}
var _temps := 0.0
## Le profil de la glissière du petit toboggan (repère de la piscine) et ses longueurs cumulées ; la
## glissade en cours (m parcourus, vitesse) ; l'échelle du grand bain prise.
var _profil := PackedVector3Array()
var _longueurs := PackedFloat32Array()
var _s := 0.0
var _vitesse := 0.0
var _echelle := -1
var _lacet_depart := 0.0
var _bulle: Label3D
var _temps_bulle := 0.0


## Construit la piscine.
static func creer_piscine() -> Piscine:
	var p := Piscine.new()
	p.name = "Piscine"
	p.charger(NUMERO)
	return p


func charger(n: int) -> bool:
	numero = n
	nom = NOM
	taille = Vector3(TERRAIN.size.x, 6.0, TERRAIN.size.y)
	salles = [{"section": "piscine", "nom": NOM, "centre": Vector3(TERRAIN.get_center().x, 0.0, TERRAIN.get_center().y),
			"taille": Vector3(TERRAIN.size.x, 6.0, TERRAIN.size.y), "ouvertures": []}]
	point_porte = PORTE
	point_entree = Vector3(0.0, 0.05, PORTE.z - 3.0)
	regard_entree = PI
	_collisions = StaticBody3D.new()
	_collisions.name = "Collisions"
	add_child(_collisions)
	_decor = Assembleur.new()
	_decor.couleurs = Village.PALETTE
	_sol = Assembleur.new()
	for noeud in Village.ciel_et_soleil():
		add_child(noeud)
	_construire_plage()
	_construire_bassin()
	_construire_pataugeoire()
	_construire_plongeoir()
	_construire_echelles()
	_construire_ligne_eau()
	_construire_decor()
	_construire_haies()
	_construire_porte()
	_finir()
	_construire_eau()
	effets = EffetsEau.new()
	effets.name = "EffetsEnfants"
	add_child(effets)
	enfants = EnfantsPiscine.new()
	enfants.name = "Enfants"
	add_child(enfants)
	enfants.construire(self)
	return true


## La piscine n'a pas de plafond ni de sol à 0 partout : un point est « dans la pièce » s'il est sur le
## terrain (dans l'eau aussi).
func piece_de(p: Vector3, marge := 0.0) -> int:
	var dedans := TERRAIN.grow(-marge).has_point(Vector2(p.x, p.z)) and p.y > FOND_GRAND - 0.5 and p.y < 6.0
	return 0 if dedans else -1


func montrer_murs(_p: Vector3) -> void:
	pass


## Hauteur du fond du grand bassin en `x` (sans les marches).
static func fond_bassin(x: float) -> float:
	return lerpf(FOND_PETIT, FOND_GRAND, clampf((x - PENTE_DEBUT) / (PENTE_FIN - PENTE_DEBUT), 0.0, 1.0))


## Hauteur du sol (m) en (x, z) : la plage, le fond du bassin (et ses marches), le creux de la pataugeoire.
func hauteur_sol(p: Vector2) -> float:
	if BASSIN.has_point(p):
		if MARCHES.has_point(p):
			return maxf(fond_bassin(p.x), _rampe(p.x))
		return fond_bassin(p.x)
	var c: Vector2 = PATAUGEOIRE["centre"]
	var r := p.distance_to(c)
	if r < PATAUGEOIRE["rayon"]:
		return _creux_pataugeoire(r)
	return 0.0


## Le dessus de la rampe des marches en `x` : du fond du petit bain (côté bassin) au bord de la plage.
static func _rampe(x: float) -> float:
	var u := clampf((MARCHES.end.x - x) / MARCHES.size.x, 0.0, 1.0)
	return lerpf(FOND_PETIT, -0.04, u)


static func _creux_pataugeoire(r: float) -> float:
	var rayon: float = PATAUGEOIRE["rayon"]
	var fond: float = PATAUGEOIRE["niveau"] - PATAUGEOIRE["fond"]
	return lerpf(0.0, fond, smoothstep(rayon, rayon - 0.7, r))


# ---------------------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------------------

## La plage : carreaux pastel en damier (le bassin et la pataugeoire à part), margelle blanche autour du
## bassin, l'herbe au-delà des haies ; collisions en boîtes autour des trous.
func _construire_plage() -> void:
	var nx := int(round(TERRAIN.size.x / CARREAU))
	var nz := int(round(TERRAIN.size.y / CARREAU))
	var creux := _carre_pataugeoire()
	for i in nx:
		for k in nz:
			var x0 := TERRAIN.position.x + i * CARREAU
			var z0 := TERRAIN.position.y + k * CARREAU
			var centre := Vector2(x0 + CARREAU * 0.5, z0 + CARREAU * 0.5)
			if BASSIN.has_point(centre) or creux.has_point(centre):
				continue
			var c: Color = COULEURS["carreau_a"] if (i + k) % 2 == 0 else COULEURS["carreau_b"]
			if BASSIN.grow(CARREAU).has_point(centre):
				c = COULEURS["margelle"]
			_sol.ajouter_quad(Vector3(x0, 0, z0), Vector3(x0, 0, z0 + CARREAU), Vector3(x0 + CARREAU, 0, z0 + CARREAU),
					Vector3(x0 + CARREAU, 0, z0), c)
	# L'herbe tout autour (au-delà des haies), un peu plus bas.
	var loin := TERRAIN.grow(30.0)
	for r in Village._rectangles_autour(loin, TERRAIN):
		_sol.ajouter_quad(Vector3(r.position.x, -0.01, r.position.y), Vector3(r.position.x, -0.01, r.end.y),
				Vector3(r.end.x, -0.01, r.end.y), Vector3(r.end.x, -0.01, r.position.y), COULEURS["herbe"])
	# Collisions : la plage en boîtes autour du bassin et de la pataugeoire, et l'herbe.
	for r in Village._rectangles_autour(loin, BASSIN):
		var morceaux: Array[Rect2] = [r]
		if r.encloses(creux):
			morceaux = Village._rectangles_autour(r, creux)
		for m in morceaux:
			if m.size.x > 0.001 and m.size.y > 0.001:
				var boite := BoxShape3D.new()
				boite.size = Vector3(m.size.x, 1.0, m.size.y)
				_forme(boite, Vector3(m.get_center().x, -0.5, m.get_center().y))


func _carre_pataugeoire() -> Rect2:
	var c: Vector2 = PATAUGEOIRE["centre"]
	var r: float = PATAUGEOIRE["rayon"] + 0.3
	return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


## Un quadrilatère qui regarde vers `normale` (l'ordre des coins est retourné s'il le faut), dans `a` ; et
## en collision si `creux`.
func _quad(a: Assembleur, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, couleur: Color, normale: Vector3, creux := false) -> void:
	if (p1 - p0).cross(p2 - p0).dot(normale) < 0.0:
		var t := p1
		p1 = p3
		p3 = t
	a.ajouter_quad(p0, p1, p2, p3, couleur)
	if creux:
		_faces_creux.append_array([p0, p1, p2, p0, p2, p3])


## Le grand bassin : fond carrelé (lignes bleues du couloir), murs, marches du petit bain.
func _construire_bassin() -> void:
	# Le fond, en bandes le long de x (les cassures de la pente tombent sur des bords de bande).
	var xs: Array[float] = []
	var x := BASSIN.position.x
	while x < BASSIN.end.x - 0.001:
		xs.append(x)
		x += CARREAU
	xs.append(BASSIN.end.x)
	for bord: float in [PENTE_DEBUT, PENTE_FIN]:
		if not xs.has(bord):
			xs.append(bord)
	xs.sort()
	var nz := int(round(BASSIN.size.y / CARREAU))
	for i in xs.size() - 1:
		var x0 := xs[i]
		var x1 := xs[i + 1]
		for k in nz:
			var z0 := BASSIN.position.y + k * CARREAU
			var z1 := z0 + CARREAU
			var c: Color = COULEURS["fond"] if (int(floor(x0 / CARREAU)) + k) % 2 == 0 else COULEURS["fond_b"]
			var milieu := (z0 + z1) * 0.5
			if absf(milieu - COULOIR["z"]) < CARREAU * 0.5 or absf(milieu - (BASSIN.position.y + 2.75)) < CARREAU * 0.5 \
					or absf(milieu - (BASSIN.position.y + 4.75)) < CARREAU * 0.5:
				c = COULEURS["ligne"]  # les lignes du fond (couloirs)
			_quad(_sol, Vector3(x0, fond_bassin(x0), z0), Vector3(x0, fond_bassin(x0), z1), Vector3(x1, fond_bassin(x1), z1),
					Vector3(x1, fond_bassin(x1), z0), c, Vector3.UP, true)
	# Les murs, tournés vers l'eau : nord et sud par bandes (ils suivent le fond), ouest et est d'un tenant.
	for i in xs.size() - 1:
		var x0 := xs[i]
		var x1 := xs[i + 1]
		for z_mur: float in [BASSIN.position.y, BASSIN.end.y]:
			var n := Vector3(0, 0, 1) if z_mur == BASSIN.position.y else Vector3(0, 0, -1)
			_quad(_sol, Vector3(x0, 0, z_mur), Vector3(x1, 0, z_mur), Vector3(x1, fond_bassin(x1), z_mur),
					Vector3(x0, fond_bassin(x0), z_mur), COULEURS["mur"], n, true)
	for cote: float in [BASSIN.position.x, BASSIN.end.x]:
		var n := Vector3(1, 0, 0) if cote == BASSIN.position.x else Vector3(-1, 0, 0)
		var f := fond_bassin(cote)
		_quad(_sol, Vector3(cote, 0, BASSIN.position.y), Vector3(cote, 0, BASSIN.end.y), Vector3(cote, f, BASSIN.end.y),
				Vector3(cote, f, BASSIN.position.y), COULEURS["mur"], n, true)
	# Une frise bleue en haut des murs, juste au-dessus de l'eau.
	var frise := COULEURS["ligne"] as Color
	var y0 := NIVEAU + 0.03
	var y1 := NIVEAU + 0.09
	_quad(_sol, Vector3(BASSIN.position.x, y1, BASSIN.position.y + 0.004), Vector3(BASSIN.end.x, y1, BASSIN.position.y + 0.004),
			Vector3(BASSIN.end.x, y0, BASSIN.position.y + 0.004), Vector3(BASSIN.position.x, y0, BASSIN.position.y + 0.004), frise, Vector3(0, 0, 1))
	_quad(_sol, Vector3(BASSIN.position.x, y1, BASSIN.end.y - 0.004), Vector3(BASSIN.end.x, y1, BASSIN.end.y - 0.004),
			Vector3(BASSIN.end.x, y0, BASSIN.end.y - 0.004), Vector3(BASSIN.position.x, y0, BASSIN.end.y - 0.004), frise, Vector3(0, 0, -1))
	_quad(_sol, Vector3(BASSIN.position.x + 0.004, y1, BASSIN.position.y), Vector3(BASSIN.position.x + 0.004, y1, BASSIN.end.y),
			Vector3(BASSIN.position.x + 0.004, y0, BASSIN.end.y), Vector3(BASSIN.position.x + 0.004, y0, BASSIN.position.y), frise, Vector3(1, 0, 0))
	_quad(_sol, Vector3(BASSIN.end.x - 0.004, y1, BASSIN.position.y), Vector3(BASSIN.end.x - 0.004, y1, BASSIN.end.y),
			Vector3(BASSIN.end.x - 0.004, y0, BASSIN.end.y), Vector3(BASSIN.end.x - 0.004, y0, BASSIN.position.y), frise, Vector3(-1, 0, 0))
	# Les marches : quatre marches carrelées (blanches au nez), une rampe lisse en collision, fermée sur
	# les côtés.
	var n_marches := 4
	var profondeur := MARCHES.size.x / n_marches
	for k in n_marches:
		var xa := MARCHES.end.x - k * profondeur  # bord côté bassin de la marche k
		var haut := lerpf(FOND_PETIT, -0.04, float(k + 1) / n_marches)
		var bas := FOND_PETIT if k == 0 else lerpf(FOND_PETIT, -0.04, float(k) / n_marches)
		_quad(_sol, Vector3(MARCHES.position.x, haut, MARCHES.position.y), Vector3(MARCHES.position.x, haut, MARCHES.end.y),
				Vector3(xa, haut, MARCHES.end.y), Vector3(xa, haut, MARCHES.position.y), COULEURS["margelle"], Vector3.UP)
		_quad(_sol, Vector3(xa, haut, MARCHES.position.y), Vector3(xa, haut, MARCHES.end.y), Vector3(xa, bas, MARCHES.end.y),
				Vector3(xa, bas, MARCHES.position.y), COULEURS["mur"], Vector3(1, 0, 0))
		for z: float in [MARCHES.position.y, MARCHES.end.y]:
			var n := Vector3(0, 0, -1) if z == MARCHES.position.y else Vector3(0, 0, 1)
			_quad(_sol, Vector3(MARCHES.position.x, haut, z), Vector3(xa, haut, z), Vector3(xa, FOND_PETIT, z),
					Vector3(MARCHES.position.x, FOND_PETIT, z), COULEURS["mur"], n)
	var r0 := Vector3(MARCHES.end.x, FOND_PETIT, MARCHES.position.y)
	var r1 := Vector3(MARCHES.end.x, FOND_PETIT, MARCHES.end.y)
	var r2 := Vector3(MARCHES.position.x, _rampe(MARCHES.position.x), MARCHES.end.y)
	var r3 := Vector3(MARCHES.position.x, _rampe(MARCHES.position.x), MARCHES.position.y)
	_faces_creux.append_array([r0, r1, r2, r0, r2, r3])
	for z: float in [MARCHES.position.y, MARCHES.end.y]:
		_faces_creux.append_array([Vector3(MARCHES.end.x, FOND_PETIT, z), Vector3(MARCHES.position.x, _rampe(MARCHES.position.x), z),
				Vector3(MARCHES.position.x, FOND_PETIT, z)])


## La pataugeoire : un creux rond en pente douce (on y entre en marchant), une margelle blanche, un
## petit toboggan.
func _construire_pataugeoire() -> void:
	var carre := _carre_pataugeoire()
	var c: Vector2 = PATAUGEOIRE["centre"]
	var rayon: float = PATAUGEOIRE["rayon"]
	var pas := 0.25
	var n := int(round(carre.size.x / pas))
	for i in n:
		for k in n:
			var x0 := carre.position.x + i * pas
			var z0 := carre.position.y + k * pas
			var pts: Array[Vector3] = []
			for d: Vector2 in [Vector2(0, 0), Vector2(0, pas), Vector2(pas, pas), Vector2(pas, 0)]:
				var q := Vector2(x0, z0) + d
				pts.append(Vector3(q.x, _creux_pataugeoire(q.distance_to(c)), q.y))
			var m := Vector2(x0 + pas * 0.5, z0 + pas * 0.5)
			var r := m.distance_to(c)
			var couleur: Color
			if r < rayon:
				couleur = COULEURS["fond"] if (i + k) % 2 == 0 else COULEURS["fond_b"]
			else:
				var gi := int(floor((m.x - TERRAIN.position.x) / CARREAU))
				var gk := int(floor((m.y - TERRAIN.position.y) / CARREAU))
				couleur = COULEURS["carreau_a"] if (gi + gk) % 2 == 0 else COULEURS["carreau_b"]
			_quad(_sol, pts[0], pts[1], pts[2], pts[3], couleur, Vector3.UP, true)
	# La margelle : un anneau blanc bien rond par-dessus le bord des carreaux.
	var segments := 40
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var centre := Vector3(c.x, 0.006, c.y)
		_quad(_sol, centre + d0 * (rayon - 0.02), centre + d1 * (rayon - 0.02), centre + d1 * (rayon + 0.28), centre + d0 * (rayon + 0.28),
				COULEURS["margelle"], Vector3.UP)
	_construire_toboggan()


## Retours iPad : le petit toboggan de la pataugeoire (on s'en sert : « Glisser ») : une tour basse (quatre
## poteaux, une plateforme, deux garde-corps), une échelle au nord, une glissière courbe (fond et rebords
## en petits tronçons, comme celle de l'aire de jeux) qui finit à plat sur l'eau. Collisions : la tour,
## l'échelle, des boîtes sous la glissière (sur la plage et dans l'eau).
func _construire_toboggan() -> void:
	var pied2: Vector2 = TOBOGGAN["pied"]
	var pied := Vector3(pied2.x, 0.0, pied2.y)
	var haut: float = TOBOGGAN["haut"]
	var largeur: float = TOBOGGAN["largeur"]
	var bleu: Color = COULEURS["parasols"][1]
	var jaune: Color = COULEURS["parasols"][2]
	var rose: Color = COULEURS["parasols"][0]
	for dz: float in [-0.24, 0.24]:
		for dx: float in [-0.22, 0.22]:
			AireDeJeux._tube(_decor, pied + Vector3(dx, 0, dz), pied + Vector3(dx, haut + 0.4, dz), 0.03, COULEURS["blanc"])
	var plateforme := BoxMesh.new()
	plateforme.size = Vector3(0.5, 0.06, 0.55)
	_decor.ajouter_forme(plateforme, Transform3D(Basis.IDENTITY, pied + Vector3(0, haut - 0.03, 0)), bleu)
	# Les garde-corps : à l'ouest et au sud (l'échelle arrive au nord, la glissière part à l'est).
	AireDeJeux._tube(_decor, pied + Vector3(-0.22, haut + 0.35, -0.24), pied + Vector3(-0.22, haut + 0.35, 0.24), 0.022, rose)
	AireDeJeux._tube(_decor, pied + Vector3(-0.22, haut + 0.35, 0.24), pied + Vector3(0.22, haut + 0.35, 0.24), 0.022, rose)
	# L'échelle, au nord : deux montants penchés et trois barreaux.
	var bas_echelle := pied.z - 0.27 - 0.45
	for dx: float in [-0.19, 0.19]:
		AireDeJeux._tube(_decor, Vector3(pied.x + dx, 0, bas_echelle), Vector3(pied.x + dx, haut + 0.05, pied.z - 0.27), 0.025, rose)
		AireDeJeux._tube(_decor, Vector3(pied.x + dx, haut + 0.05, pied.z - 0.27), Vector3(pied.x + dx, haut + 0.4, pied.z - 0.24), 0.022, rose)
	for k in 3:
		var u := (k + 1) / 4.0
		var z := lerpf(bas_echelle, pied.z - 0.27, u)
		AireDeJeux._tube(_decor, Vector3(pied.x - 0.19, u * haut, z), Vector3(pied.x + 0.19, u * haut, z), 0.02, COULEURS["blanc"])
	# La glissière : un profil doux (comme à l'aire de jeux), puis un bout plat posé sur l'eau.
	var bas: float = PATAUGEOIRE["niveau"] + 0.02
	var debut := pied.x + 0.25
	var pente: float = TOBOGGAN["pente"]
	_profil.clear()
	var n := 10
	for k in n + 1:
		var t := float(k) / n
		_profil.append(Vector3(debut + pente * t, bas + (haut - bas) * (1.0 - t * t * (3.0 - 2.0 * t)), pied.z))
	_profil.append(Vector3(debut + pente + float(TOBOGGAN["bout"]), bas, pied.z))
	_longueurs.clear()
	_longueurs.append(0.0)
	for k in range(1, _profil.size()):
		_longueurs.append(_longueurs[k - 1] + _profil[k].distance_to(_profil[k - 1]))
	for k in range(1, _profil.size()):
		var a := _profil[k - 1]
		var b := _profil[k]
		var base := AireDeJeux._base_troncon((b - a).normalized())
		var fond := BoxMesh.new()
		fond.size = Vector3(a.distance_to(b) + 0.02, 0.04, largeur)
		_decor.ajouter_forme(fond, Transform3D(base, (a + b) * 0.5 - base.y * 0.02), jaune)
		for cz: float in [-1.0, 1.0]:
			var rebord := BoxMesh.new()
			rebord.size = Vector3(a.distance_to(b) + 0.02, 0.11, 0.04)
			_decor.ajouter_forme(rebord, Transform3D(base, (a + b) * 0.5 + base.y * 0.035 + Vector3(0, 0, cz * (largeur * 0.5 + 0.02))), rose)
	# Un pied sous la glissière, sur la margelle.
	var q := point_glissiere(0.62)[0] as Vector3
	for cz: float in [-1.0, 1.0]:
		AireDeJeux._tube(_decor, Vector3(q.x, 0, q.z + cz * 0.15), Vector3(q.x, q.y - 0.03, q.z + cz * 0.15), 0.025, COULEURS["blanc"])
	# Collisions : la tour, l'échelle, puis la glissière (sur la plage, au-dessus du bord, sur l'eau).
	_boite(pied2, Vector2(0.27, 0.3), 0.0, haut + 0.45)
	_boite(Vector2(pied.x, (bas_echelle + pied.z - 0.27) * 0.5), Vector2(0.24, (pied.z - 0.27 - bas_echelle) * 0.5), 0.0, 0.45)
	var bord_eau: float = (PATAUGEOIRE["centre"] as Vector2).x - float(PATAUGEOIRE["rayon"])
	_boite(Vector2((debut + bord_eau) * 0.5, pied.z), Vector2((bord_eau - debut) * 0.5, largeur * 0.5 + 0.04), 0.0, 0.65)
	var fin := _profil[_profil.size() - 1].x
	var boite := BoxShape3D.new()
	boite.size = Vector3(fin - bord_eau, 0.6, largeur + 0.08)
	_forme(boite, Vector3((fin + bord_eau) * 0.5, 0.0, pied.z))
	obstacles.append({"type": "boite", "centre": Vector2((fin + bord_eau) * 0.5, pied.z), "demi": Vector2((fin - bord_eau) * 0.5, largeur * 0.5 + 0.04),
			"angle": 0.0})


## Le plongeoir : un socle, une planche bleue au-dessus du grand bain, un escalier de trois marches avec
## ses rampes. Collisions : la planche, le socle, une rampe sous l'escalier.
func _construire_plongeoir() -> void:
	var z: float = PLONGEOIR["z"]
	var bout: float = PLONGEOIR["bout"]
	var base_x: float = PLONGEOIR["base"]
	var haut: float = PLONGEOIR["haut"]
	var pied: float = PLONGEOIR["pied"]
	var largeur: float = PLONGEOIR["largeur"]
	var planche := BoxMesh.new()
	planche.size = Vector3(base_x - bout + 0.2, 0.07, largeur)
	_decor.ajouter_forme(planche, Transform3D(Basis.IDENTITY, Vector3((bout + base_x + 0.2) * 0.5, haut - 0.035, z)), COULEURS["planche"])
	var bande := BoxMesh.new()
	bande.size = Vector3(0.12, 0.072, largeur + 0.004)
	_decor.ajouter_forme(bande, Transform3D(Basis.IDENTITY, Vector3(bout + 0.1, haut - 0.035, z)), COULEURS["blanc"])
	var socle := BoxMesh.new()
	socle.size = Vector3(0.9, haut - 0.07, largeur + 0.2)
	_decor.ajouter_forme(socle, Transform3D(Basis.IDENTITY, Vector3(base_x - 0.2, (haut - 0.07) * 0.5, z)), COULEURS["blanc"])
	var boite := BoxShape3D.new()
	boite.size = Vector3(base_x - bout + 0.2, 0.07, largeur)
	_forme(boite, Vector3((bout + base_x + 0.2) * 0.5, haut - 0.035, z))
	var boite_socle := BoxShape3D.new()
	boite_socle.size = Vector3(0.9, haut - 0.07, largeur + 0.2)
	_forme(boite_socle, Vector3(base_x - 0.2, (haut - 0.07) * 0.5, z))
	obstacles.append({"type": "boite", "centre": Vector2(base_x - 0.2, z), "demi": Vector2(0.45, (largeur + 0.2) * 0.5), "angle": 0.0})
	# L'escalier : trois marches, de la plage (pied) à la planche (base).
	var n := 3
	var pas := (pied - base_x - 0.2) / n
	for k in n:
		var x1 := base_x + 0.2 + pas * k
		var dessus := haut * float(n - k) / (n + 1)
		var marche := BoxMesh.new()
		marche.size = Vector3(pas, dessus, largeur)
		_decor.ajouter_forme(marche, Transform3D(Basis.IDENTITY, Vector3(x1 + pas * 0.5, dessus * 0.5, z)), COULEURS["margelle"])
	var r0 := Vector3(pied + 0.05, 0.0, z - largeur * 0.5)
	var r1 := Vector3(pied + 0.05, 0.0, z + largeur * 0.5)
	var r2 := Vector3(base_x + 0.2, haut, z + largeur * 0.5)
	var r3 := Vector3(base_x + 0.2, haut, z - largeur * 0.5)
	_faces_creux.append_array([r0, r1, r2, r0, r2, r3])
	# Les rampes de l'escalier (tubes), côté plage.
	for dz: float in [-largeur * 0.5 - 0.03, largeur * 0.5 + 0.03]:
		AireDeJeux._tube(_decor, Vector3(pied, 0, z + dz), Vector3(pied, 0.85, z + dz), 0.025, COULEURS["blanc"])
		AireDeJeux._tube(_decor, Vector3(pied, 0.85, z + dz), Vector3(base_x - 0.2, haut + 0.75, z + dz), 0.025, COULEURS["blanc"])
		AireDeJeux._tube(_decor, Vector3(base_x - 0.2, haut + 0.75, z + dz), Vector3(base_x - 0.2, haut, z + dz), 0.025, COULEURS["blanc"])
		# Des barrières invisibles le long de l'escalier et du socle (on ne tombe pas sur le côté).
		var garde := BoxShape3D.new()
		garde.size = Vector3(pied - base_x + 0.4, 2.0, 0.08)
		_forme(garde, Vector3((pied + base_x) * 0.5 - 0.1, 1.0, z + dz))


## Les deux échelles chromées du grand bain (décor : elle sort de l'eau par « Sortir de l'eau »).
func _construire_echelles() -> void:
	for e: Array in ECHELLES:
		var x: float = e[0]
		var z: float = e[1]
		var cote: float = e[2]
		for dx: float in [-0.24, 0.24]:
			var haut := Vector3(x + dx, 0.75, z + cote * 0.18)
			AireDeJeux._tube(_decor, Vector3(x + dx, -0.9, z - cote * 0.12), Vector3(x + dx, 0.05, z - cote * 0.12), 0.025, COULEURS["mur"].lightened(0.4))
			AireDeJeux._tube(_decor, Vector3(x + dx, 0.05, z - cote * 0.12), haut, 0.025, COULEURS["mur"].lightened(0.4))
			AireDeJeux._tube(_decor, haut, Vector3(x + dx, 0.0, z + cote * 0.35), 0.025, COULEURS["mur"].lightened(0.4))
		for k in 3:
			var y := -0.75 + k * 0.25
			AireDeJeux._tube(_decor, Vector3(x - 0.24, y, z - cote * 0.12), Vector3(x + 0.24, y, z - cote * 0.12), 0.02, COULEURS["blanc"])


## La ligne d'eau qui sépare le couloir des longueurs : de petites bouées rouges et blanches.
func _construire_ligne_eau() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.06
	sphere.height = 0.1
	sphere.radial_segments = 8
	sphere.rings = 3
	var n := int(BASSIN.size.x / 0.2)
	for i in n:
		var x := BASSIN.position.x + 0.1 + i * 0.2
		var c: Color = COULEURS["rouge"] if (i / 3) % 2 == 0 else COULEURS["blanc"]
		_decor.ajouter_forme(sphere, Transform3D(Basis.IDENTITY, Vector3(x, NIVEAU + 0.015, LIGNE_EAU)), c)


## Le décor de la plage : transats et parasols, chaise du maître-nageur, cabines, pots de fleurs, bouée.
func _construire_decor() -> void:
	# Transats au sud (la tête vers le sud, les pieds vers l'eau) et au nord, avec des parasols.
	var couleurs: Array = COULEURS["parasols"]
	var places := [[Vector2(-4.6, 5.0), PI], [Vector2(-3.2, 5.0), PI], [Vector2(3.4, 5.0), PI], [Vector2(4.8, 5.0), PI],
			[Vector2(-1.0, -8.6), 0.0], [Vector2(0.4, -8.6), 0.0], [Vector2(5.6, -8.6), 0.0]]
	for i in places.size():
		var p: Vector2 = places[i][0]
		var angle: float = places[i][1]
		sieges.append(Village.transat(_decor, p, angle, couleurs[i % couleurs.size()], "transat:%d" % i))
		_boite(p, Vector2(Village.TRANSAT["largeur"], Village.TRANSAT["longueur"]) * 0.5, angle, Village.TRANSAT["dessus"])
	for p: Vector2 in [Vector2(-3.9, 6.6), Vector2(4.1, 6.6), Vector2(-0.3, -10.1), Vector2(6.9, -9.2), Vector2(9.5, 6.2), Vector2(-7.0, -9.0)]:
		_parasol(p, couleurs[int(absf(p.x * 3.0)) % couleurs.size()])
	_construire_chaise()
	# Les cabines (à l'ouest, près de l'entrée) : trois petites maisons pastel aux portes blanches.
	var cabines: Array = COULEURS["cabines"]
	for k in 3:
		var p := Vector2(-12.6, 9.6 - k * 1.5)
		var corps := BoxMesh.new()
		corps.size = Vector3(1.4, 2.0, 1.3)
		_decor.ajouter_forme(corps, Transform3D(Basis.IDENTITY, Vector3(p.x, 1.0, p.y)), cabines[k])
		var toit := BoxMesh.new()
		toit.size = Vector3(1.55, 0.12, 1.45)
		_decor.ajouter_forme(toit, Transform3D(Basis.IDENTITY, Vector3(p.x, 2.06, p.y)), COULEURS["blanc"])
		var porte_cabine := BoxMesh.new()
		porte_cabine.size = Vector3(0.04, 1.4, 0.75)
		_decor.ajouter_forme(porte_cabine, Transform3D(Basis.IDENTITY, Vector3(p.x + 0.71, 0.8, p.y)), COULEURS["blanc"])
		var poignee := SphereMesh.new()
		poignee.radial_segments = 8
		poignee.rings = 4
		poignee.radius = 0.04
		poignee.height = 0.08
		_decor.ajouter_forme(poignee, Transform3D(Basis.IDENTITY, Vector3(p.x + 0.74, 0.85, p.y + 0.25)), cabines[k].darkened(0.2))
		_boite(p, Vector2(0.7, 0.65), 0.0, 2.0)
	# Des pots de fleurs aux coins de la plage et des deux côtés de l'entrée.
	var fleurs: Array = COULEURS["fleurs"]
	var pots := [Vector2(-13.2, -10.2), Vector2(13.2, -10.2), Vector2(13.2, 10.6), Vector2(-1.8, 10.6), Vector2(1.8, 10.6),
			Vector2(-8.0, -1.0), Vector2(8.6, 2.6), Vector2(-7.6, 2.6)]
	for i in pots.size():
		var p: Vector2 = pots[i]
		var pot := CylinderMesh.new()
		pot.top_radius = 0.32
		pot.bottom_radius = 0.24
		pot.height = 0.45
		pot.radial_segments = 12
		pot.rings = 1
		_decor.ajouter_forme(pot, Transform3D(Basis.IDENTITY, Vector3(p.x, 0.225, p.y)), Color(0.96, 0.74, 0.62))
		var touffe := SphereMesh.new()
		touffe.radius = 0.34
		touffe.height = 0.5
		touffe.radial_segments = 10
		touffe.rings = 5
		_decor.ajouter_forme(touffe, Transform3D(Basis.IDENTITY, Vector3(p.x, 0.6, p.y)), COULEURS["haie"])
		for k in 5:
			var a := TAU * k / 5.0 + i
			var fleur := SphereMesh.new()
			fleur.radius = 0.07
			fleur.height = 0.12
			fleur.radial_segments = 6
			fleur.rings = 3
			_decor.ajouter_forme(fleur, Transform3D(Basis.IDENTITY, Vector3(p.x + cos(a) * 0.22, 0.78, p.y + sin(a) * 0.22)),
					fleurs[(i + k) % fleurs.size()])
		_cylindre(p, 0.32, 0.8)
	# Des arbres derrière les haies (décor lointain, sans collision).
	var arbres := ["tree_oak", "tree_default", "tree_fat", "tree_cone", "tree_pineRoundC"]
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 31
	var k := 0
	for x in range(-16, 17, 4):
		for z: float in [TERRAIN.position.y - 2.5, TERRAIN.end.y + 2.5]:
			if absf(x) < 3.0 and z > 0.0:
				continue
			var chemin := "res://assets/kenney/nature-kit/%s.glb" % arbres[k % arbres.size()]
			_decor.ajouter_modele(chemin, Transform3D(Basis(Vector3.UP, hasard.randf() * TAU).scaled(Vector3.ONE * 3.0 * hasard.randf_range(0.9, 1.2)),
					Vector3(x + hasard.randf_range(-0.8, 0.8), 0, z + hasard.randf_range(-0.6, 0.6))))
			k += 1
	for z in range(-12, 13, 4):
		for x: float in [TERRAIN.position.x - 2.5, TERRAIN.end.x + 2.5]:
			var chemin := "res://assets/kenney/nature-kit/%s.glb" % arbres[k % arbres.size()]
			_decor.ajouter_modele(chemin, Transform3D(Basis(Vector3.UP, hasard.randf() * TAU).scaled(Vector3.ONE * 3.0 * hasard.randf_range(0.9, 1.2)),
					Vector3(x + hasard.randf_range(-0.6, 0.6), 0, z + hasard.randf_range(-0.8, 0.8))))
			k += 1


## La chaise du maître-nageur, au nord du bassin, tournée vers l'eau (retours iPad : on y grimpe et on
## s'y assoit) : quatre pieds, l'échelle devant (ses barreaux entre les pieds de devant), le siège rouge et
## son dossier, une bouée accrochée sur le côté, un parasol blanc derrière le dossier.
func _construire_chaise() -> void:
	var p2: Vector2 = CHAISE_MN["pied"]
	var chaise := Vector3(p2.x, 0.0, p2.y)
	var siege: float = CHAISE_MN["siege"]
	var demi := Vector2(CHAISE_MN["largeur"], CHAISE_MN["profondeur"]) * 0.5
	for dx: float in [-0.32, 0.32]:
		for dz: float in [-0.25, 0.25]:
			AireDeJeux._tube(_decor, chaise + Vector3(dx, 0, dz), chaise + Vector3(dx * 0.75, siege - 0.06, dz * 0.75), 0.035, COULEURS["chaise"])
	# Les barreaux de l'échelle, devant (au sud), qui suivent les pieds penchés.
	for k in 4:
		var y := 0.25 + k * 0.25
		var u := y / (siege - 0.06)
		var dx := lerpf(0.32, 0.24, u)
		var z := chaise.z + lerpf(0.25, 0.1875, u)
		AireDeJeux._tube(_decor, Vector3(chaise.x - dx, y, z), Vector3(chaise.x + dx, y, z), 0.025, COULEURS["chaise"])
	var assise := BoxMesh.new()
	assise.size = Vector3(demi.x * 2.0, 0.08, demi.y * 2.0)
	_decor.ajouter_forme(assise, Transform3D(Basis.IDENTITY, chaise + Vector3(0, siege - 0.04, 0)), COULEURS["rouge"])
	var dossier := BoxMesh.new()
	dossier.size = Vector3(demi.x * 2.0, 0.5, 0.06)
	_decor.ajouter_forme(dossier, Transform3D(Basis.IDENTITY, chaise + Vector3(0, siege + 0.24, -demi.y + 0.03)), COULEURS["rouge"])
	var bouee := TorusMesh.new()
	bouee.inner_radius = 0.13
	bouee.outer_radius = 0.24
	bouee.rings = 16
	bouee.ring_segments = 8
	_decor.ajouter_forme(bouee, Transform3D(Basis(Vector3.BACK, PI * 0.5), chaise + Vector3(0.33, 0.8, 0)), COULEURS["rouge"])
	_parasol(Vector2(chaise.x, chaise.z - demi.y - 0.12), COULEURS["blanc"], 2.75, 0.8)
	_boite(p2, Vector2(0.36, 0.3), 0.0, siege)


## Un parasol rayé : un mât et un toit en huit pans de deux couleurs (`couleur` et blanc).
func _parasol(p: Vector2, couleur: Color, hauteur := 2.2, rayon := 1.05) -> void:
	var pied := Vector3(p.x, 0, p.y)
	AireDeJeux._tube(_decor, pied, pied + Vector3(0, hauteur + 0.1, 0), 0.03, COULEURS["blanc"])
	var sommet := pied + Vector3(0, hauteur + 0.12, 0)
	var pans := 8
	for k in pans:
		var a0 := TAU * k / pans
		var a1 := TAU * (k + 1) / pans
		var b0 := pied + Vector3(cos(a0) * rayon, hauteur - 0.28, sin(a0) * rayon)
		var b1 := pied + Vector3(cos(a1) * rayon, hauteur - 0.28, sin(a1) * rayon)
		var c: Color = couleur if k % 2 == 0 else COULEURS["blanc"]
		# Dessus et dessous (on le voit d'en bas quand elle est allongée).
		_quad(_decor, sommet, b1, b0, b0, c, Vector3.UP)
		_quad(_decor, sommet, b0, b1, b1, c.darkened(0.08), Vector3.DOWN)
	var socle := CylinderMesh.new()
	socle.top_radius = 0.16
	socle.bottom_radius = 0.2
	socle.height = 0.1
	socle.radial_segments = 10
	socle.rings = 1
	_decor.ajouter_forme(socle, Transform3D(Basis.IDENTITY, pied + Vector3(0, 0.05, 0)), COULEURS["blanc"])
	_cylindre(p, 0.12, 2.0)


## Les haies fleuries tout autour de la plage (une ouverture au sud, pour la porte), et les murs
## invisibles.
func _construire_haies() -> void:
	var fleurs: Array = COULEURS["fleurs"]
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 17
	var segments := [[Vector2(TERRAIN.position.x, TERRAIN.position.y), Vector2(TERRAIN.end.x, TERRAIN.position.y)],
			[Vector2(TERRAIN.end.x, TERRAIN.position.y), Vector2(TERRAIN.end.x, TERRAIN.end.y)],
			[Vector2(TERRAIN.position.x, TERRAIN.position.y), Vector2(TERRAIN.position.x, TERRAIN.end.y)],
			[Vector2(TERRAIN.position.x, TERRAIN.end.y), Vector2(-1.6, TERRAIN.end.y)],
			[Vector2(1.6, TERRAIN.end.y), Vector2(TERRAIN.end.x, TERRAIN.end.y)]]
	for s: Array in segments:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var longueur := a.distance_to(b)
		var d := (b - a) / longueur
		var n := maxi(1, int(round(longueur / 1.2)))
		for i in n:
			var m := a + d * (i + 0.5) * longueur / n
			var buisson := SphereMesh.new()
			buisson.radius = 0.72
			buisson.height = 1.3
			buisson.radial_segments = 10
			buisson.rings = 5
			_decor.ajouter_forme(buisson, Transform3D(Basis.IDENTITY, Vector3(m.x, 0.55, m.y)), COULEURS["haie"].darkened(hasard.randf() * 0.08))
			if hasard.randf() < 0.6:
				var fleur := SphereMesh.new()
				fleur.radius = 0.08
				fleur.height = 0.14
				fleur.radial_segments = 6
				fleur.rings = 3
				var cote := Vector2(-d.y, d.x) * (0.5 if hasard.randf() < 0.5 else -0.5)
				_decor.ajouter_forme(fleur, Transform3D(Basis.IDENTITY, Vector3(m.x + cote.x, 0.95, m.y + cote.y)), fleurs[i % fleurs.size()])
		var boite := BoxShape3D.new()
		boite.size = Vector3(absf(b.x - a.x) + 1.0, 4.0, absf(b.y - a.y) + 1.0)
		_forme(boite, Vector3((a.x + b.x) * 0.5, 2.0, (a.y + b.y) * 0.5))


## La porte de sortie, au sud : deux piliers, une arche bleue et l'enseigne ; la zone qu'on touche pour sortir.
func _construire_porte() -> void:
	var p := PORTE
	for dx: float in [-1.55, 1.55]:
		var pilier := BoxMesh.new()
		pilier.size = Vector3(0.35, 2.5, 0.35)
		_decor.ajouter_forme(pilier, Transform3D(Basis.IDENTITY, p + Vector3(dx, 1.25, 0)), COULEURS["blanc"])
	var arche := BoxMesh.new()
	arche.size = Vector3(3.5, 0.5, 0.3)
	_decor.ajouter_forme(arche, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.6, 0)), COULEURS["planche"])
	for k in 5:
		var vague := SphereMesh.new()
		vague.radial_segments = 8
		vague.rings = 4
		vague.radius = 0.09
		vague.height = 0.12
		_decor.ajouter_forme(vague, Transform3D(Basis.IDENTITY, p + Vector3(-1.2 + k * 0.6, 2.9, 0)), COULEURS["blanc"])
	var texte := Label3D.new()
	texte.name = "Enseigne"
	texte.text = "Piscine"
	texte.font_size = 64
	texte.pixel_size = 0.006
	texte.modulate = Color(1.0, 1.0, 1.0)
	texte.outline_modulate = Color(0.3, 0.5, 0.75)
	texte.outline_size = 12
	texte.position = p + Vector3(0, 2.6, -0.17)
	texte.rotation.y = PI
	texte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(texte)
	porte = Area3D.new()
	porte.name = "Porte"
	porte.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	porte.collision_mask = 0
	porte.monitoring = false
	porte.monitorable = false
	var zone := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(3.0, 2.5, 0.6)
	zone.shape = boite
	zone.position = p + Vector3(0, 1.25, 0)
	porte.add_child(zone)
	add_child(porte)
	for dx: float in [-1.55, 1.55]:
		_boite(Vector2(p.x + dx, p.z), Vector2(0.18, 0.18), 0.0, 2.5)
	# On ne passe pas la porte ; la caméra s'arrête devant l'arche (elle n'entre pas dedans).
	var fond := BoxShape3D.new()
	fond.size = Vector3(3.2, 4.0, 0.9)
	_forme(fond, p + Vector3(0, 2.0, 0.15))


func _finir() -> void:
	var sol := _sol.instance("Plage")
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sol)
	var decor := _decor.instance("Decor")
	if decor:
		add_child(decor)
	var forme := ConcavePolygonShape3D.new()
	forme.set_faces(_faces_creux)
	forme.backface_collision = true
	_forme(forme, Vector3.ZERO)


## Les deux surfaces d'eau, teintées selon la profondeur.
func _construire_eau() -> void:
	bassin = ZoneEau.rectangle(Vector3(BASSIN.get_center().x, NIVEAU, BASSIN.get_center().y), BASSIN.size, -FOND_GRAND + NIVEAU + 0.1)
	bassin.name = "Bassin"
	bassin.couleur_bord = Color(0.62, 0.92, 0.98)
	bassin.couleur_fond = Color(0.3, 0.72, 0.94)
	add_child(bassin)
	var surface := bassin.construire_surface(func(p: Vector3) -> float: return NIVEAU - hauteur_sol(Vector2(p.x, p.z)))
	var matiere := surface.material_override as ShaderMaterial
	matiere.set_shader_parameter("opacite_bord", 0.3)
	matiere.set_shader_parameter("opacite_fond", 0.55)
	matiere.set_shader_parameter("ecume", 0.06)
	var soleil := get_node_or_null("Soleil") as DirectionalLight3D
	if soleil:
		matiere.set_shader_parameter("soleil", soleil.transform.basis.z.normalized())
	var c: Vector2 = PATAUGEOIRE["centre"]
	pataugeoire = ZoneEau.cercle(Vector3(c.x, PATAUGEOIRE["niveau"], c.y), PATAUGEOIRE["rayon"], PATAUGEOIRE["fond"] + 0.1)
	pataugeoire.name = "Pataugeoire"
	pataugeoire.couleur_bord = Color(0.66, 0.93, 0.98)
	pataugeoire.couleur_fond = Color(0.45, 0.82, 0.96)
	add_child(pataugeoire)
	var s2 := pataugeoire.construire_surface(func(p: Vector3) -> float:
		return float(PATAUGEOIRE["niveau"]) - _creux_pataugeoire(Vector2(p.x, p.z).distance_to(c)))
	(s2.material_override as ShaderMaterial).set_shader_parameter("ecume", 0.06)


func _forme(forme: Shape3D, position_locale: Vector3, angle := 0.0) -> void:
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = position_locale
	noeud.rotation.y = angle
	_collisions.add_child(noeud)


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


# ---------------------------------------------------------------------------------------
# Ce qu'elle peut faire
# ---------------------------------------------------------------------------------------

## Vrai pendant un geste qui l'occupe (plongeon, assise au bord, sortie de l'eau).
func en_cours() -> bool:
	return geste != ""


## Le pied de l'escalier du plongeoir (repère de la piscine, au sol).
func pied_plongeoir() -> Vector3:
	return Vector3(PLONGEOIR["pied"] + 0.35, 0.0, PLONGEOIR["z"])


## Vrai si `p` (repère de la piscine) est sur le plongeoir (l'escalier ou la planche).
func sur_le_plongeoir(p: Vector3) -> bool:
	return p.x > PLONGEOIR["bout"] - 0.05 and p.x < PLONGEOIR["pied"] + 0.1 and absf(p.z - PLONGEOIR["z"]) < PLONGEOIR["largeur"] * 0.5 + 0.1 \
			and p.y > 0.12


## Le point du bord du grand bassin le plus proche de `p` (repère de la piscine, à y = 0), et la normale
## vers l'eau : { point, vers_eau, distance } (distance à plat au bord).
func bord_proche(p: Vector3) -> Dictionary:
	var q := Vector2(p.x, p.z)
	var c := Vector2(clampf(q.x, BASSIN.position.x, BASSIN.end.x), clampf(q.y, BASSIN.position.y, BASSIN.end.y))
	var dedans := BASSIN.has_point(q)
	var meilleur := {}
	if dedans:
		var candidats := [[Vector2(BASSIN.position.x, q.y), Vector2(1, 0)], [Vector2(BASSIN.end.x, q.y), Vector2(-1, 0)],
				[Vector2(q.x, BASSIN.position.y), Vector2(0, 1)], [Vector2(q.x, BASSIN.end.y), Vector2(0, -1)]]
		for cand: Array in candidats:
			var d := q.distance_to(cand[0])
			if meilleur.is_empty() or d < float(meilleur["distance"]):
				meilleur = {"point": Vector3(cand[0].x, 0.0, cand[0].y), "vers_eau": Vector3(cand[1].x, 0, cand[1].y), "distance": d}
		return meilleur
	var vers := c - q
	var n := Vector2.ZERO
	if absf(c.x - BASSIN.position.x) < 0.001 and q.x < c.x:
		n = Vector2(1, 0)
	elif absf(c.x - BASSIN.end.x) < 0.001 and q.x > c.x:
		n = Vector2(-1, 0)
	elif absf(c.y - BASSIN.position.y) < 0.001 and q.y < c.y:
		n = Vector2(0, 1)
	else:
		n = Vector2(0, -1)
	return {"point": Vector3(c.x, 0.0, c.y), "vers_eau": Vector3(n.x, 0, n.y), "distance": vers.length()}


## Ce que le gros bouton propose depuis `p` (monde) : { indice, distance, texte } ; « Se lever » assise
## au bord, « Descendre » assise sur la chaise du maître-nageur ; rien pendant un plongeon, une glissade,
## une sortie de l'eau ou sur une échelle.
func cible_proche(p: Vector3) -> Dictionary:
	if joueuse == null:
		return {}
	if geste == "bord":
		return {"indice": SE_LEVER, "distance": 0.0, "texte": TEXTES["se_lever"]}
	if geste == "chaise" and phase == "assise":
		return {"indice": DESCENDRE, "distance": 0.0, "texte": TEXTES["descendre"]}
	if geste != "":
		return {}
	var l := to_local(p)
	var meilleur := {}
	var eau := joueuse.etat_eau
	if eau == "" and not joueuse.occupee:
		var d := Vector2(l.x, l.z).distance_to(Vector2(pied_plongeoir().x, pied_plongeoir().z))
		if sur_le_plongeoir(l):
			d = 0.0
		if d < PORTEE_PLONGEOIR and not (enfants and enfants.plongeoir_occupe_par_un_enfant()):
			meilleur = {"indice": PLONGER, "distance": d, "texte": TEXTES["plonger"]}
		var b := bord_proche(l)
		if not b.is_empty() and not BASSIN.has_point(Vector2(l.x, l.z)) and float(b["distance"]) < PORTEE_BORD \
				and absf(l.y) < 0.2 and _bord_permis(b) and (meilleur.is_empty() or float(b["distance"]) < float(meilleur["distance"])):
			meilleur = {"indice": BORD, "distance": float(b["distance"]), "texte": TEXTES["bord"]}
		# Retours iPad : le petit toboggan, la chaise du maître-nageur, les échelles du grand bain.
		var q := Vector2(l.x, l.z)
		var autres := [[GLISSER, q.distance_to(_v2(acces_toboggan())), PORTEE_TOBOGGAN, "glisser"],
				[CHAISE, q.distance_to(_v2(acces_chaise())), PORTEE_CHAISE, "chaise"]]
		var k := echelle_proche(l, false)
		if k >= 0:
			autres.append([DESCENDRE_ECHELLE, q.distance_to(_v2(point_plage(k))), PORTEE_ECHELLE, "descendre_echelle"])
		for a: Array in autres:
			if float(a[1]) < float(a[2]) and absf(l.y) < 0.2 and (meilleur.is_empty() or float(a[1]) < float(meilleur["distance"])):
				meilleur = {"indice": a[0], "distance": a[1], "texte": TEXTES[a[3]]}
	elif eau != "" and joueuse.zone_eau == bassin:
		# Près d'une échelle, on la monte ; ailleurs, près d'un bord, on se hisse sur la margelle.
		var k := echelle_proche(l, true)
		if k >= 0:
			return {"indice": MONTER_ECHELLE, "distance": Vector2(l.x, l.z).distance_to(_v2(point_eau(k))), "texte": TEXTES["monter_echelle"]}
		var b := bord_proche(l)
		if float(b["distance"]) < PORTEE_SORTIR and not MARCHES.grow(0.4).has_point(Vector2(l.x, l.z)):
			meilleur = {"indice": SORTIR_EAU, "distance": float(b["distance"]), "texte": TEXTES["sortir_eau"]}
	return meilleur


static func _v2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## On ne s'assied pas au bord sous le plongeoir, devant les échelles, au-dessus des marches ni devant la
## chaise du maître-nageur.
func _bord_permis(b: Dictionary) -> bool:
	var p: Vector3 = b["point"]
	if p.x > BASSIN.end.x - 0.3 and absf(p.z - PLONGEOIR["z"]) < PLONGEOIR["largeur"] * 0.5 + 0.6:
		return false
	for e: Array in ECHELLES:
		if Vector2(p.x, p.z).distance_to(Vector2(e[0], e[1])) < 0.6:
			return false
	if MARCHES.grow(0.35).has_point(Vector2(p.x, p.z)):
		return false
	# Retours iPad : devant la chaise du maître-nageur, on monte sur la chaise.
	if Vector2(p.x, p.z).distance_to(Vector2(CHAISE_MN["pied"].x, BASSIN.position.y)) < 0.9:
		return false
	return true


## Les cibles qu'on peut toucher (repère de la piscine) : le plongeoir (« Plonger ») ; de près, le petit
## toboggan (« Glisser ») et la chaise du maître-nageur (« S'asseoir ») ; dans l'eau, près d'une échelle,
## « Monter l'échelle ».
func cibles() -> Array:
	if geste != "" or joueuse == null:
		return []
	var l := to_local(joueuse.global_position)
	var liste := []
	if joueuse.etat_eau == "":
		if not (enfants and enfants.plongeoir_occupe_par_un_enfant()):
			liste.append({"type": "piscine", "indice": PLONGER, "position": Vector3(PLONGEOIR["base"], PLONGEOIR["haut"] + 0.1, PLONGEOIR["z"])})
		if _v2(l).distance_to(_v2(acces_toboggan())) < PORTEE_PRES:
			var pied: Vector2 = TOBOGGAN["pied"]
			liste.append({"type": "piscine", "indice": GLISSER, "position": Vector3(pied.x, TOBOGGAN["haut"] + 0.2, pied.y)})
		if _v2(l).distance_to(_v2(acces_chaise())) < PORTEE_PRES:
			var c: Vector2 = CHAISE_MN["pied"]
			liste.append({"type": "piscine", "indice": CHAISE, "position": Vector3(c.x, CHAISE_MN["siege"] + 0.1, c.y)})
	elif joueuse.zone_eau == bassin:
		var k := echelle_proche(l, true)
		if k >= 0:
			var e: Array = ECHELLES[k]
			liste.append({"type": "piscine", "indice": MONTER_ECHELLE, "position": Vector3(e[0], 0.5, e[1])})
	return liste


## Fait le geste `k` (PLONGER, BORD, SE_LEVER, SORTIR_EAU, GLISSER, CHAISE, DESCENDRE, DESCENDRE_ECHELLE,
## MONTER_ECHELLE). Faux si rien n'a commencé.
func agir(k: int) -> bool:
	if joueuse == null or not is_instance_valid(joueuse):
		return false
	match k:
		PLONGER:
			return plonger()
		BORD:
			return s_asseoir_au_bord()
		SE_LEVER:
			terminer()
			return true
		SORTIR_EAU:
			return sortir_de_l_eau()
		GLISSER:
			return glisser()
		CHAISE:
			return monter_sur_la_chaise()
		DESCENDRE:
			terminer()
			return true
		DESCENDRE_ECHELLE:
			return descendre_l_echelle()
		MONTER_ECHELLE:
			return monter_l_echelle()
	return false


## Elle veut bouger (joystick, « Sauter ») : assise au bord, elle se relève ; assise sur la chaise du
## maître-nageur, elle en descend ; le plongeon, la glissade et les échelles vont jusqu'au bout.
func terminer() -> void:
	if geste == "bord":
		_finir_bord()
	elif geste == "chaise" and phase == "assise":
		_phase("se_retourne")


## Arrête tout de suite (monde figé, sortie de la piscine) : debout, libre.
func arreter() -> void:
	match geste:
		"bord":
			_finir_bord()
		"plongeon", "sortie":
			_liberer(_arrivee if geste == "sortie" else to_local(joueuse.global_position))
		"toboggan":
			_relever()
			_liberer(fin_toboggan() if phase in ["glisse", "fin"] else acces_toboggan())
		"chaise":
			_relever()
			_liberer(acces_chaise())
		"echelle_bas":
			_relever()
			_liberer(point_eau(_echelle))
		"echelle_haut":
			_relever()
			_liberer(point_plage(_echelle))
	geste = ""
	phase = ""


func _occuper() -> void:
	joueuse.occupee = true
	joueuse.velocity = Vector3.ZERO
	if not joueuse.veut_bouger.is_connected(terminer):
		joueuse.veut_bouger.connect(terminer)


func _personnage() -> PersonnageQuaternius:
	var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
	return modele.personnage if modele else null


func _modele() -> Node3D:
	return joueuse.get_node_or_null("Modele") as Node3D


## Libère la joueuse en `l` (repère de la piscine) : modèle remis, physique reprise.
func _liberer(l: Vector3) -> void:
	var modele := _modele()
	if modele:
		modele.transform = Transform3D.IDENTITY
	joueuse.global_position = to_global(l)
	joueuse.velocity = Vector3.ZERO
	joueuse.reset_physics_interpolation()
	joueuse.occupee = false
	joueuse.allure_menee = false
	if joueuse.veut_bouger.is_connected(terminer):
		joueuse.veut_bouger.disconnect(terminer)


# --- Plonger ---

## « Plonger » : elle va au pied du plongeoir (ou d'où elle est sur la planche), monte, marche jusqu'au bout,
## prend son élan et plonge la tête la première ; un grand « plouf », puis elle remonte en nageant.
func plonger() -> bool:
	if geste != "" or joueuse.etat_eau != "" or (enfants and enfants.plongeoir_occupe_par_un_enfant()):
		return false
	var l := to_local(joueuse.global_position)
	var z: float = PLONGEOIR["z"]
	var haut: float = PLONGEOIR["haut"]
	_chemin.clear()
	if not sur_le_plongeoir(l):
		_chemin.append(pied_plongeoir())
		_chemin.append(Vector3(PLONGEOIR["base"] + 0.2, haut, z))
	_chemin.append(Vector3(PLONGEOIR["bout"] + 0.25, haut, z))
	_depart = Vector3(l.x, maxf(l.y, 0.0), l.z)
	geste = "plongeon"
	phase = "marche"
	temps_phase = 0.0
	_occuper()
	joueuse.allure_menee = true
	plongeons += 1
	_son("bouton")
	return true


## Le point du chemin du plongeon à `s` m du départ, et la direction (repère de la piscine).
func _point_chemin(s: float) -> Array:
	var a := _depart
	for b in _chemin:
		var longueur := a.distance_to(b)
		if s <= longueur and longueur > 0.001:
			return [a.lerp(b, s / longueur), (b - a).normalized(), false]
		s -= longueur
		a = b
	return [a, Vector3(-1, 0, 0), true]


func _physics_process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s (appelé par _physics_process, ou par les tests).
func avancer(delta: float) -> void:
	_temps += delta
	match geste:
		"plongeon":
			_avancer_plongeon(delta)
		"bord":
			_avancer_bord(delta)
		"sortie":
			_avancer_sortie(delta)
		"toboggan":
			_avancer_toboggan(delta)
		"chaise":
			_avancer_chaise(delta)
		"echelle_bas", "echelle_haut":
			_avancer_echelle(delta)
	if _bulle and _temps_bulle > 0.0:
		_temps_bulle -= delta
		_bulle.visible = _temps_bulle > 0.0


func _avancer_plongeon(delta: float) -> void:
	temps_phase += delta
	var personnage := _personnage()
	var bout := Vector3(PLONGEOIR["bout"] + 0.25, PLONGEOIR["haut"], PLONGEOIR["z"])
	var entree := Vector3(PLONGEOIR["bout"] - PLONGEON["portee"], NIVEAU, PLONGEOIR["z"])
	match phase:
		"marche":
			var r := _point_chemin(temps_phase * PLONGEON["vitesse_marche"])
			var dir: Vector3 = r[1]
			_poser(r[0], atan2(dir.x, dir.z), Transform3D.IDENTITY)
			if personnage:
				personnage.definir_vitesse(0.0 if r[2] else PLONGEON["vitesse_marche"])
			if r[2]:
				phase = "elan"
				temps_phase = 0.0
				if personnage:
					personnage.definir_vitesse(0.0)
		"elan":
			# Deux petits rebonds sur la planche, puis elle s'élance.
			var u := clampf(temps_phase / PLONGEON["elan"], 0.0, 1.0)
			var rebond := absf(sin(u * TAU)) * 0.06
			_poser(bout + Vector3(0, rebond, 0), -PI * 0.5, Transform3D.IDENTITY)
			if temps_phase >= PLONGEON["elan"]:
				phase = "vol"
				temps_phase = 0.0
				if personnage:
					personnage.sauter()
		"vol":
			# Un arc : elle monte de PLONGEON.saut au-dessus de la planche et pique vers l'eau ; le corps
			# tourne autour des hanches jusqu'à la tête en bas.
			var u := clampf(temps_phase / PLONGEON["vol"], 0.0, 1.0)
			var p := bout.lerp(entree, u)
			p.y = lerpf(bout.y, entree.y, u) + 4.0 * PLONGEON["saut"] * u * (1.0 - u)
			var bascule := lerpf(0.0, 2.7, smoothstep(0.05, 0.95, u))
			_poser(p, -PI * 0.5, _rotation_hanches(bascule))
			if u >= 1.0:
				phase = "sous_eau"
				temps_phase = 0.0
				joueuse.plouf.emit(1.0, to_global(Vector3(entree.x, NIVEAU, entree.z)))
				if personnage:
					personnage.nager(true)
		"sous_eau":
			# Elle file sous l'eau, se redresse doucement ; puis elle remonte seule (elle flotte).
			var u := clampf(temps_phase / PLONGEON["sous_eau"], 0.0, 1.0)
			var p := entree + Vector3(-0.7 * u, -PLONGEON["profondeur"] * sin(u * PI * 0.5), 0)
			_poser(p, -PI * 0.5, _rotation_hanches(lerpf(2.7, 1.6, u)))
			if u >= 1.0:
				_liberer(p)
				geste = ""
				phase = ""
				plongeon_fini.emit()


## Pose la joueuse : son corps en `l` (repère de la piscine), tourné de `lacet`, son modèle en `t` (repère du corps).
func _poser(l: Vector3, lacet: float, t: Transform3D) -> void:
	joueuse.global_position = to_global(l)
	joueuse.rotation = Vector3(0, lacet, 0)
	var modele := _modele()
	if modele:
		modele.transform = t


## Le modèle tourné de `angle` vers l'avant autour de ses hanches.
static func _rotation_hanches(angle: float) -> Transform3D:
	var pivot := Vector3(0, 0.42, 0)
	return Transform3D(Basis.IDENTITY, pivot) * Transform3D(Basis(Vector3.RIGHT, angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)


# --- S'asseoir au bord ---

## « S'asseoir au bord » : assise sur la margelle, face à l'eau, les pieds dans l'eau qui battent doucement.
func s_asseoir_au_bord() -> bool:
	if geste != "" or joueuse.etat_eau != "":
		return false
	var b := bord_proche(to_local(joueuse.global_position))
	if b.is_empty() or not _bord_permis(b):
		return false
	_bord = b
	geste = "bord"
	_occuper()
	assises += 1
	var personnage := _personnage()
	if personnage:
		personnage.jouer_action("assise")
	_avancer_bord(0.0)
	_son("bouton")
	return true


func _avancer_bord(_delta: float) -> void:
	var n: Vector3 = _bord["vers_eau"]
	var point: Vector3 = _bord["point"]
	var personnage := _personnage()
	var dessous := personnage.epaisseur_dessous() if personnage else 0.0
	# Le corps reste sur la plage ; le modèle s'avance au bord, les fesses sur la margelle.
	var corps := point - n * RECUL_BORD
	var lacet := atan2(n.x, n.z)
	_poser(corps + Vector3(0, 0.02, 0), lacet, Transform3D(Basis.IDENTITY, Vector3(0, -0.02 - FESSES + dessous, RECUL_BORD + 0.03)))
	if personnage:
		AireDeJeux._regler_pose(personnage, 0.25 + 0.2 * sin(_temps * 4.0), 0.0, 0.0, 0.15, 0.0)


func _finir_bord() -> void:
	var personnage := _personnage()
	if personnage:
		personnage.finir_action()
		AireDeJeux._regler_pose(personnage, 0.0, 0.0, 0.0, 0.0, 0.0)
	var n: Vector3 = _bord["vers_eau"]
	var point: Vector3 = _bord["point"]
	geste = ""
	_liberer(point - n * (RECUL_BORD + 0.15) + Vector3(0, 0.03, 0))


# --- Sortir de l'eau ---

## « Sortir de l'eau » : près d'un bord, elle se hisse sur la margelle (un arc doux de 0,7 s).
func sortir_de_l_eau() -> bool:
	if geste != "" or joueuse.etat_eau == "":
		return false
	var l := to_local(joueuse.global_position)
	var b := bord_proche(l)
	if b.is_empty():
		return false
	_depart = l
	_arrivee = (b["point"] as Vector3) - (b["vers_eau"] as Vector3) * 0.45 + Vector3(0, 0.03, 0)
	geste = "sortie"
	temps_phase = 0.0
	_occuper()
	_son("plouf")
	return true


func _avancer_sortie(delta: float) -> void:
	temps_phase += delta
	var u := clampf(temps_phase / 0.7, 0.0, 1.0)
	var p := _depart.lerp(_arrivee, smoothstep(0.0, 1.0, u))
	p.y += sin(u * PI) * 0.35
	var vers := _arrivee - _depart
	_poser(p, atan2(vers.x, vers.z), Transform3D.IDENTITY)
	if u >= 1.0:
		geste = ""
		_liberer(_arrivee)



# --- Outils des gestes (retours iPad) ---

func _phase(n: String) -> void:
	phase = n
	temps_phase = 0.0


## Commence le geste `g` depuis là où elle est : elle est occupée, menée (elle marche), à la phase « va ».
func _commencer(g: String) -> void:
	var l := to_local(joueuse.global_position)
	_depart = l
	_lacet_depart = joueuse.rotation.y
	geste = g
	_phase("va")
	_occuper()
	joueuse.allure_menee = true
	_son("bouton")


## Elle marche (ou nage) de _depart à `cible` à `vitesse` m/s, tournée vers où elle va ; vrai à l'arrivée.
func _marcher_vers(cible: Vector3, vitesse := 0.9) -> bool:
	var d := _v2(_depart).distance_to(_v2(cible))
	var u := clampf(temps_phase / maxf(d / vitesse, 0.15), 0.0, 1.0)
	var lacet := _lacet_depart if d < 0.05 else atan2(cible.x - _depart.x, cible.z - _depart.z)
	_poser(_depart.lerp(cible, u), lerp_angle(_lacet_depart, lacet, minf(temps_phase / 0.2, 1.0)), Transform3D.IDENTITY)
	var personnage := _personnage()
	if personnage:
		personnage.definir_vitesse(vitesse if u < 1.0 and d >= 0.05 else 0.0)
	return u >= 1.0


## Pose son modèle en `t` (repère de la piscine) ; son corps en `corps`, tourné de `lacet`.
func _poser_modele(t: Transform3D, corps: Vector3, lacet: float) -> void:
	joueuse.global_position = to_global(corps)
	joueuse.rotation = Vector3(0, lacet, 0)
	var modele := _modele()
	if modele:
		modele.transform = joueuse.global_transform.affine_inverse() * global_transform * t


## Fin d'une pose assise : l'animation et PoseAssise reviennent à rien.
func _relever() -> void:
	var personnage := _personnage()
	if personnage:
		personnage.finir_action()
		personnage.definir_vitesse(0.0)
		AireDeJeux._regler_pose(personnage, 0.0, 0.0, 0.0, 0.0, 0.0)


## Une petite bulle au-dessus d'elle (`l`, repère de la piscine) pendant 2,5 s.
func _dire(texte: String, l: Vector3) -> void:
	if _bulle == null:
		_bulle = Label3D.new()
		_bulle.name = "Bulle"
		_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bulle.font_size = 44
		_bulle.pixel_size = 0.0045
		_bulle.modulate = Color(0.36, 0.22, 0.36)
		_bulle.outline_modulate = Color(1.0, 0.98, 0.95)
		_bulle.outline_size = 22
		_bulle.no_depth_test = true
		_bulle.render_priority = 2
		add_child(_bulle)
	_bulle.text = texte
	_bulle.position = l
	_bulle.visible = true
	_temps_bulle = 2.5


# --- Le petit toboggan de la pataugeoire (retours iPad) ---

## Où elle se tient pour monter au toboggan : au pied de son échelle, au nord de la tour.
func acces_toboggan() -> Vector3:
	var pied: Vector2 = TOBOGGAN["pied"]
	return Vector3(pied.x, 0.0, pied.y - 1.05)


## Où elle se relève au bout de la glissière : dans l'eau de la pataugeoire, debout sur le fond.
func fin_toboggan() -> Vector3:
	var x := _profil[_profil.size() - 1].x + 0.3
	var z: float = TOBOGGAN["pied"].y
	return Vector3(x, hauteur_sol(Vector2(x, z)), z)


## Longueur (m) de la glissière, le long de son fond.
func longueur_glissiere() -> float:
	return _longueurs[_longueurs.size() - 1] if not _longueurs.is_empty() else 0.0


## Le point du fond de la glissière à `l` m du haut, et la pente (direction unitaire vers le bas).
func point_glissiere(l: float) -> Array:
	l = clampf(l, 0.0, longueur_glissiere())
	for k in range(1, _profil.size()):
		if l <= _longueurs[k] or k == _profil.size() - 1:
			var u := clampf((l - _longueurs[k - 1]) / maxf(_longueurs[k] - _longueurs[k - 1], 0.0001), 0.0, 1.0)
			return [_profil[k - 1].lerp(_profil[k], u), (_profil[k] - _profil[k - 1]).normalized()]
	return [_profil[_profil.size() - 1], Vector3(1, 0, 0)]


## « Glisser » : elle va au pied de la petite échelle, monte, s'assoit en haut, glisse (plus vite dans la
## pente, freinée au bout plat) et tombe dans la pataugeoire avec un petit plouf ; elle s'y relève debout.
func glisser() -> bool:
	if geste != "" or joueuse.etat_eau != "" or _v2(to_local(joueuse.global_position)).distance_to(_v2(acces_toboggan())) > PORTEE_PRES:
		return false
	_commencer("toboggan")
	return true


## Où est posé son modèle assise à `l` m le long de la glissière (le corps suit la pente, comme à l'aire
## de jeux) ; `dessous` : l'épaisseur sous ses fesses (habits).
func _transformation_glissade(l: float, dessous: float) -> Transform3D:
	var r := point_glissiere(l)
	var fond: Vector3 = r[0]
	var pente: Vector3 = r[1]
	var penche := atan2(-pente.y, Vector2(pente.x, pente.z).length())
	var base := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, penche)
	return Transform3D(base, fond + base * Vector3(0, -AireDeJeux.FESSES + dessous + 0.005, AireDeJeux.AVANCE_ASSISE - 0.04))


## Les jambes tendues le long de la glissière, comme à l'aire de jeux (AireDeJeux._jambes_sur_glissiere) :
## les cuisses se lèvent là où la glissière remonte devant elle (la corde des hanches aux talons).
func _jambes_sur_glissiere(p: PersonnageQuaternius, l: float) -> void:
	if p == null or p.pose_assise == null:
		return
	var r := point_glissiere(l)
	var a: Vector3 = r[0]
	var pente: Vector3 = r[1]
	var b: Vector3 = point_glissiere(l + AireDeJeux.LONGUEUR_JAMBES)[0]
	var penche := atan2(-pente.y, Vector2(pente.x, pente.z).length())
	var corde := atan2(-(b.y - a.y), Vector2(b.x - a.x, b.z - a.z).length())
	p.pose_assise.mollets = AireDeJeux.JAMBES_TENDUES
	p.pose_assise.pieds_suivent = true
	p.pose_assise.cuisses = maxf(penche - corde, 0.0) + AireDeJeux.LEVER_JAMBES


func _poser_glissade(l: float, dessous: float) -> void:
	_poser_modele(_transformation_glissade(l, dessous), _transformation_glissade(l, 0.0).origin, PI * 0.5)


func _avancer_toboggan(delta: float) -> void:
	temps_phase += delta
	var personnage := _personnage()
	var dessous := personnage.epaisseur_dessous() if personnage else 0.0
	var pied: Vector2 = TOBOGGAN["pied"]
	var haut: float = TOBOGGAN["haut"]
	match phase:
		"va":
			if _marcher_vers(acces_toboggan()):
				_phase("monte")
		"monte":
			# Face à l'échelle (vers le sud), elle grimpe jusqu'à la plateforme, puis se tourne vers la glissière.
			var u := clampf(temps_phase / DUREES["monte_toboggan"], 0.0, 1.0)
			var a := acces_toboggan()
			var p := a.lerp(Vector3(pied.x, 0.0, pied.y - 0.05), smoothstep(0.0, 1.0, u))
			p.y = haut * smoothstep(0.15, 0.85, u)
			_poser(p, lerp_angle(0.0, PI * 0.5, smoothstep(0.75, 1.0, u)), Transform3D.IDENTITY)
			if personnage:
				personnage.definir_vitesse(0.6 if u < 0.8 else 0.0)
			if u >= 1.0:
				_phase("assis_haut")
				if personnage:
					personnage.jouer_action("assise")
					AireDeJeux._regler_pose(personnage, 1.35, 0.0, 0.0, 0.25, 0.0)
					_jambes_sur_glissiere(personnage, 0.0)
		"assis_haut":
			_poser_glissade(0.0, dessous)
			if temps_phase >= 0.35:
				_phase("glisse")
				_s = 0.0
				_vitesse = 0.35
				_son("saut")
		"glisse":
			var r := point_glissiere(_s)
			var pente: Vector3 = r[1]
			# La vitesse monte avec la pente, le frottement la retient ; le bout plat la freine.
			var v := _vitesse + (9.8 * maxf(-pente.y, 0.0) - 1.1 - 2.2 * _vitesse * (1.0 if pente.y > -0.05 else 0.25)) * delta
			_vitesse = clampf(v, 0.45, 2.6)
			_s += _vitesse * delta
			if personnage and personnage.pose_assise:
				var penche := atan2(-pente.y, Vector2(pente.x, pente.z).length())
				personnage.pose_assise.pencher = penche * 0.85 + 0.15 * clampf(_vitesse / 2.5, 0.0, 1.0)
				personnage.pose_assise.ecarter = 0.25 + 0.35 * clampf(_vitesse / 2.5, 0.0, 1.0)
				_jambes_sur_glissiere(personnage, _s)
			_poser_glissade(_s, dessous)
			if _s >= longueur_glissiere() - 0.03:
				_phase("fin")
				_relever()
				glissades += 1
				var bout := _profil[_profil.size() - 1]
				joueuse.plouf.emit(0.7, to_global(Vector3(bout.x, PATAUGEOIRE["niveau"], bout.z)))
		"fin":
			# Elle se relève dans l'eau, au bout de la glissière (0,4 s).
			var bout := _transformation_glissade(longueur_glissiere(), dessous)
			var arrivee := fin_toboggan()
			var u := smoothstep(0.0, 1.0, minf(temps_phase / 0.4, 1.0))
			var t := Transform3D(Basis(Vector3.UP, PI * 0.5), bout.origin.lerp(arrivee, u))
			_poser_modele(t, t.origin, PI * 0.5)
			if u >= 1.0:
				geste = ""
				phase = ""
				_liberer(arrivee)


# --- La chaise du maître-nageur (retours iPad) ---

## Où elle se tient pour monter sur la chaise : devant son échelle, au sud, face à elle.
func acces_chaise() -> Vector3:
	var c: Vector2 = CHAISE_MN["pied"]
	return Vector3(c.x, 0.0, c.y + 0.7)


## Debout sur le dernier barreau (repère de la piscine).
func _sur_le_barreau() -> Vector3:
	var c: Vector2 = CHAISE_MN["pied"]
	return Vector3(c.x, 1.0, c.y + CHAISE_MN["profondeur"] * 0.5 + 0.2)


## Où est posé son modèle assise sur la chaise, tournée vers le bassin : les fesses sur le siège, les
## genoux au bord, les mollets qui pendent devant l'échelle.
func transformation_chaise(dessous: float) -> Transform3D:
	var c: Vector2 = CHAISE_MN["pied"]
	return Transform3D(Basis.IDENTITY, Vector3(c.x, float(CHAISE_MN["siege"]) - FESSES + dessous, c.y + CHAISE_MN["profondeur"] * 0.5 + 0.03))


## « S'asseoir » (sur la chaise du maître-nageur) : elle va devant l'échelle, grimpe, se retourne et
## s'assoit tout en haut, face au bassin (« Je surveille ! »). « Descendre » (ou le joystick) l'en fait
## descendre.
func monter_sur_la_chaise() -> bool:
	if geste != "" or joueuse.etat_eau != "" or _v2(to_local(joueuse.global_position)).distance_to(_v2(acces_chaise())) > PORTEE_PRES:
		return false
	_commencer("chaise")
	chaises += 1
	return true


## Entre debout sur le barreau (u = 0, face à la chaise) et assise (u = 1, face au bassin).
func _poser_installation(u: float, dessous: float) -> void:
	var assise := transformation_chaise(dessous)
	var debout := _sur_le_barreau()
	var lacet := PI * (1.0 - u)
	var t := Transform3D(Basis(Vector3.UP, lacet), debout.lerp(assise.origin, u))
	var corps := debout.lerp(transformation_chaise(0.0).origin, u)
	_poser_modele(t, corps, lacet)


func _avancer_chaise(delta: float) -> void:
	temps_phase += delta
	var personnage := _personnage()
	var dessous := personnage.epaisseur_dessous() if personnage else 0.0
	match phase:
		"va":
			if _marcher_vers(acces_chaise()):
				_phase("monte")
		"monte", "descend":
			# Face à la chaise (vers le nord), elle monte (ou descend) l'échelle, barreau après barreau.
			var u := clampf(temps_phase / DUREES["monte_chaise"], 0.0, 1.0)
			var v := u if phase == "monte" else 1.0 - u
			var p := acces_chaise().lerp(_sur_le_barreau(), smoothstep(0.0, 0.3, v))
			p.y = _sur_le_barreau().y * smoothstep(0.1, 1.0, v)
			var lacet := lerp_angle(_lacet_depart, PI, minf(temps_phase / 0.25, 1.0)) if phase == "monte" else PI
			_poser(p, lacet, Transform3D.IDENTITY)
			if personnage:
				personnage.definir_vitesse(0.55 if u < 1.0 else 0.0)
			if u >= 1.0:
				if phase == "monte":
					_phase("s_installe")
					if personnage:
						personnage.jouer_action("assise")
						AireDeJeux._regler_pose(personnage, 0.15, 0.0, 0.0, 0.0, 0.0)
				else:
					geste = ""
					phase = ""
					_liberer(acces_chaise())
		"s_installe":
			var u := smoothstep(0.0, 1.0, minf(temps_phase / DUREES["tourne_chaise"], 1.0))
			_poser_installation(u, dessous)
			if temps_phase >= DUREES["tourne_chaise"]:
				_phase("assise")
				var c: Vector2 = CHAISE_MN["pied"]
				_dire("Je surveille !", Vector3(c.x, float(CHAISE_MN["siege"]) + 0.95, c.y))
		"assise":
			_poser_installation(1.0, dessous)
			if personnage:
				# Les jambes qui pendent se balancent doucement.
				AireDeJeux._regler_pose(personnage, 0.15 + 0.12 * sin(_temps * 2.2), 0.0, 0.0, 0.0, 0.0)
		"se_retourne":
			if temps_phase <= delta + 0.0001:
				_relever()
			var u := smoothstep(0.0, 1.0, minf(temps_phase / DUREES["tourne_chaise"], 1.0))
			_poser_installation(1.0 - u, dessous)
			if temps_phase >= DUREES["tourne_chaise"]:
				_phase("descend")


# --- Les échelles du grand bain (retours iPad) ---

## Le point de la plage devant l'échelle `k` (d'où l'on descend, où l'on arrive en montant).
func point_plage(k: int) -> Vector3:
	var e: Array = ECHELLES[k]
	return Vector3(e[0], 0.0, float(e[1]) + float(e[2]) * 0.5)


## Le point de l'eau au pied de l'échelle `k`, à la hauteur où l'on nage.
func point_eau(k: int) -> Vector3:
	var e: Array = ECHELLES[k]
	return Vector3(e[0], NIVEAU - Joueuse.IMMERSION_NAGE, float(e[1]) - float(e[2]) * 0.3)


## L'échelle à portée de `l` (repère de la piscine) : depuis la plage, ou `dans_l_eau` ; -1 s'il n'y en a
## pas (ni si un enfant y passe).
func echelle_proche(l: Vector3, dans_l_eau: bool) -> int:
	var meilleure := -1
	var d_min := INF
	for k in ECHELLES.size():
		var d := _v2(l).distance_to(_v2(point_eau(k) if dans_l_eau else point_plage(k)))
		if d < PORTEE_ECHELLE + (0.25 if dans_l_eau else 0.0) and d < d_min and not _enfant_a_l_echelle(k):
			meilleure = k
			d_min = d
	return meilleure


func _enfant_a_l_echelle(k: int) -> bool:
	if enfants == null:
		return false
	for enfant: Enfant in enfants.enfants:
		var q := _v2(to_local(enfant.global_position))
		if q.distance_to(_v2(point_eau(k))) < 0.8 or q.distance_to(_v2(point_plage(k))) < 0.8:
			return true
	return false


## « Descendre l'échelle » : de la plage, elle va devant l'échelle, se retourne face au mur, descend les
## barreaux et se met à nager (elle se tourne vers le bassin).
func descendre_l_echelle() -> bool:
	if geste != "" or joueuse.etat_eau != "":
		return false
	var k := echelle_proche(to_local(joueuse.global_position), false)
	if k < 0:
		return false
	_echelle = k
	_commencer("echelle_bas")
	_depart.y = 0.0
	echelles_descendues += 1
	return true


## « Monter l'échelle » : dans l'eau, elle nage jusqu'à l'échelle, l'attrape, grimpe face au mur et
## arrive debout sur la plage.
func monter_l_echelle() -> bool:
	if geste != "" or joueuse.etat_eau == "" or joueuse.zone_eau != bassin:
		return false
	var k := echelle_proche(to_local(joueuse.global_position), true)
	if k < 0:
		return false
	_echelle = k
	_commencer("echelle_haut")
	echelles_montees += 1
	return true


func _avancer_echelle(delta: float) -> void:
	temps_phase += delta
	var personnage := _personnage()
	var e: Array = ECHELLES[_echelle]
	var cote: float = e[2]
	var vers_plage := atan2(0.0, cote)  # face au mur, comme on descend une échelle
	var bord := Vector3(e[0], 0.0, float(e[1]) + cote * 0.2)
	var contre := Vector3(e[0], 0.0, float(e[1]) - cote * 0.3)  # contre les barreaux, dans l'eau
	match phase:
		"va":
			if geste == "echelle_bas":
				if _marcher_vers(point_plage(_echelle)):
					_depart = to_local(joueuse.global_position)
					_lacet_depart = joueuse.rotation.y
					_phase("recule")
			else:
				var cible := Vector3(contre.x, _depart.y, contre.z)
				if _marcher_vers(cible, 0.7):
					_depart = to_local(joueuse.global_position)
					_lacet_depart = joueuse.rotation.y
					_phase("monte")
					if personnage:
						personnage.nager(false)
		"recule":
			# Elle se retourne face au mur et recule jusqu'au bord, entre les rampes.
			var u := smoothstep(0.0, 1.0, minf(temps_phase / 0.5, 1.0))
			_poser(_depart.lerp(bord, u), lerp_angle(_lacet_depart, vers_plage, u), Transform3D.IDENTITY)
			if personnage:
				personnage.definir_vitesse(0.3 if u < 1.0 else 0.0)
			if temps_phase >= 0.5:
				_phase("descend")
		"descend":
			# Par-dessus le bord, puis barreau après barreau jusque dans l'eau ; à la fin, elle se tourne
			# vers le bassin et se met à nager.
			var u := clampf(temps_phase / DUREES["descend_echelle"], 0.0, 1.0)
			var p := bord.lerp(contre, smoothstep(0.0, 0.35, u))
			p.y = PIEDS_ECHELLE * smoothstep(0.1, 1.0, u) + 0.04 * sin(smoothstep(0.0, 0.3, u) * PI)
			_poser(p, vers_plage + PI * smoothstep(0.8, 1.0, u), Transform3D.IDENTITY)
			if personnage:
				personnage.definir_vitesse(0.5 if u < 0.8 else 0.0)
			if u >= 1.0:
				geste = ""
				phase = ""
				joueuse.plouf.emit(0.5, to_global(Vector3(p.x, NIVEAU, p.z)))
				_liberer(p)
		"monte":
			# Face au mur, elle grimpe hors de l'eau, puis passe la margelle et arrive sur la plage.
			var u := clampf(temps_phase / DUREES["monte_echelle"], 0.0, 1.0)
			var p := contre.lerp(point_plage(_echelle), smoothstep(0.6, 1.0, u))
			p.y = lerpf(_depart.y, 0.02, smoothstep(0.0, 0.65, u)) + 0.08 * sin(smoothstep(0.6, 1.0, u) * PI)
			_poser(p, lerp_angle(_lacet_depart, vers_plage, minf(temps_phase / 0.3, 1.0)), Transform3D.IDENTITY)
			if personnage:
				personnage.definir_vitesse(0.5 if u < 0.9 else 0.0)
			if u >= 1.0:
				geste = ""
				phase = ""
				_liberer(point_plage(_echelle) + Vector3(0, 0.02, 0))

func _son(n: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(n)
