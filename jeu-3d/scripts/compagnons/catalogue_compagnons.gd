class_name CatalogueCompagnons
extends RefCounted
## Les compagnons fantaisie (lot 4 de la feuille de route 2) : les espèces, leur prix en étoiles et
## les règles. Décision de Damien : les étoiles (gagnées en révisant) ne servent qu'à débloquer les
## compagnons ; tout le reste du jeu est gratuit.
##
## - Une espèce se débloque une fois, avec ses étoiles (Sauvegarde.depenser_etoiles()) : jamais sans
##   assez d'étoiles, jamais deux fois. Ses couleurs et son nom se changent ensuite gratuitement.
## - Jusqu'à MAXIMUM compagnons la suivent (« choisis », dans l'ordre de leurs places derrière elle) ;
##   un compagnon débloqué la suit tout de suite s'il reste une place.
## - Le nom se choisit dans une liste de jolis noms à toucher (pas de clavier : elle a une
##   dysgraphie).
## Prix : le premier vite (une ou deux séances), les autres de plus en plus loin (une séance de
## révision donne environ 5 à 15 étoiles).

const MAXIMUM := 3

## Dans l'ordre de l'atelier (du moins cher au plus cher).
const ESPECES := {
	"fee": {"nom": "Fée-boule", "prix": 10, "nom_depart": "Paillette"},
	"lapin": {"nom": "Lapin-nuage", "prix": 20, "nom_depart": "Flocon"},
	"dragon": {"nom": "Mini-dragon", "prix": 35, "nom_depart": "Pistache"},
	"mouton": {"nom": "Mouton-nuage", "prix": 50, "nom_depart": "Guimauve"},
	"licorne": {"nom": "Chat-licorne", "prix": 75, "nom_depart": "Mochi"},
}

## Les noms à toucher (ceux de départ compris).
const NOMS: PackedStringArray = ["Paillette", "Flocon", "Pistache", "Guimauve", "Mochi", "Plume", "Bulle",
		"Nuage", "Pépite", "Caramel", "Myrtille", "Praline", "Biscuit", "Noisette", "Câlin", "Étoile"]


static func especes() -> PackedStringArray:
	return PackedStringArray(ESPECES.keys())


static func existe(e: String) -> bool:
	return ESPECES.has(e)


static func prix(e: String) -> int:
	return int(ESPECES.get(e, {}).get("prix", 0))


static func nom_espece(e: String) -> String:
	return str(ESPECES.get(e, {}).get("nom", e))


static func _donnees() -> Dictionary:
	var s := _sauvegarde()
	return s.compagnons() if s else {"debloques": [], "choisis": [], "couleurs": {}, "noms": {}}


static func _sauvegarde() -> Node:
	var arbre := Engine.get_main_loop() as SceneTree
	return arbre.root.get_node_or_null("Sauvegarde") if arbre else null


static func est_debloque(e: String) -> bool:
	return _donnees()["debloques"].has(e)


## Les espèces qui la suivent, dans l'ordre de leurs places (connues seulement).
static func choisis() -> PackedStringArray:
	var r: PackedStringArray = []
	for e in _donnees()["choisis"]:
		if existe(str(e)):
			r.append(str(e))
	return r


static func est_choisi(e: String) -> bool:
	return choisis().has(e)


static func couleur(e: String) -> String:
	var c := str(_donnees()["couleurs"].get(e, ""))
	var ids := Compagnon.couleurs_de(e)
	return c if ids.has(c) else (ids[0] if not ids.is_empty() else "")


static func nom(e: String) -> String:
	var n := str(_donnees()["noms"].get(e, ""))
	return n if n != "" else str(ESPECES.get(e, {}).get("nom_depart", nom_espece(e)))


## Les étoiles qui manquent pour débloquer `e` (0 : assez).
static func etoiles_manquantes(e: String) -> int:
	var s := _sauvegarde()
	return maxi(0, prix(e) - (s.etoiles() if s else 0))


## Débloque l'espèce `e` en dépensant son prix. Faux, sans rien changer, si elle est inconnue, déjà
## débloquée, ou s'il n'y a pas assez d'étoiles. Débloquée, elle la suit s'il reste une place.
static func debloquer(e: String) -> bool:
	var s := _sauvegarde()
	if s == null or not existe(e) or est_debloque(e):
		return false
	if not s.depenser_etoiles(prix(e)):
		return false
	var d := _donnees()
	d["debloques"].append(e)
	if d["choisis"].size() < MAXIMUM:
		d["choisis"].append(e)
	s.garder_compagnons(d)
	return true


## Emmène (ou laisse à la maison) le compagnon `e`. Faux s'il n'est pas débloqué, ou s'il y en a déjà
## MAXIMUM qui la suivent.
static func emmener(e: String, oui: bool) -> bool:
	var s := _sauvegarde()
	if s == null or not est_debloque(e):
		return false
	var d := _donnees()
	if oui:
		if d["choisis"].has(e):
			return true
		if d["choisis"].size() >= MAXIMUM:
			return false
		d["choisis"].append(e)
	else:
		d["choisis"].erase(e)
	s.garder_compagnons(d)
	return true


static func colorer(e: String, c: String) -> bool:
	var s := _sauvegarde()
	if s == null or not est_debloque(e) or not Compagnon.couleurs_de(e).has(c):
		return false
	var d := _donnees()
	d["couleurs"][e] = c
	s.garder_compagnons(d)
	return true


static func renommer(e: String, n: String) -> bool:
	var s := _sauvegarde()
	if s == null or not est_debloque(e) or not NOMS.has(n):
		return false
	var d := _donnees()
	d["noms"][e] = n
	s.garder_compagnons(d)
	return true


## La vignette dessinée de l'espèce dans sa couleur (outils/vignettes_compagnons.gd), ou null.
static func vignette(e: String, c := "") -> Texture2D:
	var chemin := "res://assets/genere/compagnons/%s_%s.png" % [e, c if c != "" else couleur(e)]
	return load(chemin) as Texture2D if ResourceLoader.exists(chemin) else null
