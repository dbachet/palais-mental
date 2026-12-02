extends Node
## Autoload « Sauvegarde » : ce que la joueuse a gagné (étape 4, version minimale ; PLAN §4).
##
## Fichier : user://sauvegarde.json, écrit de façon atomique (fichier temporaire, puis renommage),
## avec un numéro de schéma. L'étape 5 ajoutera les copies tournantes (.1, .2, .3) et les migrations.
##
## Schéma 1 :
##   {
##     "schema": 1,
##     "etoiles": 0,                                  étoiles gagnées (dépensées à l'atelier, étape 6)
##     "sac": { "cupcake": 2, … },                    objets du Food Kit trouvés : identifiant -> quantité
##     "vus": { "1": [3, 5, …], … },                  éléments déjà vus une fois, par maison (identifiants
##                                                    de ProgressionListes)
##     "objets": { "1": { "3": "cupcake", … }, … },   l'objet à trouver de chaque élément (stable)
##     "decouvertes": { "1": 2, … },                  visites « Découvrir » terminées, par maison
##     "reglages": { "vitesse_lettres": 1.5 }         réglages mémorisés (curseur de vitesse des lettres)
##   }
##
## Pourquoi user://progression_listes.json (étape 3) reste à part : il décrit les listes elles-mêmes
## (identifiants stables, cachettes, boîtes) et il est recalculé par l'autoload Listes à chaque
## changement de liste. Ce fichier-ci ne garde que les gains de la joueuse, rangés par (maison,
## identifiant d'élément) : les deux se retrouvent par l'identifiant, qui ne change jamais. L'étape 5
## pourra les réunir dans un même fichier par une migration (schéma 2) sans rien perdre.

signal etoiles_changees(total: int)

const SCHEMA := 1
const CHEMIN_DEFAUT := "user://sauvegarde.json"
## Vitesse de l'animation des lettres par défaut (AppState.animationSpeed de js/app.js : 1,5 s par lettre).
const VITESSE_LETTRES_DEFAUT := 1.5

## Faux : _ready() ne charge rien (les tests règlent le chemin, puis appellent utiliser()).
var demarrage_auto := true
var chemin := CHEMIN_DEFAUT
var donnees := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if demarrage_auto:
		charger()
	else:
		donnees = vide()


static func vide() -> Dictionary:
	return {"schema": SCHEMA, "etoiles": 0, "sac": {}, "vus": {}, "objets": {}, "decouvertes": {},
			"reglages": {"vitesse_lettres": VITESSE_LETTRES_DEFAUT}}


## Change de fichier et le relit (tests : un fichier par test).
func utiliser(chemin_fichier: String) -> void:
	chemin = chemin_fichier
	charger()


## Relit le fichier. Absent ou illisible : une sauvegarde vide (le fichier illisible est gardé à côté).
func charger() -> void:
	donnees = vide()
	if not FileAccess.file_exists(chemin):
		return
	# JSON.new().parse() plutôt que JSON.parse_string() : un fichier abîmé n'écrit pas d'erreur.
	var json := JSON.new()
	var lu = json.data if json.parse(FileAccess.get_file_as_string(chemin)) == OK else null
	if not lu is Dictionary:
		push_warning("Sauvegarde illisible : %s (copiée en .illisible, on repart de zéro)" % chemin)
		DirAccess.copy_absolute(chemin, chemin + ".illisible")
		return
	donnees["schema"] = int(lu.get("schema", SCHEMA))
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


## Écrit le fichier (atomique). Vrai si tout s'est bien passé.
func enregistrer() -> bool:
	var ok := ProgressionListes.ecrire_atomique(chemin, JSON.stringify(donnees, "\t").to_utf8_buffer())
	if not ok:
		push_warning("Sauvegarde : écriture impossible (%s)" % chemin)
	return ok


# --- Étoiles -----------------------------------------------------------------------

func etoiles() -> int:
	return int(donnees["etoiles"])


func ajouter_etoiles(n: int) -> void:
	donnees["etoiles"] = etoiles() + n
	enregistrer()
	etoiles_changees.emit(etoiles())


# --- Sac -----------------------------------------------------------------------------

func quantite(objet: String) -> int:
	return int(donnees["sac"].get(objet, 0))


func ajouter_au_sac(objet: String, n := 1) -> void:
	donnees["sac"][objet] = quantite(objet) + n
	enregistrer()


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
