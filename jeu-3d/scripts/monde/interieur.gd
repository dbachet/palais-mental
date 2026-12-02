class_name Interieur
extends Node3D
## L'intérieur d'une maison, assemblé par code depuis donnees/maisons/maison_N.cfg (PLAN §3 et §4).
##
## Une pièce (6 × 6 m environ) : sol, murs, plafond, fenêtres et porte de sortie en formes
## simples ; meubles du Furniture Kit ; 12 cachettes (nom lisible, meuble qui la porte, position).
## Deuxième pièce (Ma maison, demande de l'enfant) : chaque section de `pieces` qui existe dans le
## fichier est construite. La première (« rez ») est centrée en (0, 0) et porte la sortie ; une
## autre pièce est posée à côté (clé `centre`) et reliée par un passage sans porte dans le mur commun
## (clé `ouverture`) : on passe en marchant, sans écran de chargement. Les maisons de révision n'ont
## qu'une pièce.
##
## Rendu « maison de poupée » : les murs sont des faces simples tournées vers l'intérieur.
## Vus de dehors, ils sont invisibles (faces arrière éliminées) : la caméra peut reculer
## derrière un mur sans jamais le traverser ni être cachée. C'est plus simple et plus robuste,
## dans une pièce de 6 × 6 m, qu'un bras à ressort qui écrase la caméra contre les murs.
## La porte et les fenêtres sont aussi des faces simples, pour la même raison.
##
## Le mur commun à deux pièces a une face dans chaque pièce (« MurCommunN », un maillage à part) :
## seule celle de la pièce où se trouve la joueuse est montrée (montrer_murs()), et aucune pendant
## qu'elle passe le seuil. La caméra qui la suit d'une pièce à l'autre ne voit donc jamais un mur
## entre elle et la joueuse (vue de dos, l'autre face est déjà éliminée).
##
## Budget (PLAN §7) : par pièce, la coque (sol, murs, plafond, porte, fenêtres) est un seul maillage,
## les meubles un deuxième (couleurs des sommets), le mur commun un troisième ; 1 OmniLight3D sans
## ombre par pièce et une ambiance ; pas de soleil.

const DOSSIER_MAISONS := "res://donnees/maisons/"
const DOSSIER_MEUBLES := "res://assets/kenney/furniture-kit/"
## Les cachettes ont un repère discret en mode debug (désactivé par défaut).
static var reperes_visibles := false

## Palette des meubles (par nom de matériau du Furniture Kit) ; « carpet » prend la couleur de la maison.
const PALETTE_MEUBLES := {
	"wood": Color(0.95, 0.8, 0.62),
	"woodDark": Color(0.8, 0.6, 0.46),
	"carpetWhite": Color(1.0, 0.98, 0.95),
	"metal": Color(0.88, 0.88, 0.94),
	"metalMedium": Color(0.72, 0.72, 0.8),
	"metalDark": Color(0.5, 0.5, 0.58),
	"metalLight": Color(0.96, 0.96, 1.0),
	"glass": Color(0.8, 0.92, 1.0),
	"lamp": Color(1.0, 0.97, 0.85),
	"plant": Color(0.5, 0.8, 0.5),
}

var numero := 0
var nom := ""
## Taille de la pièce : largeur (x), hauteur, profondeur (z). Centre du sol en (0, 0, 0).
var taille := Vector3(6.0, 2.8, 6.0)
## Où la joueuse apparaît en entrant, et sa rotation (radians).
var point_entree := Vector3(0, 0.05, 1.6)
var regard_entree := PI
## Pied de la porte de sortie (milieu du mur +Z).
var point_porte := Vector3.ZERO
## Les cachettes : {"nom": String, "meuble": String, "position": Vector3}.
var cachettes: Array[Dictionary] = []
## Les meubles posés : {"id", "modele", "boite": AABB (repère de la pièce), "collision": bool}.
var meubles: Array[Dictionary] = []
## Obstacles vus de dessus (même format que Village.obstacles).
var obstacles: Array[Dictionary] = []
## Position du miroir (maison 6), Vector3.INF s'il n'y en a pas.
var miroir := Vector3.INF
## Rotation du miroir (radians) : il regarde vers Basis(UP, angle_miroir).z.
var angle_miroir := 0.0
## La bonbonnière (demande de l'enfant, 2 déc. 2026) : {} s'il n'y en a pas, sinon { position (centre
## de sa base, repère de la pièce), boite (AABB du bocal), support (AABB du meuble qui la porte),
## devant (direction du devant du meuble) }. Clé « bonbonniere » de la section de la pièce.
var bonbonniere := {}
var porte: Area3D
## Les pièces prévues par le fichier (sections) ; celles qui existent sont construites (`salles`).
var pieces: PackedStringArray = []
## Les pièces construites : [{ section, nom, centre: Vector3 (centre du sol, repère de la maison),
## taille: Vector3, ouvertures: [{ mur, decalage, largeur, hauteur, autre (l'autre pièce) }] }].
## La première est celle de `taille`, de la porte de sortie, de l'entrée et des tableaux.
var salles: Array[Dictionary] = []
## Les passages entre deux pièces : [{ centre: Vector2 (x, z, au milieu du seuil), axe: Vector2 (le
## long du mur), normale: Vector2 (de la première pièce vers la seconde), largeur, hauteur,
## pieces: [a, b] }].
var ouvertures: Array[Dictionary] = []
## Les morceaux du mur commun de part et d'autre de chaque passage, vus de dessus (même format que
## `obstacles`, qui ne les contient pas : la grille de Décorer ne doit pas perdre une rangée de cases) ;
## pour la navigation (grille_navigation()).
var murs_interieurs: Array[Dictionary] = []
## Les fenêtres : [{"mur": String, "decalage": float}].
var fenetres: Array[Dictionary] = []
## Les places des tableaux (étape 4) : {"mur", "decalage", "hauteur", "position" (centre, sur le mur),
## "base" (repère du mur : x le long du mur, z vers l'intérieur de la pièce)}.
var emplacements_tableaux: Array[Dictionary] = []

var _cfg := ConfigFile.new()
var _collisions: StaticBody3D


static func chemin_config(n: int) -> String:
	return DOSSIER_MAISONS + "maison_%d.cfg" % n


## Construit l'intérieur de la maison `n`. Renvoie null (avec une erreur) si le fichier manque.
static func creer(n: int) -> Interieur:
	var interieur := Interieur.new()
	interieur.name = "Interieur%d" % n
	if not interieur.charger(n):
		interieur.free()
		return null
	return interieur


func charger(n: int) -> bool:
	numero = n
	var erreur := _cfg.load(chemin_config(n))
	if erreur != OK:
		push_error("Intérieur : impossible de lire %s (%s)" % [chemin_config(n), error_string(erreur)])
		return false
	nom = _cfg.get_value("maison", "nom", "Maison %d" % n)
	pieces = PackedStringArray(_cfg.get_value("maison", "pieces", ["rez"]))
	_collisions = StaticBody3D.new()
	_collisions.name = "Collisions"
	add_child(_collisions)
	for section in pieces:
		if salles.is_empty() or _cfg.has_section(section):
			salles.append(_lire_salle(section))
	_lire_ouvertures()
	for k in salles.size():
		_construire_piece(k)
	montrer_murs(point_entree)
	return true


func _lire_salle(section: String) -> Dictionary:
	var c: Vector2 = _cfg.get_value(section, "centre", Vector2.ZERO)
	return {"section": section, "nom": str(_cfg.get_value(section, "nom", "")), "centre": Vector3(c.x, 0.0, c.y),
			"taille": _cfg.get_value(section, "taille", taille), "ouvertures": []}


## Les passages (clé `ouverture` d'une pièce : { position: Vector2 (x, z, repère de la maison, sur le
## mur commun), largeur, hauteur }) : chaque pièce dont un mur passe par ce point y a un trou.
func _lire_ouvertures() -> void:
	for k in salles.size():
		var section: String = salles[k]["section"]
		if not _cfg.has_section_key(section, "ouverture"):
			continue
		var d: Dictionary = _cfg.get_value(section, "ouverture")
		var p: Vector2 = d.get("position", Vector2.ZERO)
		var largeur := float(d.get("largeur", 1.4))
		var hauteur := float(d.get("hauteur", 2.2))
		var touchees: Array[int] = []
		var murs: Array[Dictionary] = []
		for j in salles.size():
			var m := _mur_de(j, p)
			if not m.is_empty():
				touchees.append(j)
				murs.append(m)
		if touchees.size() != 2:
			push_error("Maison %d : le passage de « %s » n'est pas sur le mur commun de deux pièces." % [numero, section])
			continue
		for i in 2:
			murs[i].merge({"largeur": largeur, "hauteur": hauteur, "autre": touchees[1 - i]})
			(salles[touchees[i]]["ouvertures"] as Array).append(murs[i])
		var axe := Vector2(0, 1) if murs[0]["mur"] in ["est", "ouest"] else Vector2(1, 0)
		var normale := Vector2(axe.y, axe.x)
		var vers := Vector2(salles[touchees[1]]["centre"].x, salles[touchees[1]]["centre"].z) - p
		if normale.dot(vers) < 0.0:
			normale = -normale
		ouvertures.append({"centre": p, "axe": axe, "normale": normale, "largeur": largeur, "hauteur": hauteur,
				"pieces": [touchees[0], touchees[1]]})
		# Le mur commun de part et d'autre du passage, sur toute la longueur commune des deux murs.
		var debut := -INF
		var fin := INF
		for j in touchees:
			var c: Vector3 = salles[j]["centre"]
			var t: Vector3 = salles[j]["taille"]
			var milieu := Vector2(c.x, c.z).dot(axe)
			var demi_long := (t.z if axe.y > 0.5 else t.x) * 0.5
			debut = maxf(debut, milieu - demi_long)
			fin = minf(fin, milieu + demi_long)
		var a0 := p.dot(axe) - largeur * 0.5
		var a1 := p.dot(axe) + largeur * 0.5
		var plan := p.dot(normale.abs())
		for morceau: Vector2 in [Vector2(debut, a0), Vector2(a1, fin)]:
			if morceau.y - morceau.x < 0.01:
				continue
			var centre_long := (morceau.x + morceau.y) * 0.5
			var centre := axe * centre_long + normale.abs() * plan
			var demi := Vector2(0.05, (morceau.y - morceau.x) * 0.5) if axe.y > 0.5 else Vector2((morceau.y - morceau.x) * 0.5, 0.05)
			murs_interieurs.append({"type": "boite", "centre": centre, "demi": demi, "angle": 0.0})


## Le mur de la pièce `k` qui passe par le point `p` (x, z, repère de la maison) : { mur, decalage
## (le long du mur, comme les fenêtres) }, ou {} si `p` n'est sur aucun de ses murs.
func _mur_de(k: int, p: Vector2) -> Dictionary:
	var c: Vector3 = salles[k]["centre"]
	var t: Vector3 = salles[k]["taille"]
	var l := p - Vector2(c.x, c.z)
	var demi := Vector2(t.x, t.z) * 0.5
	if absf(absf(l.x) - demi.x) < 0.01 and absf(l.y) <= demi.y:
		return {"mur": "est", "decalage": l.y} if l.x > 0.0 else {"mur": "ouest", "decalage": -l.y}
	if absf(absf(l.y) - demi.y) < 0.01 and absf(l.x) <= demi.x:
		return {"mur": "sud", "decalage": -l.x} if l.y > 0.0 else {"mur": "nord", "decalage": l.x}
	return {}


## Construit la pièce `k` : les maillages d'une pièce posée à côté de la première sont dans un nœud
## décalé à son centre ; les données (meubles, obstacles, collisions) sont dans le repère de la maison.
func _construire_piece(k: int) -> void:
	var salle := salles[k]
	var section: String = salle["section"]
	var racine: Node3D = self
	if k == 0:
		taille = salle["taille"]
		var demi := Vector2(taille.x, taille.z) * 0.5
		point_porte = Vector3(0.0, 0.0, demi.y)
		# Assez loin de la porte pour que le bouton « Sortir » de la porte n'apparaisse pas tout de suite.
		point_entree = Vector3(0.0, 0.05, demi.y - 2.0)
	else:
		racine = Node3D.new()
		racine.name = "Piece%d" % (k + 1)
		racine.position = salle["centre"]
		add_child(racine)
	_construire_ambiance(section, k, racine)
	_construire_coque(k, racine)
	_construire_meubles(section, salle["centre"], k, racine)
	_construire_cachettes(section)
	_construire_miroir(section, salle["centre"])
	_construire_bonbonniere(section, salle["centre"])
	_construire_collisions_murs(k)
	if k == 0:
		_lire_tableaux(section)


# --- Lumière et ambiance -------------------------------------------------------

func _construire_ambiance(section: String, k: int, racine: Node3D) -> void:
	var t: Vector3 = salles[k]["taille"]
	# Une lumière ponctuelle par pièce, sans ombre (PLAN §7 : 4 au plus, lampes allumées comprises).
	var lampe := OmniLight3D.new()
	lampe.name = "Plafonnier" if k == 0 else "Plafonnier%d" % (k + 1)
	lampe.position = _cfg.get_value(section, "lumiere", Vector3(0.0, t.y - 0.4, 0.0))
	lampe.light_color = _cfg.get_value(section, "lumiere_couleur", Color(1.0, 0.94, 0.86))
	lampe.light_energy = float(_cfg.get_value(section, "lumiere_energie", 1.1))
	lampe.omni_range = maxf(t.x, t.z) * 1.3
	lampe.omni_attenuation = 0.7
	lampe.shadow_enabled = false
	if k > 0:
		racine.add_child(lampe)
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _cfg.get_value(section, "fond", Color(0.99, 0.93, 0.9))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.92)
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	var monde := WorldEnvironment.new()
	monde.name = "Ambiance"
	monde.environment = env
	add_child(monde)
	add_child(lampe)


# --- Coque : sol, murs, plafond, fenêtres, porte ---------------------------------

func _construire_coque(k: int, racine: Node3D) -> void:
	var salle := salles[k]
	var section: String = salle["section"]
	var t: Vector3 = salle["taille"]
	var a := Assembleur.new()
	# Le mur commun avec une autre pièce (celui qui a un passage) : maillage à part (montrer_murs()).
	var commun := Assembleur.new()
	var mur: Color = _cfg.get_value(section, "mur", Color(1.0, 0.9, 0.92))
	var sol: Color = _cfg.get_value(section, "sol", Color(0.92, 0.78, 0.62))
	var plafond: Color = _cfg.get_value(section, "plafond", Color(1.0, 0.99, 0.97))
	var plinthe: Color = _cfg.get_value(section, "plinthe", Color(1.0, 1.0, 1.0))
	var x := t.x * 0.5
	var z := t.z * 0.5
	var h := t.y
	# Sol en lames de deux teintes. Il dépasse des murs de 2,5 m : quand la caméra recule
	# derrière un mur (invisible de dehors), le bas de l'écran montre encore du parquet.
	# Pas du côté d'une autre pièce : son propre sol est là.
	var debord := 2.5
	var x0 := -x - (0.0 if _trous(k, "ouest").size() > 0 else debord)
	var x1 := x + (0.0 if _trous(k, "est").size() > 0 else debord)
	var z0 := -z - (0.0 if _trous(k, "nord").size() > 0 else debord)
	var z1 := z + (0.0 if _trous(k, "sud").size() > 0 else debord)
	var i := 0
	var gauche := x0
	while gauche < x1 - 0.001:
		var droite := minf(gauche + 0.5, x1)
		var teinte := sol if i % 2 == 0 else sol.darkened(0.06)
		a.ajouter_quad(Vector3(gauche, 0, z0), Vector3(gauche, 0, z1), Vector3(droite, 0, z1), Vector3(droite, 0, z0), teinte)
		gauche = droite
		i += 1
	# Plafond (tourné vers le bas).
	a.ajouter_quad(Vector3(-x, h, -z), Vector3(x, h, -z), Vector3(x, h, z), Vector3(-x, h, z), plafond)
	# Murs tournés vers l'intérieur, avec plinthe et frise en haut.
	for cote in ["nord", "ouest", "sud", "est"]:
		var base := _base_mur(cote)
		var demi_long := x if cote in ["nord", "sud"] else z
		var recul := z if cote in ["nord", "sud"] else x
		var trous := _trous(k, cote)
		var cible := a if trous.is_empty() else commun
		_mur(cible, base, demi_long, recul, 0.0, 0.14, plinthe, trous)
		_mur(cible, base, demi_long, recul, 0.14, h - 0.12, mur, trous)
		_mur(cible, base, demi_long, recul, h - 0.12, h, mur.lightened(0.35), trous)
		# Dessus des murs (vu quand la caméra est au-dessus) : effet maison de poupée.
		var p0 := base * Vector3(-demi_long - 0.15, h, -recul)
		var p1 := base * Vector3(demi_long + 0.15, h, -recul)
		var p2 := base * Vector3(demi_long + 0.15, h, -recul - 0.15)
		var p3 := base * Vector3(-demi_long - 0.15, h, -recul - 0.15)
		cible.ajouter_quad(p0, p1, p2, p3, mur.darkened(0.15))
		# Le chambranle blanc autour de chaque passage.
		for trou: Vector3 in trous:
			var bord := 0.08
			_panneau(commun, base, recul, Vector2(trou.x - bord * 0.5, (trou.z + bord) * 0.5), Vector2(bord * 0.5, (trou.z + bord) * 0.5), 0.012, plinthe)
			_panneau(commun, base, recul, Vector2(trou.y + bord * 0.5, (trou.z + bord) * 0.5), Vector2(bord * 0.5, (trou.z + bord) * 0.5), 0.012, plinthe)
			_panneau(commun, base, recul, Vector2((trou.x + trou.y) * 0.5, trou.z + bord * 0.5), Vector2((trou.y - trou.x) * 0.5, bord * 0.5), 0.012, plinthe)
	for fenetre: Array in _cfg.get_value(section, "fenetres", []):
		if k == 0:
			fenetres.append({"mur": str(fenetre[0]), "decalage": float(fenetre[1])})
		_fenetre(a, str(fenetre[0]), float(fenetre[1]), t)
	if k == 0:
		_porte(a, _cfg.get_value(section, "porte", Color(0.95, 0.6, 0.7)))
	var mi := a.instance("Coque" if k == 0 else "Coque%d" % (k + 1))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(mi)
	if not commun.est_vide():
		var mc := commun.instance("MurCommun%d" % k)
		mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(mc)


## Les passages du mur `cote` de la pièce `k` : [Vector3(début, fin le long du mur, hauteur)].
func _trous(k: int, cote: String) -> Array[Vector3]:
	var liste: Array[Vector3] = []
	for o: Dictionary in salles[k]["ouvertures"]:
		if o["mur"] == cote:
			var d := float(o["decalage"])
			var l := float(o["largeur"]) * 0.5
			liste.append(Vector3(d - l, d + l, float(o["hauteur"])))
	return liste


## Montre la face du mur commun de la pièce où est `p` (repère de la maison) et cache celle des
## autres pièces ; pendant qu'elle passe un seuil, aucune (la caméra peut être de l'autre côté).
func montrer_murs(p: Vector3) -> void:
	if salles.size() < 2:
		return
	var k := piece_de(p)
	for o: Dictionary in ouvertures:
		var v := Vector2(p.x, p.z) - (o["centre"] as Vector2)
		if absf(v.dot(o["axe"])) < float(o["largeur"]) * 0.5 + 0.3 and absf(v.dot(o["normale"])) < 0.35:
			k = -1
	for j in salles.size():
		var mur := mur_commun(j)
		if mur:
			mur.visible = j == k


## La face du mur commun de la pièce `k` (null si elle n'a pas de passage).
func mur_commun(k: int) -> MeshInstance3D:
	var racine: Node = self if k == 0 else get_node_or_null("Piece%d" % (k + 1))
	return racine.get_node_or_null("MurCommun%d" % k) as MeshInstance3D if racine else null


## Une bande de mur (de y0 à y1) sur le mur placé à -recul dans le repère `base`, tournée vers +Z local,
## percée des passages `trous` (Vector3(début, fin, hauteur) le long du mur).
func _mur(a: Assembleur, base: Basis, demi_long: float, recul: float, y0: float, y1: float, couleur: Color,
		trous: Array[Vector3] = []) -> void:
	# Les morceaux : au-dessus des passages, la bande entière ; en dessous, des tronçons entre eux.
	var bas := y1
	for trou in trous:
		bas = minf(bas, maxf(y0, trou.z))
	if bas < y1:
		_quad_mur(a, base, -demi_long, demi_long, recul, bas, y1, couleur)
	if bas <= y0:
		return
	var debut := -demi_long
	var tries := trous.duplicate()
	tries.sort_custom(func(u: Vector3, v: Vector3) -> bool: return u.x < v.x)
	for trou: Vector3 in tries:
		if trou.x > debut:
			_quad_mur(a, base, debut, trou.x, recul, y0, bas, couleur)
		# Au-dessus de ce passage, s'il est plus bas que la bande.
		if trou.z < bas:
			_quad_mur(a, base, trou.x, trou.y, recul, maxf(y0, trou.z), bas, couleur)
		debut = maxf(debut, trou.y)
	if debut < demi_long:
		_quad_mur(a, base, debut, demi_long, recul, y0, bas, couleur)


func _quad_mur(a: Assembleur, base: Basis, x0: float, x1: float, recul: float, y0: float, y1: float, couleur: Color) -> void:
	a.ajouter_quad(base * Vector3(x0, y0, -recul), base * Vector3(x1, y0, -recul),
			base * Vector3(x1, y1, -recul), base * Vector3(x0, y1, -recul), couleur)


## Repère d'un mur : « nord » (-Z), « est » (+X), « sud » (+Z, la porte), « ouest » (-X).
## Dans ce repère, x suit le mur, y monte, et le mur est en z = -recul (z vers l'intérieur de la pièce).
func _base_mur(cote: String) -> Basis:
	match cote:
		"est":
			return Basis(Vector3.UP, -PI * 0.5)
		"sud":
			return Basis(Vector3.UP, PI)
		"ouest":
			return Basis(Vector3.UP, PI * 0.5)
	return Basis()


func base_mur(cote: String) -> Basis:
	return _base_mur(cote)


func _recul_mur(cote: String, t := Vector3.ZERO) -> float:
	if t == Vector3.ZERO:
		t = taille
	return t.x * 0.5 if cote in ["est", "ouest"] else t.z * 0.5


## Rectangle plat collé au mur (légèrement devant), tourné vers l'intérieur.
func _panneau(a: Assembleur, base: Basis, recul: float, centre: Vector2, demi: Vector2, decollement: float, couleur: Color) -> void:
	var r := -recul + decollement
	a.ajouter_quad(base * Vector3(centre.x - demi.x, centre.y - demi.y, r), base * Vector3(centre.x + demi.x, centre.y - demi.y, r),
			base * Vector3(centre.x + demi.x, centre.y + demi.y, r), base * Vector3(centre.x - demi.x, centre.y + demi.y, r), couleur)


func _fenetre(a: Assembleur, cote: String, decalage: float, t: Vector3) -> void:
	var base := _base_mur(cote)
	var recul := _recul_mur(cote, t)
	var centre := Vector2(decalage, 1.55)
	_panneau(a, base, recul, centre, Vector2(0.62, 0.6), 0.01, Color(1.0, 1.0, 1.0))
	_panneau(a, base, recul, centre, Vector2(0.52, 0.5), 0.02, Color(0.62, 0.84, 1.0))
	_panneau(a, base, recul, centre + Vector2(0, 0.2), Vector2(0.52, 0.3), 0.025, Color(0.75, 0.9, 1.0))
	_panneau(a, base, recul, centre, Vector2(0.03, 0.5), 0.03, Color(1.0, 1.0, 1.0))
	_panneau(a, base, recul, centre, Vector2(0.52, 0.03), 0.03, Color(1.0, 1.0, 1.0))
	# Rebord.
	_panneau(a, base, recul, centre - Vector2(0, 0.63), Vector2(0.7, 0.05), 0.04, Color(1.0, 0.98, 0.95))


func _porte(a: Assembleur, couleur: Color) -> void:
	var base := _base_mur("sud")
	var recul := _recul_mur("sud")
	_panneau(a, base, recul, Vector2(0, 1.0), Vector2(0.62, 1.0), 0.01, Color(1.0, 1.0, 1.0))
	_panneau(a, base, recul, Vector2(0, 0.95), Vector2(0.5, 0.95), 0.02, couleur)
	_panneau(a, base, recul, Vector2(0, 1.35), Vector2(0.34, 0.3), 0.03, couleur.lightened(0.2))
	_panneau(a, base, recul, Vector2(0, 0.55), Vector2(0.34, 0.3), 0.03, couleur.lightened(0.2))
	# Poignée et petit cœur.
	_panneau(a, base, recul, Vector2(0.36, 0.95), Vector2(0.05, 0.05), 0.04, Color(1.0, 0.86, 0.45))
	_panneau(a, base, recul, Vector2(0, 1.35), Vector2(0.09, 0.08), 0.035, Color(1.0, 1.0, 1.0))
	# La porte de sortie : zone qu'on peut toucher.
	porte = Area3D.new()
	porte.name = "Porte"
	porte.collision_layer = MaisonExterieure.COUCHE_INTERACTIFS
	porte.collision_mask = 0
	porte.monitoring = false
	porte.monitorable = false
	var zone := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(1.3, 2.0, 0.4)
	zone.shape = boite
	zone.position = Vector3(0.0, 1.0, recul - 0.2)
	porte.add_child(zone)
	add_child(porte)


# --- Meubles ----------------------------------------------------------------

## Les meubles de la pièce `k` (positions du fichier : repère de la pièce ; `centre` : son centre).
func _construire_meubles(section: String, centre: Vector3, k: int, racine: Node3D) -> void:
	var a := Assembleur.new()
	var palette := PALETTE_MEUBLES.duplicate()
	palette["carpet"] = _cfg.get_value(section, "accent", Color(1.0, 0.7, 0.78))
	palette["carpetBlue"] = _cfg.get_value(section, "accent2", Color(0.7, 0.82, 1.0))
	palette["carpetDarker"] = (palette["carpet"] as Color).darkened(0.15)
	a.couleurs = palette
	var decalage := Transform3D(Basis.IDENTITY, centre)
	var echelle_generale: float = _cfg.get_value(section, "echelle_meubles", 1.7)
	for m: Dictionary in _cfg.get_value(section, "meubles", []):
		var chemin := DOSSIER_MEUBLES + str(m["modele"]) + ".glb"
		var boite := Assembleur.boite_modele(chemin)
		var echelle: float = echelle_generale * float(m.get("echelle", 1.0))
		var t := transformation_meuble(m, boite, echelle)
		a.ajouter_modele(chemin, t)
		var boite_piece := (decalage * t) * boite
		var collision: bool = m.get("collision", true)
		var p := _position_meuble(m) + centre
		meubles.append({"id": str(m.get("id", m["modele"])), "modele": str(m["modele"]), "boite": boite_piece,
				"transformation": Transform3D(Basis(Vector3.UP, deg_to_rad(float(m.get("rotation", 0.0)))), p),
				"modele_transformation": decalage * t, "collision": collision, "piece": k,
				"support": bool(m.get("support", true))})
		if collision:
			var demi := Vector2(boite.size.x, boite.size.z) * echelle * 0.5
			var angle := deg_to_rad(float(m.get("rotation", 0.0)))
			var forme := BoxShape3D.new()
			forme.size = Vector3(demi.x * 2.0, boite.size.y * echelle, demi.y * 2.0)
			var noeud := CollisionShape3D.new()
			noeud.shape = forme
			noeud.position = Vector3(p.x, p.y + forme.size.y * 0.5, p.z)
			noeud.rotation.y = angle
			_collisions.add_child(noeud)
			obstacles.append({"type": "boite", "centre": Vector2(p.x, p.z), "demi": demi, "angle": angle})
	var mi := a.instance("Meubles" if k == 0 else "Meubles%d" % (k + 1))
	if mi:
		racine.add_child(mi)


func _position_meuble(m: Dictionary) -> Vector3:
	var p: Variant = m.get("position", Vector2.ZERO)
	if p is Vector3:
		return p
	return Vector3(p.x, 0.0, p.y)


## Transformation d'un meuble : le centre de sa base est posé à `position`, tourné de `rotation` degrés.
## Le devant des meubles Kenney regarde +Z : rotation 0 = vers la porte (sud).
func transformation_meuble(m: Dictionary, boite: AABB, echelle: float) -> Transform3D:
	var base := Basis(Vector3.UP, deg_to_rad(float(m.get("rotation", 0.0)))).scaled(Vector3.ONE * echelle)
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	return Transform3D(base, _position_meuble(m) - base * centre_bas)


func meuble(id: String) -> Dictionary:
	for m in meubles:
		if m["id"] == id:
			return m
	return {}


# --- Cachettes ----------------------------------------------------------------

func _construire_cachettes(section: String) -> void:
	var a := Assembleur.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.07
	sphere.height = 0.14
	sphere.radial_segments = 8
	sphere.rings = 4
	for c: Dictionary in _cfg.get_value(section, "cachettes", []):
		var support := meuble(str(c.get("meuble", "")))
		if support.is_empty():
			push_error("Maison %d : la cachette « %s » vise un meuble inconnu (%s)." % [numero, c.get("nom", "?"), c.get("meuble", "")])
			continue
		# Le décalage est dans le repère du meuble (rotation seulement), en mètres, depuis le centre de sa base.
		var t: Transform3D = support["transformation"]
		var position_cachette := t * (c.get("decalage", Vector3.ZERO) as Vector3)
		cachettes.append({"nom": str(c["nom"]), "meuble": str(c["meuble"]), "position": position_cachette})
		a.ajouter_forme(sphere, Transform3D(Basis(), position_cachette + Vector3(0, 0.07, 0)), Color(1.0, 0.85, 0.2))
	var mi := a.instance("ReperesCachettes")
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = reperes_visibles
		add_child(mi)


func afficher_reperes(visible_ou_pas: bool) -> void:
	var reperes := get_node_or_null("ReperesCachettes")
	if reperes:
		reperes.visible = visible_ou_pas


# --- Miroir (Ma maison, pour l'atelier de l'étape 6) ----------------------------

func _construire_miroir(section: String, centre: Vector3) -> void:
	if not _cfg.has_section_key(section, "miroir"):
		return
	var d: Dictionary = _cfg.get_value(section, "miroir")
	var p: Vector2 = (d.get("position", Vector2.ZERO) as Vector2) + Vector2(centre.x, centre.z)
	var angle := deg_to_rad(float(d.get("rotation", 0.0)))
	miroir = Vector3(p.x, 0.0, p.y)
	angle_miroir = angle
	var a := Assembleur.new()
	var base := Basis(Vector3.UP, angle)
	var cadre := BoxMesh.new()
	cadre.size = Vector3(0.95, 1.75, 0.08)
	a.ajouter_forme(cadre, Transform3D(base, miroir + Vector3(0, 0.95, 0)), d.get("cadre", Color(1.0, 0.78, 0.86)))
	var verre := BoxMesh.new()
	verre.size = Vector3(0.75, 1.5, 0.02)
	a.ajouter_forme(verre, Transform3D(base, miroir + base * Vector3(0, 0.97, 0.045)), Color(0.82, 0.93, 1.0))
	var reflet := BoxMesh.new()
	reflet.size = Vector3(0.08, 0.9, 0.01)
	a.ajouter_forme(reflet, Transform3D(base * Basis(Vector3.BACK, 0.5), miroir + base * Vector3(-0.15, 1.15, 0.06)), Color(1.0, 1.0, 1.0))
	var pied := BoxMesh.new()
	pied.size = Vector3(0.7, 0.08, 0.4)
	a.ajouter_forme(pied, Transform3D(base, miroir + Vector3(0, 0.04, 0)), d.get("cadre", Color(1.0, 0.78, 0.86)))
	var mi := a.instance("Miroir")
	add_child(mi)
	var forme := BoxShape3D.new()
	forme.size = Vector3(0.95, 1.9, 0.4)
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = miroir + Vector3(0, 0.95, 0)
	noeud.rotation.y = angle
	_collisions.add_child(noeud)
	obstacles.append({"type": "boite", "centre": p, "demi": Vector2(0.48, 0.2), "angle": angle})


# --- Bonbonnière (demande de l'enfant) ------------------------------------------------

## « bonbonniere={"meuble": id du meuble qui la porte, "position": Vector3(x, hauteur du dessus, z)} ».
func _construire_bonbonniere(section: String, centre: Vector3) -> void:
	if not _cfg.has_section_key(section, "bonbonniere"):
		return
	var d: Dictionary = _cfg.get_value(section, "bonbonniere")
	var p: Vector3 = (d.get("position", Vector3.ZERO) as Vector3) + centre
	var support := meuble(str(d.get("meuble", "")))
	var b := Bonbonniere.creer()
	b.position = p
	add_child(b)
	var devant := Vector3.BACK
	if not support.is_empty():
		devant = (support["transformation"] as Transform3D).basis.z
	var boite := Transform3D(Basis.IDENTITY, p) * Bonbonniere.boite()
	bonbonniere = {"position": p, "boite": boite, "support": support.get("boite", boite), "devant": devant}


# --- Places des tableaux (étape 4) -----------------------------------------------

func _lire_tableaux(section: String) -> void:
	for t: Dictionary in _cfg.get_value(section, "tableaux", []):
		var cote := str(t.get("mur", "nord"))
		var base := _base_mur(cote)
		var hauteur := float(t.get("hauteur", 1.6))
		var decalage := float(t.get("decalage", 0.0))
		emplacements_tableaux.append({"mur": cote, "decalage": decalage, "hauteur": hauteur, "base": base,
				"position": base * Vector3(decalage, hauteur, -_recul_mur(cote))})


# --- Collisions des murs --------------------------------------------------------

func _construire_collisions_murs(k: int) -> void:
	# Le sol (une boîte), puis les quatre murs.
	var c: Vector3 = salles[k]["centre"]
	var t: Vector3 = salles[k]["taille"]
	var sol := BoxShape3D.new()
	sol.size = Vector3(t.x + 1.0, 1.0, t.z + 1.0)
	var noeud_sol := CollisionShape3D.new()
	noeud_sol.shape = sol
	noeud_sol.position = c + Vector3(0, -0.5, 0)
	_collisions.add_child(noeud_sol)
	for cote in ["sud", "est", "nord", "ouest"]:
		var base := _base_mur(cote)
		var demi_long := (t.x if cote in ["nord", "sud"] else t.z) * 0.5
		var recul := (t.z if cote in ["nord", "sud"] else t.x) * 0.5
		var trous := _trous(k, cote)
		if trous.is_empty():
			# Une boîte épaisse derrière le mur, dehors.
			_boite_mur(base, c + base * Vector3(0, t.y * 0.5, -recul - 0.25), Vector3(demi_long * 2.0 + 1.0, t.y, 0.5))
			continue
		# Le mur commun : mince et centré sur le mur (il sépare deux pièces), percé de ses passages ;
		# construit une seule fois, par la première des deux pièces.
		var deja := false
		for o: Dictionary in salles[k]["ouvertures"]:
			if o["mur"] == cote and int(o["autre"]) < k:
				deja = true
		if deja:
			continue
		var tries := trous.duplicate()
		tries.sort_custom(func(u: Vector3, v: Vector3) -> bool: return u.x < v.x)
		var debut := -demi_long
		for trou: Vector3 in tries:
			if trou.x > debut:
				_boite_mur(base, c + base * Vector3((debut + trou.x) * 0.5, t.y * 0.5, -recul), Vector3(trou.x - debut, t.y, 0.1))
			_boite_mur(base, c + base * Vector3((trou.x + trou.y) * 0.5, (trou.z + t.y) * 0.5, -recul), Vector3(trou.y - trou.x, t.y - trou.z, 0.1))
			debut = trou.y
		if debut < demi_long:
			_boite_mur(base, c + base * Vector3((debut + demi_long) * 0.5, t.y * 0.5, -recul), Vector3(demi_long - debut, t.y, 0.1))
	# Saut (retour de l'enfant) : un plafond pour la joueuse seule (couche Joueuse.COUCHE_SAUT ; la
	# caméra, au-dessus du toit, et les rayons de la décoration l'ignorent). Même debout sur un
	# meuble, elle ne passe jamais au-dessus des murs : elle se cogne doucement et retombe.
	var plafond := StaticBody3D.new()
	plafond.name = "Plafond" if k == 0 else "Plafond%d" % (k + 1)
	plafond.collision_layer = Joueuse.COUCHE_SAUT
	plafond.collision_mask = 0
	add_child(plafond)
	var forme_plafond := BoxShape3D.new()
	forme_plafond.size = Vector3(t.x + 1.0, 1.0, t.z + 1.0)
	var noeud_plafond := CollisionShape3D.new()
	noeud_plafond.shape = forme_plafond
	noeud_plafond.position = c + Vector3(0, t.y + 0.5, 0)
	plafond.add_child(noeud_plafond)


func _boite_mur(base: Basis, centre: Vector3, taille_boite: Vector3) -> void:
	var forme := BoxShape3D.new()
	forme.size = taille_boite
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.basis = base
	noeud.position = centre
	_collisions.add_child(noeud)


# --- Place du coffre (étape 5) ------------------------------------------------------

## Où poser le coffre : { "position": Vector3 (sol), "angle": radians (il regarde le centre) }.
## Une place libre près d'un mur (à 0,45 m), à au moins 0,5 m de tout meuble, 1,4 m de la porte,
## 1 m de l'entrée et 0,7 m de toute cachette, atteignable à pied ; la plus proche des 2 m de
## l'entrée (elle le voit en entrant). Le fichier de la maison peut imposer `coffre=Vector2(x, z)`.
func place_coffre() -> Dictionary:
	var section := pieces[0] if not pieces.is_empty() else "rez"
	if _cfg.has_section_key(section, "coffre"):
		var p: Vector2 = _cfg.get_value(section, "coffre")
		return {"position": Vector3(p.x, 0, p.y), "angle": atan2(-p.x, -p.y)}
	var demi := Vector2(taille.x, taille.z) * 0.5
	var grille := GrilleNavigation.new(Rect2(-demi, demi * 2.0), obstacles, 0.28, 0.25)
	var entree := Vector2(point_entree.x, point_entree.z)
	var porte_sol := Vector2(point_porte.x, point_porte.z)
	var meilleure := {}
	var meilleur_score := INF
	var recul := 0.45
	var pas := 0.25
	var candidats: Array[Vector2] = []
	var x := -demi.x + recul
	while x <= demi.x - recul + 0.001:
		candidats.append(Vector2(x, -demi.y + recul))
		candidats.append(Vector2(x, demi.y - recul))
		x += pas
	var z := -demi.y + recul
	while z <= demi.y - recul + 0.001:
		candidats.append(Vector2(-demi.x + recul, z))
		candidats.append(Vector2(demi.x - recul, z))
		z += pas
	for c in candidats:
		if c.distance_to(porte_sol) < 1.4 or c.distance_to(entree) < 1.0:
			continue
		var libre := true
		for o in obstacles:
			if GrilleNavigation.dans_obstacle(o, c, 0.5):
				libre = false
				break
		for cachette in cachettes:
			var pc: Vector3 = cachette["position"]
			if c.distance_to(Vector2(pc.x, pc.z)) < 0.7:
				libre = false
				break
		if not libre:
			continue
		# Atteignable : une case libre tout près, reliée à l'entrée.
		var accessible := false
		for d in [Vector2(0, 0.6), Vector2(0, -0.6), Vector2(0.6, 0), Vector2(-0.6, 0)]:
			var q: Vector2 = c + d
			if grille.est_libre(q) and not grille.chemin(entree, q).is_empty():
				accessible = true
				break
		if not accessible:
			continue
		var score := absf(c.distance_to(entree) - 2.0)
		if score < meilleur_score:
			meilleur_score = score
			meilleure = {"position": Vector3(c.x, 0, c.y), "angle": atan2(-c.x, -c.y)}
	if meilleure.is_empty():
		push_warning("Maison %d : pas de place libre pour le coffre, il va au centre." % numero)
		meilleure = {"position": Vector3.ZERO, "angle": 0.0}
	return meilleure


## Vrai si `p` (repère de la maison) est dans une de ses pièces, à au moins `marge` de ses murs.
func dans_la_piece(p: Vector3, marge := 0.0) -> bool:
	return piece_de(p, marge) >= 0


## La pièce où est `p` (repère de la maison), à au moins `marge` de ses murs (la première si le point
## est sur un mur commun), ou -1.
func piece_de(p: Vector3, marge := 0.0) -> int:
	if salles.is_empty():
		var seule := absf(p.x) <= taille.x * 0.5 - marge and absf(p.z) <= taille.z * 0.5 - marge \
				and p.y >= 0.0 and p.y <= taille.y - marge
		return 0 if seule else -1
	for k in salles.size():
		var c: Vector3 = salles[k]["centre"]
		var t: Vector3 = salles[k]["taille"]
		if absf(p.x - c.x) <= t.x * 0.5 - marge and absf(p.z - c.z) <= t.z * 0.5 - marge \
				and p.y >= 0.0 and p.y <= t.y - marge:
			return k
	return -1


## Le rectangle (x, z) qui contient toutes les pièces.
func emprise() -> Rect2:
	var r := Rect2()
	for k in salles.size():
		var c: Vector3 = salles[k]["centre"]
		var t: Vector3 = salles[k]["taille"]
		var rk := Rect2(Vector2(c.x - t.x * 0.5, c.z - t.z * 0.5), Vector2(t.x, t.z))
		r = rk if k == 0 else r.merge(rk)
	return r


## Une grille de navigation de toute la maison (tests) : ses pièces, ses meubles et les morceaux du
## mur commun de part et d'autre des passages.
func grille_navigation(rayon := 0.28, pas := 0.25) -> GrilleNavigation:
	return GrilleNavigation.new(emprise(), obstacles + murs_interieurs, rayon, pas)
