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
## ECONOMIE.etoilesParBonneReponse : listes de mots et de langue, par mot su (« Je savais »),
## plus le niveau de la liste (starsPerWord('progressive', niveau) de js/app.js).
const ETOILES_PAR_BONNE_REPONSE := 1
## ECONOMIE.etoilesParBonneReponseComplet : la même chose en interrogation complète (toujours Ninja).
const ETOILES_PAR_BONNE_REPONSE_COMPLET := 2
## ECONOMIE.bonusSansFaute : session sans faute d'au moins 5 éléments (mots ; QCM et paires).
const BONUS_SANS_FAUTE := 5
## Session sans faute : il faut au moins ce nombre d'éléments (« total >= 5 » dans
## finishInterrogationLevel() de js/app.js et finish() de js/jeux-cartes.js).
const MIN_SANS_FAUTE := 5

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
## Boîtes des éléments (commentaire de js/revision.js) : 0 jamais vu, 1 à retravailler, 2 ça vient,
## 3 maîtrisé.
const BOITE_JAMAIS_VUE := 0
const BOITE_A_REVOIR := 1
const BOITE_CA_VIENT := 2
const BOITE_MAITRISEE := 3

# --- REVISION (data/lieux.js) --------------------------------------------------

## REVISION.motsIndice : niveau 1, le titre et les 5 premiers mots de la leçon.
const MOTS_INDICE := 5
## REVISION.motsIndiceSansTitre : niveau 2, leçon sans titre, ses 2 premiers mots.
const MOTS_INDICE_SANS_TITRE := 2
## NOMS_NIVEAUX de js/revision.js : niveaux 0, 1, puis 2 = Ninja.
const NOMS_NIVEAUX_REVISION := ["Niveau 1", "Niveau 2", "Ninja"]

# --- Listes de mots et de langue (js/app.js) -------------------------------------

## createWordPattern() : au niveau 0, 2 lettres à trouver, puis une de plus par niveau.
const LETTRES_A_TROUVER_DEPART := 2
## TEMPS de data/lieux.js (demande de Damien, déc. 2026 : « dans l'ancienne version, il y avait une
## barre de progression pour le timing ») : temps accordé pour un mot de la dictée = base + secondes par
## lettre à trouver (missingLettersCount : niveau 1, 2 lettres = 40 s ; mot entier de 8 lettres = 70 s ;
## le temps ne diminue jamais quand le niveau monte). Sous CHRONO_DICTEE_SEUIL_BAS du temps (classe
## « low » de css/style.css : remaining / duration < 0.3), la barre passe en corail doux. À zéro, la
## réponse tapée est validée d'elle-même (validateAnswer()). Réglable dans l'espace parents
## (« Chronomètre de la dictée », activé au départ).
const CHRONO_DICTEE_BASE_SECONDES := 30.0
const CHRONO_DICTEE_SECONDES_PAR_LETTRE := 5.0
const CHRONO_DICTEE_SEUIL_BAS := 0.3
## LEVEL_NAMES de js/app.js (le dernier niveau d'une liste s'appelle « Ninja »).
const NOMS_NIVEAUX_MOTS := ["Facile", "Moyen", "Difficile", "Expert", "Maître"]
## « Mots à travailler » (startInterrogationOnWords(), renderTravail()) : déjà demandés et
## lastScore (réussites / essais) sous ce seuil.
const SEUIL_MOT_A_TRAVAILLER := 0.8
## Le clavier de la dictée (index.html, .virtual-keyboard) : les signes et les accents, toujours
## visibles. Les lettres sont en AZERTY dans le jeu (l'app web les range dans l'ordre alphabétique).
const CLAVIER_SIGNES := ["'", "-", "(", ")"]
const CLAVIER_ACCENTS := ["ç", "à", "â", "é", "è", "ê", "ë", "î", "ï", "ô", "ù", "û", "ü", "ÿ"]
## Touches en plus pour écrire dans une autre langue (le jeu 3D seulement : l'app web n'a que les
## accents français). « œ » pour le français (cœur, sœur…).
const CLAVIER_ACCENTS_LANGUE := {
	"fr": ["œ"],
	"es": ["á", "í", "ó", "ú", "ñ"],
	"de": ["ä", "ö", "ß"],
}

# --- Récompenses du jeu 3D (PLAN §3 ; pas d'équivalent exact dans l'app web) -------

## Coffre rare (liste devenue Ninja, mots sans faute) : pour l'instant des étoiles et un objet rare
## du Food Kit dans le sac (l'app web tire un sticker ou un meuble, js/app.js grantChest('rare')).
const ETOILES_COFFRE_RARE := 10

# --- LANGUES (data/lieux.js) ---------------------------------------------------
## Langues des listes de langue (et des noms de fichiers « N-Nom.langue-xx-yy.txt » des exemples).
## voix : langue de la synthèse vocale. Ajouter une langue = ajouter une ligne (ici et dans l'app web).
## Les drapeaux de l'app web (emoji) ne sont pas repris : l'iPad ne les affiche pas avec la police du jeu.
const LANGUES := {
	"fr": {"nom": "français", "voix": "fr-FR"},
	"en": {"nom": "anglais", "voix": "en-GB"},
	"es": {"nom": "espagnol", "voix": "es-ES"},
	"de": {"nom": "allemand", "voix": "de-DE"},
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

# --- Temps de jeu libre du jour (étape 7 ; règle de Damien du 2 déc. 2026) ----------------
## Avant : la règle de l'app web (TEMPS_JEU de data/lieux.js : 5 min offertes, +5 min pour 5 étoiles,
## 20 min au plus). Depuis le 2 déc. 2026 (décision de Damien) : 15 minutes offertes chaque jour,
## +5 minutes par séance de révision terminée, 45 minutes par jour au plus, offertes comprises.
## Plus aucun achat de minutes contre des étoiles. Jouer dans Ma maison (se promener, décorer) le
## consomme ; apprendre, s'interroger et l'atelier jamais.
## Une « séance » (TempsJeu.gagner_seance()) : une pièce terminée en Apprendre (tout vu) ou en
## Interrogation (écran de fin, quel que soit le type de la liste : questions, QCM, relier).

## Minutes offertes au début de chaque jour.
const TEMPS_JEU_OFFERT_MINUTES := 15
## Minutes gagnées par séance terminée.
const TEMPS_JEU_SEANCE_MINUTES := 5
## Minutes de jeu par jour au plus, offertes comprises.
const TEMPS_JEU_MAX_MINUTES := 45
## Demande du parent (3 déc. 2026, « possibilité de modifier le temps de jeu depuis la partie parents ») :
## ces trois valeurs sont celles de départ ; l'espace parents les change (Sauvegarde, clé « temps_parents »,
## schéma 13 ; TempsJeu.reglages()). Bornes des réglages (minutes) et pas des boutons + et - :
## offertes de 0 à 120, par séance de 0 à 30, maximum de 5 à 180 et jamais moins que les offertes.
## « Illimité » (désactivé au départ) : le temps de jeu ne compte plus.
const TEMPS_JEU_OFFERT_BORNES := Vector2i(0, 120)
const TEMPS_JEU_SEANCE_BORNES := Vector2i(0, 30)
const TEMPS_JEU_MAX_BORNES := Vector2i(5, 180)
const TEMPS_JEU_PAS_MINUTES := 5
## TEMPS_JEU.pauseApresSecondes (app web) : sans toucher l'écran, le temps ne compte plus.
const TEMPS_JEU_PAUSE_APRES_SECONDES := 60
## TempsJeu.tic() (app web) : le temps joué est écrit toutes les 5 secondes (enAttente >= 5).
const TEMPS_JEU_ECRITURE_SECONDES := 5

# --- Tout gratuit (décision de Damien, 2 déc. 2026) ----------------------------------------

## Décorer : exemplaires de chaque meuble et de chaque gourmandise, à elle d'emblée (un meuble gagné
## à un niveau ou un objet trouvé en ajoute un).
const EXEMPLAIRES_GRATUITS := 3
## Lot 8 (magasins) : au Magasin de meubles, elle prend gratuitement un exemplaire de plus de chaque
## meuble ou gourmandise, jusqu'à ce nombre par objet (pour que Décorer reste lisible).
const MAGASIN_MAX_PAR_OBJET := 6

# --- Sac à dos et valise (lot « Sac à dos, valise, cuisine et salle de bain ») --------------

## Combien d'objets tient chaque bagage (identifiant de Bagages -> nombre).
const BAGAGES_CAPACITE := {"sac_a_dos": 6, "valise": 12}
## Objets sortis dans le village au plus (le budget du village : un seul maillage pour eux tous).
const BAGAGES_DEHORS_MAX := 40
## Demande du parent (3 déc. 2026) : on sort aussi les objets à la piscine et à la montagne. Objets
## sortis au plus dans chaque lieu (numéro de lieu : 0 le village, 9 la piscine, 10 la montagne ; un
## maillage par lieu, un ou deux appels de dessin).
const BAGAGES_DEHORS_MAX_LIEUX := {0: BAGAGES_DEHORS_MAX, 9: 16, 10: 24}
