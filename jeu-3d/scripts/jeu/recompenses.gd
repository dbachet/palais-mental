class_name Recompenses
extends RefCounted
## Les récompenses de « Interrogation » et du coffre (étape 5 ; PLAN §3, « Récompenses ») :
## - un niveau gagné offre un meuble du Furniture Kit (gagnerMeubleNiveau() de js/app.js : un
##   qu'elle n'a pas encore si possible), rangé dans le sac des meubles pour meubler sa maison
##   (jeu libre, étape 7) ;
## - un coffre rare (liste devenue Ninja, mots sans faute) donne, pour l'instant, des étoiles
##   (Reglages.ETOILES_COFFRE_RARE) et un objet « rare » du Food Kit : les plus festifs des 24
##   objets du pack copiés pour Apprendre. L'app web tire un sticker, un meuble ou un accessoire :
##   l'atelier (étape 6) et le jeu libre (étape 7) pourront enrichir ce coffre.
## Ne jamais renommer un identifiant : il est écrit dans la sauvegarde.

## Meubles offerts : identifiant (nom du modèle dans assets/kenney/furniture-kit/) -> nom lu.
const MEUBLES := {
	"pottedPlant": "une plante en pot",
	"plantSmall1": "une petite plante",
	"lampRoundTable": "une lampe ronde",
	"lampSquareFloor": "un lampadaire",
	"radio": "une radio",
	"televisionVintage": "une télévision rétro",
	"loungeChair": "un fauteuil",
	"loungeSofaOttoman": "un pouf",
	"rugRound": "un tapis rond",
	"bookcaseOpenLow": "une petite étagère",
	"sideTable": "une table d'appoint",
	"coatRackStanding": "un portemanteau",
	"pillow": "un coussin",
	"speakerSmall": "une petite enceinte",
}

## Objets rares du coffre (identifiants du Food Kit, voir ObjetsATrouver.NOMS).
const OBJETS_RARES := ["cake-birthday", "sundae", "pancakes", "donut-sprinkles", "ice-cream", "watermelon"]


static func nom_meuble(id: String) -> String:
	return MEUBLES.get(id, id)
