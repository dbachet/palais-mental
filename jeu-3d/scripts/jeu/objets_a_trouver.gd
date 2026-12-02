class_name ObjetsATrouver
extends RefCounted
## Les objets des cachettes : des gourmandises du Kenney Food Kit. Chaque élément d'une liste
## reçoit l'un d'eux, toujours le même (Sauvegarde.objets_de) : il est posé sur sa cachette en mode
## « Apprendre » comme en « Interrogation » (c'est le point d'appui de la mémoire, comme les objets
## de la pièce de l'app web). La première fois qu'il est vu, il va dans le sac (jeu libre, étape 7).
##
## Rendu (retour de Damien sur l'iPad, « les objets sont invisibles ») : les objets d'une pièce
## sont fusionnés en un seul maillage SANS texture : la couleur de la « colormap » du pack est lue
## une fois à chaque sommet (Assembleur, `palette`), comme les meubles, qui s'affichent sur l'iPad.
## Le maillage a une boîte englobante explicite (custom_aabb) et aucune plage de visibilité.
##
## Ajouter un objet : copier son .glb depuis le pack dans assets/kenney/food-kit/ (ASSETS.md),
## puis l'ajouter ici avec son nom lu par l'enfant. Ne jamais renommer un identifiant :
## il est écrit dans la sauvegarde.

const DOSSIER := "res://assets/kenney/food-kit/"
## Taille d'un objet posé dans une cachette, en mètres : sa hauteur ne dépasse pas HAUTEUR_MAX
## (il tient sous l'étagère du dessus) ni sa largeur LARGEUR_MAX ; un objet plat (crêpes, cookie,
## beignet) devient donc plus large qu'un objet haut. L'ancienne règle (étape 4 : plus grande
## dimension 0,32 m) les rendait trop petits sur l'iPad, surtout les objets plats.
const HAUTEUR_MAX := 0.36
const LARGEUR_MAX := 0.46

## Identifiant (nom du fichier du pack) -> nom affiché.
const NOMS := {
	"apple": "une pomme",
	"banana": "une banane",
	"cake-birthday": "un gâteau d'anniversaire",
	"carrot": "une carotte",
	"cherries": "des cerises",
	"cookie-chocolate": "un cookie",
	"croissant": "un croissant",
	"cup-tea": "une tasse de thé",
	"cupcake": "un cupcake",
	"donut-sprinkles": "un beignet",
	"grapes": "du raisin",
	"ice-cream": "une glace",
	"lemon": "un citron",
	"lollypop": "une sucette",
	"muffin": "un muffin",
	"orange": "une orange",
	"pancakes": "des crêpes",
	"pear": "une poire",
	"pineapple": "un ananas",
	"popsicle": "un esquimau",
	"pumpkin": "une citrouille",
	"strawberry": "une fraise",
	"sundae": "une coupe de glace",
	"watermelon": "une pastèque",
}


static func catalogue() -> PackedStringArray:
	var ids := PackedStringArray(NOMS.keys())
	ids.sort()
	return ids


static func chemin(objet: String) -> String:
	return DOSSIER + objet + ".glb"


static func nom(objet: String) -> String:
	return NOMS.get(objet, objet)


## La ligne du lieu sur une carte : « Une pomme, sur l'oreiller du lit » (l'objet d'abord : c'est
## lui qu'on retient), ou « Rangé sur l'oreiller du lit » sans objet ; "" sans lieu.
static func texte_lieu(lieu: String, objet := "") -> String:
	if lieu == "":
		return ""
	if objet == "":
		return "Rangé %s" % lieu
	var n := nom(objet)
	return "%s, %s" % [n.left(1).to_upper() + n.substr(1), lieu]


## Le matériau du pack (texture colormap.png partagée par tous les objets).
static func matiere() -> Material:
	for m: Assembleur.Morceau in Assembleur.morceaux(chemin("apple")):
		if m.matiere:
			return m.matiere
	return null


static var _palette: Image

## L'image de la colormap du pack (pour colorer les sommets), ou null si elle est illisible.
static func palette() -> Image:
	if _palette:
		return _palette
	var texture := load(DOSSIER + "Textures/colormap.png") as Texture2D
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		image = image.duplicate() as Image
		image.decompress()
	_palette = image
	return image


## Échelle d'un objet posé (voir HAUTEUR_MAX et LARGEUR_MAX).
static func echelle(objet: String) -> float:
	var boite := Assembleur.boite_modele(chemin(objet))
	var largeur := maxf(maxf(boite.size.x, boite.size.z), 0.01)
	return minf(LARGEUR_MAX / largeur, HAUTEUR_MAX / maxf(boite.size.y, 0.01))


## Transformation qui pose l'objet par le centre de sa base en `position`, à son échelle.
static func transformation(objet: String, position: Vector3, angle := 0.0) -> Transform3D:
	var boite := Assembleur.boite_modele(chemin(objet))
	var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle(objet))
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	return Transform3D(base, position - base * centre_bas)


## Hauteur de l'objet une fois posé (m).
static func hauteur(objet: String) -> float:
	return Assembleur.boite_modele(chemin(objet)).size.y * echelle(objet)


## L'angle d'un objet sur la cachette `c` (0 à 11) : un petit angle propre à la cachette, pour que
## les objets ne soient pas tous alignés ; le même en Apprendre et en Interrogation.
static func angle_cachette(c: int) -> float:
	return float((c * 37) % 360) * PI / 180.0


## Les objets de la pièce en un seul maillage : `poses` = [{ objet, position (base), cachette }].
## Couleurs dans les sommets (sans texture), boîte englobante explicite un peu agrandie, sans
## ombre, sans plage de visibilité. null s'il n'y a rien à poser.
static func instance(poses: Array) -> MeshInstance3D:
	var a := Assembleur.new()
	var image := palette()
	if image == null:
		# Repli : la texture du pack, comme avant.
		var m := matiere()
		if m:
			a.garder_matiere(m.resource_name, m)
	for p: Dictionary in poses:
		a.ajouter_modele(chemin(p["objet"]), transformation(p["objet"], p["position"], angle_cachette(int(p["cachette"]))), Color.WHITE, image)
	var mi := a.instance("Objets")
	if mi == null:
		return null
	mi.custom_aabb = a.boite().grow(0.25)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = 0.0
	mi.visibility_range_end = 0.0
	mi.lod_bias = 100.0
	return mi
