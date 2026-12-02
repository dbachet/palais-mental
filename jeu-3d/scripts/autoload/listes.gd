extends Node
## Autoload « Listes » : les listes des maisons 1 à 5 (PLAN §5, décision de Damien du 2 déc. 2026 :
## les listes se saisissent à la main dans le jeu, comme dans l'app web ; pas de téléchargement).
##
## - Les listes sont rangées dans user://listes/ (StockageListes) et relues au lancement.
## - Au tout premier lancement, les 3 listes d'exemple intégrées (donnees/listes_exemple/) y sont
##   installées : elles servent de contenu de départ, et les parents peuvent les modifier ou les
##   supprimer (elles ne reviennent pas).
## - L'espace parents crée, modifie et supprime les listes (enregistrer_liste, supprimer_liste) ;
##   une liste qui a des erreurs n'est jamais enregistrée.
## - Chaque élément reçoit un identifiant stable et une cachette (ProgressionListes) : corriger
##   une liste ne fait rien perdre.
## - À chaque changement, le signal `listes_pretes` est émis (le village met ses panneaux à jour).

signal listes_pretes

const DOSSIER_EXEMPLES := "res://donnees/listes_exemple/"
const ORIGINE_EXEMPLE := "exemple"
const ORIGINE_PARENTS := "parents"
const NOMS_TYPES := {"revision": "révision", "mots": "mots", "langue": "langue"}
const PICTOGRAMMES := {"revision": "📖", "mots": "✏️", "langue": "🌍"}
## Dossier où les parents déposent des images depuis l'app Fichiers de l'iPad
## (Sur l'iPad > Palais mental > images_a_importer) : Godot 4.7 n'a pas de sélecteur de
## fichiers natif sur iOS.
const DOSSIER_IMPORT := "user://images_a_importer/"

## Faux : _ready() ne lance rien (les tests règlent les chemins, puis appellent demarrer()).
var demarrage_auto := true
var racine_listes := "user://listes/"
var fichier_progression := ProgressionListes.CHEMIN_DEFAUT
var dossier_exemples := DOSSIER_EXEMPLES
var dossier_import := DOSSIER_IMPORT

var stockage: StockageListes
var progression: ProgressionListes
## Vrai après le premier chargement.
var pretes := false

var _listes := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if demarrage_auto:
		demarrer()


## Installe les exemples au premier lancement, puis relit les listes et la progression.
func demarrer() -> void:
	stockage = StockageListes.new(racine_listes)
	progression = ProgressionListes.new(fichier_progression)
	progression.charger()
	if not stockage.est_initialise():
		installer_exemples()
	DirAccess.make_dir_recursive_absolute(dossier_import)
	_recalculer()
	pretes = true
	print("Listes : %s" % resume())
	listes_pretes.emit.call_deferred()


# --- Lire --------------------------------------------------------------------------

## La liste de la maison `n`, ou null :
## { nom, type, texte, items, images: { n: chemin }, langue_de, langue_vers, date, origine,
##   elements: [{ id, cachette, boite, cle }] } ; `elements` suit l'ordre de `items`.
func liste_de_maison(n: int) -> Variant:
	return _listes.get(n)


## État de chaque maison pour l'espace parents : [{ maison, nom, type, nombre, date, origine }].
func etat_maisons() -> Array:
	var etats: Array = []
	for n in range(Reglages.MAISON_MIN, Reglages.MAISON_MAX + 1):
		var l = _listes.get(n)
		if l == null:
			etats.append({"maison": n, "nom": "", "type": "", "nombre": 0, "date": "", "origine": ""})
		else:
			etats.append({"maison": n, "nom": l["nom"], "type": l["type"], "nombre": l["items"].size(), "date": l["date"],
					"origine": l["origine"]})
	return etats


## Une ligne pour le journal : « maison 1 « Les volcans » (12 éléments, exemple), … ».
func resume() -> String:
	var morceaux := PackedStringArray()
	for n in range(Reglages.MAISON_MIN, Reglages.MAISON_MAX + 1):
		var l = _listes.get(n)
		if l != null:
			morceaux.append("maison %d « %s » (%d éléments, %s, %d image(s))" % [n, l["nom"], l["items"].size(), l["origine"], l["images"].size()])
	return ", ".join(morceaux) if not morceaux.is_empty() else "aucune liste"


# --- Écrire ------------------------------------------------------------------------

## Vérifie une liste saisie, comme l'app web avant d'enregistrer : la liste des erreurs (vide : tout va bien).
## `liste` : { nom, type, langue_de, langue_vers, texte, images: { n: chemin } }.
static func verifier_liste(liste: Dictionary) -> Array:
	var erreurs: Array = []
	if TexteJS.trim(str(liste.get("nom", ""))).is_empty():
		erreurs.append("Il faut un nom pour la liste")
	if not NOMS_TYPES.has(liste.get("type", "")):
		erreurs.append("Choisis le type de la liste")
		return erreurs
	erreurs.append_array(StockageListes.analyser_liste(liste, str(liste.get("texte", "")), liste.get("images", {}))["errors"])
	return erreurs


## Enregistre la liste de la maison `n` si elle n'a pas d'erreur. Renvoie les erreurs (vide : enregistrée).
## Les éléments reconnus gardent leur identifiant et leur cachette (ProgressionListes).
func enregistrer_liste(n: int, liste: Dictionary) -> Array:
	var erreurs := verifier_liste(liste)
	if not erreurs.is_empty():
		return erreurs
	var a_garder := liste.duplicate()
	a_garder["nom"] = TexteJS.trim(liste["nom"])
	# Comme imagesDe() : seules les images utilisées par le texte restent attachées à la liste.
	var utilisees := {}
	if liste["type"] == "revision":
		for it: Dictionary in FormatRevision.analyser(liste["texte"])["items"]:
			if TexteJS.vrai(it.get("image")):
				utilisees[int(it["image"])] = liste["images"][int(it["image"])]
	a_garder["images"] = utilisees
	a_garder["date"] = Time.get_datetime_string_from_system(false, true)
	a_garder["origine"] = liste.get("origine", ORIGINE_PARENTS)
	if not stockage.ecrire(n, a_garder):
		return ["L'iPad n'a pas pu enregistrer la liste (place disponible ?)"]
	_recalculer()
	listes_pretes.emit()
	return []


func supprimer_liste(n: int) -> void:
	stockage.supprimer(n)
	_recalculer()
	listes_pretes.emit()


## Range une image choisie pour la maison `n` (réduite, en JPEG) ; renvoie son chemin ou "".
func importer_image(n: int, source: String) -> String:
	return stockage.importer_image(n, source)


## Les images déposées par les parents dans le dossier d'import (jpg, png, webp), par ordre alphabétique.
func images_a_importer() -> PackedStringArray:
	var chemins := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dossier_import):
		return chemins
	var noms := Array(DirAccess.get_files_at(dossier_import))
	noms.sort()
	for nom: String in noms:
		if nom.get_extension().to_lower() in ["jpg", "jpeg", "png", "webp"]:
			chemins.append(dossier_import + nom)
	return chemins


## Si la maison `n` n'a plus de liste enregistrée, efface les images laissées par un éditeur annulé.
func oublier_images_en_attente(n: int) -> void:
	var l = _listes.get(n)
	stockage.nettoyer_images(n, [] if l == null else l["images"].values())


## Installe les listes d'exemple dans le stockage (premier lancement).
func installer_exemples() -> void:
	var chemins: Array = []
	for nom in _fichiers(dossier_exemples):
		chemins.append(nom)
	for sous_dossier in DirAccess.get_directories_at(dossier_exemples):
		for nom in _fichiers(dossier_exemples + sous_dossier):
			chemins.append(sous_dossier + "/" + nom)
	var repartition := NomsFichiers.repartir(chemins)
	for n: int in repartition["listes"]:
		var info: Dictionary = repartition["listes"][n]
		var images := {}
		for numero in repartition["images"].get(n, {}):
			var chemin := stockage.importer_image(n, dossier_exemples + repartition["images"][n][numero])
			if chemin != "":
				images[numero] = chemin
		var liste := {"nom": info["nom"], "type": info["type"], "langue_de": info["langue_de"], "langue_vers": info["langue_vers"],
				"texte": FileAccess.get_file_as_bytes(dossier_exemples + info["chemin"]).get_string_from_utf8(), "images": images,
				"origine": ORIGINE_EXEMPLE}
		if verifier_liste(liste).is_empty():
			stockage.ecrire(n, liste)
		else:
			push_warning("Liste d'exemple « %s » en erreur : %s" % [info["chemin"], verifier_liste(liste)])
	stockage.marquer_initialise()


func _recalculer() -> void:
	_listes = {}
	for n in range(Reglages.MAISON_MIN, Reglages.MAISON_MAX + 1):
		var l := stockage.lire(n)
		if l.is_empty():
			continue
		var lu := StockageListes.analyser_liste(l, l["texte"], l["images"])
		if not lu["errors"].is_empty():
			push_warning("Liste de la maison %d illisible : %s" % [n, lu["errors"]])
			continue
		l["items"] = lu["items"]
		l["elements"] = progression.mettre_a_jour(n, l["type"], l["items"])
		_listes[n] = l
	progression.sauvegarder()


## Fichiers d'un dossier de res:// : dans le jeu exporté, un fichier importé n'apparaît que par
## son « .import » ou son « .remap » ; on retrouve son nom d'origine.
static func _fichiers(dossier: String) -> PackedStringArray:
	var noms := PackedStringArray()
	for nom in DirAccess.get_files_at(dossier):
		for suffixe in [".import", ".remap"]:
			if nom.ends_with(suffixe):
				nom = nom.trim_suffix(suffixe)
		if nom.ends_with(".uid") or noms.has(nom):
			continue
		noms.append(nom)
	return noms


## Image d'une leçon (chemin donné par liste_de_maison(), dans user://) en texture.
static func charger_image(chemin: String) -> Texture2D:
	var image := Image.load_from_file(chemin) if chemin.begins_with("user://") else StockageListes.lire_image(chemin)
	return ImageTexture.create_from_image(image) if image != null else null
