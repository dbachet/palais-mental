class_name Bonbonniere
extends Node3D
## Une bonbonnière (demande de l'enfant, 2 déc. 2026) : un bocal de verre rempli de bonbons de
## couleur, posé sur un meuble dans quelques maisons (clé « bonbonniere » de maison_N.cfg, lue par
## Interieur) et dans Ma maison. On peut « Prendre un bonbon » (ActionsMaison, action « bonbon ») :
## elle le mange avec l'animation Manger, un petit « tinc » de couvercle (son « bonbon »). C'est
## seulement pour le plaisir : rien n'est écrit, rien ne change dans la révision.
##
## Tout est fait par code (pas de modèle dans les packs) : un cylindre de verre transparent ouvert
## en haut, un col et un couvercle rose avec sa boule, et des bonbons ronds de couleurs pastel
## (couleurs des sommets). Deux appels de dessin : le verre (transparent, sans ombre) et le reste.
##
## Demande du parent (3 déc. 2026, « mettre la bonbonnière dans la valise ») : la bonbonnière de Ma
## maison est un objet de Décorer comme les autres (clé « deco:bonbonniere », un petit objet de
## CatalogueDeco) : on la pose où l'on veut, on la met dans le sac ou la valise, on la sort dans le
## village ; « Prendre un bonbon » la suit partout. Son « modèle » (MODELE) n'est pas un fichier :
## Assembleur.morceaux() le fait avec creer(), réduit à ECHELLE_MODELE (Décorer agrandit les petits
## objets jusqu'à 1,7 sur un meuble : ainsi posée, elle a la taille de celles des maisons). Le verre
## (MARQUE_GARDER) garde sa matière transparente dans les maillages fusionnés : un appel de dessin de
## plus. Les bonbonnières des maisons de révision et des magasins restent fixes (Interieur).

## Hauteur et rayon du bocal (m), couvercle compris.
const HAUTEUR := 0.24
const RAYON := 0.075
## Rayon d'un bonbon dans le bocal (m), et de celui qu'elle tient dans la main.
const RAYON_BONBON := 0.017
const RAYON_EN_MAIN := 0.02
const NOMBRE_BONBONS := 18
## Couleurs des bonbons (pastel vifs).
const COULEURS: Array[Color] = [Color(1.0, 0.45, 0.62), Color(1.0, 0.78, 0.3), Color(0.55, 0.85, 0.5),
		Color(0.5, 0.7, 1.0), Color(0.78, 0.55, 1.0), Color(1.0, 0.6, 0.4)]
const COULEUR_COUVERCLE := Color(1.0, 0.62, 0.74)
const COULEUR_VERRE := Color(0.86, 0.95, 1.0, 0.32)
const SEGMENTS := 16
## Le « chemin » du modèle de Décorer (pas un fichier : Assembleur.morceaux() le fabrique).
const MODELE := "res://scripts/jeu/bonbonniere.gd#modele"
## Réduction du modèle de Décorer (voir plus haut).
const ECHELLE_MODELE := 0.6
## Méta d'une matière que l'Assembleur garde à part (transparente) au lieu de la fondre dans les couleurs.
const MARQUE_GARDER := "assembleur_garder"

var bocal: MeshInstance3D
var bonbons: MeshInstance3D


## Une bonbonnière, le centre de sa base en (0, 0, 0).
static func creer() -> Bonbonniere:
	var b := Bonbonniere.new()
	b.name = "Bonbonniere"
	b.bonbons = MeshInstance3D.new()
	b.bonbons.name = "Bonbons"
	b.bonbons.mesh = maillage_opaque()
	b.bonbons.material_override = Assembleur.matiere_couleurs()
	b.bonbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(b.bonbons)
	b.bocal = MeshInstance3D.new()
	b.bocal.name = "Verre"
	b.bocal.mesh = maillage_verre()
	b.bocal.material_override = matiere_verre()
	b.bocal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(b.bocal)
	return b


## La boîte du bocal, dans son propre repère.
static func boite() -> AABB:
	return AABB(Vector3(-RAYON, 0.0, -RAYON), Vector3(RAYON * 2.0, HAUTEUR, RAYON * 2.0))


static func matiere_verre() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "verre_bonbonniere"
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = COULEUR_VERRE
	m.roughness = 0.08
	m.metallic_specular = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.set_meta(MARQUE_GARDER, true)
	return m


## Le modèle de Décorer (MODELE) : une bonbonnière réduite à ECHELLE_MODELE (à libérer par l'appelant).
static func modele() -> Node3D:
	var racine := Node3D.new()
	racine.name = "ModeleBonbonniere"
	var b := creer()
	b.scale = Vector3.ONE * ECHELLE_MODELE
	racine.add_child(b)
	return racine


## Le verre : la paroi (cylindre ouvert) et le fond.
static func maillage_verre() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var haut := HAUTEUR - 0.05
	for i in SEGMENTS:
		var a0 := TAU * i / SEGMENTS
		var a1 := TAU * (i + 1) / SEGMENTS
		var p0 := Vector3(cos(a0), 0.0, sin(a0)) * RAYON
		var p1 := Vector3(cos(a1), 0.0, sin(a1)) * RAYON
		var n0 := Vector3(cos(a0), 0.0, sin(a0))
		var n1 := Vector3(cos(a1), 0.0, sin(a1))
		for v in [[p0, n0, 0.0], [p1, n1, 0.0], [p1, n1, haut], [p0, n0, 0.0], [p1, n1, haut], [p0, n0, haut]]:
			st.set_normal(v[1])
			st.add_vertex((v[0] as Vector3) + Vector3(0, v[2], 0))
		# Le fond.
		for p in [Vector3.ZERO, p1, p0]:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(p + Vector3(0, 0.004, 0))
	return st.commit()


## Les bonbons, le col, le couvercle et sa boule (couleurs des sommets).
static func maillage_opaque() -> ArrayMesh:
	var a := Assembleur.new()
	var bille := SphereMesh.new()
	bille.radius = RAYON_BONBON
	bille.height = RAYON_BONBON * 2.0
	bille.radial_segments = 8
	bille.rings = 4
	# Des bonbons rangés en couches, toujours à la même place (graine fixe).
	var alea := RandomNumberGenerator.new()
	alea.seed = 11
	for k in NOMBRE_BONBONS:
		var couche := k / 6
		var angle := TAU * (k % 6) / 6.0 + couche * 0.5 + alea.randf_range(-0.2, 0.2)
		var r := (RAYON - RAYON_BONBON - 0.006) * (0.35 if k % 6 == 0 else 0.9) if couche > 0 else (RAYON - RAYON_BONBON - 0.006) * 0.8
		var p := Vector3(cos(angle) * r, RAYON_BONBON + 0.006 + couche * RAYON_BONBON * 1.7, sin(angle) * r)
		a.ajouter_forme(bille, Transform3D(Basis.IDENTITY, p), COULEURS[k % COULEURS.size()])
	# Le col (un anneau blanc) et le couvercle rose avec sa boule.
	var col := CylinderMesh.new()
	col.top_radius = RAYON + 0.004
	col.bottom_radius = RAYON + 0.004
	col.height = 0.014
	col.radial_segments = SEGMENTS
	col.rings = 1
	a.ajouter_forme(col, Transform3D(Basis.IDENTITY, Vector3(0, HAUTEUR - 0.05 + 0.007, 0)), Color(1.0, 0.98, 0.96))
	var couvercle := CylinderMesh.new()
	couvercle.top_radius = RAYON * 0.55
	couvercle.bottom_radius = RAYON + 0.008
	couvercle.height = 0.026
	couvercle.radial_segments = SEGMENTS
	couvercle.rings = 1
	a.ajouter_forme(couvercle, Transform3D(Basis.IDENTITY, Vector3(0, HAUTEUR - 0.036 + 0.013, 0)), COULEUR_COUVERCLE)
	var boule := SphereMesh.new()
	boule.radius = 0.016
	boule.height = 0.032
	boule.radial_segments = 10
	boule.rings = 5
	a.ajouter_forme(boule, Transform3D(Basis.IDENTITY, Vector3(0, HAUTEUR - 0.012, 0)), COULEUR_COUVERCLE.lightened(0.25))
	return a.construire()


## Le bonbon qu'elle tient dans la main (couleur `couleur`), centré sur l'origine.
static func bonbon(couleur: Color) -> MeshInstance3D:
	var a := Assembleur.new()
	var bille := SphereMesh.new()
	bille.radius = RAYON_EN_MAIN
	bille.height = RAYON_EN_MAIN * 2.0
	bille.radial_segments = 10
	bille.rings = 5
	a.ajouter_forme(bille, Transform3D.IDENTITY, couleur)
	var mi := MeshInstance3D.new()
	mi.name = "Bonbon"
	mi.mesh = a.construire()
	mi.material_override = Assembleur.matiere_couleurs()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
