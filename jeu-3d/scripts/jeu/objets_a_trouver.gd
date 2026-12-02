class_name ObjetsATrouver
extends RefCounted
## Les objets à trouver en mode « Découvrir » (étape 4) : des gourmandises du Kenney Food Kit.
## Chaque élément d'une liste reçoit l'un d'eux, toujours le même (Sauvegarde.objets_de) ;
## la première fois qu'il est trouvé, il va dans le sac (jeu libre, étape 7).
##
## Ajouter un objet : copier son .glb depuis le pack dans assets/kenney/food-kit/ (ASSETS.md),
## puis l'ajouter ici avec son nom lu par l'enfant. Ne jamais renommer un identifiant :
## il est écrit dans la sauvegarde.

const DOSSIER := "res://assets/kenney/food-kit/"
## Plus grande dimension d'un objet posé dans une cachette, en mètres.
const TAILLE := 0.32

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


## Le matériau du pack (texture colormap.png partagée par tous les objets).
static func matiere() -> Material:
	for m: Assembleur.Morceau in Assembleur.morceaux(chemin("apple")):
		if m.matiere:
			return m.matiere
	return null


## Transformation qui pose l'objet par le centre de sa base en `position`, à la taille TAILLE.
static func transformation(objet: String, position: Vector3, angle := 0.0) -> Transform3D:
	var boite := Assembleur.boite_modele(chemin(objet))
	var plus_grand := maxf(boite.size.x, maxf(boite.size.y, boite.size.z))
	var echelle := TAILLE / maxf(plus_grand, 0.01)
	var base := Basis(Vector3.UP, angle).scaled(Vector3.ONE * echelle)
	var centre_bas := Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	return Transform3D(base, position - base * centre_bas)


## Hauteur de l'objet une fois posé (m).
static func hauteur(objet: String) -> float:
	var boite := Assembleur.boite_modele(chemin(objet))
	var plus_grand := maxf(boite.size.x, maxf(boite.size.y, boite.size.z))
	return boite.size.y * TAILLE / maxf(plus_grand, 0.01)
