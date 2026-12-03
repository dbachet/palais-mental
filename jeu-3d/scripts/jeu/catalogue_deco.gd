class_name CatalogueDeco
extends RefCounted
## Lot « Sac à dos, valise, cuisine et salle de bain » (demande de l'enfant : « ajouter des objets pour
## salle de bain, cuisine ») : les objets de Décorer ajoutés pour la cuisine, la salle de bain et la
## chambre, en plus des meubles offerts, des meubles gagnables (Recompenses.MEUBLES) et des gourmandises
## (ObjetsATrouver). Clés de Décorer « deco:id » ; tout est gratuit (Reglages.EXEMPLAIRES_GRATUITS
## exemplaires de chaque, plus ce qui est pris au Magasin de meubles).
##
## Chaque objet vient du Furniture Kit (« meuble » : assets/kenney/furniture-kit/<id>.glb) ou du Food
## Kit (« cuisine » : assets/kenney/food-kit/<id>.glb, réduit comme les gourmandises), ou est fait par
## code (« bocal » : la bonbonnière, Bonbonniere.MODELE ; demande du parent, 3 déc. 2026). Ces objets ne
## sont ni des récompenses de niveau ni des objets à trouver : rien ne change pour la révision.
## Ne jamais renommer un identifiant : il est écrit dans la sauvegarde.

## Les catégories de Décorer (onglets), dans l'ordre : identifiant -> nom.
const CATEGORIES := {"salon": "Salon", "chambre": "Chambre", "cuisine": "Cuisine", "bain": "Salle de bain",
		"petits": "Petits objets", "miam": "Gourmandises"}
## La vignette de chaque onglet (assets/genere/vignettes_maison/<id>.png ; « bedSingle » n'est dessiné
## que pour l'onglet : on ne pose pas de lit).
const ICONES_CATEGORIES := {"salon": "loungeChair", "chambre": "bedSingle", "cuisine": "kitchenStove",
		"bain": "bathtub", "petits": "books", "miam": "cupcake"}

## identifiant -> { nom, kit (« meuble » ou « cuisine »), categorie }.
const OBJETS := {
	# Cuisine : les meubles.
	"kitchenFridge": {"nom": "un frigo", "kit": "meuble", "categorie": "cuisine"},
	"kitchenStove": {"nom": "une cuisinière", "kit": "meuble", "categorie": "cuisine"},
	"kitchenSink": {"nom": "un évier", "kit": "meuble", "categorie": "cuisine"},
	"kitchenCabinet": {"nom": "un meuble de cuisine", "kit": "meuble", "categorie": "cuisine"},
	"kitchenCabinetDrawer": {"nom": "un meuble à tiroirs", "kit": "meuble", "categorie": "cuisine"},
	"kitchenBar": {"nom": "un petit comptoir", "kit": "meuble", "categorie": "cuisine"},
	"table": {"nom": "une table", "kit": "meuble", "categorie": "cuisine"},
	"chair": {"nom": "une chaise", "kit": "meuble", "categorie": "cuisine"},
	"stoolBar": {"nom": "un tabouret", "kit": "meuble", "categorie": "cuisine"},
	"trashcan": {"nom": "une poubelle", "kit": "meuble", "categorie": "cuisine"},
	# Cuisine : les petits appareils (sur un meuble ou au sol).
	"kitchenMicrowave": {"nom": "un micro-ondes", "kit": "meuble", "categorie": "cuisine"},
	"toaster": {"nom": "un grille-pain", "kit": "meuble", "categorie": "cuisine"},
	"kitchenCoffeeMachine": {"nom": "une machine à café", "kit": "meuble", "categorie": "cuisine"},
	"kitchenBlender": {"nom": "un mixeur", "kit": "meuble", "categorie": "cuisine"},
	# Cuisine : la vaisselle (Food Kit).
	"plate-deep": {"nom": "une assiette", "kit": "cuisine", "categorie": "cuisine"},
	"bowl": {"nom": "un bol", "kit": "cuisine", "categorie": "cuisine"},
	"cup-coffee": {"nom": "une tasse", "kit": "cuisine", "categorie": "cuisine"},
	"glass": {"nom": "un verre", "kit": "cuisine", "categorie": "cuisine"},
	"pot": {"nom": "une casserole", "kit": "cuisine", "categorie": "cuisine"},
	"frying-pan": {"nom": "une poêle", "kit": "cuisine", "categorie": "cuisine"},
	"cutting-board": {"nom": "une planche à découper", "kit": "cuisine", "categorie": "cuisine"},
	"rollingPin": {"nom": "un rouleau à pâtisserie", "kit": "cuisine", "categorie": "cuisine"},
	"whisk": {"nom": "un fouet", "kit": "cuisine", "categorie": "cuisine"},
	# Salle de bain.
	"bathtub": {"nom": "une baignoire", "kit": "meuble", "categorie": "bain"},
	"shower": {"nom": "une douche", "kit": "meuble", "categorie": "bain"},
	"toilet": {"nom": "des toilettes", "kit": "meuble", "categorie": "bain"},
	"bathroomSinkSquare": {"nom": "un lavabo", "kit": "meuble", "categorie": "bain"},
	"bathroomCabinetDrawer": {"nom": "un meuble de salle de bain", "kit": "meuble", "categorie": "bain"},
	"bathroomMirror": {"nom": "un petit miroir", "kit": "meuble", "categorie": "bain"},
	"washer": {"nom": "une machine à laver", "kit": "meuble", "categorie": "bain"},
	# Chambre.
	"desk": {"nom": "un bureau", "kit": "meuble", "categorie": "chambre"},
	"chairDesk": {"nom": "une chaise de bureau", "kit": "meuble", "categorie": "chambre"},
	"cabinetBedDrawer": {"nom": "une table de nuit", "kit": "meuble", "categorie": "chambre"},
	# Petits objets : la bonbonnière (« Prendre un bonbon » partout où elle est posée).
	"bonbonniere": {"nom": "une bonbonnière", "kit": "bocal", "categorie": "petits"},
	# Gourmandises de la cuisine (Food Kit) : elles se mangent (« Manger »), comme les autres.
	"pizza": {"nom": "une pizza", "kit": "cuisine", "categorie": "miam"},
	"pie": {"nom": "une tarte", "kit": "cuisine", "categorie": "miam"},
	"salad": {"nom": "une salade", "kit": "cuisine", "categorie": "miam"},
	"sandwich": {"nom": "un sandwich", "kit": "cuisine", "categorie": "miam"},
	"burger": {"nom": "un hamburger", "kit": "cuisine", "categorie": "miam"},
	"waffle": {"nom": "une gaufre", "kit": "cuisine", "categorie": "miam"},
	"bowl-cereal": {"nom": "un bol de céréales", "kit": "cuisine", "categorie": "miam"},
}

## Les meubles du Furniture Kit qui sont de petits objets (sur un meuble ou au sol : MaMaison.PETITS).
const PETITS: PackedStringArray = ["kitchenMicrowave", "toaster", "kitchenCoffeeMachine", "kitchenBlender",
		"bathroomMirror", "bonbonniere"]
## Ce qui se mange (« Manger ») parmi les objets du Food Kit.
const A_MANGER: PackedStringArray = ["pizza", "pie", "salad", "sandwich", "burger", "waffle", "bowl-cereal"]

## La catégorie des clés qui ne sont pas « deco:… » (offerts, meubles gagnables, gourmandises).
const CATEGORIES_AUTRES := {
	"chairCushion": "salon", "tableCoffee": "salon", "rugSquare": "salon", "loungeChairRelax": "salon",
	"pottedPlant": "salon", "televisionVintage": "salon", "loungeChair": "salon", "loungeSofaOttoman": "salon",
	"lampSquareFloor": "salon", "coatRackStanding": "salon",
	"rugRound": "chambre", "bookcaseOpenLow": "chambre", "sideTable": "chambre", "pillow": "chambre",
	"books": "petits", "plantSmall2": "petits", "plantSmall1": "petits", "lampRoundTable": "petits",
	"radio": "petits", "speakerSmall": "petits",
}


static func catalogue() -> Array[String]:
	var ids: Array[String] = []
	for id: String in OBJETS:
		ids.append(id)
	return ids


static func connu(id: String) -> bool:
	return OBJETS.has(id)


static func nom(id: String) -> String:
	return str(OBJETS[id]["nom"]) if OBJETS.has(id) else id


## Vrai si l'objet vient du Food Kit (réduit et colorié comme une gourmandise).
static func du_food_kit(id: String) -> bool:
	return OBJETS.has(id) and OBJETS[id]["kit"] == "cuisine"


static func chemin(id: String) -> String:
	if OBJETS.has(id) and OBJETS[id]["kit"] == "bocal":
		return Bonbonniere.MODELE
	return ObjetsATrouver.chemin(id) if du_food_kit(id) else Interieur.DOSSIER_MEUBLES + id + ".glb"


## La catégorie (onglet de Décorer) d'une clé de Décorer.
static func categorie(cle: String) -> String:
	var gi := cle.split(":", true, 1)
	if gi.size() != 2:
		return "petits"
	match gi[0]:
		"objet":
			return "miam"
		"deco":
			return str(OBJETS[gi[1]]["categorie"]) if OBJETS.has(gi[1]) else "petits"
	return str(CATEGORIES_AUTRES.get(gi[1], "salon"))
