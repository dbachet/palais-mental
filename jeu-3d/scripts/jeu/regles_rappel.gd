class_name ReglesRappel
extends RefCounted
## Les règles de « Interrogation », portées de l'app web (branche `monde-virtuel`), sans interface :
## tout ce qui décide des points, des boîtes, des niveaux et de Ninja est ici, et testé sur des
## scénarios écrits à la main (tests/test_regles.gd).
##
## Listes de révision (js/revision.js) :
## - niveau() : 0, 1, puis 2 = Ninja (list.ninja) ; nomNiveau() : « Niveau 1 », « Niveau 2 », « Ninja » ;
## - indice() d'une leçon : niveau 1, le titre et les 5 premiers mots (ou les 5 premiers mots sans
##   titre) ; niveau 2, le titre seul (ou les 2 premiers mots sans titre) ; Ninja, rien ;
## - verdict(points) : 1 point fait monter la boîte (0 -> 2, sinon +1 jusqu'à 3) ; moins (½ ou 0)
##   la remet à 1 (« à retravailler ») ; tous les éléments en boîte 3 = liste Ninja (setCardBox()) ;
## - finRappel() : 80 % des points sur toute la liste (pas sur une session partielle) font monter
##   d'un niveau, jamais descendre ; Ninja par les niveaux ou par « tout maîtrisé » ; 5 étoiles.
##
## Listes de mots et de langue (js/app.js) : la dictée de l'app web, portée fidèlement (étape 5b,
## Damien : « les mots et les listes de langue, il faut les écrire ») ; la barre de temps (30 s + 5 s
## par lettre, TEMPS de data/lieux.js) est revenue en déc. 2026 à la demande de Damien (ChronoDictee,
## réglable dans l'espace parents) :
## - niveaux 0, 1, 2… : createWordPattern() cache min(2 + niveau, longueur) lettres d'un seul bloc
##   (au moins 1), les autres restent visibles ; getListMaxLevel() = max(0, plus long mot - 2) + 1
##   est le niveau Ninja : le mot entier à écrire, avec 1 ou 2 cases pièges en plus (isNinjaLevel(),
##   et toujours en interrogation complète) ;
## - validateAnswer() : la saisie et les lettres attendues, en minuscules et apostrophes normalisées
##   (normalizeApostrophes()), doivent être identiques (les accents comptent) ;
## - starsPerWord(mode, niveau) = 1 (2 en interrogation complète) + niveau étoiles par mot juste ;
##   finishInterrogationLevel() : un paquet sans faute (5 mots au moins) donne bonusSansFaute + niveau
##   étoiles et un coffre rare ;
## - showResultsScreen() : 80 % de réussite sur la session font monter d'un niveau (directement
##   Ninja en interrogation complète), jamais descendre ; aussi pour « M'interroger sur ceux-là »
##   (startInterrogationOnWords() est une interrogation normale sur les mots difficiles) ;
## - un mot est « à revoir » (« mots à travailler ») s'il a déjà été demandé et que sa réussite
##   (lastScore = réussites / essais) est sous 0,8.
## Pour une liste de langue, les « mots » sont les traductions à écrire (words = traductions).

const NINJA_REVISION := 2


# --- Révision : niveaux et indices -------------------------------------------------

## niveau() de js/revision.js : `ninja ? 2 : min(niveau, 1)`.
static func niveau_revision(niveau: int, ninja: bool) -> int:
	return NINJA_REVISION if ninja else mini(niveau, 1)


## nomNiveau() : « Niveau 1 », « Niveau 2 » ou « Ninja ».
static func nom_niveau_revision(n: int) -> String:
	return Reglages.NOMS_NIVEAUX_REVISION[clampi(n, 0, NINJA_REVISION)]


## resume() de js/revision.js : les `n` premiers mots, et « … » s'il en reste.
static func resume(texte: String, n: int) -> String:
	var mots := PackedStringArray()
	for morceau in TexteJS.espaces_en_un(texte).split(" "):
		if morceau != "":
			mots.append(morceau)
	var debut := " ".join(mots.slice(0, n))
	return debut + ("…" if mots.size() > n else "")


## indice() d'une leçon au niveau `n` (0, 1, 2) : { titre, debut } (vides : pas d'indice).
## Port exact : au niveau 0, le titre et les 5 premiers mots ; au niveau 1, le titre seul, ou les
## 2 premiers mots d'une leçon sans titre ; au niveau 2 (Ninja), rien.
static func indice_lecon(item: Dictionary, n: int) -> Dictionary:
	var vide := {"titre": "", "debut": ""}
	if n >= NINJA_REVISION:
		return vide
	var titre := str(item.get("titre", "")) if item.get("titre") != null else ""
	var texte := str(item.get("texte", "")) if item.get("texte") != null else ""
	var debut := resume(texte, Reglages.MOTS_INDICE if n == 0 else 0)
	if titre != "":
		return {"titre": titre, "debut": debut if n == 0 and debut != "" else ""}
	var sans_titre := resume(texte, Reglages.MOTS_INDICE if n == 0 else Reglages.MOTS_INDICE_SANS_TITRE)
	return {"titre": "", "debut": sans_titre}


# --- Boîtes ------------------------------------------------------------------------

## verdict() : la boîte après une auto-évaluation de `points` (1, 0,5 ou 0). `maximum` : la boîte
## la plus haute qu'on peut atteindre ainsi (BOITE_MAX_QCM pour un QCM ou un relier de l'Interrogation,
## settle() de js/jeux-cartes.js : reconnaître n'est pas savoir) ; une carte déjà plus haut n'en
## descend pas quand elle est réussie.
static func boite_apres_verdict(boite: int, points: float, maximum := Reglages.BOITE_MAITRISEE) -> int:
	if points >= 1.0:
		var monte := Reglages.BOITE_CA_VIENT if boite == Reglages.BOITE_JAMAIS_VUE else mini(Reglages.BOITE_MAITRISEE, boite + 1)
		return maxi(boite, mini(maximum, monte))
	return Reglages.BOITE_A_REVOIR


## setCardBox() : tous les éléments en boîte 3 (« maîtrisé ») = liste Ninja.
static func tous_maitrises(boites: Array) -> bool:
	for b in boites:
		if int(b) < Reglages.BOITE_MAITRISEE:
			return false
	return true


# --- Fin d'une session de révision ----------------------------------------------------

## finRappel() : `avant` est le niveau au départ (0, 1, 2), `points` et `total` ceux de la session,
## `partiel` vrai pour « M'interroger sur ceux-là », `devenu_ninja` vrai si la liste est devenue Ninja
## pendant la session (tout maîtrisé). Renvoie :
## { apres (0, 1, 2), monte, niveau_a_enregistrer (-1 : rien), ninja (la liste est Ninja après),
##   etoiles (CARTES.etoilesSession), coffre_rare (la liste vient de devenir Ninja) }.
static func fin_rappel(avant: int, points: float, total: int, partiel: bool, devenu_ninja: bool) -> Dictionary:
	var pct := points / total if total > 0 else 0.0
	var apres := avant
	var a_enregistrer := -1
	var ninja := avant >= NINJA_REVISION
	if not partiel and avant < NINJA_REVISION and pct >= Reglages.SEUIL_PASSAGE_NIVEAU:
		apres = avant + 1
		a_enregistrer = apres
		if apres >= NINJA_REVISION and not ninja:
			ninja = true
			devenu_ninja = true
	if devenu_ninja:
		apres = NINJA_REVISION
		ninja = true
	return {"apres": apres, "monte": apres > avant, "niveau_a_enregistrer": a_enregistrer, "ninja": ninja,
			"etoiles": Reglages.ETOILES_SESSION_RAPPEL, "coffre_rare": devenu_ninja}


## Le texte de la ligne de niveau sous les points (finRappel()).
static func texte_niveau_revision(fin: Dictionary, avant: int, partiel: bool) -> String:
	if fin["monte"]:
		return "Liste Ninja !" if fin["apres"] >= NINJA_REVISION else "%s atteint !" % nom_niveau_revision(fin["apres"])
	if partiel:
		return ""
	if avant >= NINJA_REVISION:
		return "Niveau maximum : Ninja"
	return "%s · %d %% des points pour passer au suivant" % [nom_niveau_revision(avant), ceili(Reglages.SEUIL_PASSAGE_NIVEAU * 100.0)]


## La phrase sous « Niveau 2 atteint ! » (level-up-sub).
static func sous_titre_niveau_revision(apres: int) -> String:
	return "Les leçons sans aucun indice" if apres >= NINJA_REVISION else "Les leçons avec leur titre seul"


# --- Mots et langue : niveaux, lettres à trouver ------------------------------------------

## getListMaxLevel() : le niveau Ninja d'une liste de mots (`mots` : les mots à écrire).
static func niveau_max_mots(mots: Array) -> int:
	var plus_long := 0
	for m in mots:
		plus_long = maxi(plus_long, str(m).length())
	return maxi(0, plus_long - 2) + 1


## getListLevel() : le niveau enregistré, plafonné au niveau Ninja.
static func niveau_mots(niveau: int, niveau_max: int) -> int:
	return mini(niveau, niveau_max)


## levelName() : « Facile », « Moyen »… et « Ninja » au niveau maximum.
static func nom_niveau_mots(niveau: int, niveau_max: int) -> String:
	if niveau >= niveau_max:
		return "Ninja"
	return Reglages.NOMS_NIVEAUX_MOTS[mini(niveau, Reglages.NOMS_NIVEAUX_MOTS.size() - 1)]


## Nombre de lettres à trouver au niveau `niveau` (createWordPattern(), mode progressif).
static func lettres_a_trouver(mot: String, niveau: int) -> int:
	return maxi(1, mini(Reglages.LETTRES_A_TROUVER_DEPART + niveau, mot.length()))


## isNinjaLevel() : l'interrogation complète, ou le niveau maximum de la liste.
static func est_niveau_ninja(niveau: int, niveau_max: int, complet := false) -> bool:
	return complet or niveau >= niveau_max


## createWordPattern() : { ninja, debut (missingLettersStart), nombre (missingLettersCount),
## pieges (decoyCount : 1 ou 2 au niveau Ninja, 0 sinon), visibles (une valeur par caractère :
## vrai si la lettre est montrée) }. Les lettres à trouver forment un seul bloc, qui commence au
## hasard (`alea`) ; au niveau Ninja, tout le mot est à écrire.
static func motif_mot(mot: String, niveau: int, niveau_max: int, alea: RandomNumberGenerator, complet := false) -> Dictionary:
	var n := mot.length()
	var visibles: Array = []
	if est_niveau_ninja(niveau, niveau_max, complet):
		for i in n:
			visibles.append(false)
		return {"ninja": true, "debut": 0, "nombre": n, "pieges": 1 + alea.randi_range(0, 1), "visibles": visibles}
	var nombre := lettres_a_trouver(mot, niveau)
	var debut := alea.randi_range(0, maxi(0, n - nombre))
	for i in n:
		visibles.append(not (i >= debut and i < debut + nombre))
	return {"ninja": false, "debut": debut, "nombre": nombre, "pieges": 0, "visibles": visibles}


## Le nombre de caractères qu'on peut taper (handleKeyPress() : missingLettersCount + decoyCount).
static func saisie_max(motif: Dictionary) -> int:
	return int(motif.get("nombre", 0)) + int(motif.get("pieges", 0))


## Les lettres attendues (validateAnswer() : currentWord.slice(début, début + nombre)).
static func lettres_attendues(mot: String, motif: Dictionary) -> String:
	return mot.substr(int(motif.get("debut", 0)), int(motif.get("nombre", 0)))


## normalizeApostrophes() : toutes les variantes d'apostrophe deviennent « ' » (U+0027).
static func normaliser_apostrophes(texte: String) -> String:
	for variante in ["\u2019", "\u2018", "`", "\u00B4", "\u2032", "\u02BC"]:
		texte = texte.replace(variante, "'")
	return texte


## validateAnswer() : juste si la saisie et les lettres attendues sont identiques, en minuscules et
## apostrophes normalisées. Les accents comptent (« ete » n'est pas « été »).
static func reponse_juste(saisie: String, attendu: String) -> bool:
	return normaliser_apostrophes(saisie.to_lower()) == normaliser_apostrophes(attendu.to_lower())


## animateWordError() : pour chaque lettre attendue (indice dans le bloc à trouver), vrai si elle
## est fausse (lettre tapée différente, en minuscules, apostrophes normalisées, décomposée NFD
## comme l'app web : on compare donc aussi les accents ; la décomposition ne change rien ici
## puisque les deux côtés le sont).
static func lettres_fausses(saisie: String, attendu: String) -> Array:
	var fausses: Array = []
	for k in attendu.length():
		var tape := saisie[k] if k < saisie.length() else ""
		fausses.append(normaliser_apostrophes(tape.to_lower()) != normaliser_apostrophes(attendu[k].to_lower()))
	return fausses


## La ligne du niveau sous le titre (difficulty-hint de choisirInterrogation()) :
## « Niveau 1 (Facile) · 2 lettres à trouver · 1 étoile par mot ». `motif` : SeRappeler.motif().
static func texte_difficulte(motif: Dictionary) -> String:
	var niveau := int(motif.get("niveau", 0))
	var niveau_max := int(motif.get("niveau_max", 0))
	var n := int(motif.get("nombre", 0))
	var quoi := "%d lettre%s à trouver" % [n, "s" if n > 1 else ""]
	if motif.get("ninja", false):
		quoi = "tout le mot, avec des cases en trop"
	var nom := "Ninja" if motif.get("complet", false) else "Niveau %d (%s)" % [niveau + 1, nom_niveau_mots(niveau, niveau_max)]
	var e := int(motif.get("etoiles", etoiles_par_mot(niveau)))
	return "%s · %s · %d étoile%s par mot" % [nom, quoi, e, "s" if e > 1 else ""]


## starsPerWord(mode, niveau) : étoiles pour un mot juste (`complet` : interrogation complète).
static func etoiles_par_mot(niveau: int, complet := false) -> int:
	return (Reglages.ETOILES_PAR_BONNE_REPONSE_COMPLET if complet else Reglages.ETOILES_PAR_BONNE_REPONSE) + niveau


## finishInterrogationLevel() : un paquet (un niveau de l'interrogation, une pièce ici) sans faute,
## d'au moins 5 mots, donne bonusSansFaute + niveau étoiles et un coffre rare. Renvoie le bonus (0 : rien).
static func bonus_sans_faute(justes: int, total: int, niveau: int) -> int:
	if total >= Reglages.MIN_SANS_FAUTE and justes == total:
		return Reglages.BONUS_SANS_FAUTE + niveau
	return 0


## Mot « à revoir » (startInterrogationOnWords()) : déjà demandé, et lastScore < 0,8.
static func mot_a_revoir(essais: int, reussites: int) -> bool:
	return essais > 0 and float(reussites) / essais < Reglages.SEUIL_MOT_A_TRAVAILLER


## La fin d'une session de mots (showResultsScreen()) : { apres, monte, ninja, devenu_ninja }.
## 80 % de mots justes sur la session : un niveau de plus (Ninja d'un coup en interrogation
## complète), jamais de descente. Une session « M'interroger sur ceux-là » compte aussi, comme dans
## l'app web. Le bonus sans faute est donné par paquet (bonus_sans_faute()).
static func fin_mots(niveau: int, niveau_max: int, justes: int, total: int, complet := false) -> Dictionary:
	var precision := float(justes) / total if total > 0 else 0.0
	var apres := niveau
	if total > 0 and precision >= Reglages.SEUIL_PASSAGE_NIVEAU and niveau < niveau_max:
		apres = niveau_max if complet else niveau + 1
	return {"apres": apres, "monte": apres > niveau, "ninja": apres >= niveau_max,
			"devenu_ninja": apres >= niveau_max and niveau < niveau_max}


## La ligne de niveau des résultats d'une liste de mots.
static func texte_niveau_mots(fin: Dictionary, niveau: int, niveau_max: int) -> String:
	if fin["monte"]:
		return "Niveau %d atteint : %s !" % [fin["apres"] + 1, nom_niveau_mots(fin["apres"], niveau_max)]
	if niveau >= niveau_max:
		return "Niveau maximum : Ninja"
	return "Niveau %d (%s) · %d %% de réussite pour passer au suivant" % [niveau + 1, nom_niveau_mots(niveau, niveau_max),
			ceili(Reglages.SEUIL_PASSAGE_NIVEAU * 100.0)]


static func sous_titre_niveau_mots(apres: int, niveau_max: int) -> String:
	if apres >= niveau_max:
		return "Mot entier avec des cases en trop"
	return "%d lettres à trouver · %d étoiles par mot" % [Reglages.LETTRES_A_TROUVER_DEPART + apres, etoiles_par_mot(apres)]


## Points écrits comme l'app web (pointsTexte() : « 2,5 »).
static func points_texte(p: float) -> String:
	if is_equal_approx(p, roundf(p)):
		return str(int(roundf(p)))
	return String.num(p, 1).replace(".", ",")
