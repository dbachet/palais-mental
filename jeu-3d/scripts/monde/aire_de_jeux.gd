class_name AireDeJeux
extends Node3D
## L'aire de jeux du village (lot 9 de la feuille de route 2, demande de l'enfant : « enfants (balançoire,
## toboggan) »), au sud-est, au bout d'un chemin qui part de la place. Tout est fait par code dans le
## style doux du village (aucun modèle de balançoire ni de toboggan dans les packs) :
## - un sol souple pastel (un rectangle aux coins ronds, une marelle peinte), sans herbe ni fleurs ;
## - un portique avec deux balançoires (« Se balancer ») ;
## - un toboggan avec son échelle, sa plateforme et son petit toit (« Glisser ») ;
## - un tape-cul (« Faire du tape-cul » : un enfant vient s'asseoir en face) ;
## - un bac à sable avec un château et un seau (décor).
## Les pièces fixes vont dans les objets de la ville (Village : un seul maillage, zéro appel de plus) ; ce
## qui bouge (les deux balançoires, la planche du tape-cul) fait deux appels de dessin.
##
## Les « postes » (balançoires, toboggan, tape-cul) servent à la joueuse et aux enfants (EnfantsVillage) :
## un poste n'a qu'un occupant à la fois (« joueuse » ou un Enfant), jamais deux. Assise, la fille est
## posée par code : Sitting_Idle avec PoseAssise (mollets, mains aux chaînes, buste penché), son modèle
## suit le siège (le corps de la joueuse reste au sol sous la balançoire : la caméra ne se balance pas).
## - Balançoire : l'élan monte doucement (pendule, période d'environ 2,4 s) ; les jambes se tendent vers
##   l'avant et se replient en arrière. Le gros bouton (« Descendre »), le joystick ou « Sauter » : l'élan
##   retombe en une seconde, puis elle descend devant la balançoire.
## - Toboggan : elle monte l'échelle barreau par barreau, s'assied en haut, glisse le long de la courbe (les
##   jambes tendues, le corps suit la pente, la vitesse monte puis le bout plat la freine) et se relève au
##   pied du toboggan (signal `glissade_finie` : les enfants applaudissent).
## - Tape-cul : elle s'assied à un bout ; un enfant libre vient s'asseoir à l'autre (EnfantsVillage) et la
##   planche monte et descend. Seule, la planche penche de son côté.
## Pendant ce temps la joueuse est « occupée » (Joueuse.occupee) comme assise sur un banc (ActionsMaison).

signal glissade_finie(qui: Node3D)
## Un poste devient libre (les enfants peuvent le prendre).
signal poste_libre(k: int)
## Un enfant a fini son tour sur le poste `k`.
signal tour_fini(enfant: Node3D, k: int)

## Hauteur des fesses au-dessus des pieds, assise (ActionsMaison.ASSISE), et recul des fesses derrière
## l'origine du modèle : l'origine est posée devant le centre du siège.
const FESSES := 0.178
const AVANCE_ASSISE := 0.11
## Portique : hauteur de la barre, dessus du siège au repos, écart des balançoires, des chaînes.
const BARRE := 1.9
const SIEGE := 0.45
const ECART_BALANCOIRES := 0.78
const DEMI_CHAINES := 0.19
## Élan (radians) de la joueuse et des enfants ; montée et descente de l'élan (rad/s).
const ELAN_JOUEUSE := 0.55
const ELAN_ENFANT := 0.42
const MONTEE_ELAN := 0.16
const DESCENTE_ELAN := 0.6
## Toboggan : hauteur de la plateforme, début et fin de la pente (x, depuis la plateforme vers l'ouest),
## hauteur du bas, longueur du bout plat.
const PLATEFORME := 1.15
const LONGUEUR_PENTE := 2.7
const BAS_TOBOGGAN := 0.22
const BOUT_PLAT := 0.65
const LARGEUR_TOBOGGAN := 0.5
## Monter (retour iPad) : marcher jusqu'au pied de l'échelle, grimper, traverser la plateforme (s).
const APPROCHE := 0.45
const DUREE_MONTEE := 1.3
const TRAVERSEE := 0.4
## Glissade (retour iPad) : les mollets dans le prolongement des cuisses (radians, PoseAssise.mollets),
## la longueur des jambes tendues (m, des hanches aux talons) et les cuisses un peu levées (radians).
const JAMBES_TENDUES := 1.57
const LONGUEUR_JAMBES := 0.42
const LEVER_JAMBES := 0.05
## Tape-cul : hauteur de l'axe, demi-longueur de la planche, place des sièges, angle maximal.
const AXE_TAPE_CUL := 0.36
const DEMI_PLANCHE := 1.3
const PLACE_TAPE_CUL := 1.08
const ANGLE_TAPE_CUL := 0.22
## Portée (m, à plat) du gros bouton autour d'un poste.
const PORTEE := 1.4
const TEXTES := {"balancoire": "Se balancer", "toboggan": "Glisser", "tape_cul": "Faire du tape-cul", "descendre": "Descendre"}
const COULEURS := {
	"sol": Color(0.97, 0.7, 0.66), "bord": Color(0.99, 0.9, 0.84), "rond": Color(0.8, 0.74, 1.0),
	"marelle": Color(1.0, 0.98, 0.95), "portique": Color(0.78, 0.7, 1.0), "barre": Color(1.0, 0.66, 0.78),
	"chaine": Color(0.9, 0.9, 0.95), "siege": Color(0.55, 0.82, 0.95), "tour": Color(1.0, 0.96, 0.88),
	"plancher": Color(0.72, 0.88, 0.7), "toit": Color(1.0, 0.6, 0.62), "glissiere": Color(1.0, 0.88, 0.5),
	"echelle": Color(0.66, 0.84, 1.0), "planche": Color(0.62, 0.86, 0.72), "poignee": Color(1.0, 0.7, 0.55),
	"bois": Color(0.96, 0.82, 0.62), "sable": Color(0.98, 0.9, 0.7), "seau": Color(1.0, 0.55, 0.6),
}

## Le rectangle du sol souple (x, z).
var zone := Rect2()
var centre := Vector2.ZERO
## Les postes : [{ id, type, texte, occupant (Node3D ou null), … }] (voir _construire_*).
var postes: Array[Dictionary] = []
## Ce que les enfants évitent en se promenant (format de Village.obstacles), sans collision : la place
## où les balançoires se balancent.
var zones_interdites: Array[Dictionary] = []
## Les pièces qui se cachent derrière (cache-cache des enfants) : format de Village.abris.
var abris: Array[Dictionary] = []
var joueuse: Joueuse
## Le poste de la joueuse (-1 : aucun) et le siège (tape-cul).
var poste_joueuse := -1
## Nombre de glissades et de tours de balançoire de la joueuse (tests).
var glissades := 0
var balancements := 0

var _balancoires: MultiMeshInstance3D
var _planche: MeshInstance3D
var _profil: PackedVector3Array = PackedVector3Array()
var _longueurs: PackedFloat32Array = PackedFloat32Array()
var _temps := 0.0


# ---------------------------------------------------------------------------------------
# Construction (appelée par Village pendant son assemblage)
# ---------------------------------------------------------------------------------------

## Construit l'aire dans le village `v` (section [aire_de_jeux] de village.cfg).
func construire(v: Village, cfg: ConfigFile) -> void:
	name = "AireDeJeux"
	centre = cfg.get_value("aire_de_jeux", "centre", Vector2(19.8, 19.8))
	var taille: Vector2 = cfg.get_value("aire_de_jeux", "taille", Vector2(9.6, 8.8))
	zone = Rect2(centre - taille * 0.5, taille)
	_construire_sol(v)
	_construire_portique(v, centre + cfg.get_value("aire_de_jeux", "portique", Vector2(1.0, -2.5)))
	_construire_toboggan(v, centre + cfg.get_value("aire_de_jeux", "toboggan", Vector2(3.5, 1.4)))
	_construire_tape_cul(v, centre + cfg.get_value("aire_de_jeux", "tape_cul", Vector2(-2.8, 2.9)))
	_construire_bac_a_sable(v, centre + cfg.get_value("aire_de_jeux", "bac_a_sable", Vector2(-2.9, -0.6)))
	_construire_panneau(v, cfg.get_value("aire_de_jeux", "panneau", centre + Vector2(-4.9, -4.2)))


## Vrai si `p` (x, z) est sur le sol souple (le village n'y met ni herbe ni fleurs).
func sur_le_sol(p: Vector2, marge := 0.0) -> bool:
	return zone.grow(marge).has_point(p)


func _construire_sol(v: Village) -> void:
	var y := 0.02
	_rectangle_rond(v._sol, zone.grow(0.18), 0.9, y - 0.004, COULEURS["bord"])
	_rectangle_rond(v._sol, zone, 0.75, y, COULEURS["sol"])
	# Des ronds pastel éparpillés, et une marelle peinte près de l'entrée.
	var ronds := [[Vector2(0.2, 0.4), 0.35, COULEURS["rond"]], [Vector2(1.6, -0.6), 0.28, Color(0.75, 0.92, 0.82)],
			[Vector2(-0.8, 3.3), 0.3, Color(1.0, 0.95, 0.68)], [Vector2(3.9, -3.5), 0.26, COULEURS["rond"]],
			[Vector2(-4.0, 1.7), 0.3, Color(0.75, 0.92, 0.82)]]
	for r: Array in ronds:
		v._disque(v._sol, centre + (r[0] as Vector2), r[1], y + 0.003, r[2], 18)
	var depart := Vector2(zone.position.x + 1.3, zone.position.y + 2.0)
	var cases := [[0, 0], [0, 1], [-0.5, 2], [0.5, 2], [0, 3], [-0.5, 4], [0.5, 4], [0, 5]]
	for c: Array in cases:
		var p := depart + Vector2(float(c[0]) * 0.92, float(c[1]) * 0.5)
		_carre(v._sol, p, Vector2(0.42, 0.22), y + 0.004, COULEURS["marelle"])
	v._disque(v._sol, depart + Vector2(0, 6 * 0.5 + 0.05), 0.32, y + 0.004, COULEURS["marelle"], 16)


## Un portique, deux balançoires qui regardent vers +z (le sud, le milieu de l'aire).
func _construire_portique(v: Village, p: Vector2) -> void:
	var cylindre := func(a: Vector3, b: Vector3, rayon: float, couleur: Color) -> void:
		_tube(v._decor_ville, a, b, rayon, couleur)
	var demi := ECART_BALANCOIRES + 0.75
	for s: float in [-1.0, 1.0]:
		var x := p.x + s * demi
		var haut := Vector3(x, BARRE, p.y)
		for c: float in [-1.0, 1.0]:
			cylindre.call(haut, Vector3(x + s * 0.12, 0.0, p.y + c * 0.72), 0.055, COULEURS["portique"])
		cylindre.call(Vector3(x + s * 0.06, 0.62, p.y - 0.36), Vector3(x + s * 0.06, 0.62, p.y + 0.36), 0.035, COULEURS["portique"])
		var boule := SphereMesh.new()
		boule.radius = 0.09
		boule.height = 0.18
		boule.radial_segments = 12
		boule.rings = 6
		v._decor_ville.ajouter_forme(boule, Transform3D(Basis(), haut + Vector3(s * 0.08, 0, 0)), COULEURS["barre"])
		# Chaque bout du portique : une boîte de collision fine (on ne passe pas à travers le A).
		v._boite(Vector2(x + s * 0.06, p.y), Vector2(0.1, 0.78), 0.0, BARRE)
	cylindre.call(Vector3(p.x - demi - 0.05, BARRE, p.y), Vector3(p.x + demi + 0.05, BARRE, p.y), 0.065, COULEURS["barre"])
	var longueur := BARRE - SIEGE + 0.03
	# Le maillage d'une balançoire (repère : l'origine au point d'attache, la balançoire pend vers -y).
	var a := Assembleur.new()
	for s: float in [-1.0, 1.0]:
		_tube(a, Vector3(s * DEMI_CHAINES, 0.0, 0.0), Vector3(s * DEMI_CHAINES, -longueur + 0.02, 0.0), 0.014, COULEURS["chaine"])
		var anneau := BoxMesh.new()
		anneau.size = Vector3(0.05, 0.05, 0.05)
		a.ajouter_forme(anneau, Transform3D(Basis(), Vector3(s * DEMI_CHAINES, -0.02, 0)), COULEURS["barre"])
	var siege := BoxMesh.new()
	siege.size = Vector3(DEMI_CHAINES * 2.0 + 0.1, 0.05, 0.3)
	a.ajouter_forme(siege, Transform3D(Basis(), Vector3(0, -longueur - 0.005, 0)), COULEURS["siege"])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = a.construire()
	mm.instance_count = 2
	_balancoires = MultiMeshInstance3D.new()
	_balancoires.name = "Balancoires"
	_balancoires.multimesh = mm
	# Posées à chaque pas de physique, sans interpolation (la MultiMesh ne l'accepte qu'en physique).
	_balancoires.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_balancoires)
	for k in 2:
		var x := p.x + (-1.0 if k == 0 else 1.0) * ECART_BALANCOIRES * 0.5
		var pivot := Vector3(x, BARRE, p.y)
		postes.append({"id": "balancoire:%d" % k, "type": "balancoire", "texte": TEXTES["balancoire"], "occupant": null,
				"pivot": pivot, "longueur": longueur, "avant": Vector3(0, 0, 1),
				"acces": Vector3(x, 0.0, p.y + 1.45), "sol": Vector3(x, 0.0, p.y),
				"angle": 0.0, "elan": 0.0, "elan_voulu": 0.0, "phase": 0.0, "etat": "", "temps": 0.0, "duree": 0.0})
	# Les enfants ne se promènent pas là où les balançoires passent.
	zones_interdites.append({"type": "boite", "centre": p, "demi": Vector2(ECART_BALANCOIRES * 0.5 + 0.45, 1.0), "angle": 0.0})
	abris.append({"centre": Vector2(p.x - demi, p.y), "rayon": 0.35, "type": "portique"})
	abris.append({"centre": Vector2(p.x + demi, p.y), "rayon": 0.35, "type": "portique"})
	_poser_balancoires()


## Le toboggan : la tour (plateforme, poteaux, petit toit, garde-corps) à l'est, l'échelle derrière (est),
## la glissière qui descend vers l'ouest en courbe douce, puis un bout plat.
func _construire_toboggan(v: Village, p: Vector2) -> void:
	var d := v._decor_ville
	var demi := 0.42
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_tube(d, Vector3(p.x + cx * demi, 0, p.y + cz * demi), Vector3(p.x + cx * demi, PLATEFORME + 0.62, p.y + cz * demi), 0.045,
					COULEURS["tour"])
	var plancher := BoxMesh.new()
	plancher.size = Vector3(demi * 2.0 + 0.08, 0.07, demi * 2.0 + 0.08)
	d.ajouter_forme(plancher, Transform3D(Basis(), Vector3(p.x, PLATEFORME - 0.035, p.y)), COULEURS["plancher"])
	# Garde-corps au nord et au sud, et le petit toit pointu.
	for cz: float in [-1.0, 1.0]:
		for h: float in [0.25, 0.5]:
			_tube(d, Vector3(p.x - demi, PLATEFORME + h, p.y + cz * demi), Vector3(p.x + demi, PLATEFORME + h, p.y + cz * demi), 0.025,
					COULEURS["echelle"])
	var toit := CylinderMesh.new()
	toit.top_radius = 0.0
	toit.bottom_radius = demi * 1.62
	toit.height = 0.5
	toit.radial_segments = 4
	toit.rings = 1
	d.ajouter_forme(toit, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(p.x, PLATEFORME + 0.62 + 0.25, p.y)), COULEURS["toit"])
	# L'échelle (est) : deux montants penchés, cinq barreaux.
	var bas_echelle := p.x + demi + 0.62
	for cz: float in [-1.0, 1.0]:
		_tube(d, Vector3(bas_echelle, 0, p.y + cz * 0.22), Vector3(p.x + demi, PLATEFORME + 0.1, p.y + cz * 0.22), 0.035, COULEURS["echelle"])
	for k in 5:
		var u := (k + 1) / 6.0
		var x := lerpf(bas_echelle, p.x + demi, u)
		_tube(d, Vector3(x, u * (PLATEFORME + 0.1), p.y - 0.22), Vector3(x, u * (PLATEFORME + 0.1), p.y + 0.22), 0.025, COULEURS["tour"])
	# La glissière : une suite de petits tronçons (fond et deux rebords) le long du profil.
	var debut := p.x - demi
	_profil.clear()
	var n := 18
	for k in n + 1:
		var s := LONGUEUR_PENTE * k / n
		var t := s / LONGUEUR_PENTE
		var y := BAS_TOBOGGAN + (PLATEFORME - BAS_TOBOGGAN) * (1.0 - t * t * (3.0 - 2.0 * t))
		_profil.append(Vector3(debut - s, y, p.y))
	_profil.append(Vector3(debut - LONGUEUR_PENTE - BOUT_PLAT, BAS_TOBOGGAN, p.y))
	_longueurs.clear()
	var total := 0.0
	_longueurs.append(0.0)
	for k in range(1, _profil.size()):
		total += _profil[k].distance_to(_profil[k - 1])
		_longueurs.append(total)
	for k in range(1, _profil.size()):
		var a := _profil[k - 1]
		var b := _profil[k]
		var milieu := (a + b) * 0.5
		var dir := (b - a).normalized()
		var base := _base_troncon(dir)
		var fond := BoxMesh.new()
		fond.size = Vector3(a.distance_to(b) + 0.03, 0.05, LARGEUR_TOBOGGAN)
		d.ajouter_forme(fond, Transform3D(base, milieu - base.y * 0.025), COULEURS["glissiere"])
		for cz: float in [-1.0, 1.0]:
			var rebord := BoxMesh.new()
			rebord.size = Vector3(a.distance_to(b) + 0.03, 0.14, 0.05)
			d.ajouter_forme(rebord, Transform3D(base, milieu + base.y * 0.045 + Vector3(0, 0, cz * (LARGEUR_TOBOGGAN * 0.5 + 0.02))),
					COULEURS["glissiere"].darkened(0.08))
	# Des pieds sous la glissière.
	for s: float in [1.2, 2.2]:
		var q := _point_profil(s)
		_tube(d, Vector3(q.x, 0, q.z), Vector3(q.x, q.y - 0.04, q.z), 0.04, COULEURS["tour"])
	var fin := _profil[_profil.size() - 1]
	for cz: float in [-1.0, 1.0]:
		_tube(d, Vector3(fin.x + 0.12, 0, p.y + cz * 0.18), Vector3(fin.x + 0.12, BAS_TOBOGGAN - 0.04, p.y + cz * 0.18), 0.035, COULEURS["tour"])
	# Collisions : la tour, l'échelle, la glissière (trois boîtes de la hauteur du profil).
	v._boite(p, Vector2(demi + 0.06, demi + 0.06), 0.0, PLATEFORME + 0.7)
	v._boite(Vector2((bas_echelle + p.x + demi) * 0.5, p.y), Vector2((bas_echelle - p.x - demi) * 0.5, 0.28), 0.0, 0.5)
	var morceaux := [[0.0, 1.0], [1.0, 2.0], [2.0, LONGUEUR_PENTE + BOUT_PLAT]]
	for m: Array in morceaux:
		var x0 := debut - float(m[0])
		var x1 := debut - float(m[1])
		var h := _point_profil(float(m[0])).y + 0.12
		v._boite(Vector2((x0 + x1) * 0.5, p.y), Vector2(absf(x1 - x0) * 0.5, LARGEUR_TOBOGGAN * 0.5 + 0.05), 0.0, h)
	postes.append({"id": "toboggan", "type": "toboggan", "texte": TEXTES["toboggan"], "occupant": null,
			"tour": Vector3(p.x, PLATEFORME, p.y), "acces": Vector3(bas_echelle + 0.55, 0.0, p.y),
			"haut": Vector3(p.x + 0.05, PLATEFORME, p.y), "sortie": Vector3(fin.x - 0.55, 0.0, p.y),
			"echelle_bas": Vector3(bas_echelle + 0.16, 0.0, p.y), "echelle_haut": Vector3(p.x + demi + 0.1, PLATEFORME, p.y),
			"etat": "", "temps": 0.0, "s": 0.0, "vitesse": 0.0, "depart": Vector3.ZERO})
	abris.append({"centre": p, "rayon": demi + 0.1, "type": "toboggan"})


static func _base_troncon(dir: Vector3) -> Basis:
	var x := dir
	var z := Vector3(0, 0, 1)
	var y := z.cross(x).normalized()
	return Basis(x, y, z)


## Le tape-cul (planche le long de x) : un socle fixe, la planche et ses deux sièges à poignée bougent.
func _construire_tape_cul(v: Village, p: Vector2) -> void:
	var socle := CylinderMesh.new()
	socle.top_radius = 0.1
	socle.bottom_radius = 0.2
	socle.height = AXE_TAPE_CUL
	socle.radial_segments = 10
	socle.rings = 1
	v._decor_ville.ajouter_forme(socle, Transform3D(Basis(), Vector3(p.x, AXE_TAPE_CUL * 0.5, p.y)), COULEURS["portique"])
	_tube(v._decor_ville, Vector3(p.x, AXE_TAPE_CUL, p.y - 0.16), Vector3(p.x, AXE_TAPE_CUL, p.y + 0.16), 0.05, COULEURS["barre"])
	var a := Assembleur.new()
	var planche := BoxMesh.new()
	planche.size = Vector3(DEMI_PLANCHE * 2.0, 0.06, 0.24)
	a.ajouter_forme(planche, Transform3D(Basis(), Vector3(0, 0.04, 0)), COULEURS["planche"])
	for s: float in [-1.0, 1.0]:
		var siege := BoxMesh.new()
		siege.size = Vector3(0.34, 0.04, 0.3)
		a.ajouter_forme(siege, Transform3D(Basis(), Vector3(s * PLACE_TAPE_CUL, 0.09, 0)), COULEURS["siege"])
		_tube(a, Vector3(s * (PLACE_TAPE_CUL - 0.3), 0.07, 0), Vector3(s * (PLACE_TAPE_CUL - 0.3), 0.36, 0), 0.025, COULEURS["poignee"])
		_tube(a, Vector3(s * (PLACE_TAPE_CUL - 0.3), 0.36, -0.13), Vector3(s * (PLACE_TAPE_CUL - 0.3), 0.36, 0.13), 0.025, COULEURS["poignee"])
	_planche = a.instance("PlancheTapeCul")
	_planche.position = Vector3(p.x, AXE_TAPE_CUL, p.y)
	add_child(_planche)
	v._boite(p, Vector2(DEMI_PLANCHE + 0.05, 0.2), 0.0, 0.5)
	postes.append({"id": "tape_cul", "type": "tape_cul", "texte": TEXTES["tape_cul"], "occupant": null, "occupant2": null,
			"axe": Vector3(p.x, AXE_TAPE_CUL, p.y),
			"acces": Vector3(p.x - PLACE_TAPE_CUL, 0.0, p.y - 0.7), "acces2": Vector3(p.x + PLACE_TAPE_CUL, 0.0, p.y - 0.7),
			"angle": 0.0, "phase": 0.0, "etat": ""})


## Le bac à sable : un cadre de bois, le sable, un petit château et un seau (décor, sans collision).
func _construire_bac_a_sable(v: Village, p: Vector2) -> void:
	var d := v._decor_ville
	var demi := 1.0
	for s: float in [-1.0, 1.0]:
		var b := BoxMesh.new()
		b.size = Vector3(demi * 2.0 + 0.16, 0.09, 0.14)
		d.ajouter_forme(b, Transform3D(Basis(), Vector3(p.x, 0.045, p.y + s * demi)), COULEURS["bois"])
		var c := BoxMesh.new()
		c.size = Vector3(0.14, 0.09, demi * 2.0)
		d.ajouter_forme(c, Transform3D(Basis(), Vector3(p.x + s * demi, 0.045, p.y)), COULEURS["bois"])
	var sable := BoxMesh.new()
	sable.size = Vector3(demi * 2.0, 0.05, demi * 2.0)
	d.ajouter_forme(sable, Transform3D(Basis(), Vector3(p.x, 0.025, p.y)), COULEURS["sable"])
	# Le château : trois tours et un toit pointu, et un seau renversé à côté.
	for t: Array in [[Vector2(0.2, 0.15), 0.12, 0.2], [Vector2(0.42, 0.1), 0.08, 0.14], [Vector2(0.28, 0.36), 0.08, 0.13]]:
		var tour := CylinderMesh.new()
		tour.top_radius = float(t[1]) * 0.85
		tour.bottom_radius = float(t[1])
		tour.height = float(t[2])
		tour.radial_segments = 10
		tour.rings = 1
		var q := p + (t[0] as Vector2)
		d.ajouter_forme(tour, Transform3D(Basis(), Vector3(q.x, 0.05 + float(t[2]) * 0.5, q.y)), COULEURS["sable"].darkened(0.06))
	var pointe := CylinderMesh.new()
	pointe.top_radius = 0.0
	pointe.bottom_radius = 0.1
	pointe.height = 0.12
	pointe.radial_segments = 10
	pointe.rings = 1
	d.ajouter_forme(pointe, Transform3D(Basis(), Vector3(p.x + 0.2, 0.31, p.y + 0.15)), COULEURS["seau"])
	var seau := CylinderMesh.new()
	seau.top_radius = 0.07
	seau.bottom_radius = 0.09
	seau.height = 0.13
	seau.radial_segments = 10
	seau.rings = 1
	d.ajouter_forme(seau, Transform3D(Basis(), Vector3(p.x - 0.4, 0.115, p.y - 0.3)), COULEURS["seau"])
	var pelle := BoxMesh.new()
	pelle.size = Vector3(0.22, 0.02, 0.06)
	d.ajouter_forme(pelle, Transform3D(Basis(Vector3.UP, 0.6), Vector3(p.x - 0.15, 0.06, p.y - 0.45)), COULEURS["echelle"])


## Un petit panneau « Aire de jeux » à l'entrée.
func _construire_panneau(v: Village, p: Vector2) -> void:
	_tube(v._decor_ville, Vector3(p.x, 0, p.y), Vector3(p.x, 1.2, p.y), 0.04, COULEURS["bois"])
	var planche := BoxMesh.new()
	planche.size = Vector3(0.95, 0.34, 0.05)
	var base := Basis(Vector3.UP, deg_to_rad(-120.0))  # tourné vers le chemin qui arrive de la place
	v._decor_ville.ajouter_forme(planche, Transform3D(base, Vector3(p.x, 1.15, p.y)), COULEURS["bord"])
	var texte := Label3D.new()
	texte.name = "Panneau"
	texte.text = "Aire de jeux"
	texte.font_size = 40
	texte.pixel_size = 0.0045
	texte.modulate = Color(0.45, 0.3, 0.45)
	texte.outline_size = 0
	texte.transform = Transform3D(base, Vector3(p.x, 1.15, p.y) + base.z * 0.03)
	texte.visibility_range_end = 25.0
	texte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(texte)
	v._cylindre(p, 0.08, 1.2)


# --- Petites formes ---

static func _tube(a: Assembleur, de: Vector3, vers: Vector3, rayon: float, couleur: Color) -> void:
	var longueur := de.distance_to(vers)
	if longueur < 0.001:
		return
	var c := CylinderMesh.new()
	c.top_radius = rayon
	c.bottom_radius = rayon
	c.height = longueur
	c.radial_segments = 8
	c.rings = 1
	var y := (vers - de) / longueur
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	a.ajouter_forme(c, Transform3D(Basis(x, y, z), (de + vers) * 0.5), couleur)


static func _carre(a: Assembleur, p: Vector2, demi: Vector2, y: float, couleur: Color) -> void:
	a.ajouter_quad(Vector3(p.x - demi.x, y, p.y - demi.y), Vector3(p.x + demi.x, y, p.y - demi.y),
			Vector3(p.x + demi.x, y, p.y + demi.y), Vector3(p.x - demi.x, y, p.y + demi.y), couleur)


## Un rectangle aux coins ronds (vu d'en haut), en triangles depuis le centre.
static func _rectangle_rond(a: Assembleur, r: Rect2, rayon: float, y: float, couleur: Color) -> void:
	var points: Array[Vector2] = []
	var coins := [[r.end - Vector2(rayon, rayon), 0.0], [Vector2(r.position.x + rayon, r.end.y - rayon), PI * 0.5],
			[r.position + Vector2(rayon, rayon), PI], [Vector2(r.end.x - rayon, r.position.y + rayon), PI * 1.5]]
	for c: Array in coins:
		for k in 7:
			var angle: float = float(c[1]) + PI * 0.5 * k / 6.0
			points.append((c[0] as Vector2) + Vector2(cos(angle), sin(angle)) * rayon)
	var m := r.get_center()
	var milieu := Vector3(m.x, y, m.y)
	for k in points.size():
		var p0 := points[k]
		var p1 := points[(k + 1) % points.size()]
		a.ajouter_quad(milieu, Vector3(p1.x, y, p1.y), Vector3(p0.x, y, p0.y), Vector3(p0.x, y, p0.y), couleur)


# ---------------------------------------------------------------------------------------
# Le toboggan : le profil de la glissière
# ---------------------------------------------------------------------------------------

## Longueur totale de la glissière (m, le long du fond).
func longueur_glissiere() -> float:
	return _longueurs[_longueurs.size() - 1] if not _longueurs.is_empty() else 0.0


## Le point du fond de la glissière à `s` m du haut (mesuré en x pour s < LONGUEUR_PENTE + BOUT_PLAT).
func _point_profil(s: float) -> Vector3:
	var d := 0.0
	for k in range(1, _profil.size()):
		var dx := absf(_profil[k].x - _profil[k - 1].x)
		if s <= d + dx or k == _profil.size() - 1:
			return _profil[k - 1].lerp(_profil[k], clampf((s - d) / maxf(dx, 0.0001), 0.0, 1.0))
		d += dx
	return _profil[_profil.size() - 1]


## Le point du fond et la pente (direction unitaire vers le bas) à `l` m le long du fond.
func point_glissiere(l: float) -> Array:
	l = clampf(l, 0.0, longueur_glissiere())
	for k in range(1, _profil.size()):
		if l <= _longueurs[k] or k == _profil.size() - 1:
			var a := _profil[k - 1]
			var b := _profil[k]
			var u := clampf((l - _longueurs[k - 1]) / maxf(_longueurs[k] - _longueurs[k - 1], 0.0001), 0.0, 1.0)
			return [a.lerp(b, u), (b - a).normalized()]
	return [_profil[_profil.size() - 1], Vector3(-1, 0, 0)]


# ---------------------------------------------------------------------------------------
# Les postes : qui, où, quoi
# ---------------------------------------------------------------------------------------

func indice(id: String) -> int:
	for k in postes.size():
		if postes[k]["id"] == id:
			return k
	return -1


## Vrai si le poste `k` est libre (le tape-cul : son premier siège).
func libre(k: int) -> bool:
	return k >= 0 and k < postes.size() and postes[k]["occupant"] == null


## Vrai si `qui` est sur un poste (ou en train d'y monter).
func occupe_par(qui: Node3D) -> int:
	for k in postes.size():
		if postes[k]["occupant"] == qui or postes[k].get("occupant2") == qui:
			return k
	return -1


## Où l'on se tient pour prendre le poste `k` (au sol).
func acces(k: int, second := false) -> Vector3:
	return postes[k]["acces2"] if second else postes[k]["acces"]


func en_cours() -> bool:
	return poste_joueuse >= 0


## Ce que le gros bouton propose depuis `p` (monde) : { indice, distance, texte } ; « Descendre »
## (indice -1) quand elle est sur une balançoire ou le tape-cul ; rien pendant la glissade.
func cible_proche(p: Vector3) -> Dictionary:
	if poste_joueuse >= 0:
		var poste := postes[poste_joueuse]
		if poste["type"] == "toboggan" or poste["etat"] in ["monte", "descend"]:
			return {}
		return {"indice": -1, "distance": 0.0, "texte": TEXTES["descendre"]}
	var q := Vector2(p.x, p.z)
	var meilleur := {}
	for k in postes.size():
		if not libre(k):
			continue
		var d := _distance_poste(k, q)
		if d < PORTEE and (meilleur.is_empty() or d < float(meilleur["distance"])):
			meilleur = {"indice": k, "distance": d, "texte": postes[k]["texte"]}
	return meilleur


func _distance_poste(k: int, q: Vector2) -> float:
	var poste := postes[k]
	match poste["type"]:
		"balancoire":
			var s: Vector3 = poste["sol"]
			var a: Vector3 = poste["acces"]
			return minf(q.distance_to(Vector2(s.x, s.z)), q.distance_to(Vector2(a.x, a.z)))
		"toboggan":
			var a: Vector3 = poste["acces"]
			var t: Vector3 = poste["tour"]
			return minf(q.distance_to(Vector2(a.x, a.z)), q.distance_to(Vector2(t.x, t.z)) - 0.4)
		_:
			var c: Vector3 = poste["axe"]
			return minf(q.distance_to(Vector2(c.x - PLACE_TAPE_CUL, c.z)), q.distance_to(Vector2(c.x + PLACE_TAPE_CUL, c.z)))


## Les postes qu'on peut toucher à l'écran : [{ type: « aire », indice, position (monde) }].
func cibles() -> Array:
	var r: Array = []
	if poste_joueuse >= 0:
		return r
	for k in postes.size():
		if not libre(k):
			continue
		var poste := postes[k]
		var p: Vector3
		match poste["type"]:
			"balancoire":
				p = poste["pivot"] - Vector3(0, poste["longueur"], 0)
			"toboggan":
				p = poste["tour"]
			_:
				p = poste["axe"]
		r.append({"type": "aire", "indice": k, "position": to_global(p)})
	return r


## La joueuse prend le poste `k` (-1 : elle descend). Faux si rien n'a commencé.
func utiliser(k: int) -> bool:
	if k < 0:
		terminer()
		return true
	if poste_joueuse >= 0 or not libre(k) or joueuse == null or not is_instance_valid(joueuse):
		return false
	poste_joueuse = k
	joueuse.occupee = true
	joueuse.velocity = Vector3.ZERO
	if not joueuse.veut_bouger.is_connected(terminer):
		joueuse.veut_bouger.connect(terminer)
	monter(k, joueuse)
	return true


## Elle veut descendre (gros bouton, joystick, « Sauter ») : la balançoire ralentit puis elle descend ;
## du tape-cul, elle descend tout de suite ; la glissade, elle, va jusqu'au bout.
func terminer() -> void:
	if poste_joueuse < 0:
		return
	descendre(poste_joueuse, joueuse)


## Arrête tout de suite (monde figé, entrée dans une maison, nuit pour les enfants) : la joueuse est
## debout devant le poste, libre.
func arreter() -> void:
	if poste_joueuse < 0:
		return
	var k := poste_joueuse
	_liberer(k, joueuse)


# ---------------------------------------------------------------------------------------
# Monter, descendre (joueuse et enfants)
# ---------------------------------------------------------------------------------------

## `qui` (la joueuse ou un Enfant) monte sur le poste `k` (au tape-cul : le premier siège, ou le second
## avec `second`). Faux si la place est prise.
func monter(k: int, qui: Node3D, second := false) -> bool:
	var poste := postes[k]
	if second:
		if poste["type"] != "tape_cul" or poste["occupant2"] != null:
			return false
	elif poste["occupant"] != null:
		return false
	if second:
		poste["occupant2"] = qui
	else:
		poste["occupant"] = qui
	var personnage := _personnage(qui)
	match poste["type"]:
		"balancoire":
			poste["etat"] = "monte"
			poste["temps"] = 0.0
			poste["elan"] = 0.0
			poste["phase"] = 0.0
			poste["elan_voulu"] = ELAN_JOUEUSE if qui == joueuse else ELAN_ENFANT
			poste["depart"] = qui.global_position
			if personnage:
				personnage.jouer_action("assise")
				_regler_pose(personnage, 0.45, 0.5, 0.8, 0.5, 0.0)
			if qui == joueuse:
				balancements += 1
		"toboggan":
			poste["etat"] = "monte"
			poste["temps"] = 0.0
			poste["s"] = 0.0
			poste["vitesse"] = 0.0
			poste["depart"] = qui.global_position
			if qui == joueuse:
				joueuse.allure_menee = true
		"tape_cul":
			poste["etat"] = "assis" if poste["etat"] == "" else poste["etat"]
			if personnage:
				personnage.jouer_action("assise")
				_regler_pose(personnage, 0.85, 0.35, 0.9, 0.35, 0.0)
	_son("bouton")
	return true


## `qui` descend du poste `k` (doucement pour la balançoire).
func descendre(k: int, qui: Node3D) -> void:
	var poste := postes[k]
	match poste["type"]:
		"balancoire":
			if poste["etat"] in ["balance", "monte"]:
				poste["etat"] = "ralentit"
		"toboggan":
			pass  # la glissade va jusqu'au bout
		"tape_cul":
			_liberer(k, qui)


## Libère tout de suite `qui` du poste `k` : debout à l'accès du poste (ou au pied du toboggan).
func _liberer(k: int, qui: Node3D) -> void:
	var poste := postes[k]
	var second: bool = poste.get("occupant2") == qui
	var debout: Vector3 = poste["acces2"] if second else poste["acces"]
	if poste["type"] == "toboggan" and poste["etat"] in ["glisse", "assis_haut", "fin"]:
		debout = poste["sortie"]
	var regard := Vector3(0, 0, 1)
	if poste["type"] == "toboggan":
		regard = Vector3(-1, 0, 0)
	elif poste["type"] == "tape_cul":
		regard = Vector3(0, 0, 1)
	var personnage := _personnage(qui)
	if personnage:
		personnage.finir_action()
		_regler_pose(personnage, 0.0, 0.0, 0.0, 0.0, 0.0)
	if second:
		poste["occupant2"] = null
	else:
		poste["occupant"] = null
	if poste["occupant"] == null and poste.get("occupant2") == null:
		poste["etat"] = ""
		poste["elan"] = 0.0
		poste["angle"] = 0.0
	if is_instance_valid(qui):
		if qui == joueuse:
			var modele := joueuse.get_node_or_null("Modele") as Node3D
			if modele:
				modele.transform = Transform3D.IDENTITY
			joueuse.global_position = to_global(debout) + Vector3(0, 0.02, 0)
			joueuse.rotation = Vector3(0, atan2(regard.x, regard.z), 0)
			joueuse.velocity = Vector3.ZERO
			joueuse.reset_physics_interpolation()
			joueuse.occupee = false
			joueuse.allure_menee = false
			poste_joueuse = -1
		else:
			qui.global_transform = Transform3D(Basis(Vector3.UP, atan2(regard.x, regard.z)), to_global(debout))
			tour_fini.emit(qui, k)
	if poste["occupant"] == null:
		poste_libre.emit(k)


func _personnage(qui: Node3D) -> PersonnageQuaternius:
	if qui == null or not is_instance_valid(qui):
		return null
	if qui == joueuse:
		var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
		return modele.personnage if modele else null
	return qui.get("personnage") as PersonnageQuaternius


static func _regler_pose(p: PersonnageQuaternius, mollets: float, tenir: float, plier: float, ecarter: float, pencher: float) -> void:
	if p == null or p.pose_assise == null:
		return
	p.pose_assise.mollets = mollets
	p.pose_assise.tenir = tenir
	p.pose_assise.plier = plier
	p.pose_assise.ecarter = ecarter
	p.pose_assise.pencher = pencher
	p.pose_assise.cuisses = 0.0
	p.pose_assise.pieds_suivent = false


## Retour iPad (« bug jambes sur toboggan ») : assise à `l` m le long de la glissière, les jambes tendues
## devant elle (mollets dans le prolongement des cuisses, pointes des pieds vers le ciel) et posées le
## long du fond. Le corps suit la pente sous les hanches ; dans la courbe du bas, la glissière remonte
## devant elle : les cuisses se lèvent d'autant (la corde des hanches aux talons), sans jamais la traverser.
func _jambes_sur_glissiere(p: PersonnageQuaternius, l: float) -> void:
	if p == null or p.pose_assise == null:
		return
	var r := point_glissiere(l)
	var a: Vector3 = r[0]
	var pente: Vector3 = r[1]
	var b: Vector3 = point_glissiere(l + LONGUEUR_JAMBES)[0]
	var penche := atan2(-pente.y, Vector2(pente.x, pente.z).length())
	var corde := atan2(-(b.y - a.y), Vector2(b.x - a.x, b.z - a.z).length())
	p.pose_assise.mollets = JAMBES_TENDUES
	p.pose_assise.pieds_suivent = true
	p.pose_assise.cuisses = maxf(penche - corde, 0.0) + LEVER_JAMBES


## Pose `qui` : son modèle en `t` (monde : origine aux pieds, regard vers +z local). La joueuse garde son
## corps en `ancre` (monde), tourné de `lacet` ; seul son modèle suit le siège.
func _poser(qui: Node3D, t: Transform3D, ancre: Vector3, lacet: float) -> void:
	if not is_instance_valid(qui):
		return
	if qui == joueuse:
		joueuse.global_position = ancre
		joueuse.rotation = Vector3(0, lacet, 0)
		var modele := joueuse.get_node_or_null("Modele") as Node3D
		if modele:
			modele.transform = joueuse.global_transform.affine_inverse() * t
	else:
		qui.global_transform = t


## Au pas de la physique : la joueuse (un corps interpolé) et les balançoires bougent avec elle, sans à-coup.
func _physics_process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s : balançoires, toboggan, tape-cul (appelé par _physics_process, ou par les tests).
func avancer(delta: float) -> void:
	_temps += delta
	for k in postes.size():
		match postes[k]["type"]:
			"balancoire":
				_avancer_balancoire(k, delta)
			"toboggan":
				_avancer_toboggan(k, delta)
			"tape_cul":
				_avancer_tape_cul(k, delta)
	_poser_balancoires()


func _avancer_balancoire(k: int, delta: float) -> void:
	var poste := postes[k]
	var qui: Node3D = poste["occupant"]
	if qui == null or not is_instance_valid(qui):
		poste["elan"] = move_toward(float(poste["elan"]), 0.0, DESCENTE_ELAN * delta)
		poste["phase"] = float(poste["phase"]) + delta * _omega(poste)
		poste["angle"] = float(poste["elan"]) * sin(float(poste["phase"]))
		return
	poste["temps"] = float(poste["temps"]) + delta
	var pivot: Vector3 = poste["pivot"]
	var sol: Vector3 = poste["sol"]
	var lacet := 0.0
	match poste["etat"]:
		"monte":
			# Un petit pas vers la balançoire, puis assise (0,35 s).
			var u := smoothstep(0.0, 1.0, minf(float(poste["temps"]) / 0.5, 1.0))
			if float(poste["temps"]) >= 0.5:
				poste["etat"] = "balance"
			var t := _transformation_balancoire(poste, 0.0)
			var depart: Vector3 = poste["depart"]
			t.origin = depart.lerp(t.origin, u)
			_poser(qui, t, depart.lerp(to_global(sol), u), lacet)
			return
		"balance":
			poste["elan"] = move_toward(float(poste["elan"]), float(poste["elan_voulu"]), MONTEE_ELAN * delta)
		"ralentit":
			poste["elan"] = move_toward(float(poste["elan"]), 0.0, DESCENTE_ELAN * delta)
	poste["phase"] = float(poste["phase"]) + delta * _omega(poste)
	var s := sin(float(poste["phase"]))
	poste["angle"] = float(poste["elan"]) * s
	var force := float(poste["elan"]) / ELAN_JOUEUSE
	var personnage := _personnage(qui)
	if personnage and personnage.pose_assise:
		# Jambes tendues devant en avant (angle < 0 : vers +z), repliées en arrière ; buste qui suit.
		personnage.pose_assise.mollets = 0.45 + 0.55 * force * -s
		personnage.pose_assise.pencher = 0.18 * force * -s
	_poser(qui, _transformation_balancoire(poste, float(poste["angle"])), to_global(sol), lacet)
	if poste["etat"] == "ralentit" and float(poste["elan"]) < 0.05 and absf(float(poste["angle"])) < 0.05:
		_liberer(k, qui)


func _omega(poste: Dictionary) -> float:
	return sqrt(9.8 / float(poste["longueur"]))


## Où est posé le modèle de la fille assise sur la balançoire quand elle penche de `angle`.
func _transformation_balancoire(poste: Dictionary, angle: float) -> Transform3D:
	var pivot: Vector3 = poste["pivot"]
	var longueur: float = poste["longueur"]
	var qui: Node3D = poste["occupant"]
	var dessous := _personnage(qui).epaisseur_dessous() if _personnage(qui) else 0.0
	var local := Transform3D(Basis(), Vector3(0, -longueur + 0.02 - FESSES + dessous, AVANCE_ASSISE))
	return global_transform * Transform3D(Basis(Vector3.RIGHT, angle), pivot) * local


func _poser_balancoires() -> void:
	if _balancoires == null:
		return
	var n := 0
	for poste in postes:
		if poste["type"] == "balancoire":
			_balancoires.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.RIGHT, float(poste["angle"])), poste["pivot"]))
			n += 1


func _avancer_toboggan(k: int, delta: float) -> void:
	var poste := postes[k]
	var qui: Node3D = poste["occupant"]
	if qui == null or not is_instance_valid(qui):
		return
	poste["temps"] = float(poste["temps"]) + delta
	var personnage := _personnage(qui)
	var lacet := -PI * 0.5  # vers -x (l'ouest), le sens de la glissière
	var haut: Vector3 = poste["haut"]
	var dessous := personnage.epaisseur_dessous() if personnage else 0.0
	match poste["etat"]:
		"monte":
			# Retour iPad : elle marche jusqu'au pied de l'échelle, monte les barreaux tournée vers la tour (les
			# pieds sur l'échelle, les jambes qui bougent), traverse la plateforme, puis s'assied.
			var t := float(poste["temps"])
			var bas: Vector3 = to_global(poste["echelle_bas"])
			var sommet: Vector3 = to_global(poste["echelle_haut"])
			var plateforme: Vector3 = to_global(poste["haut"] + Vector3(0.12, 0, 0))
			var depart: Vector3 = poste["depart"]
			var p: Vector3
			var angle := lacet
			var allure := 0.0
			if t < APPROCHE:
				var u := minf(t / APPROCHE, 1.0)
				p = depart.lerp(bas, u)
				var vers := bas - depart
				if Vector2(vers.x, vers.z).length() > 0.05:
					angle = lerp_angle(atan2(vers.x, vers.z), lacet, smoothstep(0.5, 1.0, u))
				allure = Vector2(vers.x, vers.z).length() / APPROCHE
			elif t < APPROCHE + DUREE_MONTEE:
				p = bas.lerp(sommet, (t - APPROCHE) / DUREE_MONTEE)
				allure = 0.75
			else:
				var u := smoothstep(0.0, 1.0, minf((t - APPROCHE - DUREE_MONTEE) / TRAVERSEE, 1.0))
				p = sommet.lerp(plateforme, u)
				allure = 0.7
			if personnage:
				personnage.definir_vitesse(allure)
			_poser(qui, Transform3D(Basis(Vector3.UP, angle), p), p, angle)
			if t >= APPROCHE + DUREE_MONTEE + TRAVERSEE:
				poste["etat"] = "assis_haut"
				poste["temps"] = 0.0
				if qui == joueuse:
					joueuse.allure_menee = false
				if personnage:
					personnage.jouer_action("assise")
					_regler_pose(personnage, JAMBES_TENDUES, 0.0, 0.0, 0.25, 0.0)
					_jambes_sur_glissiere(personnage, 0.0)
		"assis_haut":
			_poser(qui, _transformation_glissade(0.0, lacet, dessous), _ancre_glissade(0.0), lacet)
			if float(poste["temps"]) >= 0.35:
				poste["etat"] = "glisse"
				poste["temps"] = 0.0
				poste["s"] = 0.0
				poste["vitesse"] = 0.35
				_son("saut")
		"glisse":
			var r := point_glissiere(float(poste["s"]))
			var pente: Vector3 = r[1]
			# La vitesse monte avec la pente, le frottement la retient ; le bout plat la freine.
			var v := float(poste["vitesse"]) + (9.8 * maxf(-pente.y, 0.0) - 1.1 - 2.2 * float(poste["vitesse"]) * (1.0 if pente.y > -0.05 else 0.25)) * delta
			poste["vitesse"] = clampf(v, 0.45, 3.2)
			poste["s"] = float(poste["s"]) + float(poste["vitesse"]) * delta
			if personnage and personnage.pose_assise:
				# Le corps suit la pente : le buste se penche en arrière d'autant (il reste presque droit),
				# et un peu plus quand ça va vite.
				var penche := atan2(-pente.y, Vector2(pente.x, pente.z).length())
				personnage.pose_assise.pencher = penche * 0.85 + 0.15 * clampf(float(poste["vitesse"]) / 2.5, 0.0, 1.0)
				personnage.pose_assise.ecarter = 0.25 + 0.35 * clampf(float(poste["vitesse"]) / 2.5, 0.0, 1.0)
				_jambes_sur_glissiere(personnage, float(poste["s"]))
			_poser(qui, _transformation_glissade(float(poste["s"]), lacet, dessous), _ancre_glissade(float(poste["s"])), lacet)
			if float(poste["s"]) >= longueur_glissiere() - 0.05:
				poste["etat"] = "fin"
				poste["temps"] = 0.0
				if personnage:
					personnage.finir_action()
					_regler_pose(personnage, 0.0, 0.0, 0.0, 0.0, 0.0)
				if qui == joueuse:
					glissades += 1
		"fin":
			# Elle se relève au pied du toboggan en 0,3 s.
			var bout := _transformation_glissade(longueur_glissiere(), lacet, dessous)
			var sortie: Vector3 = to_global(poste["sortie"])
			var u := smoothstep(0.0, 1.0, minf(float(poste["temps"]) / 0.3, 1.0))
			var t := Transform3D(Basis(Vector3.UP, lacet), bout.origin.lerp(sortie, u))
			_poser(qui, t, t.origin, lacet)
			if float(poste["temps"]) >= 0.3:
				var celui := qui
				_liberer(k, qui)
				glissade_finie.emit(celui)


## Où est posé le modèle de la fille assise à `l` m le long de la glissière (le corps suit la pente).
func _transformation_glissade(l: float, lacet: float, dessous: float) -> Transform3D:
	var r := point_glissiere(l)
	var fond: Vector3 = r[0]
	var pente: Vector3 = r[1]
	var penche := atan2(-pente.y, Vector2(pente.x, pente.z).length())
	var base := Basis(Vector3.UP, lacet) * Basis(Vector3.RIGHT, penche)
	return global_transform * Transform3D(base, fond + base * Vector3(0, -FESSES + dessous + 0.012, AVANCE_ASSISE - 0.04))


func _ancre_glissade(l: float) -> Vector3:
	return _transformation_glissade(l, -PI * 0.5, 0.0).origin


func _avancer_tape_cul(k: int, delta: float) -> void:
	var poste := postes[k]
	var a: Node3D = poste["occupant"]
	var b: Node3D = poste["occupant2"]
	var voulu := 0.0
	if a != null and b != null:
		poste["phase"] = float(poste["phase"]) + delta * TAU / 2.2
		voulu = ANGLE_TAPE_CUL * sin(float(poste["phase"]))
		poste["angle"] = move_toward(float(poste["angle"]), voulu, 1.2 * delta)
	elif a != null:
		poste["angle"] = move_toward(float(poste["angle"]), ANGLE_TAPE_CUL, 0.6 * delta)
	elif b != null:
		poste["angle"] = move_toward(float(poste["angle"]), -ANGLE_TAPE_CUL, 0.6 * delta)
	else:
		poste["angle"] = move_toward(float(poste["angle"]), 0.0, 0.6 * delta)
	var axe: Vector3 = poste["axe"]
	_planche.transform = Transform3D(Basis(Vector3.BACK, float(poste["angle"])), axe)
	for s in 2:
		var qui: Node3D = a if s == 0 else b
		if qui == null or not is_instance_valid(qui):
			continue
		_poser(qui, _transformation_tape_cul(poste, s), to_global(_sol_tape_cul(poste, s)), PI * 0.5 if s == 0 else -PI * 0.5)


func _sol_tape_cul(poste: Dictionary, s: int) -> Vector3:
	var axe: Vector3 = poste["axe"]
	return Vector3(axe.x + (-PLACE_TAPE_CUL if s == 0 else PLACE_TAPE_CUL), 0.0, axe.z)


## Le siège 0 est à l'ouest (-x, regard vers +x), le siège 1 à l'est (regard vers -x).
func _transformation_tape_cul(poste: Dictionary, s: int) -> Transform3D:
	var axe: Vector3 = poste["axe"]
	var qui: Node3D = poste["occupant"] if s == 0 else poste["occupant2"]
	var dessous := _personnage(qui).epaisseur_dessous() if _personnage(qui) else 0.0
	var cote := -1.0 if s == 0 else 1.0
	var lacet := PI * 0.5 if s == 0 else -PI * 0.5
	var planche := Transform3D(Basis(Vector3.BACK, float(poste["angle"])), axe)
	var local := Transform3D(Basis(Vector3.UP, lacet), Vector3(cote * PLACE_TAPE_CUL, 0.11, 0)) \
			* Transform3D(Basis(), Vector3(0, -FESSES + dessous, AVANCE_ASSISE - 0.02))
	return global_transform * planche * local


func _son(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)
