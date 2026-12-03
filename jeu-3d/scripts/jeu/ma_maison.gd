class_name MaMaison
extends Node3D
## Ma maison meublée (jeu libre, étape 7 ; PLAN §3) : une grille posée sur le sol de la maison 6,
## où elle pose ses meubles et ses objets.
## - L'inventaire : tout est gratuit (décision de Damien, 2 déc. 2026). Chaque meuble (`offerts`
##   de la section [meubler] de maison_6.cfg et tous les meubles de Recompenses.MEUBLES) et chaque
##   gourmandise du Food Kit est à elle en Reglages.EXEMPLAIRES_GRATUITS exemplaires ; un meuble
##   gagné à un niveau (Sauvegarde.meubles) ou un objet vu en Apprendre ou dans un coffre rare
##   (Sauvegarde.sac) en ajoute un de plus : la récompense reste visible. Lot 8 : chaque exemplaire
##   pris au Magasin de meubles (Sauvegarde.pris_au_magasin()) en ajoute un aussi. On ne pose pas plus
##   d'exemplaires qu'on en a.
## - Une case porte un seul objet au sol. Les cases prises par un meuble fixe, le miroir et la place
##   de l'atelier devant lui, la porte et l'entrée ne sont jamais proposées au sol.
## - Objets empilés : un petit objet (gourmandise, livres, petite plante, lampe de table, radio…,
##   PETITS) peut aussi se poser sur le dessus d'un meuble posé qui en a un (table, étagère…,
##   SUPPORTS), ou d'un meuble fixe de la pièce (le lit) : une place par case. La hauteur du dessus
##   est calculée sur le modèle (le triangle le plus haut à la verticale du centre de la case).
##   Déplacer le meuble emporte ce qu'il porte ; le ranger remet aussi dans la réserve ce qu'il porte.
## - Chaque objet est réduit pour tenir dans sa case (les grands meubles deviennent des modèles
##   réduits) ; un quart de tour à la fois. Pas de collision : elle ne peut jamais se coincer.
## - Tout ce qui est posé est écrit tout de suite dans la Sauvegarde (« maison », schéma 7 : la pièce
##   et la case dans cette pièce) et relu à chaque entrée ; une entrée devenue impossible (case prise,
##   objet qu'elle n'a plus, pièce qui n'existe plus) est oubliée.
## - Deux pièces (demande de l'enfant) : une grille par pièce, posées côte à côte dans une seule
##   grille de la maison (les cases de la grande pièce gardent leurs numéros, celles de la chambre
##   suivent, colonnes 8 à 14) ; les cases du passage entre les pièces sont prises d'office.
##   L'inventaire est commun aux deux pièces.
## - Lot « Sac à dos, valise, cuisine et salle de bain » : les objets de cuisine, de salle de bain et
##   de chambre (CatalogueDeco, clés « deco:id ») ; Décorer les range par catégories. Les objets longs
##   (LONGS : la baignoire) prennent deux cases côte à côte, dans le sens de leur quart de tour. Ce qui
##   est dans un sac ou sorti dehors (Bagages.hors_maison()) n'est plus dans la réserve : un objet est
##   toujours à un seul endroit.
## Rendu : tous les objets posés sont fusionnés en un seul maillage (2 appels de dessin : meubles
## en couleurs de sommets, gourmandises texturées) ; la grille et la case surlignée, 2 de plus,
## seulement pendant la décoration.

signal change

const DOSSIER_VIGNETTES := "res://assets/genere/vignettes_maison/"
## Part de la case occupée par un meuble (vu de dessus), et taille des gourmandises (m).
const REMPLISSAGE := 0.92
const TAILLE_OBJET := 0.42
## Agrandissement des meubles au plus (1,7 dans les maisons ; un peu plus ici pour les tout petits,
## comme les livres ou la petite plante, sinon perdus au milieu d'une case).
const ECHELLE_MAX := 2.4
## Les objets posés flottent de quelques millimètres (pas de scintillement sur le tapis fixe).
const DECOLLEMENT := 0.006

## Où l'on pose : au sol, sur le dessus d'un meuble, ou nulle part.
const IMPOSSIBLE := -1
const SOL := 0
const DESSUS := 1
## Les meubles (modèles du Furniture Kit) dont le dessus porte un petit objet, posés ou fixes.
const SUPPORTS: PackedStringArray = ["tableCoffee", "sideTable", "bookcaseOpenLow", "loungeSofaOttoman",
		"bedSingle", "bedDouble", "desk", "table", "tableRound", "cabinetBed", "cabinetBedDrawer",
		"kitchenCabinet", "kitchenCabinetDrawer", "kitchenBar", "kitchenStove", "bathroomCabinetDrawer", "washer"]
## Les objets longs, posés sur deux cases (la deuxième dans le sens de leur longueur, x du modèle,
## tourné de leur quart de tour) : la baignoire, assez grande pour qu'elle s'y assoie.
const LONGS: PackedStringArray = ["bathtub"]
## Les petits meubles qui se posent sur un meuble (les gourmandises aussi, toutes). Les télévisions
## aussi (retour iPad : « la TV ne peut pas se mettre sur table ») : au sol, ou sur une table, une
## étagère basse… (réduites comme les autres petits meubles posés dessus : EMPRISE_DESSUS).
const PETITS: PackedStringArray = ["books", "plantSmall1", "plantSmall2", "plantSmall3", "lampRoundTable",
		"lampSquareTable", "radio", "pillow", "speakerSmall", "televisionVintage", "televisionModern"]
## Taille d'une gourmandise sur un meuble (m), et part de la case prise par un petit meuble posé
## dessus (vu de haut), agrandi au plus de ECHELLE_DESSUS_MAX (comme les meubles des maisons).
const TAILLE_OBJET_DESSUS := 0.3
const EMPRISE_DESSUS := 0.58
const ECHELLE_DESSUS_MAX := 1.7
## Dessus d'un meuble fixe : assez plat (composante verticale de la normale) et pas trop haut (m).
const PLAT := 0.8
const HAUTEUR_MAX_DESSUS := 1.2

## Triangles des modèles (repère du modèle), pour calculer leur dessus : chemin -> PackedVector3Array.
static var _triangles := {}

## Les meubles offerts : identifiant (modèle du Furniture Kit) -> nom lu.
const NOMS_OFFERTS := {
	"chairCushion": "une chaise à coussin",
	"tableCoffee": "une table basse",
	"plantSmall2": "une petite plante verte",
	"rugSquare": "un tapis carré",
	"books": "des livres",
	"loungeChairRelax": "une chaise longue",
}

var interieur: Interieur
## Côté d'une case (m), nombre de colonnes (x) et de rangées (z) de la première pièce, coin nord-ouest
## de sa grille (l'origine des cases de toute la maison).
var cote_case := 0.75
var colonnes := 8
var rangees := 8
var origine := Vector2.ZERO
## Les cases de chaque pièce dans la grille de la maison : [Rect2i] (Interieur.salles, même ordre).
var grilles: Array[Rect2i] = []
## Les meubles offerts (identifiants), dans l'ordre du fichier.
var offerts: PackedStringArray = []
## Les cases qu'on ne propose jamais : Vector2i -> true.
var cases_prises := {}
## Ce qui est posé : [{ cle: String, case: Vector2i, angle: int (quarts de tour), dessus: bool }]
## (dessus : sur le meuble de la case, posé ou fixe, et non au sol).
var objets: Array[Dictionary] = []
## Les cases d'un meuble fixe dont le dessus porte un petit objet : Vector2i -> hauteur (m).
var dessus_fixes := {}

var _maillage: MeshInstance3D
var _grille: MeshInstance3D
var _surlignage: MeshInstance3D
## Les couleurs des tapis et coussins de chaque pièce (son « accent »).
var _palettes: Array[Dictionary] = []
## La pièce dont la grille est montrée (-1 : toutes).
var _piece_grille := -1
## Pendant un glissé : l'objet glissé est montré sur la case visée ({ indice, case }), sans rien écrire.
var _apercu := {}
## Hauteur du dessus de chaque meuble posé (m au-dessus du sol) : cle -> hauteur.
var _hauteurs := {}
## Compagnons : la hauteur des objets posés de chaque case (haut_objets()), vidée à chaque changement.
var _hauts_cases := {}
## Les objets posés cachés un instant, sans rien écrire (une gourmandise qu'elle mange,
## ActionsMaison) : cle_cache() -> vrai.
var caches := {}


## Ma maison meublée, dans l'intérieur `i` (la maison 6). Lit la grille et ce qui est posé.
static func creer(i: Interieur) -> MaMaison:
	var m := MaMaison.new()
	m.name = "MaMaison"
	m.interieur = i
	m._lire_config()
	m._calculer_cases_prises()
	m._calculer_dessus_fixes()
	m._relire()
	m._reconstruire()
	return m


func _lire_config() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Interieur.chemin_config(interieur.numero))
	cote_case = float(cfg.get_value("meubler", "case", 0.75))
	offerts = PackedStringArray(cfg.get_value("meubler", "offerts", []))
	colonnes = int(floor(interieur.taille.x / cote_case + 0.001))
	rangees = int(floor(interieur.taille.z / cote_case + 0.001))
	origine = -Vector2(colonnes, rangees) * cote_case * 0.5
	grilles.clear()
	_palettes.clear()
	var salles := interieur.salles if not interieur.salles.is_empty() else [{"section": "rez", "centre": Vector3.ZERO, "taille": interieur.taille}]
	for salle: Dictionary in salles:
		var section: String = salle["section"]
		var palette := Interieur.PALETTE_MEUBLES.duplicate()
		palette["carpet"] = cfg.get_value(section, "accent", Color(1.0, 0.7, 0.78))
		palette["carpetBlue"] = cfg.get_value(section, "accent2", Color(0.7, 0.82, 1.0))
		palette["carpetDarker"] = (palette["carpet"] as Color).darkened(0.15)
		_palettes.append(palette)
		# Sa grille, collée à celle de la première pièce (même pas de 0,75 m).
		var t: Vector3 = salle["taille"]
		var c: Vector3 = salle["centre"]
		var taille_grille := Vector2i(int(floor(t.x / cote_case + 0.001)), int(floor(t.z / cote_case + 0.001)))
		var coin := (Vector2(c.x, c.z) - Vector2(taille_grille) * cote_case * 0.5 - origine) / cote_case
		var debut := Vector2i(roundi(coin.x), roundi(coin.y))
		if (coin - Vector2(debut)).length() > 0.01:
			push_warning("Ma maison : la grille de « %s » n'est pas alignée sur celle de la première pièce." % section)
		grilles.append(Rect2i(debut, taille_grille))


## Le nombre de pièces.
func nombre_pieces() -> int:
	return grilles.size()


## La pièce de la case `c` (indice dans Interieur.salles), ou -1 hors des grilles.
func piece_de_case(c: Vector2i) -> int:
	for k in grilles.size():
		if grilles[k].has_point(c):
			return k
	return -1


## Le centre du sol de la pièce `k` (repère de la maison).
func centre_piece(k: int) -> Vector3:
	return interieur.salles[k]["centre"] if k >= 0 and k < interieur.salles.size() else Vector3.ZERO


# ---------------------------------------------------------------------------------------
# La grille
# ---------------------------------------------------------------------------------------

## Le centre de la case `c` au sol, dans le repère de la pièce.
func centre_case(c: Vector2i) -> Vector3:
	var p := origine + (Vector2(c) + Vector2(0.5, 0.5)) * cote_case
	return Vector3(p.x, 0.0, p.y)


## La case sous le point `p` (repère de la pièce), ou Vector2i(-1, -1) hors de la grille.
func case_de(p: Vector3) -> Vector2i:
	var c := Vector2i(floori((p.x - origine.x) / cote_case), floori((p.z - origine.y) / cote_case))
	return c if dans_la_grille(c) else Vector2i(-1, -1)


func dans_la_grille(c: Vector2i) -> bool:
	return piece_de_case(c) >= 0


## Vrai si on peut poser quelque chose sur la case `c` (dans la grille, jamais prise d'office).
func case_utilisable(c: Vector2i) -> bool:
	return dans_la_grille(c) and not cases_prises.has(c)


func _calculer_cases_prises() -> void:
	cases_prises.clear()
	var porte := Vector2(interieur.point_porte.x, interieur.point_porte.z)
	var entree := Vector2(interieur.point_entree.x, interieur.point_entree.z)
	var atelier := Vector2.INF
	if interieur.miroir != Vector3.INF:
		var devant := Basis(Vector3.UP, interieur.angle_miroir).z * 0.8
		atelier = Vector2(interieur.miroir.x + devant.x, interieur.miroir.z + devant.z)
	for c in _toutes_les_cases():
		var p3 := centre_case(c)
		var p := Vector2(p3.x, p3.z)
		var prise := false
		for o in interieur.obstacles:
			if GrilleNavigation.dans_obstacle(o, p, cote_case * 0.4):
				prise = true
				break
		# La porte, le couloir jusqu'à l'entrée, l'entrée elle-même.
		if p.distance_to(porte) < 1.1 or p.distance_to(entree) < 0.6:
			prise = true
		if absf(p.x - porte.x) < 0.6 and p.y > entree.y - 0.4:
			prise = true
		# La place de l'atelier, devant le miroir.
		if atelier != Vector2.INF and p.distance_to(atelier) < 0.6:
			prise = true
		# Le passage entre deux pièces, et la case juste devant, de chaque côté.
		for o: Dictionary in interieur.ouvertures:
			var v := p - (o["centre"] as Vector2)
			if absf(v.dot(o["axe"])) < float(o["largeur"]) * 0.5 and absf(v.dot(o["normale"])) < cote_case:
				prise = true
		if prise:
			cases_prises[c] = true


## Toutes les cases de la maison, pièce après pièce, rangée après rangée.
func _toutes_les_cases(piece := -1) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for k in grilles.size():
		if piece >= 0 and k != piece:
			continue
		var r := grilles[k]
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				liste.append(Vector2i(x, z))
	return liste


## Les cases où l'on peut poser quelque chose (libres ou occupées), dans l'ordre : celles de la
## pièce `piece`, ou de toute la maison (-1 : la grande pièce d'abord, puis la chambre).
func cases_utilisables(piece := -1) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for c in _toutes_les_cases(piece):
		if not cases_prises.has(c):
			liste.append(c)
	return liste


## Les cases prises par un meuble fixe qui a un dessus plat (le lit) : on peut y poser un petit objet.
func _calculer_dessus_fixes() -> void:
	dessus_fixes.clear()
	for m: Dictionary in interieur.meubles:
		# « support »: false (la table de la bonbonnière) : rien ne se pose dessus.
		if not SUPPORTS.has(str(m["modele"])) or not bool(m.get("support", true)):
			continue
		var chemin := Interieur.DOSSIER_MEUBLES + str(m["modele"]) + ".glb"
		var t: Transform3D = m["modele_transformation"]
		var inverse := t.affine_inverse()
		for c: Vector2i in cases_prises:
			if piece_de_case(c) != int(m.get("piece", 0)):
				continue
			var local := inverse * centre_case(c)
			var d := dessus_local(chemin, local.x, local.z)
			if is_nan(d.x) or d.y < PLAT:
				continue
			var h := (t * Vector3(local.x, d.x, local.z)).y
			if h > 0.05 and h < HAUTEUR_MAX_DESSUS:
				dessus_fixes[c] = h


## Le dessus d'un modèle à la verticale du point (x, z) de son repère : Vector2(hauteur, composante
## verticale de la normale) du triangle le plus haut, ou Vector2(NAN, 0) si rien n'est dessous.
static func dessus_local(chemin: String, x: float, z: float) -> Vector2:
	var tris := _triangles_modele(chemin)
	var meilleur := Vector2(NAN, 0.0)
	var p := Vector2(x, z)
	for k in range(0, tris.size() - 2, 3):
		var a := tris[k]
		var b := tris[k + 1]
		var c := tris[k + 2]
		var a2 := Vector2(a.x, a.z)
		var v0 := Vector2(b.x, b.z) - a2
		var v1 := Vector2(c.x, c.z) - a2
		var v2 := p - a2
		var den := v0.x * v1.y - v1.x * v0.y
		if absf(den) < 1e-9:
			continue
		var u := (v2.x * v1.y - v1.x * v2.y) / den
		var v := (v0.x * v2.y - v2.x * v0.y) / den
		if u < -1e-5 or v < -1e-5 or u + v > 1.0 + 1e-5:
			continue
		var y := a.y + u * (b.y - a.y) + v * (c.y - a.y)
		if is_nan(meilleur.x) or y > meilleur.x:
			meilleur = Vector2(y, absf((b - a).cross(c - a).normalized().y))
	return meilleur


static func _triangles_modele(chemin: String) -> PackedVector3Array:
	if _triangles.has(chemin):
		return _triangles[chemin]
	var tris := PackedVector3Array()
	for m: Assembleur.Morceau in Assembleur.morceaux(chemin):
		var tableaux := m.maillage.surface_get_arrays(m.surface)
		var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
		var indices: Variant = tableaux[Mesh.ARRAY_INDEX]
		if indices == null or (indices as PackedInt32Array).is_empty():
			for s in sommets:
				tris.append(m.transformation * s)
		else:
			for i: int in indices:
				tris.append(m.transformation * sommets[i])
	_triangles[chemin] = tris
	return tris


# ---------------------------------------------------------------------------------------
# Inventaire
# ---------------------------------------------------------------------------------------

## « offert:id », « meuble:id » ou « objet:id » -> [genre, id].
static func decouper(cle: String) -> PackedStringArray:
	var morceaux := cle.split(":", true, 1)
	return morceaux if morceaux.size() == 2 else PackedStringArray(["", cle])


## Combien elle en a en tout (lot 8 : plus ce qu'elle a pris au Magasin de meubles).
func total(cle: String) -> int:
	var gi := decouper(cle)
	var n := 0
	match gi[0]:
		"offert":
			n = Reglages.EXEMPLAIRES_GRATUITS if offerts.has(gi[1]) else 0
		"meuble":
			n = Reglages.EXEMPLAIRES_GRATUITS + Sauvegarde.nombre_meubles(gi[1]) if Recompenses.MEUBLES.has(gi[1]) else 0
		"objet":
			n = Reglages.EXEMPLAIRES_GRATUITS + Sauvegarde.quantite(gi[1]) if ObjetsATrouver.NOMS.has(gi[1]) else 0
		"deco":
			n = Reglages.EXEMPLAIRES_GRATUITS if CatalogueDeco.connu(gi[1]) else 0
	return n + Sauvegarde.pris_au_magasin(cle) if n > 0 else 0


## Combien sont posés.
func poses(cle: String) -> int:
	var n := 0
	for o in objets:
		if o["cle"] == cle:
			n += 1
	return n


## Combien sont dans la réserve de Décorer : ni posés, ni dans un sac, ni sortis dehors.
func disponibles(cle: String) -> int:
	return total(cle) - poses(cle) - Bagages.hors_maison(cle)


## Tout ce qu'elle a (tout est gratuit) : [{ cle, nom, total, libres, categorie }], les meubles de la
## maison (offerts), puis les autres meubles, les objets de cuisine, de salle de bain et de chambre,
## puis les gourmandises. `categorie` (CatalogueDeco.CATEGORIES) : seulement celle-là ("" : tout).
func inventaire(categorie := "") -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for cle in toutes_les_cles(offerts):
		var c := CatalogueDeco.categorie(cle)
		if categorie != "" and c != categorie:
			continue
		liste.append({"cle": cle, "nom": nom(cle), "total": total(cle), "libres": disponibles(cle), "categorie": c})
	return liste


## Les clés de tout ce qu'on peut poser, dans l'ordre de Décorer : les meubles offerts (`offerts` ;
## vide : ceux de la section [meubler] de Ma maison), les autres meubles, puis les gourmandises.
## Le Magasin de meubles (lot 8) propose exactement ces objets.
static func toutes_les_cles(offerts_lus: PackedStringArray = PackedStringArray()) -> Array[String]:
	var ids := offerts_lus
	if ids.is_empty():
		var cfg := ConfigFile.new()
		cfg.load(Interieur.chemin_config(6))
		ids = PackedStringArray(cfg.get_value("meubler", "offerts", []))
	var cles: Array[String] = []
	for id in ids:
		cles.append("offert:" + id)
	var meubles := Recompenses.MEUBLES.keys()
	meubles.sort()
	for id: String in meubles:
		cles.append("meuble:" + id)
	for id in CatalogueDeco.catalogue():
		cles.append("deco:" + id)
	for id: String in ObjetsATrouver.catalogue():
		cles.append("objet:" + id)
	return cles


static func nom(cle: String) -> String:
	var gi := decouper(cle)
	match gi[0]:
		"offert":
			return NOMS_OFFERTS.get(gi[1], gi[1])
		"meuble":
			return Recompenses.nom_meuble(gi[1])
		"objet":
			return ObjetsATrouver.nom(gi[1])
		"deco":
			return CatalogueDeco.nom(gi[1])
	return cle


## Le modèle 3D d'un élément (GLB du Furniture Kit ou du Food Kit).
static func chemin_modele(cle: String) -> String:
	var gi := decouper(cle)
	if gi[0] == "objet":
		return ObjetsATrouver.chemin(gi[1])
	if gi[0] == "deco":
		return CatalogueDeco.chemin(gi[1])
	return Interieur.DOSSIER_MEUBLES + gi[1] + ".glb"


## La vignette d'un élément (dessinée une fois par outils/vignettes_maison.gd), ou null.
static func vignette(cle: String) -> Texture2D:
	var chemin := DOSSIER_VIGNETTES + decouper(cle)[1] + ".png"
	return load(chemin) as Texture2D if ResourceLoader.exists(chemin) else null


# ---------------------------------------------------------------------------------------
# Poser, déplacer, tourner, ranger
# ---------------------------------------------------------------------------------------

## Vrai si `cle` vient du Food Kit (gourmandise, vaisselle) : réduit à TAILLE_OBJET, couleurs de la
## « colormap » du pack.
static func est_food(cle: String) -> bool:
	var gi := decouper(cle)
	return gi[0] == "objet" or (gi[0] == "deco" and CatalogueDeco.du_food_kit(gi[1]))


## Vrai si `cle` est un petit objet, qui peut se poser sur un meuble (et aller dans un sac).
static func est_petit(cle: String) -> bool:
	var gi := decouper(cle)
	if est_food(cle):
		return true
	return ((gi[0] == "offert" or gi[0] == "meuble") and PETITS.has(gi[1])) \
			or (gi[0] == "deco" and CatalogueDeco.PETITS.has(gi[1]))


## Vrai si `cle` est un meuble dont le dessus porte un petit objet.
static func est_support(cle: String) -> bool:
	var gi := decouper(cle)
	return (gi[0] == "offert" or gi[0] == "meuble" or (gi[0] == "deco" and not est_food(cle))) and SUPPORTS.has(gi[1])


## Vrai si `cle` est un objet long (deux cases : LONGS).
static func est_long(cle: String) -> bool:
	var gi := decouper(cle)
	return gi[0] == "deco" and LONGS.has(gi[1])


## La deuxième case d'un objet long posé en `c` avec ce quart de tour (le long de son axe x tourné) ;
## pour un autre objet, `c` lui-même.
static func case_suivante(cle: String, c: Vector2i, angle: int) -> Vector2i:
	if not est_long(cle):
		return c
	return c + [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)][posmod(angle, 4)]


## Vrai si l'objet posé `o` couvre la case `c` (au sol, ou sur le meuble de la case).
static func couvre(o: Dictionary, c: Vector2i) -> bool:
	return o["case"] == c or (not o["dessus"] and case_suivante(o["cle"], o["case"], o["angle"]) == c)


## L'indice de l'objet posé au sol sur la case `c` (un objet long couvre deux cases), ou -1.
func objet_en(c: Vector2i) -> int:
	for i in objets.size():
		if not objets[i]["dessus"] and couvre(objets[i], c):
			return i
	return -1


## L'indice de l'objet posé sur le meuble de la case `c` (posé ou fixe), ou -1.
func objet_dessus(c: Vector2i) -> int:
	for i in objets.size():
		if objets[i]["case"] == c and objets[i]["dessus"]:
			return i
	return -1


## L'objet que le doigt prend sur la case `c` : celui du dessus s'il y en a un, sinon celui du sol.
func objet_touche(c: Vector2i) -> int:
	var i := objet_dessus(c)
	return i if i >= 0 else objet_en(c)


func case_libre(c: Vector2i) -> bool:
	return case_utilisable(c) and objet_en(c) < 0


## Les cases dont le meuble (posé ou fixe) a un dessus, dans la pièce `piece` (-1 : partout).
func cases_avec_dessus(piece := -1) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for c: Vector2i in dessus_fixes:
		if piece < 0 or piece_de_case(c) == piece:
			liste.append(c)
	for o in objets:
		if not o["dessus"] and est_support(o["cle"]) and (piece < 0 or piece_de_case(o["case"]) == piece):
			liste.append(o["case"])
	return liste


## La hauteur (m au-dessus du sol) du dessus sur la case `c` : celui du meuble posé au sol s'il porte
## (`sans` : un objet à ne pas compter, celui qu'on déplace), sinon celui d'un meuble fixe ; NAN si
## rien sur cette case ne peut porter un objet.
func hauteur_dessus(c: Vector2i, sans := -1) -> float:
	var i := objet_en(c)
	if i >= 0 and i != sans:
		return hauteur_dessus_meuble(objets[i]["cle"]) if est_support(objets[i]["cle"]) else NAN
	return float(dessus_fixes.get(c, NAN))


## La hauteur du dessus du meuble `cle` posé dans une case (m au-dessus du sol), calculée sur son
## modèle au centre de la case (repli : le haut de sa boîte).
func hauteur_dessus_meuble(cle: String) -> float:
	if _hauteurs.has(cle):
		return _hauteurs[cle]
	var chemin := chemin_modele(cle)
	var boite := Assembleur.boite_modele(chemin)
	var t := transformation(cle, Vector2i.ZERO, 0)
	var centre := boite.get_center()
	var d := dessus_local(chemin, centre.x, centre.z)
	var y := boite.end.y if is_nan(d.x) else d.x
	var h := (t * Vector3(centre.x, y, centre.z)).y - centre_case(Vector2i.ZERO).y
	_hauteurs[cle] = h
	return h


## Où `cle` peut aller sur la case `c` (`sans` : l'objet qu'on déplace, ignoré) : SOL, DESSUS (un
## petit objet sur un meuble qui a une place libre) ou IMPOSSIBLE. Un objet long (avec ce quart de tour ;
## -1 : celui de l'objet `sans`, sinon 0) a besoin de ses deux cases au sol, dans la même pièce.
func place_libre(cle: String, c: Vector2i, sans := -1, angle := -1) -> int:
	if not dans_la_grille(c):
		return IMPOSSIBLE
	if est_long(cle):
		if angle < 0:
			angle = int(objets[sans]["angle"]) if sans >= 0 and sans < objets.size() else 0
		var c2 := case_suivante(cle, c, angle)
		for k in [c, c2]:
			var o := objet_en(k)
			if not case_utilisable(k) or piece_de_case(k) != piece_de_case(c) or (o >= 0 and o != sans):
				return IMPOSSIBLE
		return SOL
	var sol := objet_en(c)
	if case_utilisable(c) and (sol < 0 or sol == sans):
		return SOL
	if est_petit(cle) and not is_nan(hauteur_dessus(c, sans)):
		var d := objet_dessus(c)
		if d < 0 or d == sans:
			return DESSUS
	return IMPOSSIBLE


## Pose un exemplaire de `cle` sur la case `c` (« taper pour poser ») : au sol si la case est libre,
## sinon sur le meuble de la case si c'est un petit objet et qu'il y a une place. Vrai si c'est fait.
func poser(cle: String, c: Vector2i, angle := 0) -> bool:
	var place := place_libre(cle, c, -1, posmod(angle, 4))
	if place == IMPOSSIBLE or disponibles(cle) <= 0:
		return false
	objets.append({"cle": cle, "case": c, "angle": posmod(angle, 4), "dessus": place == DESSUS})
	_apres_changement()
	return true


## Déplace l'objet `i` sur la case `c` (« glisser pour déplacer ») : au sol, ou sur un meuble pour
## un petit objet. Un meuble emporte ce qu'il porte. Vrai si c'est fait.
func deplacer(i: int, c: Vector2i) -> bool:
	if i < 0 or i >= objets.size():
		return false
	var o := objets[i]
	var place := place_libre(o["cle"], c, i)
	if place == IMPOSSIBLE:
		return false
	if o["case"] == c and (place == DESSUS) == bool(o["dessus"]):
		return true
	var porte := -1 if o["dessus"] else objet_dessus(o["case"])
	o["case"] = c
	o["dessus"] = place == DESSUS
	if porte >= 0 and porte != i:
		objets[porte]["case"] = c
	_apres_changement()
	return true


## Montre l'objet `i` sur la case `c` pendant qu'on le glisse (rien n'est écrit) ; `i` = -1 : fini.
func apercu(i: int, c: Vector2i) -> void:
	var nouveau := {} if i < 0 or i >= objets.size() else {"indice": i, "case": c}
	if nouveau == _apercu:
		return
	_apercu = nouveau
	_reconstruire()


## Un quart de tour (toucher un objet posé). Un objet long tourne autour de sa première case, jusqu'au
## prochain quart de tour où sa deuxième case est libre (sinon il ne tourne pas).
func tourner(i: int) -> void:
	if i < 0 or i >= objets.size():
		return
	var angle := int(objets[i]["angle"])
	for k in range(1, 4 if est_long(objets[i]["cle"]) else 2):
		if not est_long(objets[i]["cle"]) or place_libre(objets[i]["cle"], objets[i]["case"], i, posmod(angle + k, 4)) == SOL:
			objets[i]["angle"] = posmod(angle + k, 4)
			_apres_changement()
			return


## L'objet que porte l'objet `i` (posé au sol, sur sa case), ou -1.
func porte_par(i: int) -> int:
	if i < 0 or i >= objets.size() or objets[i]["dessus"]:
		return -1
	return objet_dessus(objets[i]["case"])


## Range l'objet `i` dans l'inventaire (« appui long pour ranger ») ; ce qu'il porte est rangé avec
## lui (remis dans la réserve). Renvoie la clé de l'objet `i`.
func ranger(i: int) -> String:
	if i < 0 or i >= objets.size():
		return ""
	var cle: String = objets[i]["cle"]
	var porte := porte_par(i)
	if porte > i:
		objets.remove_at(porte)
	objets.remove_at(i)
	if porte >= 0 and porte < i:
		objets.remove_at(porte)
	_apres_changement()
	return cle


## Retire l'objet posé `i` de Ma maison sans le remettre dans la réserve (il part dans un sac : c'est
## l'appelant qui l'y met, dans le même lot d'écriture, Sauvegarde.par_lot()). Seulement un petit objet,
## qui ne porte rien. Renvoie sa clé ("" si rien).
func retirer(i: int) -> String:
	if i < 0 or i >= objets.size() or not est_petit(objets[i]["cle"]) or porte_par(i) >= 0:
		return ""
	var cle: String = objets[i]["cle"]
	caches.erase(cle_cache(objets[i]))
	objets.remove_at(i)
	_apres_changement()
	return cle


## Lot « Sac à dos… » : la case où poser `cle` sorti d'un sac par la joueuse en `p` (repère de la
## maison), tournée vers `devant` : dans sa pièce, la plus proche du point à 0,7 m devant elle, sans
## être sous ses pieds, à 1,6 m au plus, au sol ou sur un meuble (place_libre()) ; Vector2i(-1, -1) si
## rien ne va (elle avance un peu et réessaie).
func case_pour_sortir(cle: String, p: Vector3, devant: Vector3) -> Vector2i:
	var ici := case_de(p)
	var piece := piece_de_case(ici)
	if piece < 0:
		return Vector2i(-1, -1)
	devant.y = 0.0
	devant = devant.normalized() if devant.length() > 0.01 else Vector3.BACK
	var vise := p + devant * 0.7
	var meilleure := Vector2i(-1, -1)
	var meilleur := INF
	for c in _toutes_les_cases(piece):
		if c == ici:
			continue
		var centre := centre_case(c)
		var v := Vector3(centre.x - p.x, 0.0, centre.z - p.z)
		if v.length() > 1.6 or place_libre(cle, c) == IMPOSSIBLE:
			continue
		# Derrière elle, ça compte double : on préfère ce qui est devant.
		var d := Vector2(centre.x - vise.x, centre.z - vise.z).length() * (2.0 if v.dot(devant) < 0.0 else 1.0)
		if d < meilleur:
			meilleur = d
			meilleure = c
	return meilleure


## L'indice de l'objet posé dont la clé de cache (cle_cache()) est `id`, ou -1.
func indice_de(id: String) -> int:
	for i in objets.size():
		if cle_cache(objets[i]) == id:
			return i
	return -1


func _apres_changement() -> void:
	_enregistrer()
	_reconstruire()
	change.emit()


## Écrit ce qui est posé : chaque objet garde sa pièce et sa case dans la grille de cette pièce.
func _enregistrer() -> void:
	var bruts: Array = []
	for o in objets:
		var k := maxi(0, piece_de_case(o["case"]))
		var c: Vector2i = o["case"] - grilles[k].position
		bruts.append({"cle": o["cle"], "piece": k, "case": [c.x, c.y], "angle": o["angle"], "dessus": o["dessus"]})
	Sauvegarde.garder_placements(bruts)


## La case de la maison de la case `local` de la pièce `k` (Vector2i(-1, -1) si elle n'y est pas).
func case_de_piece(k: int, local: Vector2i) -> Vector2i:
	if k < 0 or k >= grilles.size() or not Rect2i(Vector2i.ZERO, grilles[k].size).has_point(local):
		return Vector2i(-1, -1)
	return grilles[k].position + local


## Relit ce qui est posé ; oublie ce qui n'est plus possible (et l'écrit, seulement dans ce cas).
## D'abord ce qui est au sol, puis ce qui est sur un meuble (il faut le meuble) ; l'ordre est gardé.
func _relire() -> void:
	objets.clear()
	var bruts := Sauvegarde.placements()
	var gardes := {}
	# Ce qui est dans un sac ou dehors compte déjà (un objet n'est qu'à un seul endroit).
	var comptes := {}
	for o in bruts:
		var cle_o := str(o["cle"])
		if not comptes.has(cle_o):
			comptes[cle_o] = Bagages.hors_maison(cle_o)
	for passe in [false, true]:
		for k in bruts.size():
			var o: Dictionary = bruts[k]
			if bool(o.get("dessus", false)) != passe:
				continue
			var c := case_de_piece(int(o.get("piece", 0)), Vector2i(int(o["case"][0]), int(o["case"][1])))
			var cle := str(o["cle"])
			if not dans_la_grille(c):
				continue
			var n := int(comptes.get(cle, 0))
			if n >= total(cle):
				continue
			if passe and (not est_petit(cle) or is_nan(hauteur_dessus(c)) or objet_dessus(c) >= 0):
				continue
			if not passe and not case_libre(c):
				continue
			if not passe and est_long(cle) and place_libre(cle, c, -1, posmod(int(o["angle"]), 4)) != SOL:
				continue
			comptes[cle] = n + 1
			gardes[k] = true
			objets.append({"cle": cle, "case": c, "angle": posmod(int(o["angle"]), 4), "dessus": passe, "_rang": k})
	objets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["_rang"] < b["_rang"])
	for o in objets:
		o.erase("_rang")
	if gardes.size() < bruts.size():
		_enregistrer()


# ---------------------------------------------------------------------------------------
# Rendu
# ---------------------------------------------------------------------------------------

## Transformation d'un objet posé : le centre de sa base au centre de la case, réduit pour tenir
## dans la case, tourné de `angle` quarts de tour (0 : le devant vers la porte). `dessus` : posé à
## `hauteur` m, sur un meuble (plus petit qu'au sol).
func transformation(cle: String, c: Vector2i, angle: int, dessus := false, hauteur_base := 0.0) -> Transform3D:
	var chemin := chemin_modele(cle)
	var boite := Assembleur.boite_modele(chemin)
	var echelle: float
	var centre := centre_case(c)
	if est_food(cle):
		var plus_grand := maxf(boite.size.x, maxf(boite.size.y, boite.size.z))
		echelle = (TAILLE_OBJET_DESSUS if dessus else TAILLE_OBJET) / maxf(plus_grand, 0.01)
	elif est_long(cle) and not dessus:
		# Deux cases dans sa longueur (x du modèle), une dans sa largeur.
		echelle = minf(ECHELLE_MAX, minf(2.0 * cote_case * REMPLISSAGE / maxf(boite.size.x, 0.01), cote_case * REMPLISSAGE / maxf(boite.size.z, 0.01)))
		centre = (centre + centre_case(case_suivante(cle, c, angle))) * 0.5
	else:
		var emprise := maxf(boite.size.x, boite.size.z)
		if dessus:
			echelle = minf(ECHELLE_DESSUS_MAX, cote_case * EMPRISE_DESSUS / maxf(emprise, 0.01))
		else:
			echelle = minf(ECHELLE_MAX, cote_case * REMPLISSAGE / maxf(emprise, 0.01))
	var base := Basis(Vector3.UP, angle * PI * 0.5).scaled(Vector3.ONE * echelle)
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	return Transform3D(base, centre + Vector3(0, DECOLLEMENT + hauteur_base, 0) - base * centre_bas)


## La transformation de l'objet posé `i`, tel qu'il est montré (pendant un glissé, l'objet glissé
## et ce qu'il porte sont sur la case visée).
func transformation_de(i: int) -> Transform3D:
	var o := objets[i]
	var c: Vector2i = o["case"]
	var dessus: bool = o["dessus"]
	var h := 0.0
	var k: int = _apercu.get("indice", -1)
	if k == i:
		var place := place_libre(o["cle"], _apercu["case"], i)
		if place != IMPOSSIBLE:
			c = _apercu["case"]
			dessus = place == DESSUS
	elif dessus and k >= 0 and not objets[k]["dessus"] and objets[k]["case"] == c \
			and place_libre(objets[k]["cle"], _apercu["case"], k) == SOL:
		# Porté par le meuble qu'on glisse : il le suit.
		return transformation(o["cle"], _apercu["case"], o["angle"], true, hauteur_dessus_meuble(objets[k]["cle"]))
	if dessus:
		h = hauteur_dessus(c, i)
		if is_nan(h):
			h = 0.0
	return transformation(o["cle"], c, o["angle"], dessus, h)


## Le haut d'un objet posé (m au-dessus du sol), tel qu'il est montré.
func hauteur(i: int) -> float:
	var t := transformation_de(i)
	return (t * Assembleur.boite_modele(chemin_modele(objets[i]["cle"]))).end.y


## Compagnons (lot 4) : le plus haut des objets posés (m au-dessus du sol) sous un corps de rayon
## `marge` centré en `p` (repère de la maison), 0 s'il n'y a rien. Les objets posés n'ont pas de
## collision : c'est ainsi que les compagnons les évitent. Hauteur de chaque case gardée jusqu'au
## prochain changement.
func haut_objets(p: Vector3, marge := 0.0) -> float:
	var haut := 0.0
	for d in [Vector2.ZERO, Vector2(marge, 0), Vector2(-marge, 0), Vector2(0, marge), Vector2(0, -marge)]:
		var c := case_de(p + Vector3(d.x, 0.0, d.y))
		if c == Vector2i(-1, -1):
			continue
		if not _hauts_cases.has(c):
			var h := 0.0
			for i in objets.size():
				if couvre(objets[i], c):
					h = maxf(h, hauteur(i))
			_hauts_cases[c] = h
		haut = maxf(haut, float(_hauts_cases[c]))
	return haut


func _reconstruire() -> void:
	_hauts_cases.clear()
	if is_instance_valid(_maillage):
		remove_child(_maillage)
		_maillage.free()
	_maillage = null
	if objets.is_empty():
		return
	var a := Assembleur.new()
	# Les gourmandises : couleurs lues dans la colormap du pack et mises dans les sommets, sans
	# texture (comme les objets des cachettes, ObjetsATrouver.instance()) ; repli sur la texture.
	var palette := ObjetsATrouver.palette()
	if palette == null:
		var matiere := ObjetsATrouver.matiere()
		if matiere:
			a.garder_matiere(matiere.resource_name, matiere)
	for i in objets.size():
		var cle: String = objets[i]["cle"]
		if caches.has(cle_cache(objets[i])):
			continue
		# Les tapis et les coussins prennent les couleurs de la pièce où ils sont.
		a.couleurs = _palettes[clampi(piece_de_case(objets[i]["case"]), 0, _palettes.size() - 1)]
		a.ajouter_modele(chemin_modele(cle), transformation_de(i), Color.WHITE, palette if est_food(cle) else null)
	_maillage = a.instance("ObjetsPoses")
	if _maillage:
		add_child(_maillage)


## La clé d'un objet posé pour `caches` (et les lampes allumées d'ActionsMaison) : ce qu'il est et sa place.
static func cle_cache(o: Dictionary) -> String:
	return "%s@%d,%d,%s" % [o["cle"], o["case"].x, o["case"].y, o["dessus"]]


## Cache (ou remontre) un objet posé un instant (rien n'est écrit dans la sauvegarde).
func cacher(cle: String, oui: bool) -> void:
	if oui == caches.has(cle):
		return
	if oui:
		caches[cle] = true
	else:
		caches.erase(cle)
	_reconstruire()


## Nombre de surfaces dessinées pour les objets posés (budget).
func surfaces() -> int:
	return _maillage.mesh.get_surface_count() if is_instance_valid(_maillage) else 0


## Montre (ou cache) la grille de la pièce `piece` (-1 : toutes) : un carré clair par case utilisable.
func afficher_grille(oui: bool, piece := -1) -> void:
	if oui and piece != _piece_grille:
		afficher_grille(false)
	_piece_grille = piece
	if not oui:
		if is_instance_valid(_grille):
			remove_child(_grille)
			_grille.queue_free()
		if is_instance_valid(_surlignage):
			remove_child(_surlignage)
			_surlignage.queue_free()
		_grille = null
		_surlignage = null
		return
	if is_instance_valid(_grille):
		return
	var sommets := PackedVector3Array()
	var couleurs := PackedColorArray()
	var marge := cote_case * 0.06
	# Les cases du sol, puis celles du dessus d'un meuble fixe (le lit), à sa hauteur.
	var cases := cases_utilisables(piece)
	for c: Vector2i in dessus_fixes:
		if piece < 0 or piece_de_case(c) == piece:
			cases.append(c)
	for c in cases:
		var p := centre_case(c) + Vector3(0, 0.012 + float(dessus_fixes.get(c, 0.0)), 0)
		var d := cote_case * 0.5 - marge
		var teinte := Color(1, 1, 1, 0.42) if (c.x + c.y) % 2 == 0 else Color(1, 0.93, 0.97, 0.36)
		for q in [Vector3(-d, 0, -d), Vector3(d, 0, -d), Vector3(d, 0, d), Vector3(-d, 0, -d), Vector3(d, 0, d), Vector3(-d, 0, d)]:
			sommets.append(p + q)
			couleurs.append(teinte)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sommets
	arrays[Mesh.ARRAY_COLOR] = couleurs
	var maillage := ArrayMesh.new()
	maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	maillage.surface_set_material(0, m)
	_grille = MeshInstance3D.new()
	_grille.name = "Grille"
	_grille.mesh = maillage
	_grille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grille)
	var carre := PlaneMesh.new()
	carre.size = Vector2.ONE * (cote_case - marge)
	var ms := StandardMaterial3D.new()
	ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ms.no_depth_test = true
	ms.render_priority = 1
	carre.material = ms
	_surlignage = MeshInstance3D.new()
	_surlignage.name = "Surlignage"
	_surlignage.mesh = carre
	_surlignage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surlignage.visible = false
	add_child(_surlignage)


## Surligne la case `c` (Vector2i(-1, -1) : rien) : vert doux si on peut y poser, rose sinon ;
## `force` (0 à 1) fonce la couleur (appui long qui se remplit).
func surligner(c: Vector2i, possible := true, force := 0.0) -> void:
	if not is_instance_valid(_surlignage):
		return
	_surlignage.visible = dans_la_grille(c)
	if not _surlignage.visible:
		return
	_surlignage.position = centre_case(c) + Vector3(0, 0.02 + float(dessus_fixes.get(c, 0.0)), 0)
	var couleur := Color(0.55, 0.85, 0.6, 0.55) if possible else Color(1.0, 0.55, 0.7, 0.55)
	if force > 0.0:
		couleur = couleur.lerp(Color(1.0, 0.62, 0.3, 0.8), clampf(force, 0.0, 1.0))
	(_surlignage.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = couleur


func case_surlignee() -> Vector2i:
	if not is_instance_valid(_surlignage) or not _surlignage.visible:
		return Vector2i(-1, -1)
	return case_de(_surlignage.position)
