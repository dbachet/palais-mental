class_name PartieCartes
extends RefCounted
## Les jeux du coffre (étape 5) : QCM et paires, portés de js/jeux-cartes.js (branche
## `monde-virtuel`), sans interface (l'écran est scripts/ui/jeu_coffre.gd) :
## - cartes : les questions d'une liste de révision (pas les leçons) ; pour une liste de langue,
##   une carte par mot (mot montré -> traduction), sans boîte : un échauffement qui rapporte des
##   étoiles sans toucher à la progression (cardsOf()) ; rien pour une liste de mots ;
## - jouable (playable()) : QCM s'il y a au moins 4 réponses différentes, paires s'il y a au
##   moins 3 cartes ;
## - une partie : 10 cartes tirées au hasard, pondérées par leur boîte (drawCards(), poidsTirage :
##   les cartes à revoir et les nouvelles sortent plus souvent), puis mélangées ;
## - QCM : la question et 4 réponses, les 3 mauvaises tirées des autres cartes (celles qui
##   ressemblent d'abord : nombre avec nombres, longueur voisine) ; juste du premier coup : une
##   étoile, et la carte monte d'une boîte, au plus à « ça vient » (boiteMaxQcm) ; fausse : la
##   carte va à « à revoir » et revient une fois plus loin (retoursMaxJeu) (settle()) ;
## - paires : manches de 5 au plus, de tailles voisines (splitRounds()) ; toucher une question puis
##   sa réponse ; une étoile par paire trouvée sans erreur ; aucune boîte ne change ;
## - fin : sans faute sur 5 cartes ou plus, 5 étoiles de bonus (finish()).
## Pas de chronomètre. Les étoiles et les boîtes passent par `magasin` (un objet qui a
## ajouter_etoiles(n) et regler_boite(id, boite) -> bool « la liste vient de devenir Ninja »).

const QCM := "qcm"
const PAIRES := "paires"

var jeu := ""
var langue := false
var magasin: Object
var alea := RandomNumberGenerator.new()
## Toutes les cartes de la liste (pour les mauvaises réponses), puis celles de la partie (id -> copie).
var toutes: Array = []
var cartes := {}
## QCM : les identifiants à venir ; la première est à l'écran.
var file: Array = []
var total := 0
var faites := 0
## Réussies du premier coup.
var justes := 0
var etoiles := 0
var bonus := 0
var retours := {}
var a_revoir: Array = []
var devenue_ninja := false
var finie := false
## QCM : les réponses proposées pour la carte à l'écran ; vrai quand elle a répondu.
var choix: Array = []
var repondu := false
## Paires : les manches (listes d'identifiants), la manche en cours, ce qui est trouvé, l'erreur.
var manches: Array = []
var manche := -1
var trouvees_q := {}
var trouvees_r := {}
var ratees := {}
## Paires : la tuile choisie ({ cote: "q" ou "r", id }) ou {}.
var choisie := {}


# --- Ce qu'on peut jouer ------------------------------------------------------------

## Les cartes d'une liste (Listes.liste_de_maison()) : [{ id, q, a, boite }] (cardsOf()).
static func cartes_de(liste: Dictionary) -> Array:
	var resultat: Array = []
	var items: Array = liste.get("items", [])
	var elements: Array = liste.get("elements", [])
	for i in items.size():
		var it: Dictionary = items[i]
		var id := int(elements[i]["id"]) if i < elements.size() else i + 1
		var boite := int(elements[i]["boite"]) if i < elements.size() else 0
		match str(liste.get("type", "")):
			"revision":
				if it.get("kind") != "lecon":
					resultat.append({"id": id, "q": str(it.get("q", "")), "a": str(it.get("a", "")), "boite": boite})
			"langue":
				if str(it.get("de", "")) != "":
					resultat.append({"id": id, "q": str(it["de"]), "a": str(it.get("vers", "")), "boite": 0})
	return resultat


## playable() : vrai si le jeu `jeu` (QCM ou PAIRES) se joue avec cette liste.
static func jouable(liste: Dictionary, nom_jeu: String) -> bool:
	return raison_pas_jouable(liste, nom_jeu) == ""


## Pourquoi le jeu ne se joue pas avec cette liste (texte court pour l'enfant), ou "".
static func raison_pas_jouable(liste: Dictionary, nom_jeu: String) -> String:
	var type := str(liste.get("type", ""))
	if type == "mots":
		return "Les mots se révisent en se rappelant"
	var cs := cartes_de(liste)
	if nom_jeu == QCM:
		var differentes := {}
		for c: Dictionary in cs:
			differentes[normaliser_reponse(c["a"])] = true
		if differentes.size() < Reglages.REPONSES_MIN_QCM:
			return "Il faut au moins %d réponses différentes" % Reglages.REPONSES_MIN_QCM
		return ""
	if nom_jeu == PAIRES:
		if cs.size() < Reglages.CARTES_MIN_PAIRES:
			return "Il faut au moins %d questions" % Reglages.CARTES_MIN_PAIRES
		return ""
	return "Jeu inconnu"


# --- Textes comparables ---------------------------------------------------------------

const SANS_ACCENT := {
	"à": "a", "á": "a", "â": "a", "ã": "a", "ä": "a", "å": "a", "ā": "a", "ă": "a", "ą": "a",
	"ç": "c", "ć": "c", "č": "c", "ď": "d", "è": "e", "é": "e", "ê": "e", "ë": "e", "ē": "e", "ė": "e",
	"ę": "e", "ě": "e", "ì": "i", "í": "i", "î": "i", "ï": "i", "ī": "i", "į": "i", "ñ": "n", "ń": "n",
	"ň": "n", "ò": "o", "ó": "o", "ô": "o", "õ": "o", "ö": "o", "ō": "o", "ő": "o", "ř": "r", "ś": "s",
	"š": "s", "ť": "t", "ù": "u", "ú": "u", "û": "u", "ü": "u", "ū": "u", "ů": "u", "ű": "u", "ų": "u",
	"ý": "y", "ÿ": "y", "ź": "z", "ż": "z", "ž": "z",
}


## normalizeAnswer() : sans accents, majuscules, ponctuation finale ni espaces en trop ;
## « 1 789 » et « 1789 » sont le même nombre. (Godot n'a pas de normalisation NFD : les lettres
## accentuées des langues du jeu sont dans SANS_ACCENT.)
static func normaliser_reponse(texte: String) -> String:
	var s := TexteJS.normaliser_apostrophes(texte).to_lower().replace("œ", "oe").replace("æ", "ae")
	var sans := ""
	for i in s.length():
		var c := s[i]
		var code := s.unicode_at(i)
		if code >= 0x300 and code <= 0x36F:
			continue
		sans += SANS_ACCENT.get(c, c)
	# .replace(/[.!?;:,\s]+$/, '')
	var fin := sans.length()
	while fin > 0 and (sans[fin - 1] in [".", "!", "?", ";", ":", ","] or TexteJS.est_espace(sans.unicode_at(fin - 1))):
		fin -= 1
	sans = TexteJS.trim(TexteJS.espaces_en_un(sans.substr(0, fin)))
	var que_chiffres := sans != ""
	for i in sans.length():
		if not (TexteJS.que_des_chiffres(sans[i]) or TexteJS.est_espace(sans.unicode_at(i))):
			que_chiffres = false
			break
	if que_chiffres:
		sans = sans.replace(" ", "")
	return sans


static func est_nombre(texte: String) -> bool:
	return TexteJS.que_des_chiffres(texte.replace(" ", "").replace(" ", "").replace(" ", ""))


# --- Tirage --------------------------------------------------------------------------

## drawCards() : clé = hasard × poids de la boîte ; les plus petites clés d'abord ; 10 au plus.
static func tirer(cs: Array, generateur: RandomNumberGenerator) -> Array:
	var cles: Array = []
	for c: Dictionary in cs:
		cles.append({"carte": c, "cle": generateur.randf() * float(Reglages.POIDS_TIRAGE.get(int(c["boite"]), 1.0))})
	cles.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["cle"] < y["cle"])
	var tirees: Array = []
	for x in cles.slice(0, Reglages.CARTES_PAR_SESSION):
		tirees.append(x["carte"])
	return tirees


static func melanger(tableau: Array, generateur: RandomNumberGenerator) -> Array:
	var t := tableau.duplicate()
	for i in range(t.size() - 1, 0, -1):
		var j := generateur.randi_range(0, i)
		var x = t[i]
		t[i] = t[j]
		t[j] = x
	return t


## splitRounds() : manches de tailles voisines (8 cartes = 4 + 4, pas 5 + 3).
static func decouper_manches(ids: Array) -> Array:
	if ids.is_empty():
		return []
	var nombre := ceili(ids.size() / float(Reglages.PAIRES_PAR_MANCHE))
	var taille := ceili(ids.size() / float(nombre))
	var resultat: Array = []
	var i := 0
	while i < ids.size():
		resultat.append(ids.slice(i, i + taille))
		i += taille
	return resultat


# --- Une partie ------------------------------------------------------------------------

## start() : `liste` vient de Listes.liste_de_maison(). Faux si le jeu n'est pas jouable.
func commencer(liste: Dictionary, nom_jeu: String, le_magasin: Object, graine := -1) -> bool:
	if not jouable(liste, nom_jeu):
		return false
	if graine >= 0:
		alea.seed = graine
	else:
		alea.randomize()
	jeu = nom_jeu
	langue = str(liste.get("type", "")) == "langue"
	magasin = le_magasin
	toutes = cartes_de(liste)
	var tirees := melanger(tirer(toutes, alea), alea)
	cartes = {}
	file = []
	for c: Dictionary in tirees:
		cartes[c["id"]] = c.duplicate()
		file.append(c["id"])
	total = tirees.size()
	faites = 0
	justes = 0
	etoiles = 0
	bonus = 0
	retours = {}
	a_revoir = []
	devenue_ninja = false
	finie = false
	if jeu == PAIRES:
		manches = decouper_manches(file.duplicate())
		manche = -1
		manche_suivante()
	else:
		preparer_qcm()
	return true


func carte_actuelle() -> Dictionary:
	if jeu == PAIRES or file.is_empty():
		return {}
	return cartes[file[0]]


## Vrai si la carte à l'écran est une carte ratée qui revient (« On la revoit »).
func revient() -> bool:
	var c := carte_actuelle()
	return not c.is_empty() and int(retours.get(c["id"], 0)) > 0


func _gagner(n: int) -> void:
	etoiles += n
	if magasin:
		magasin.ajouter_etoiles(n)


func _ranger(id: int, boite: int) -> void:
	cartes[id]["boite"] = boite
	if langue or magasin == null:
		return
	if magasin.regler_boite(id, boite):
		devenue_ninja = true


# --- QCM -----------------------------------------------------------------------------

## distractors() : trois mauvaises réponses, d'abord celles qui ressemblent à la bonne.
func mauvaises_reponses(carte: Dictionary) -> Array:
	var bonne := normaliser_reponse(carte["a"])
	var vues := {bonne: true}
	var autres: Array = []
	for c: Dictionary in melanger(toutes, alea):
		var cle := normaliser_reponse(c["a"])
		if vues.has(cle):
			continue
		vues[cle] = true
		autres.append(c["a"])
	var nombre := est_nombre(carte["a"])
	var longueur: int = str(carte["a"]).length()
	var proche := func(a: String) -> bool: return absi(a.length() - longueur) <= 6
	var pareilles := autres.filter(func(a: String) -> bool: return est_nombre(a) == nombre)
	var choisies: Array = pareilles.filter(proche) + pareilles.filter(func(a: String) -> bool: return not proche.call(a))
	choisies = choisies.slice(0, 3)
	if nombre and choisies.size() < 3:
		var n := str(carte["a"]).replace(" ", "").to_int()
		var ecart := 12 if n >= 1000 else (20 if n >= 100 else (6 if n >= 20 else 3))
		var autour: Array = []
		for d in range(-ecart, ecart + 1):
			if d != 0 and n + d >= 0 and not vues.has(str(n + d)):
				autour.append(str(n + d))
		for a in melanger(autour, alea).slice(0, 3 - choisies.size()):
			vues[a] = true
			choisies.append(a)
	for a in autres:
		if choisies.size() >= 3:
			break
		if not choisies.has(a):
			choisies.append(a)
	return choisies


## La carte à l'écran reçoit ses 4 réponses mélangées (showQcm()).
func preparer_qcm() -> void:
	repondu = false
	var c := carte_actuelle()
	choix = [] if c.is_empty() else melanger([c["a"]] + mauvaises_reponses(c), alea)


## L'indice de la bonne réponse parmi `choix`.
func indice_bonne() -> int:
	var c := carte_actuelle()
	for i in choix.size():
		if normaliser_reponse(choix[i]) == normaliser_reponse(c["a"]):
			return i
	return -1


## choose() : elle touche la bulle `i`. Renvoie { ok, bonne (indice), etoiles (gagnées) } ;
## {} si elle a déjà répondu.
func repondre(i: int) -> Dictionary:
	if jeu != QCM or repondu or file.is_empty():
		return {}
	repondu = true
	var c := carte_actuelle()
	var ok := normaliser_reponse(choix[i]) == normaliser_reponse(c["a"])
	var avant := etoiles
	var bonne := indice_bonne()
	_regler(c, ok, Reglages.ETOILES_QCM, Reglages.BOITE_MAX_QCM)
	return {"ok": ok, "bonne": bonne, "etoiles": etoiles - avant}


## settle() : range la carte selon la réponse et prépare la suite.
func _regler(c: Dictionary, ok: bool, etoiles_gagnees: int, boite_max: int) -> void:
	var id := int(c["id"])
	var ratee_avant := a_revoir.has(id)
	var premiere := int(retours.get(id, 0)) == 0
	if ok:
		if premiere:
			justes += 1
			_gagner(etoiles_gagnees)
		# Ratée plus tôt : elle reste « à revoir ». Une carte ne descend jamais parce qu'on l'a réussie.
		var boite_avant := int(c["boite"])
		var monte := mini(boite_max, 2 if boite_avant == 0 else boite_avant + 1)
		_ranger(id, Reglages.BOITE_A_REVOIR if ratee_avant else maxi(boite_avant, monte))
		file.pop_front()
		faites += 1
		return
	_ranger(id, Reglages.BOITE_A_REVOIR)
	if not ratee_avant:
		a_revoir.append(id)
	file.pop_front()
	var deja := int(retours.get(id, 0))
	if deja < Reglages.RETOURS_MAX_JEU:
		retours[id] = deja + 1
		file.insert(mini(3, file.size()), id)
	else:
		faites += 1


## next() : la carte suivante, ou la fin. Vrai s'il reste une carte.
func suivante() -> bool:
	if file.is_empty():
		finir()
		return false
	preparer_qcm()
	return true


# --- Paires -----------------------------------------------------------------------------

## nextRound() : la manche suivante. Faux quand toutes les manches sont faites (la partie finit).
func manche_suivante() -> bool:
	manche += 1
	trouvees_q = {}
	trouvees_r = {}
	choisie = {}
	if manche >= manches.size():
		finir()
		return false
	return true


func ids_manche() -> Array:
	return manches[manche] if manche >= 0 and manche < manches.size() else []


func manche_finie() -> bool:
	return trouvees_q.size() >= ids_manche().size()


## tap() : elle touche une tuile (`cote` : "q" ou "r"). Renvoie { etat, q, r } avec etat :
## "choisie", "lachee" (même tuile retouchée), "trouvee", "fausse", ou "" (rien à faire).
func toucher(cote: String, id: int) -> Dictionary:
	if jeu != PAIRES or finie or manche_finie():
		return {"etat": ""}
	if (trouvees_q if cote == "q" else trouvees_r).has(id):
		return {"etat": ""}
	if choisie.is_empty() or choisie["cote"] == cote:
		if not choisie.is_empty() and choisie["id"] == id:
			choisie = {}
			return {"etat": "lachee"}
		choisie = {"cote": cote, "id": id}
		return {"etat": "choisie"}
	var q: int = id if cote == "q" else choisie["id"]
	var r: int = id if cote == "r" else choisie["id"]
	choisie = {}
	# Deux cartes peuvent avoir la même réponse : les deux sont justes.
	var ok := normaliser_reponse(cartes[q]["a"]) == normaliser_reponse(cartes[r]["a"])
	if not ok:
		ratees[q] = true
		if not a_revoir.has(q):
			a_revoir.append(q)
		return {"etat": "fausse", "q": q, "r": r}
	trouvees_q[q] = true
	trouvees_r[r] = true
	faites += 1
	var gain := 0
	if not ratees.has(q):
		justes += 1
		_gagner(Reglages.ETOILES_PAIRE)
		gain = Reglages.ETOILES_PAIRE
	return {"etat": "trouvee", "q": q, "r": r, "etoiles": gain}


# --- Fin -----------------------------------------------------------------------------------

## finish() : le bonus du sans-faute (5 cartes ou plus, toutes justes du premier coup).
func finir() -> void:
	if finie:
		return
	finie = true
	var parfait := total >= Reglages.MIN_SANS_FAUTE and justes == total
	bonus = Reglages.BONUS_SANS_FAUTE if parfait else 0
	if bonus > 0 and magasin:
		magasin.ajouter_etoiles(bonus)
