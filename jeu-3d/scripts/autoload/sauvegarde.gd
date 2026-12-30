extends Node
## Autoload « Sauvegarde » : tout ce que la joueuse a gagné et appris, dans un seul fichier
## (PLAN §4, étape 5).
##
## Fichier : user://sauvegarde.json. Chaque modification est écrite tout de suite :
## 1. le contenu est écrit dans « sauvegarde.json.tmp » ;
## 2. les copies tournent : .2 -> .3, .1 -> .2, puis le fichier actuel est copié en .1 ;
## 3. le fichier temporaire est renommé en sauvegarde.json (un renommage ne laisse jamais un
##    fichier à moitié écrit).
## Une coupure pendant l'écriture laisse donc toujours le fichier principal (ancien ou nouveau)
## ou, au pire, la copie .1. À la lecture, un fichier illisible est gardé à côté (.illisible) et
## on prend la copie la plus récente qui se lit (.1, puis .2, puis .3).
##
## Schéma 13 :
##   {
##     "schema": 13,
##     "etoiles": 0,                                  étoiles gagnées (elles ne servent qu'à débloquer
##                                                    les compagnons ; tout le reste est gratuit)
##     "sac": { "cupcake": 2, … },                    objets du Food Kit : identifiant -> quantité
##     "meubles": { "pottedPlant": 1, … },            meubles offerts (Furniture Kit), étape 5
##     "vus": { "1": [3, 5, …], … },                  éléments déjà vus une fois, par maison
##     "objets": { "1": { "3": "cupcake", … }, … },   l'objet à trouver de chaque élément (stable)
##     "decouvertes": { "1": 2, … },                  visites « Apprendre » terminées, par maison
##     "rappels": { "1": 3, … },                      sessions « Interrogation » terminées, par maison
##     "coffres_rares": 0,                            coffres rares ouverts
##     "reglages": { "vitesse_lettres": 1.5,          réglages mémorisés (vitesse des lettres,
##                   "volume_sons": 0.8,              volume des sons de 0 à 1, bruits de pas :
##                   "bruits_pas": false,             autoload Sons, espace parents ; débit de la
##                   "debit_voix": 0.8,               voix, voix choisie par langue, id du système,
##                   "voix": { "fr": "com.apple…" },  absente : choix automatique ; autoload Voix ;
##                   "chrono_dictee": true },         chronomètre de la dictée, ChronoDictee)
##     "listes": { "1": {                             progression des listes (ProgressionListes)
##         "type": "revision", "prochain_id": 13,
##         "niveau": 0, "ninja": false,               niveau de la liste (jamais de descente)
##         "elements": [{ "id", "cachette", "boite", "cle" }] } },
##     "garde_robe": {                                atelier (étape 6, schéma 3, GardeRobe)
##         "achats": ["accessoire:lunettes", …],      anciens achats (« catégorie:id » ; tout est gratuit)
##         "tenue": { "haut": "tunique", … } },       tenue gardée, portée partout ({} : celle de départ)
##     "maison": {                                    Ma maison meublée (étape 7, schéma 4, MaMaison)
##         "objets": [{ "cle": "meuble:radio",        ce qui est posé : « meuble:id », « offert:id »
##                      "piece": 1,                   ou « objet:id » (Food Kit), sa pièce (schéma 7 :
##                      "case": [3, 2],               0 la grande pièce, 1 la chambre), sa case dans
##                      "angle": 1,                   cette pièce (colonne, rangée), son quart de tour
##                      "dessus": false }] },         (0 à 3) et, depuis le schéma 5, s'il est sur le
##                                                    meuble de sa case
##     "temps_jeu": { "date": "2026-12-02",           temps de jeu libre du jour (TempsJeu) : jour,
##                    "utilise": 125.0,               secondes jouées ce jour-là, minutes gagnées
##                    "gagne": 5 },                   par les séances terminées (schéma 6)
##     "compagnons": {                                compagnons fantaisie (lot 4, schéma 8,
##         "debloques": ["fee", "lapin"],             CatalogueCompagnons) : espèces débloquées avec
##         "choisis": ["lapin", "fee"],               les étoiles, celles qui la suivent (3 au plus,
##         "couleurs": { "fee": "lilas" },            dans l'ordre des places), couleur et nom choisis
##         "noms": { "fee": "Plume" } },              (absents : la première couleur, le nom de départ)
##     "magasin": {                                   lot 8 (schéma 9) : ce qu'elle a pris (gratuitement)
##         "pris": { "meuble:radio": 2, … } }         au Magasin de meubles pour Ma maison : clé de
##                                                    Décorer (« offert:id », « meuble:id », « objet:id »)
##                                                    -> exemplaires en plus (Reglages.MAGASIN_MAX_PAR_OBJET au plus)
##     "bagages": {                                   lot « sac à dos et valise » (schéma 10, Bagages) :
##         "possedes": ["sac_a_dos", "valise"],       les bagages qu'elle a pris une fois, ceux qu'elle
##         "portes": ["sac_a_dos"],                   porte (les autres sont dans Ma maison), ce que
##         "contenus": { "sac_a_dos": ["objet:pear"], contient chacun (clés de Décorer, dans l'ordre ;
##                       "valise": [] },              6 et 12 au plus), et les objets sortis dans le
##         "dehors": [{ "cle": "deco:mug", "lieu": 0, village (lieu 0), à la piscine (9) ou à la montagne
##                      "position": [3.2, -1.5],     (10) : clé, place (x, z), angle (radians) et, sur un
##                      "angle": 1.57,               rocher de la montagne, hauteur (m ; schéma 13). Un
##                      "hauteur": 0.62 }] }         objet de Décorer est toujours à un seul endroit :
##                                                    posé, en réserve, dans un sac, dehors
##     "enquetes": {                                  lot 12 (schéma 11, Enquete) : les enquêtes « Le
##         "finies": 2,                               mystère de la mascotte » finies (dès 1 : le badge
##         "derniers_lieux": ["mare", "fontaine"] }   de détective), et les lieux des indices de la
##                                                    dernière (la suivante en prend d'autres). Une
##                                                    enquête en cours n'est pas gardée : on la perd en
##                                                    quittant le jeu (les étoiles et les boîtes, elles,
##                                                    sont écrites à chaque réponse).
##     "temps_parents": {                             schéma 13 (espace parents, TempsJeu) : minutes
##         "offert": 15, "seance": 5, "max": 45,      offertes chaque jour, gagnées par séance, maximum
##         "illimite": false }                        par jour ; « illimité » : le temps ne compte plus
##   }
## « À revoir » = les éléments en boîte 1 (comme « Mots à travailler » de l'app web).
##
## Une clé de réglage absente d'un ancien fichier prend sa valeur par défaut (vide()), sans changer
## de schéma : c'est le cas de « volume_sons » et « bruits_pas » (sons doux, 2 déc. 2026), puis de
## « debit_voix » et « voix » (réglages de la voix, étape 8), puis de « chrono_dictee » (la barre de temps
## de la dictée, demande de Damien, déc. 2026 : absente d'un ancien fichier, elle vaut vrai).
## Migration du schéma 1 (étape 4) : les clés nouvelles sont ajoutées ; la progression des listes,
## qui était dans user://progression_listes.json (étape 3), est reprise par l'autoload Listes
## (Listes.demarrer()), puis l'ancien fichier est renommé en .migre (gardé par sécurité).
## Migration du schéma 2 (étape 6) : « garde_robe » est ajoutée, sans achat, avec la tenue de
## départ (le kit gratuit) ; rien d'autre ne change.
## Migration du schéma 3 (étape 7) : « maison » (rien de posé) et « temps_jeu » (un jour neuf) sont
## ajoutées ; rien d'autre ne change.
## Migration du schéma 4 (objets empilés, retour iPad) : chaque objet posé reçoit « dessus »: false
## (tout était au sol) ; rien d'autre ne change.
## Migration du schéma 5 (tout gratuit, temps par séance, 2 déc. 2026) : dans « temps_jeu »,
## « achete » (minutes achetées avec des étoiles) devient « gagne » (minutes gagnées par les
## séances) : les minutes achetées le jour même restent à elle. Rien d'autre ne change.
## Migration du schéma 6 (deuxième pièce de Ma maison, 2 déc. 2026) : chaque objet posé reçoit
## « piece »: 0 (tout était dans la grande pièce, et ses cases n'ont pas changé de numéro) ; rien
## d'autre ne change.
## Migration du schéma 7 (compagnons, lot 4 de la feuille de route 2) : « compagnons » est ajoutée,
## vide (aucun compagnon débloqué) ; les étoiles gardées restent à elle. Rien d'autre ne change.
## Migration du schéma 8 (magasins, lot 8 de la feuille de route 2) : « magasin » est ajoutée, vide
## (rien de pris au magasin) ; rien d'autre ne change.
## Migration du schéma 9 (sac à dos, valise, cuisine et salle de bain) : « bagages » est ajoutée, vide
## (aucun bagage pris, rien dedans, rien dehors) ; rien d'autre ne change.
## Migration du schéma 10 (école et enquête, lot 12) : « enquetes » est ajoutée, vide (aucune enquête
## finie, aucun lieu) ; rien d'autre ne change.
## Migration du schéma 11 (la bonbonnière qu'on déplace, demande du parent du 3 déc. 2026) : la
## bonbonnière fixe de Ma maison devient un objet de Décorer (« deco:bonbonniere ») ; elle est posée
## là où était l'ancienne, sur la petite table du mur est (BONBONNIERE_DEPART), pour que rien ne
## disparaisse. Une sauvegarde neuve commence de même. Rien d'autre ne change.
## Migration du schéma 12 (demande du parent du 3 déc. 2026 : « possibilité de modifier le temps de jeu
## depuis la partie parents ») : « temps_parents » est ajoutée avec les valeurs de départ (15 minutes
## offertes, +5 par séance, 45 au plus, compté) ; les objets sortis peuvent aussi être à la piscine et à
## la montagne. Rien d'autre ne change.
## par_lot() : plusieurs changements écrits d'un seul coup (un objet qui passe de Ma maison à un sac
## n'est jamais à moitié déplacé dans le fichier).
## Pourquoi un seul fichier : une session « Interrogation » change à la fois les boîtes, le niveau,
## les étoiles et le sac ; un seul fichier écrit d'un coup ne peut pas être à moitié à jour.

signal etoiles_changees(total: int)
## Émis après chaque relecture (changement de fichier dans les tests) : l'autoload Listes s'y raccroche.
signal rechargee
## Émis quand la tenue gardée change (atelier) : la joueuse se rhabille.
signal tenue_changee
## Émis quand les compagnons changent (débloqués, choisis, couleur, nom) : la suite se refait.
signal compagnons_changes
## Émis quand les bagages changent (pris, laissés, remplis, vidés ; objets dehors).
signal bagages_changes

const SCHEMA := 13
## La bonbonnière de départ de Ma maison (schéma 12) : sur le dessus de la petite table fixe
## « table_bonbons » (maison_6.cfg : grande pièce, colonne 7, rangée 5).
const BONBONNIERE_DEPART := {"cle": "deco:bonbonniere", "piece": 0, "case": [7, 5], "angle": 3, "dessus": true}
const CHEMIN_DEFAUT := "user://sauvegarde.json"
const COPIES := 3
## Vitesse de l'animation des lettres par défaut (AppState.animationSpeed de js/app.js : 1,5 s par lettre).
const VITESSE_LETTRES_DEFAUT := 1.5
## Volume des sons par défaut (0 à 1 ; les fichiers sont déjà doux) et bruits de pas (désactivés
## tant que Damien n'a pas dit s'il les veut).
const VOLUME_SONS_DEFAUT := 0.8
const BRUITS_PAS_DEFAUT := false
## Débit de la voix par défaut (utterance.rate = 0.8 de speakWord(), js/app.js) ; Godot : 1 = normal.
const DEBIT_VOIX_DEFAUT := 0.8
## Le chronomètre de la dictée (barre de temps de l'app web) : activé au départ, Damien l'a demandé.
const CHRONO_DICTEE_DEFAUT := true

## Faux : _ready() ne charge rien (les tests règlent le chemin, puis appellent utiliser()).
var demarrage_auto := true
var chemin := CHEMIN_DEFAUT
var donnees := {}
## D'où vient la dernière lecture : "neuf", "principal", "copie 1", "copie 2", "copie 3".
var origine := "neuf"
## Schéma lu dans le fichier avant migration (0 : pas de fichier).
var schema_lu := 0
## Tests : coupe l'écriture après le fichier temporaire (simule une coupure de courant).
var couper_avant_renommage := false
## par_lot() : l'écriture attend la fin du lot (profondeur, et une écriture demandée entre-temps).
var _lot := 0
var _a_ecrire := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if demarrage_auto:
		charger()
	else:
		donnees = vide()


static func vide() -> Dictionary:
	return {"schema": SCHEMA, "etoiles": 0, "sac": {}, "meubles": {}, "vus": {}, "objets": {}, "decouvertes": {},
			"rappels": {}, "coffres_rares": 0, "reglages": {"vitesse_lettres": VITESSE_LETTRES_DEFAUT,
			"volume_sons": VOLUME_SONS_DEFAUT, "bruits_pas": BRUITS_PAS_DEFAUT,
			"debit_voix": DEBIT_VOIX_DEFAUT, "voix": {}, "chrono_dictee": CHRONO_DICTEE_DEFAUT}, "listes": {},
			"garde_robe": {"achats": [], "tenue": {}}, "maison": {"objets": [BONBONNIERE_DEPART.duplicate(true)]},
			"temps_jeu": {"date": "", "utilise": 0.0, "gagne": 0},
			"compagnons": {"debloques": [], "choisis": [], "couleurs": {}, "noms": {}},
			"magasin": {"pris": {}},
			"bagages": {"possedes": [], "portes": [], "contenus": {"sac_a_dos": [], "valise": []}, "dehors": []},
			"enquetes": {"finies": 0, "derniers_lieux": []},
			"temps_parents": temps_parents_propres({})}


## Change de fichier et le relit (tests : un fichier par test).
func utiliser(chemin_fichier: String) -> void:
	chemin = chemin_fichier
	charger()


static func chemin_copie(principal: String, k: int) -> String:
	return "%s.%d" % [principal, k]


## Relit le fichier ; illisible : la copie la plus récente qui se lit ; rien : une sauvegarde vide.
func charger() -> void:
	donnees = vide()
	origine = "neuf"
	schema_lu = 0
	var candidats := [chemin]
	for k in range(1, COPIES + 1):
		candidats.append(chemin_copie(chemin, k))
	for i in candidats.size():
		var fichier: String = candidats[i]
		if not FileAccess.file_exists(fichier):
			continue
		var lu = lire_fichier(fichier)
		if lu == null:
			push_warning("Sauvegarde illisible : %s (gardée en .illisible)" % fichier)
			DirAccess.copy_absolute(fichier, fichier + ".illisible")
			if i == 0:
				# Le principal abîmé ne doit pas devenir la copie .1 à la prochaine écriture.
				DirAccess.remove_absolute(fichier)
			continue
		_adopter(lu)
		origine = "principal" if i == 0 else "copie %d" % i
		if i > 0:
			push_warning("Sauvegarde : reprise depuis %s" % fichier)
			enregistrer()
		break
	rechargee.emit()


## Le contenu d'un fichier de sauvegarde (Dictionary avec un schéma), ou null s'il est illisible.
static func lire_fichier(fichier: String) -> Variant:
	var octets := FileAccess.get_file_as_bytes(fichier)
	if octets.is_empty():
		return null
	# JSON.new().parse() plutôt que JSON.parse_string() : un fichier abîmé n'écrit pas d'erreur.
	var json := JSON.new()
	if json.parse(octets.get_string_from_utf8()) != OK:
		return null
	var lu = json.data
	if not lu is Dictionary or not lu.has("schema"):
		return null
	return lu


## Reprend un contenu lu (de n'importe quel schéma connu), en le migrant au schéma actuel.
func _adopter(lu: Dictionary) -> void:
	schema_lu = int(lu.get("schema", 1))
	donnees["etoiles"] = maxi(0, int(lu.get("etoiles", 0)))
	for objet: String in _dico(lu.get("sac")):
		donnees["sac"][objet] = int(lu["sac"][objet])
	for maison: String in _dico(lu.get("vus")):
		var ids: Array = []
		for id in lu["vus"][maison]:
			ids.append(int(id))
		donnees["vus"][maison] = ids
	for maison: String in _dico(lu.get("objets")):
		donnees["objets"][maison] = {}
		for id: String in _dico(lu["objets"][maison]):
			donnees["objets"][maison][id] = str(lu["objets"][maison][id])
	for maison: String in _dico(lu.get("decouvertes")):
		donnees["decouvertes"][maison] = int(lu["decouvertes"][maison])
	for nom: String in _dico(lu.get("reglages")):
		donnees["reglages"][nom] = lu["reglages"][nom]
	# Schéma 2.
	for meuble: String in _dico(lu.get("meubles")):
		donnees["meubles"][meuble] = int(lu["meubles"][meuble])
	for maison: String in _dico(lu.get("rappels")):
		donnees["rappels"][maison] = int(lu["rappels"][maison])
	donnees["coffres_rares"] = int(lu.get("coffres_rares", 0))
	donnees["listes"] = listes_propres(_dico(lu.get("listes")))
	# Schéma 3 (étape 6) : achats de l'atelier et tenue gardée.
	var garde_robe := _dico(lu.get("garde_robe"))
	for achat in garde_robe.get("achats", []):
		if not donnees["garde_robe"]["achats"].has(str(achat)):
			donnees["garde_robe"]["achats"].append(str(achat))
	donnees["garde_robe"]["tenue"] = _dico(garde_robe.get("tenue")).duplicate(true)
	# Schéma 4 (étape 7) : Ma maison meublée et temps de jeu du jour ; schéma 5 : « dessus » ;
	# schéma 7 : « piece » (0, la grande pièce, quand elle manque).
	donnees["maison"]["objets"] = placements_propres(_dico(lu.get("maison")).get("objets", []))
	# Schéma 12 : la bonbonnière de Ma maison (fixe avant) est posée là où elle était.
	if schema_lu < 12:
		donnees["maison"]["objets"].append(BONBONNIERE_DEPART.duplicate(true))
	# Schéma 6 : « achete » (minutes achetées) devient « gagne » (minutes gagnées par les séances).
	var temps := _dico(lu.get("temps_jeu"))
	var gagne: Variant = temps.get("gagne", temps.get("achete", 0))
	donnees["temps_jeu"] = {"date": str(temps.get("date", "")), "utilise": maxf(0.0, float(temps.get("utilise", 0.0))),
			"gagne": maxi(0, int(gagne))}
	# Schéma 8 (lot 4) : les compagnons (absents avant : aucun).
	donnees["compagnons"] = compagnons_propres(lu.get("compagnons"))
	# Schéma 9 (lot 8) : ce qui a été pris au Magasin de meubles (absent avant : rien).
	donnees["magasin"] = magasin_propre(lu.get("magasin"))
	# Schéma 10 : les bagages (absents avant : aucun, rien dedans, rien dehors).
	donnees["bagages"] = bagages_propres(lu.get("bagages"))
	# Schéma 11 (lot 12) : les enquêtes de l'école (absentes avant : aucune finie).
	donnees["enquetes"] = enquetes_propres(lu.get("enquetes"))
	# Schéma 13 : les réglages du temps de jeu de l'espace parents (absents avant : 15 / +5 / 45, compté).
	donnees["temps_parents"] = temps_parents_propres(lu.get("temps_parents"))
	donnees["schema"] = SCHEMA


## Ce qui a été pris au magasin, relu proprement : { "pris": { clé: nombre entre 1 et
## Reglages.MAGASIN_MAX_PAR_OBJET } } ; une clé mal formée ou un nombre nul est oublié.
static func magasin_propre(brut: Variant) -> Dictionary:
	var pris := _dico(_dico(brut).get("pris"))
	var propre := {}
	for cle: String in pris:
		var n := clampi(int(pris[cle]) if (pris[cle] is int or pris[cle] is float) else 0, 0, Reglages.MAGASIN_MAX_PAR_OBJET)
		if n > 0 and cle.contains(":"):
			propre[cle] = n
	return {"pris": propre}


## Les compagnons relus proprement : des chaînes, sans doublon ; « choisis » seulement parmi les
## débloqués, 3 au plus (CatalogueCompagnons.MAXIMUM). Une espèce inconnue est gardée (elle pourra
## revenir) mais jamais montrée.
static func compagnons_propres(brut: Variant) -> Dictionary:
	var d := _dico(brut)
	var propres := {"debloques": [], "choisis": [], "couleurs": {}, "noms": {}}
	var debloques: Array = d.get("debloques") if d.get("debloques") is Array else []
	var choisis: Array = d.get("choisis") if d.get("choisis") is Array else []
	for e in debloques:
		if not propres["debloques"].has(str(e)):
			propres["debloques"].append(str(e))
	for e in choisis:
		if propres["debloques"].has(str(e)) and not propres["choisis"].has(str(e)) and propres["choisis"].size() < 3:
			propres["choisis"].append(str(e))
	for cle in ["couleurs", "noms"]:
		var v := _dico(d.get(cle))
		for e: String in v:
			propres[cle][e] = str(v[e])
	return propres


## Les enquêtes relues proprement (lot 12) : { finies (0 ou plus), derniers_lieux (des noms, sans
## doublon) } ; le reste est oublié.
static func enquetes_propres(brut: Variant) -> Dictionary:
	var d := _dico(brut)
	var lieux: Array = []
	for l in (d.get("derniers_lieux") if d.get("derniers_lieux") is Array else []):
		if l is String and not lieux.has(l):
			lieux.append(l)
	var finies: Variant = d.get("finies", 0)
	return {"finies": maxi(0, int(finies)) if finies is int or finies is float else 0, "derniers_lieux": lieux}


## Les bagages relus proprement : { possedes, portes (seulement parmi les possédés), contenus (pour
## chaque bagage, des clés « genre:id », pas plus que sa capacité, Reglages.BAGAGES_CAPACITE), dehors
## ([{ cle, lieu, position [x, z], angle (, hauteur) }], Reglages.BAGAGES_DEHORS_MAX_LIEUX au plus par lieu) }. Une entrée mal
## formée est oubliée. Les règles sont dans Bagages (scripts/jeu/bagages.gd).
static func bagages_propres(brut: Variant) -> Dictionary:
	var d := _dico(brut)
	var ids: Array = Reglages.BAGAGES_CAPACITE.keys()
	var r := {"possedes": [], "portes": [], "contenus": {}, "dehors": []}
	for cle in ["possedes", "portes"]:
		var liste: Array = d.get(cle) if d.get(cle) is Array else []
		for id in liste:
			if ids.has(str(id)) and not r[cle].has(str(id)) and (cle == "possedes" or r["possedes"].has(str(id))):
				r[cle].append(str(id))
	var contenus := _dico(d.get("contenus"))
	for id: String in ids:
		var liste: Array = contenus.get(id) if contenus.get(id) is Array else []
		var propre: Array = []
		for cle in liste:
			if cle is String and (cle as String).contains(":") and propre.size() < int(Reglages.BAGAGES_CAPACITE[id]):
				propre.append(cle)
		r["contenus"][id] = propre
	var dehors_bruts: Array = d.get("dehors") if d.get("dehors") is Array else []
	for o in dehors_bruts:
		if not o is Dictionary or not o.get("cle") is String or not (o["cle"] as String).contains(":"):
			continue
		var p: Variant = o.get("position")
		var lieu := int(o.get("lieu", 0)) if (o.get("lieu", 0) is int or o.get("lieu", 0) is float) else -1
		# Un lieu inconnu est oublié : l'objet revient dans la réserve de Ma maison (rien ne se perd).
		if not p is Array or (p as Array).size() != 2 or not Reglages.BAGAGES_DEHORS_MAX_LIEUX.has(lieu) \
				or r["dehors"].filter(func(q: Dictionary) -> bool: return q["lieu"] == lieu).size() >= int(Reglages.BAGAGES_DEHORS_MAX_LIEUX[lieu]):
			continue
		# Au millimètre (et au millième de radian) : relu du fichier, c'est exactement la même chose.
		var propre := {"cle": o["cle"], "lieu": lieu,
				"position": [snappedf(float(p[0]), 0.001), snappedf(float(p[1]), 0.001)],
				"angle": snappedf(float(o.get("angle", 0.0)), 0.001)}
		# Schéma 13 : la hauteur d'un objet posé sur un rocher de la montagne.
		if o.get("hauteur") is float or o.get("hauteur") is int:
			propre["hauteur"] = snappedf(float(o["hauteur"]), 0.001)
		r["dehors"].append(propre)
	return r


## Les réglages du temps de jeu (espace parents, schéma 13) relus proprement : { offert, seance, max
## (minutes, dans leurs bornes de Reglages, max jamais sous offert), illimite } ; absents : ceux de départ.
static func temps_parents_propres(brut: Variant) -> Dictionary:
	var d := _dico(brut)
	var entier := func(nom: String, defaut: int, bornes: Vector2i) -> int:
		var v: Variant = d.get(nom, defaut)
		return clampi(int(v) if (v is int or v is float) else defaut, bornes.x, bornes.y)
	var offert: int = entier.call("offert", Reglages.TEMPS_JEU_OFFERT_MINUTES, Reglages.TEMPS_JEU_OFFERT_BORNES)
	var seance: int = entier.call("seance", Reglages.TEMPS_JEU_SEANCE_MINUTES, Reglages.TEMPS_JEU_SEANCE_BORNES)
	var maximum: int = entier.call("max", Reglages.TEMPS_JEU_MAX_MINUTES, Reglages.TEMPS_JEU_MAX_BORNES)
	return {"offert": offert, "seance": seance, "max": maxi(maximum, offert),
			"illimite": d.get("illimite", false) is bool and bool(d.get("illimite", false))}


## La progression des listes, relue proprement (types JSON -> entiers et booléens).
static func listes_propres(brutes: Dictionary) -> Dictionary:
	var propres := {}
	for cle: String in brutes:
		var m = brutes[cle]
		if not m is Dictionary:
			continue
		var elements: Array = []
		for e in m.get("elements", []):
			if e is Dictionary:
				var propre := {"id": int(e.get("id", 0)), "cachette": int(e.get("cachette", 0)),
						"boite": clampi(int(e.get("boite", 0)), 0, Reglages.BOITE_MAITRISEE), "cle": e.get("cle", {})}
				# Mots et langue (étape 5b) : essais et réussites de la dictée (list.progress du web).
				if e.has("essais"):
					propre["essais"] = maxi(0, int(e["essais"]))
					propre["reussites"] = clampi(int(e.get("reussites", 0)), 0, propre["essais"])
				elements.append(propre)
		propres[cle] = {"type": str(m.get("type", "")), "prochain_id": int(m.get("prochain_id", 1)),
				"niveau": maxi(0, int(m.get("niveau", 0))), "ninja": bool(m.get("ninja", false)), "elements": elements}
	return propres


## Les objets posés dans Ma maison, relus proprement : { cle: String, piece: int (absent avant le
## schéma 7 : 0, la grande pièce), case: [colonne, rangée] dans cette pièce, angle: 0..3, dessus: bool
## (absent avant le schéma 5 : au sol) }. Les entrées mal formées sont oubliées.
static func placements_propres(bruts: Variant) -> Array:
	var propres: Array = []
	if not bruts is Array:
		return propres
	for o in bruts:
		if not o is Dictionary or not o.has("cle") or not o.get("case") is Array or (o["case"] as Array).size() != 2:
			continue
		propres.append({"cle": str(o["cle"]), "piece": maxi(0, int(o.get("piece", 0))), "case": [int(o["case"][0]), int(o["case"][1])],
				"angle": posmod(int(o.get("angle", 0)), 4), "dessus": bool(o.get("dessus", false))})
	return propres


## Écrit le fichier (temporaire, copies tournantes, renommage). Vrai si tout s'est bien passé.
## Pendant un lot (par_lot()), l'écriture attend la fin du lot.
func enregistrer() -> bool:
	if _lot > 0:
		_a_ecrire = true
		return true
	var octets := JSON.stringify(donnees, "\t").to_utf8_buffer()
	var temporaire := chemin + ".tmp"
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var f := FileAccess.open(temporaire, FileAccess.WRITE)
	if f == null:
		push_warning("Sauvegarde : écriture impossible (%s)" % temporaire)
		return false
	f.store_buffer(octets)
	f.close()
	if couper_avant_renommage:
		return false
	if FileAccess.file_exists(chemin):
		for k in range(COPIES, 1, -1):
			if FileAccess.file_exists(chemin_copie(chemin, k - 1)):
				DirAccess.rename_absolute(chemin_copie(chemin, k - 1), chemin_copie(chemin, k))
		DirAccess.copy_absolute(chemin, chemin_copie(chemin, 1))
	var ok := DirAccess.rename_absolute(temporaire, chemin) == OK
	if not ok:
		push_warning("Sauvegarde : écriture impossible (%s)" % chemin)
	return ok


## Fait `f` (plusieurs changements) puis écrit le fichier une seule fois : tout ou rien sur le disque.
func par_lot(f: Callable) -> Variant:
	_lot += 1
	var r: Variant = f.call()
	_lot -= 1
	if _lot == 0 and _a_ecrire:
		_a_ecrire = false
		enregistrer()
	return r


# --- Étoiles -----------------------------------------------------------------------

func etoiles() -> int:
	return int(donnees["etoiles"])


func ajouter_etoiles(n: int) -> void:
	if n == 0:
		return
	donnees["etoiles"] = etoiles() + n
	enregistrer()
	etoiles_changees.emit(etoiles())


## Dépense `n` étoiles (seulement pour débloquer un compagnon : CatalogueCompagnons.debloquer()).
## Faux, sans rien changer, s'il n'y en a pas assez.
func depenser_etoiles(n: int) -> bool:
	if n < 0 or etoiles() < n:
		return false
	donnees["etoiles"] = etoiles() - n
	enregistrer()
	etoiles_changees.emit(etoiles())
	return true


# --- Compagnons (lot 4) ----------------------------------------------------------------------

## Les compagnons tels qu'enregistrés (copie) : { debloques, choisis, couleurs, noms }.
func compagnons() -> Dictionary:
	return donnees["compagnons"].duplicate(true)


## Garde les compagnons (écrit tout de suite) ; les règles (prix, 3 au plus) sont dans
## CatalogueCompagnons.
func garder_compagnons(c: Dictionary) -> void:
	donnees["compagnons"] = compagnons_propres(c)
	enregistrer()
	compagnons_changes.emit()


# --- Bagages (sac à dos et valise) -----------------------------------------------------------

## Les bagages tels qu'enregistrés (copie) ; les règles sont dans Bagages.
func bagages() -> Dictionary:
	return donnees["bagages"].duplicate(true)


## Garde les bagages (écrit tout de suite, sauf pendant un lot).
func garder_bagages(b: Dictionary) -> void:
	donnees["bagages"] = bagages_propres(b)
	enregistrer()
	bagages_changes.emit()


# --- Enquêtes de l'école (lot 12) ------------------------------------------------------------

## Les enquêtes telles qu'enregistrées (copie) : { finies, derniers_lieux }.
func enquetes() -> Dictionary:
	return donnees["enquetes"].duplicate(true)


## Une enquête est finie : une de plus, et ses lieux (la suivante en prendra d'autres). Écrit tout de suite.
func finir_enquete(lieux: Array) -> void:
	var e := enquetes_propres({"finies": int(donnees["enquetes"]["finies"]) + 1, "derniers_lieux": lieux})
	donnees["enquetes"] = e
	enregistrer()


## Le badge de détective : gagné dès la première enquête finie.
func a_le_badge() -> bool:
	return int(donnees["enquetes"]["finies"]) > 0


# --- Ma maison et temps de jeu (étape 7) --------------------------------------------------

## Les objets posés dans Ma maison (copie) : [{ cle, piece, case: [colonne, rangée], angle, dessus }].
func placements() -> Array:
	return donnees["maison"]["objets"].duplicate(true)


## Garde les objets posés (écrit tout de suite).
func garder_placements(objets: Array) -> void:
	donnees["maison"]["objets"] = placements_propres(objets)
	enregistrer()


## Le temps de jeu enregistré tel quel (TempsJeu en tire celui du jour) : { date, utilise, gagne }.
## Les réglages du temps de jeu de l'espace parents (copie) : { offert, seance, max, illimite }.
func temps_parents() -> Dictionary:
	return donnees["temps_parents"].duplicate()


## Garde les réglages du temps de jeu (relus proprement : bornes, max jamais sous offert).
func garder_temps_parents(t: Dictionary) -> void:
	donnees["temps_parents"] = temps_parents_propres(t)
	enregistrer()


func temps_jeu() -> Dictionary:
	return donnees["temps_jeu"].duplicate()


func garder_temps_jeu(t: Dictionary) -> void:
	donnees["temps_jeu"] = {"date": str(t.get("date", "")), "utilise": maxf(0.0, float(t.get("utilise", 0.0))),
			"gagne": maxi(0, int(t.get("gagne", 0)))}
	enregistrer()


# --- Sac et meubles ---------------------------------------------------------------------

## Lot 8 : les exemplaires de `cle` (clé de Décorer) pris au Magasin de meubles.
func pris_au_magasin(cle: String) -> int:
	return int(donnees["magasin"]["pris"].get(cle, 0))


## Lot 8 : prend un exemplaire de `cle` au magasin (gratuit : aucune étoile n'est dépensée). Faux, sans
## rien écrire, quand elle en a déjà pris Reglages.MAGASIN_MAX_PAR_OBJET.
func prendre_au_magasin(cle: String) -> bool:
	if pris_au_magasin(cle) >= Reglages.MAGASIN_MAX_PAR_OBJET:
		return false
	donnees["magasin"]["pris"][cle] = pris_au_magasin(cle) + 1
	enregistrer()
	return true


func quantite(objet: String) -> int:
	return int(donnees["sac"].get(objet, 0))


func ajouter_au_sac(objet: String, n := 1) -> void:
	donnees["sac"][objet] = quantite(objet) + n
	enregistrer()


func nombre_meubles(meuble: String) -> int:
	return int(donnees["meubles"].get(meuble, 0))


func ajouter_meuble(meuble: String) -> void:
	donnees["meubles"][meuble] = nombre_meubles(meuble) + 1
	enregistrer()


## gagnerMeubleNiveau() : un meuble offert pour un niveau gagné, un qu'elle n'a pas encore si
## possible ; il va dans le sac des meubles. Renvoie son identifiant.
func gagner_meuble_niveau(alea: RandomNumberGenerator = null) -> String:
	var formes := Recompenses.MEUBLES.keys()
	formes.sort()
	var nouveaux := formes.filter(func(f: String) -> bool: return nombre_meubles(f) == 0)
	var pool: Array = nouveaux if not nouveaux.is_empty() else formes
	var g := alea if alea else RandomNumberGenerator.new()
	if alea == null:
		g.randomize()
	var forme: String = pool[g.randi_range(0, pool.size() - 1)]
	ajouter_meuble(forme)
	return forme


## Coffre rare (pour l'instant) : des étoiles et un objet rare du Food Kit, un qu'elle n'a pas
## encore si possible. Renvoie { etoiles, objet }.
func ouvrir_coffre_rare(alea: RandomNumberGenerator = null) -> Dictionary:
	var rares: Array = Recompenses.OBJETS_RARES.duplicate()
	var nouveaux := rares.filter(func(o: String) -> bool: return quantite(o) == 0)
	var pool: Array = nouveaux if not nouveaux.is_empty() else rares
	var g := alea if alea else RandomNumberGenerator.new()
	if alea == null:
		g.randomize()
	var objet: String = pool[g.randi_range(0, pool.size() - 1)]
	donnees["sac"][objet] = quantite(objet) + 1
	donnees["coffres_rares"] = int(donnees["coffres_rares"]) + 1
	donnees["etoiles"] = etoiles() + Reglages.ETOILES_COFFRE_RARE
	enregistrer()
	etoiles_changees.emit(etoiles())
	return {"etoiles": Reglages.ETOILES_COFFRE_RARE, "objet": objet}


# --- Atelier : tenue (étape 6) --------------------------------------------------------------

## Vrai si l'élément « catégorie:id » avait été acheté avant que tout devienne gratuit (2 déc. 2026).
## Gardé pour relire les anciennes sauvegardes ; GardeRobe.possede() ne s'en sert plus.
func possede(cle: String) -> bool:
	return donnees["garde_robe"]["achats"].has(cle)


## La tenue gardée ({} : jamais choisie, GardeRobe.tenue_propre() donne celle de départ).
func tenue() -> Dictionary:
	return donnees["garde_robe"]["tenue"].duplicate(true)


func garder_tenue(t: Dictionary) -> void:
	donnees["garde_robe"]["tenue"] = t.duplicate(true)
	enregistrer()
	tenue_changee.emit()


# --- Éléments vus ----------------------------------------------------------------------

func deja_vu(maison: int, id: int) -> bool:
	return donnees["vus"].get(str(maison), []).has(id)


## Note que l'élément a été vu. Vrai si c'est la toute première fois (l'objet va alors dans le sac).
func marquer_vu(maison: int, id: int) -> bool:
	if deja_vu(maison, id):
		return false
	if not donnees["vus"].has(str(maison)):
		donnees["vus"][str(maison)] = []
	donnees["vus"][str(maison)].append(id)
	enregistrer()
	return true


func decouverte_finie(maison: int) -> void:
	donnees["decouvertes"][str(maison)] = int(donnees["decouvertes"].get(str(maison), 0)) + 1
	enregistrer()


func rappel_fini(maison: int) -> void:
	donnees["rappels"][str(maison)] = int(donnees["rappels"].get(str(maison), 0)) + 1
	enregistrer()


# --- Objet à trouver de chaque élément ----------------------------------------------------

## Les objets des éléments `ids` de la maison : { id: identifiant d'objet }. Un élément garde pour
## toujours l'objet qu'il a reçu la première fois ; un nouvel élément reçoit un objet tiré de son
## identifiant (toujours le même), en évitant ceux déjà pris dans la maison tant qu'il en reste.
func objets_de(maison: int, ids: Array, catalogue: PackedStringArray) -> Dictionary:
	var cle := str(maison)
	if not donnees["objets"].has(cle):
		donnees["objets"][cle] = {}
	var connus: Dictionary = donnees["objets"][cle]
	var resultat := {}
	var pris := {}
	for id in ids:
		if connus.has(str(id)):
			resultat[id] = connus[str(id)]
			pris[connus[str(id)]] = true
	var change := false
	for id in ids:
		if resultat.has(id):
			continue
		var depart := absi(("%d:%d" % [maison, id]).hash()) % catalogue.size()
		var choix := catalogue[depart]
		for k in catalogue.size():
			var candidat := catalogue[(depart + k) % catalogue.size()]
			if not pris.has(candidat):
				choix = candidat
				break
		resultat[id] = choix
		pris[choix] = true
		connus[str(id)] = choix
		change = true
	if change:
		enregistrer()
	return resultat


# --- Réglages ------------------------------------------------------------------------------

func reglage(nom: String, defaut: Variant) -> Variant:
	return donnees["reglages"].get(nom, defaut)


func regler(nom: String, valeur: Variant) -> void:
	donnees["reglages"][nom] = valeur
	enregistrer()


static func _dico(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}
