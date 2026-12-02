class_name Reglages
extends RefCounted
## Les nombres de l'app web, recopiés tels quels (PLAN §2), avec leur source.
## Source : data/lieux.js de la branche `monde-virtuel` (objets ECONOMIE, CARTES, REVISION, IMAGES, LANGUES).
## Ne pas les changer ici sans les changer là-bas : le jeu 3D suit les mêmes règles.

# --- ECONOMIE (data/lieux.js) --------------------------------------------------

## ECONOMIE.seuilPassageNiveau : réussite d'une session pour monter d'un niveau (jamais de descente).
const SEUIL_PASSAGE_NIVEAU := 0.8
## ECONOMIE.etoilesApprentissage : fin d'une visite du lieu (« Découvrir »).
const ETOILES_APPRENTISSAGE := 3

# --- CARTES (data/lieux.js) ----------------------------------------------------

## CARTES.parSession : questions tirées par partie (QCM).
const CARTES_PAR_SESSION := 10
## CARTES.etoilesSession : étoiles pour une session « Se rappeler » terminée.
const ETOILES_SESSION_RAPPEL := 5
## CARTES.poidsTirage : plus le poids est petit, plus la carte sort souvent (clé : boîte ; 0 = jamais vue).
const POIDS_TIRAGE := {1: 1.0, 0: 1.5, 2: 3.0, 3: 6.0}
## CARTES.etoilesQcm : par bonne réponse du premier coup.
const ETOILES_QCM := 1
## CARTES.etoilesPaire : par paire trouvée sans se tromper.
const ETOILES_PAIRE := 1
## CARTES.retoursMaxJeu : une carte ratée revient une fois dans la session.
const RETOURS_MAX_JEU := 1
## CARTES.boiteMaxQcm : reconnaître n'est pas savoir, le QCM s'arrête à « ça vient ».
const BOITE_MAX_QCM := 2
## CARTES.pairesParManche.
const PAIRES_PAR_MANCHE := 5
## CARTES.reponsesMinQcm : réponses différentes qu'il faut dans la liste pour un QCM.
const REPONSES_MIN_QCM := 4
## CARTES.cartesMinPaires.
const CARTES_MIN_PAIRES := 3

# --- REVISION (data/lieux.js) --------------------------------------------------

## REVISION.motsIndice : niveau 1, le titre et les 5 premiers mots de la leçon.
const MOTS_INDICE := 5
## REVISION.motsIndiceSansTitre : niveau 2, leçon sans titre, ses 2 premiers mots.
const MOTS_INDICE_SANS_TITRE := 2

# --- LANGUES (data/lieux.js) ---------------------------------------------------
## Langues des listes de langue (et des noms de fichiers « N-Nom.langue-xx-yy.txt » des exemples).
## voix : langue de la synthèse vocale. Ajouter une langue = ajouter une ligne (ici et dans l'app web).
const LANGUES := {
	"fr": {"nom": "français", "drapeau": "🇫🇷", "voix": "fr-FR"},
	"en": {"nom": "anglais", "drapeau": "🇬🇧", "voix": "en-GB"},
	"es": {"nom": "espagnol", "drapeau": "🇪🇸", "voix": "es-ES"},
	"de": {"nom": "allemand", "drapeau": "🇩🇪", "voix": "de-DE"},
}

# --- IMAGES (data/lieux.js) ----------------------------------------------------

## IMAGES.maxPx : plus grand côté d'une image de leçon, en pixels (js/images.js la réduit à cette taille).
const IMAGES_MAX_PX := 1600
## IMAGES.qualite : qualité JPEG des images réduites (0 à 1).
const IMAGES_QUALITE := 0.85

# --- Listes du jeu 3D (PLAN §5 ; pas d'équivalent dans l'app web) ---------------

## Maisons qui reçoivent une liste (la 6 est « Ma maison »).
const MAISON_MIN := 1
const MAISON_MAX := 5
## Cachettes par pièce (PLAN §3) ; au-delà de 2 pièces, les éléments partagent une cachette.
const CACHETTES_PAR_PIECE := 12
const PIECES_MAX := 2
