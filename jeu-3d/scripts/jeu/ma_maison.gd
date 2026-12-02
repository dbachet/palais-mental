class_name MaMaison
extends Node3D
## Ma maison meublée (jeu libre, étape 7 ; PLAN §3) : une grille posée sur le sol de la maison 6,
## où elle pose ses meubles et ses objets.
## - L'inventaire : les meubles offerts d'emblée (`offerts` de la section [meubler] de
##   maison_6.cfg, un de chaque), les meubles gagnés aux niveaux (Sauvegarde.meubles) et les
##   objets trouvés en Découvrir ou dans un coffre rare (Sauvegarde.sac). On ne pose pas plus
##   d'exemplaires qu'on en a.
## - Une case porte un seul objet. Les cases prises par un meuble fixe, le miroir et la place de
##   l'atelier devant lui, la porte et l'entrée ne sont jamais proposées.
## - Chaque objet est réduit pour tenir dans sa case (les grands meubles deviennent des modèles
##   réduits) ; un quart de tour à la fois. Pas de collision : elle ne peut jamais se coincer.
## - Tout ce qui est posé est écrit tout de suite dans la Sauvegarde (« maison », schéma 4) et
##   relu à chaque entrée ; une entrée devenue impossible (case prise, objet qu'elle n'a plus) est
##   oubliée.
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
## Côté d'une case (m), nombre de colonnes (x) et de rangées (z), coin nord-ouest de la grille.
var cote_case := 0.75
var colonnes := 8
var rangees := 8
var origine := Vector2.ZERO
## Les meubles offerts (identifiants), dans l'ordre du fichier.
var offerts: PackedStringArray = []
## Les cases qu'on ne propose jamais : Vector2i -> true.
var cases_prises := {}
## Ce qui est posé : [{ cle: String, case: Vector2i, angle: int (quarts de tour) }].
var objets: Array[Dictionary] = []

var _maillage: MeshInstance3D
var _grille: MeshInstance3D
var _surlignage: MeshInstance3D
var _palette := {}
## Pendant un glissé : l'objet glissé est montré sur la case visée ({ indice, case }), sans rien écrire.
var _apercu := {}


## Ma maison meublée, dans l'intérieur `i` (la maison 6). Lit la grille et ce qui est posé.
static func creer(i: Interieur) -> MaMaison:
	var m := MaMaison.new()
	m.name = "MaMaison"
	m.interieur = i
	m._lire_config()
	m._calculer_cases_prises()
	m._relire()
	m._reconstruire()
	return m


func _lire_config() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Interieur.chemin_config(interieur.numero))
	cote_case = float(cfg.get_value("meubler", "case", 0.75))
	offerts = PackedStringArray(cfg.get_value("meubler", "offerts", []))
	var section := interieur.pieces[0] if not interieur.pieces.is_empty() else "rez"
	_palette = Interieur.PALETTE_MEUBLES.duplicate()
	_palette["carpet"] = cfg.get_value(section, "accent", Color(1.0, 0.7, 0.78))
	_palette["carpetBlue"] = cfg.get_value(section, "accent2", Color(0.7, 0.82, 1.0))
	_palette["carpetDarker"] = (_palette["carpet"] as Color).darkened(0.15)
	colonnes = int(floor(interieur.taille.x / cote_case + 0.001))
	rangees = int(floor(interieur.taille.z / cote_case + 0.001))
	origine = -Vector2(colonnes, rangees) * cote_case * 0.5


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
	return c.x >= 0 and c.y >= 0 and c.x < colonnes and c.y < rangees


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
	for x in colonnes:
		for z in rangees:
			var c := Vector2i(x, z)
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
			if prise:
				cases_prises[c] = true


## Les cases où l'on peut poser quelque chose (libres ou occupées), dans l'ordre.
func cases_utilisables() -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for z in rangees:
		for x in colonnes:
			if not cases_prises.has(Vector2i(x, z)):
				liste.append(Vector2i(x, z))
	return liste


# ---------------------------------------------------------------------------------------
# Inventaire
# ---------------------------------------------------------------------------------------

## « offert:id », « meuble:id » ou « objet:id » -> [genre, id].
static func decouper(cle: String) -> PackedStringArray:
	var morceaux := cle.split(":", true, 1)
	return morceaux if morceaux.size() == 2 else PackedStringArray(["", cle])


## Combien elle en a en tout.
func total(cle: String) -> int:
	var gi := decouper(cle)
	match gi[0]:
		"offert":
			return 1 if offerts.has(gi[1]) else 0
		"meuble":
			return Sauvegarde.nombre_meubles(gi[1]) if Recompenses.MEUBLES.has(gi[1]) else 0
		"objet":
			return Sauvegarde.quantite(gi[1]) if ObjetsATrouver.NOMS.has(gi[1]) else 0
	return 0


## Combien sont posés.
func poses(cle: String) -> int:
	var n := 0
	for o in objets:
		if o["cle"] == cle:
			n += 1
	return n


func disponibles(cle: String) -> int:
	return total(cle) - poses(cle)


## Tout ce qu'elle a : [{ cle, nom, total, libres }], meubles offerts, puis gagnés, puis objets.
func inventaire() -> Array[Dictionary]:
	var cles: Array[String] = []
	for id in offerts:
		cles.append("offert:" + id)
	var meubles := Recompenses.MEUBLES.keys()
	meubles.sort()
	for id: String in meubles:
		if Sauvegarde.nombre_meubles(id) > 0:
			cles.append("meuble:" + id)
	for id: String in ObjetsATrouver.catalogue():
		if Sauvegarde.quantite(id) > 0:
			cles.append("objet:" + id)
	var liste: Array[Dictionary] = []
	for cle in cles:
		liste.append({"cle": cle, "nom": nom(cle), "total": total(cle), "libres": disponibles(cle)})
	return liste


static func nom(cle: String) -> String:
	var gi := decouper(cle)
	match gi[0]:
		"offert":
			return NOMS_OFFERTS.get(gi[1], gi[1])
		"meuble":
			return Recompenses.nom_meuble(gi[1])
		"objet":
			return ObjetsATrouver.nom(gi[1])
	return cle


## Le modèle 3D d'un élément (GLB du Furniture Kit ou du Food Kit).
static func chemin_modele(cle: String) -> String:
	var gi := decouper(cle)
	if gi[0] == "objet":
		return ObjetsATrouver.chemin(gi[1])
	return Interieur.DOSSIER_MEUBLES + gi[1] + ".glb"


## La vignette d'un élément (dessinée une fois par outils/vignettes_maison.gd), ou null.
static func vignette(cle: String) -> Texture2D:
	var chemin := DOSSIER_VIGNETTES + decouper(cle)[1] + ".png"
	return load(chemin) as Texture2D if ResourceLoader.exists(chemin) else null


# ---------------------------------------------------------------------------------------
# Poser, déplacer, tourner, ranger
# ---------------------------------------------------------------------------------------

## L'indice de l'objet posé sur la case `c`, ou -1.
func objet_en(c: Vector2i) -> int:
	for i in objets.size():
		if objets[i]["case"] == c:
			return i
	return -1


func case_libre(c: Vector2i) -> bool:
	return case_utilisable(c) and objet_en(c) < 0


## Pose un exemplaire de `cle` sur la case `c` (« taper pour poser »). Vrai si c'est fait.
func poser(cle: String, c: Vector2i, angle := 0) -> bool:
	if not case_libre(c) or disponibles(cle) <= 0:
		return false
	objets.append({"cle": cle, "case": c, "angle": posmod(angle, 4)})
	_apres_changement()
	return true


## Déplace l'objet `i` sur la case `c` (« glisser pour déplacer »). Vrai si c'est fait.
func deplacer(i: int, c: Vector2i) -> bool:
	if i < 0 or i >= objets.size():
		return false
	if objets[i]["case"] == c:
		return true
	if not case_libre(c):
		return false
	objets[i]["case"] = c
	_apres_changement()
	return true


## Montre l'objet `i` sur la case `c` pendant qu'on le glisse (rien n'est écrit) ; `i` = -1 : fini.
func apercu(i: int, c: Vector2i) -> void:
	var nouveau := {} if i < 0 or i >= objets.size() else {"indice": i, "case": c}
	if nouveau == _apercu:
		return
	_apercu = nouveau
	_reconstruire()


## Un quart de tour (toucher un objet posé).
func tourner(i: int) -> void:
	if i < 0 or i >= objets.size():
		return
	objets[i]["angle"] = posmod(int(objets[i]["angle"]) + 1, 4)
	_apres_changement()


## Range l'objet `i` dans l'inventaire (« appui long pour ranger »).
func ranger(i: int) -> String:
	if i < 0 or i >= objets.size():
		return ""
	var cle: String = objets[i]["cle"]
	objets.remove_at(i)
	_apres_changement()
	return cle


func _apres_changement() -> void:
	_enregistrer()
	_reconstruire()
	change.emit()


func _enregistrer() -> void:
	var bruts: Array = []
	for o in objets:
		bruts.append({"cle": o["cle"], "case": [o["case"].x, o["case"].y], "angle": o["angle"]})
	Sauvegarde.garder_placements(bruts)


## Relit ce qui est posé ; oublie ce qui n'est plus possible (et l'écrit, seulement dans ce cas).
func _relire() -> void:
	objets.clear()
	var oublie := false
	var comptes := {}
	for o: Dictionary in Sauvegarde.placements():
		var c := Vector2i(int(o["case"][0]), int(o["case"][1]))
		var cle := str(o["cle"])
		var n := int(comptes.get(cle, 0))
		if not case_libre(c) or n >= total(cle):
			oublie = true
			continue
		comptes[cle] = n + 1
		objets.append({"cle": cle, "case": c, "angle": posmod(int(o["angle"]), 4)})
	if oublie:
		_enregistrer()


# ---------------------------------------------------------------------------------------
# Rendu
# ---------------------------------------------------------------------------------------

## Transformation d'un objet posé : le centre de sa base au centre de la case, réduit pour tenir
## dans la case, tourné de `angle` quarts de tour (0 : le devant vers la porte).
func transformation(cle: String, c: Vector2i, angle: int) -> Transform3D:
	var chemin := chemin_modele(cle)
	var boite := Assembleur.boite_modele(chemin)
	var echelle: float
	if decouper(cle)[0] == "objet":
		var plus_grand := maxf(boite.size.x, maxf(boite.size.y, boite.size.z))
		echelle = TAILLE_OBJET / maxf(plus_grand, 0.01)
	else:
		var emprise := maxf(boite.size.x, boite.size.z)
		echelle = minf(ECHELLE_MAX, cote_case * REMPLISSAGE / maxf(emprise, 0.01))
	var base := Basis(Vector3.UP, angle * PI * 0.5).scaled(Vector3.ONE * echelle)
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	return Transform3D(base, centre_case(c) + Vector3(0, DECOLLEMENT, 0) - base * centre_bas)


## Hauteur d'un objet posé (m), pour placer le doigt dessus et surligner.
func hauteur(i: int) -> float:
	var o := objets[i]
	var t := transformation(o["cle"], o["case"], o["angle"])
	return (t * Assembleur.boite_modele(chemin_modele(o["cle"]))).size.y


func _reconstruire() -> void:
	if is_instance_valid(_maillage):
		remove_child(_maillage)
		_maillage.free()
	_maillage = null
	if objets.is_empty():
		return
	var a := Assembleur.new()
	a.couleurs = _palette
	var matiere := ObjetsATrouver.matiere()
	if matiere:
		a.garder_matiere(matiere.resource_name, matiere)
	for i in objets.size():
		var o := objets[i]
		var c: Vector2i = _apercu["case"] if _apercu.get("indice", -1) == i else o["case"]
		a.ajouter_modele(chemin_modele(o["cle"]), transformation(o["cle"], c, o["angle"]))
	_maillage = a.instance("ObjetsPoses")
	if _maillage:
		add_child(_maillage)


## Nombre de surfaces dessinées pour les objets posés (budget).
func surfaces() -> int:
	return _maillage.mesh.get_surface_count() if is_instance_valid(_maillage) else 0


## Montre (ou cache) la grille : un carré clair par case utilisable.
func afficher_grille(oui: bool) -> void:
	if not oui:
		if is_instance_valid(_grille):
			_grille.queue_free()
		if is_instance_valid(_surlignage):
			_surlignage.queue_free()
		_grille = null
		_surlignage = null
		return
	if is_instance_valid(_grille):
		return
	var sommets := PackedVector3Array()
	var couleurs := PackedColorArray()
	var marge := cote_case * 0.06
	for c in cases_utilisables():
		var p := centre_case(c) + Vector3(0, 0.012, 0)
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
	_surlignage.position = centre_case(c) + Vector3(0, 0.02, 0)
	var couleur := Color(0.55, 0.85, 0.6, 0.55) if possible else Color(1.0, 0.55, 0.7, 0.55)
	if force > 0.0:
		couleur = couleur.lerp(Color(1.0, 0.62, 0.3, 0.8), clampf(force, 0.0, 1.0))
	(_surlignage.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = couleur


func case_surlignee() -> Vector2i:
	if not is_instance_valid(_surlignage) or not _surlignage.visible:
		return Vector2i(-1, -1)
	return case_de(_surlignage.position)
