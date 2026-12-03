class_name Assembleur
extends RefCounted
## Fusion de maillages statiques, pour tenir le budget d'appels de dessin (PLAN §7).
##
## On ajoute des modèles (GLB Kenney) ou des formes simples avec leur transformation ;
## `construire()` rend un seul ArrayMesh, avec une surface par « lot » :
## - lot « couleurs » : la couleur de chaque matériau est copiée dans les sommets
##   (Nature Kit et Furniture Kit n'ont pas de texture) ; un seul matériau pour tout ;
## - un lot par matériau texturé (la colormap du Fantasy Town Kit), UV gardées.
## Un objet fusionné = un appel de dessin par lot, au lieu d'un par pièce et par matériau.
##
## Les couleurs d'origine peuvent être remplacées par nom de matériau (`couleurs`),
## pour la palette pastel du jeu.
##
## Modèles faits par code (pas de fichier) : la bonbonnière de Décorer (Bonbonniere.MODELE). Ses
## morceaux en couleurs de sommets (matiere_couleurs()) gardent leurs couleurs ; une matière marquée
## Bonbonniere.MARQUE_GARDER (le verre transparent) forme un lot à part, gardée telle quelle.

const LOT_COULEURS := "couleurs"

## Modèles déjà chargés, partagés entre tous les assembleurs (chemin -> liste de morceaux).
static var _cache := {}
static var _matiere_couleurs: StandardMaterial3D

## Remplacements de couleur par nom de matériau (ex. {"leafsGreen": Color(...)}).
var couleurs := {}
## Matériaux à garder tels quels (texturés) : nom -> Material. Sinon tout va dans « couleurs ».
var _lots := {}
var _matieres := {}
var _aabb := AABB()
var _vide := true


## Un morceau : maillage, surface, transformation dans le modèle, matériau.
class Morceau:
	var maillage: Mesh
	var surface: int
	var transformation: Transform3D
	var matiere: Material


class Lot:
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()


## Matériau partagé de tous les lots « couleurs » : la couleur vient des sommets.
static func matiere_couleurs() -> StandardMaterial3D:
	if _matiere_couleurs == null:
		_matiere_couleurs = StandardMaterial3D.new()
		_matiere_couleurs.resource_name = "couleurs_sommets"
		_matiere_couleurs.vertex_color_use_as_albedo = true
		_matiere_couleurs.vertex_color_is_srgb = true
		_matiere_couleurs.roughness = 0.9
	return _matiere_couleurs


## Les morceaux d'un modèle (chargé une seule fois). Tableau vide si le fichier manque.
static func morceaux(chemin: String) -> Array:
	if _cache.has(chemin):
		return _cache[chemin]
	var liste: Array = []
	var racine: Node
	if chemin == Bonbonniere.MODELE:
		racine = Bonbonniere.modele()
	else:
		var scene := load(chemin) as PackedScene
		if scene == null:
			push_warning("Modèle introuvable : %s" % chemin)
			_cache[chemin] = liste
			return liste
		racine = scene.instantiate()
	_collecter(racine, Transform3D(), liste)
	racine.free()
	_cache[chemin] = liste
	return liste


static func _collecter(noeud: Node, parent: Transform3D, liste: Array) -> void:
	var t := parent
	if noeud is Node3D:
		t = parent * (noeud as Node3D).transform
	if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh:
		var instance := noeud as MeshInstance3D
		for s in instance.mesh.get_surface_count():
			var m := Morceau.new()
			m.maillage = instance.mesh
			m.surface = s
			m.transformation = t
			m.matiere = instance.get_active_material(s)
			liste.append(m)
	for enfant in noeud.get_children():
		_collecter(enfant, t, liste)


## Vrai si le modèle `chemin` existe (un fichier, ou un modèle fait par code).
static func modele_existe(chemin: String) -> bool:
	return chemin == Bonbonniere.MODELE or ResourceLoader.exists(chemin)


## Boîte englobante d'un modèle (dans son repère), pour le poser par le centre de sa base.
static func boite_modele(chemin: String) -> AABB:
	var boite := AABB()
	var premier := true
	for m: Morceau in morceaux(chemin):
		var b := m.transformation * m.maillage.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	return boite


## Déclare un matériau texturé à garder (ses surfaces forment un lot à part).
func garder_matiere(nom: String, matiere: Material) -> void:
	_matieres[nom] = matiere


## Ajoute un modèle. `teinte` multiplie les couleurs du lot « couleurs ».
## `palette` : l'image de la texture du modèle (une « colormap » Kenney, faite de cases de couleur) ;
## la couleur de chaque sommet y est lue à ses UV et tout va dans le lot « couleurs », sans texture.
func ajouter_modele(chemin: String, transformation: Transform3D, teinte := Color.WHITE, palette: Image = null) -> void:
	for m: Morceau in morceaux(chemin):
		var nom := m.matiere.resource_name if m.matiere else ""
		var arrays := m.maillage.surface_get_arrays(m.surface)
		var t := transformation * m.transformation
		if m.matiere and m.matiere.has_meta(Bonbonniere.MARQUE_GARDER) and not _matieres.has(nom):
			_matieres[nom] = m.matiere
		if m.matiere == matiere_couleurs():
			# Fait par code en couleurs de sommets : elles sont gardées (multipliées par la teinte).
			_ajouter(_lot(LOT_COULEURS), arrays, t, teinte, false, null, true)
		elif palette:
			_ajouter(_lot(LOT_COULEURS), arrays, t, _couleur_de(m.matiere, nom) * teinte, false, palette)
		elif _matieres.has(nom):
			_ajouter(_lot(nom), arrays, t, Color.WHITE, true)
		else:
			_ajouter(_lot(LOT_COULEURS), arrays, t, _couleur_de(m.matiere, nom) * teinte, false)


## Ajoute un maillage simple (BoxMesh, CylinderMesh…) d'une couleur, dans le lot « couleurs ».
func ajouter_forme(maillage: Mesh, transformation: Transform3D, couleur: Color) -> void:
	for s in maillage.get_surface_count():
		_ajouter(_lot(LOT_COULEURS), maillage.surface_get_arrays(s), transformation, couleur, false)


## Ajoute un quadrilatère : 4 coins dans le sens inverse des aiguilles d'une montre vu du côté visible.
func ajouter_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, couleur: Color) -> void:
	var lot := _lot(LOT_COULEURS)
	var normale := (b - a).cross(c - a).normalized()
	var depart := lot.sommets.size()
	for p in [a, b, c, d]:
		lot.sommets.append(p)
		lot.normales.append(normale)
		lot.uv.append(Vector2.ZERO)
		lot.couleurs.append(couleur)
		_etendre(p)
	# Godot : les faces avant sont dans le sens horaire vu de face, d'où l'ordre a, c, b.
	lot.indices.append_array([depart, depart + 2, depart + 1, depart, depart + 3, depart + 2])


func est_vide() -> bool:
	return _vide


## Le maillage fusionné (null si rien n'a été ajouté).
func construire() -> ArrayMesh:
	if _vide:
		return null
	var maillage := ArrayMesh.new()
	var noms := _lots.keys()
	noms.sort()
	for nom: String in noms:
		var lot: Lot = _lots[nom]
		if lot.indices.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = lot.sommets
		arrays[Mesh.ARRAY_NORMAL] = lot.normales
		arrays[Mesh.ARRAY_TEX_UV] = lot.uv
		arrays[Mesh.ARRAY_COLOR] = lot.couleurs
		arrays[Mesh.ARRAY_INDEX] = lot.indices
		maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var surface := maillage.get_surface_count() - 1
		maillage.surface_set_name(surface, nom)
		maillage.surface_set_material(surface, _matieres[nom] if _matieres.has(nom) else matiere_couleurs())
	return maillage


## Le maillage fusionné dans un MeshInstance3D (null si vide).
func instance(nom: String) -> MeshInstance3D:
	var maillage := construire()
	if maillage == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = maillage
	return mi


func boite() -> AABB:
	return _aabb


# --- Interne ------------------------------------------------------------------

func _lot(nom: String) -> Lot:
	if not _lots.has(nom):
		_lots[nom] = Lot.new()
	return _lots[nom]


func _couleur_de(matiere: Material, nom: String) -> Color:
	if couleurs.has(nom):
		return couleurs[nom]
	if matiere is BaseMaterial3D:
		return (matiere as BaseMaterial3D).albedo_color
	return Color.WHITE


func _etendre(p: Vector3) -> void:
	if _vide:
		_aabb = AABB(p, Vector3.ZERO)
		_vide = false
	else:
		_aabb = _aabb.expand(p)


## La couleur de `palette` aux coordonnées `uv` (répétées, au plus proche).
static func _couleur_palette(palette: Image, uv: Vector2) -> Color:
	var l := palette.get_width()
	var h := palette.get_height()
	var x := posmod(int(floor(uv.x * l)), l)
	var y := posmod(int(floor(uv.y * h)), h)
	var c := palette.get_pixel(x, y)
	c.a = 1.0
	return c


func _ajouter(lot: Lot, arrays: Array, t: Transform3D, couleur: Color, garder_uv: bool, palette: Image = null,
		couleurs_sommets := false) -> void:
	var sommets: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if couleurs_sommets and arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var depart := lot.sommets.size()
	var base_normales := t.basis.inverse().transposed()
	# Une échelle négative (miroir) retourne les faces : on inverse l'ordre des sommets.
	var miroir := t.basis.determinant() < 0.0
	var n := sommets.size()
	lot.sommets.resize(depart + n)
	lot.normales.resize(depart + n)
	lot.uv.resize(depart + n)
	lot.couleurs.resize(depart + n)
	for i in n:
		var p := t * sommets[i]
		lot.sommets[depart + i] = p
		lot.normales[depart + i] = (base_normales * normales[i]).normalized() if i < normales.size() else Vector3.UP
		lot.uv[depart + i] = uv[i] if garder_uv and i < uv.size() else Vector2.ZERO
		if i < source.size():
			lot.couleurs[depart + i] = couleur * source[i]
		else:
			lot.couleurs[depart + i] = couleur * _couleur_palette(palette, uv[i]) if palette and i < uv.size() else couleur
		_etendre(p)
	if indices.is_empty():
		indices.resize(n)
		for i in n:
			indices[i] = i
	var m := indices.size()
	var debut_indices := lot.indices.size()
	lot.indices.resize(debut_indices + m)
	var k := 0
	while k + 2 < m:
		if miroir:
			lot.indices[debut_indices + k] = depart + indices[k]
			lot.indices[debut_indices + k + 1] = depart + indices[k + 2]
			lot.indices[debut_indices + k + 2] = depart + indices[k + 1]
		else:
			lot.indices[debut_indices + k] = depart + indices[k]
			lot.indices[debut_indices + k + 1] = depart + indices[k + 1]
			lot.indices[debut_indices + k + 2] = depart + indices[k + 2]
		k += 3
