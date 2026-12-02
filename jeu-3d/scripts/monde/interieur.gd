class_name Interieur
extends Node3D
## L'intérieur d'une maison, assemblé par code depuis donnees/maisons/maison_N.cfg (PLAN §3 et §4).
##
## Une pièce (6 × 6 m environ) : sol, murs, plafond, fenêtres et porte de sortie en formes
## simples ; meubles du Furniture Kit ; 12 cachettes (nom lisible, meuble qui la porte, position).
## Le format prévoit une 2e pièce (étage, clé `pieces`), pas encore construite.
##
## Rendu « maison de poupée » : les murs sont des faces simples tournées vers l'intérieur.
## Vus de dehors, ils sont invisibles (faces arrière éliminées) : la caméra peut reculer
## derrière un mur sans jamais le traverser ni être cachée. C'est plus simple et plus robuste,
## dans une pièce de 6 × 6 m, qu'un bras à ressort qui écrase la caméra contre les murs.
## La porte et les fenêtres sont aussi des faces simples, pour la même raison.
##
## Budget (PLAN §7) : la coque (sol, murs, plafond, porte, fenêtres) est un seul maillage, les
## meubles un deuxième (couleurs des sommets) ; 1 OmniLight3D sans ombre et une ambiance ; pas de soleil.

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
## Les pièces prévues par le fichier (seule la première est construite pour l'instant).
var pieces: PackedStringArray = []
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
	_construire_piece(pieces[0])
	return true


func _construire_piece(section: String) -> void:
	taille = _cfg.get_value(section, "taille", taille)
	var demi := Vector2(taille.x, taille.z) * 0.5
	point_porte = Vector3(0.0, 0.0, demi.y)
	# Assez loin de la porte pour que le bouton « Sortir » de la porte n'apparaisse pas tout de suite.
	point_entree = Vector3(0.0, 0.05, demi.y - 2.0)
	_construire_ambiance(section)
	_construire_coque(section)
	_construire_meubles(section)
	_construire_cachettes(section)
	_construire_miroir(section)
	_construire_bonbonniere(section)
	_construire_collisions_murs()
	_lire_tableaux(section)


# --- Lumière et ambiance -------------------------------------------------------

func _construire_ambiance(section: String) -> void:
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
	# Une seule lumière ponctuelle, sans ombre (PLAN §7 : 4 au plus).
	var lampe := OmniLight3D.new()
	lampe.name = "Plafonnier"
	lampe.position = _cfg.get_value(section, "lumiere", Vector3(0.0, taille.y - 0.4, 0.0))
	lampe.light_color = _cfg.get_value(section, "lumiere_couleur", Color(1.0, 0.94, 0.86))
	lampe.light_energy = 1.1
	lampe.omni_range = maxf(taille.x, taille.z) * 1.3
	lampe.omni_attenuation = 0.7
	lampe.shadow_enabled = false
	add_child(lampe)


# --- Coque : sol, murs, plafond, fenêtres, porte ---------------------------------

func _construire_coque(section: String) -> void:
	var a := Assembleur.new()
	var mur: Color = _cfg.get_value(section, "mur", Color(1.0, 0.9, 0.92))
	var sol: Color = _cfg.get_value(section, "sol", Color(0.92, 0.78, 0.62))
	var plafond: Color = _cfg.get_value(section, "plafond", Color(1.0, 0.99, 0.97))
	var plinthe: Color = _cfg.get_value(section, "plinthe", Color(1.0, 1.0, 1.0))
	var x := taille.x * 0.5
	var z := taille.z * 0.5
	var h := taille.y
	# Sol en lames de deux teintes. Il dépasse des murs de 2,5 m : quand la caméra recule
	# derrière un mur (invisible de dehors), le bas de l'écran montre encore du parquet.
	var debord := 2.5
	var lames := int((taille.x + 2.0 * debord) / 0.5)
	for i in lames:
		var x0 := -x - debord + i * 0.5
		var teinte := sol if i % 2 == 0 else sol.darkened(0.06)
		a.ajouter_quad(Vector3(x0, 0, -z - debord), Vector3(x0, 0, z + debord), Vector3(x0 + 0.5, 0, z + debord),
				Vector3(x0 + 0.5, 0, -z - debord), teinte)
	# Plafond (tourné vers le bas).
	a.ajouter_quad(Vector3(-x, h, -z), Vector3(x, h, -z), Vector3(x, h, z), Vector3(-x, h, z), plafond)
	# Murs tournés vers l'intérieur, avec plinthe et frise en haut.
	for c in 4:
		var base := Basis(Vector3.UP, c * PI * 0.5)
		var demi_long := x if c % 2 == 0 else z
		var recul := z if c % 2 == 0 else x
		_mur(a, base, demi_long, recul, 0.0, 0.14, plinthe)
		_mur(a, base, demi_long, recul, 0.14, h - 0.12, mur)
		_mur(a, base, demi_long, recul, h - 0.12, h, mur.lightened(0.35))
		# Dessus des murs (vu quand la caméra est au-dessus) : effet maison de poupée.
		var p0 := base * Vector3(-demi_long - 0.15, h, -recul)
		var p1 := base * Vector3(demi_long + 0.15, h, -recul)
		var p2 := base * Vector3(demi_long + 0.15, h, -recul - 0.15)
		var p3 := base * Vector3(-demi_long - 0.15, h, -recul - 0.15)
		a.ajouter_quad(p0, p1, p2, p3, mur.darkened(0.15))
	for fenetre: Array in _cfg.get_value(section, "fenetres", []):
		fenetres.append({"mur": str(fenetre[0]), "decalage": float(fenetre[1])})
		_fenetre(a, str(fenetre[0]), float(fenetre[1]))
	_porte(a, _cfg.get_value(section, "porte", Color(0.95, 0.6, 0.7)))
	var mi := a.instance("Coque")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Une bande de mur (de y0 à y1) sur le mur placé à -recul dans le repère `base`, tournée vers +Z local.
func _mur(a: Assembleur, base: Basis, demi_long: float, recul: float, y0: float, y1: float, couleur: Color) -> void:
	a.ajouter_quad(base * Vector3(-demi_long, y0, -recul), base * Vector3(demi_long, y0, -recul),
			base * Vector3(demi_long, y1, -recul), base * Vector3(-demi_long, y1, -recul), couleur)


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


func _recul_mur(cote: String) -> float:
	return taille.x * 0.5 if cote in ["est", "ouest"] else taille.z * 0.5


## Rectangle plat collé au mur (légèrement devant), tourné vers l'intérieur.
func _panneau(a: Assembleur, base: Basis, recul: float, centre: Vector2, demi: Vector2, decollement: float, couleur: Color) -> void:
	var r := -recul + decollement
	a.ajouter_quad(base * Vector3(centre.x - demi.x, centre.y - demi.y, r), base * Vector3(centre.x + demi.x, centre.y - demi.y, r),
			base * Vector3(centre.x + demi.x, centre.y + demi.y, r), base * Vector3(centre.x - demi.x, centre.y + demi.y, r), couleur)


func _fenetre(a: Assembleur, cote: String, decalage: float) -> void:
	var base := _base_mur(cote)
	var recul := _recul_mur(cote)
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

func _construire_meubles(section: String) -> void:
	var a := Assembleur.new()
	var palette := PALETTE_MEUBLES.duplicate()
	palette["carpet"] = _cfg.get_value(section, "accent", Color(1.0, 0.7, 0.78))
	palette["carpetBlue"] = _cfg.get_value(section, "accent2", Color(0.7, 0.82, 1.0))
	palette["carpetDarker"] = (palette["carpet"] as Color).darkened(0.15)
	a.couleurs = palette
	var echelle_generale: float = _cfg.get_value(section, "echelle_meubles", 1.7)
	for m: Dictionary in _cfg.get_value(section, "meubles", []):
		var chemin := DOSSIER_MEUBLES + str(m["modele"]) + ".glb"
		var boite := Assembleur.boite_modele(chemin)
		var echelle: float = echelle_generale * float(m.get("echelle", 1.0))
		var t := transformation_meuble(m, boite, echelle)
		a.ajouter_modele(chemin, t)
		var boite_piece := t * boite
		var collision: bool = m.get("collision", true)
		meubles.append({"id": str(m.get("id", m["modele"])), "modele": str(m["modele"]), "boite": boite_piece,
				"transformation": Transform3D(Basis(Vector3.UP, deg_to_rad(float(m.get("rotation", 0.0)))), _position_meuble(m)),
				"collision": collision})
		if collision:
			var demi := Vector2(boite.size.x, boite.size.z) * echelle * 0.5
			var angle := deg_to_rad(float(m.get("rotation", 0.0)))
			var p := _position_meuble(m)
			var forme := BoxShape3D.new()
			forme.size = Vector3(demi.x * 2.0, boite.size.y * echelle, demi.y * 2.0)
			var noeud := CollisionShape3D.new()
			noeud.shape = forme
			noeud.position = Vector3(p.x, p.y + forme.size.y * 0.5, p.z)
			noeud.rotation.y = angle
			_collisions.add_child(noeud)
			obstacles.append({"type": "boite", "centre": Vector2(p.x, p.z), "demi": demi, "angle": angle})
	var mi := a.instance("Meubles")
	if mi:
		add_child(mi)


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

func _construire_miroir(section: String) -> void:
	if not _cfg.has_section_key(section, "miroir"):
		return
	var d: Dictionary = _cfg.get_value(section, "miroir")
	var p: Vector2 = d.get("position", Vector2.ZERO)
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
func _construire_bonbonniere(section: String) -> void:
	if not _cfg.has_section_key(section, "bonbonniere"):
		return
	var d: Dictionary = _cfg.get_value(section, "bonbonniere")
	var p: Vector3 = d.get("position", Vector3.ZERO)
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

func _construire_collisions_murs() -> void:
	# Le sol (une boîte), puis les quatre murs.
	var x := taille.x * 0.5
	var z := taille.z * 0.5
	var sol := BoxShape3D.new()
	sol.size = Vector3(taille.x + 1.0, 1.0, taille.z + 1.0)
	var noeud_sol := CollisionShape3D.new()
	noeud_sol.shape = sol
	noeud_sol.position.y = -0.5
	_collisions.add_child(noeud_sol)
	for c in 4:
		var horizontal := c % 2 == 0
		var forme := BoxShape3D.new()
		forme.size = Vector3((taille.x if horizontal else taille.z) + 1.0, taille.y, 0.5)
		var noeud := CollisionShape3D.new()
		noeud.shape = forme
		noeud.rotation.y = c * PI * 0.5
		noeud.position = Basis(Vector3.UP, c * PI * 0.5) * Vector3(0, taille.y * 0.5, (z if horizontal else x) + 0.25)
		_collisions.add_child(noeud)
	# Saut (retour de l'enfant) : un plafond pour la joueuse seule (couche Joueuse.COUCHE_SAUT ; la
	# caméra, au-dessus du toit, et les rayons de la décoration l'ignorent). Même debout sur un
	# meuble, elle ne passe jamais au-dessus des murs : elle se cogne doucement et retombe.
	var plafond := StaticBody3D.new()
	plafond.name = "Plafond"
	plafond.collision_layer = Joueuse.COUCHE_SAUT
	plafond.collision_mask = 0
	add_child(plafond)
	var forme_plafond := BoxShape3D.new()
	forme_plafond.size = Vector3(taille.x + 1.0, 1.0, taille.z + 1.0)
	var noeud_plafond := CollisionShape3D.new()
	noeud_plafond.shape = forme_plafond
	noeud_plafond.position.y = taille.y + 0.5
	plafond.add_child(noeud_plafond)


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


## Vrai si `p` (repère de la pièce) est dans la pièce, à au moins `marge` des murs.
func dans_la_piece(p: Vector3, marge := 0.0) -> bool:
	return absf(p.x) <= taille.x * 0.5 - marge and absf(p.z) <= taille.z * 0.5 - marge \
			and p.y >= 0.0 and p.y <= taille.y - marge
