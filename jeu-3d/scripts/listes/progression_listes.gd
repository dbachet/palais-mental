class_name ProgressionListes
extends RefCounted
## Identifiants stables et cachettes des éléments des listes (PLAN §3, méthode des lieux).
##
## Chaque élément d'une liste (question, leçon, mot) reçoit un identifiant entier, stable pour
## sa maison, et une cachette (0 à 11 : 1re pièce, 12 à 23 : 2e pièce). Quand la liste change
## sur le dépôt, les anciens éléments sont retrouvés dans la nouvelle liste comme à l'édition
## dans l'app web (Storage.updateCardList() de js/app.js, branche `monde-virtuel`) :
##   1. même clé (FormatRevision.meme_cle = memeCle() : même question ; leçon de même titre,
##      même texte ou même image) ;
##   2. sinon même seconde clé (memeSecondeCle() : question de même réponse) ;
##   3. sinon même place dans le texte, si le nombre d'éléments n'a pas changé (révision seulement,
##      comme l'app web).
## Mots : même mot. Langue : même traduction, sinon même mot montré.
## Un élément retrouvé garde son identifiant, sa cachette et sa boîte (progression, étape 5).
##
## Rangement (port de rangerListe() de js/monde.js, mode « ordonné ») : dans l'ordre du texte,
## chaque nouvel élément prend la première cachette libre après celle de l'élément qui le
## précède. Jusqu'à 12 éléments : une pièce ; jusqu'à 24 : deux ; au-delà, des éléments partagent
## une cachette. On range aussi les mots et les langues dans l'ordre (l'app web les tire au hasard) :
## voir le Journal de l'étape 3 dans PLAN.md.
##
## Les données sont sérialisables telles quelles (JSON) :
## { version: 1, maisons: { "1": { type, prochain_id, elements: [{ id, cachette, boite, cle }] } } }
## Pour l'instant dans user://progression_listes.json (écriture atomique : fichier temporaire
## puis renommage) ; la sauvegarde complète de l'étape 5 les reprendra.

const VERSION := 1
const CHEMIN_DEFAUT := "user://progression_listes.json"

var chemin := CHEMIN_DEFAUT
var donnees := {"version": VERSION, "maisons": {}}


func _init(chemin_fichier := CHEMIN_DEFAUT) -> void:
	chemin = chemin_fichier


## Relit le fichier (absent ou illisible : progression vide).
func charger() -> void:
	donnees = {"version": VERSION, "maisons": {}}
	if not FileAccess.file_exists(chemin):
		return
	var lu = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not lu is Dictionary or not lu.get("maisons") is Dictionary:
		return
	for cle: String in lu["maisons"]:
		var m: Dictionary = lu["maisons"][cle]
		var elements: Array = []
		for e: Dictionary in m.get("elements", []):
			elements.append({"id": int(e.get("id", 0)), "cachette": int(e.get("cachette", 0)),
					"boite": int(e.get("boite", 0)), "cle": e.get("cle", {})})
		donnees["maisons"][cle] = {"type": str(m.get("type", "")), "prochain_id": int(m.get("prochain_id", 1)),
				"elements": elements}


## Écrit le fichier de façon atomique. Vrai si tout s'est bien passé.
func sauvegarder() -> bool:
	return ecrire_atomique(chemin, JSON.stringify(donnees, "\t").to_utf8_buffer())


## Éléments de la maison : [{ id, cachette, boite, cle }] dans l'ordre de la liste (vide si aucune).
func elements_de(maison: int) -> Array:
	return donnees["maisons"].get(str(maison), {}).get("elements", [])


## La liste de la maison vient d'être lue : retrouve les anciens éléments, donne un identifiant
## aux nouveaux, range le tout. Renvoie les éléments, dans l'ordre de `items`.
func mettre_a_jour(maison: int, type: String, items: Array) -> Array:
	var cle := str(maison)
	var avant: Dictionary = donnees["maisons"].get(cle, {"type": type, "prochain_id": 1, "elements": []})
	# Une liste d'un autre type : rien à retrouver (mais les identifiants ne reviennent jamais).
	var anciens: Array = avant["elements"] if avant["type"] == type else []
	var correspondances := associer(anciens, items, type)
	var prochain_id: int = avant["prochain_id"]
	for e: Dictionary in avant["elements"]:
		prochain_id = maxi(prochain_id, int(e["id"]) + 1)
	var ids: Array = []
	var boites := {}
	var places_avant := {}
	for i in items.size():
		var ancien = correspondances[i]
		var id: int
		if ancien == null:
			id = prochain_id
			prochain_id += 1
		else:
			id = ancien["id"]
			boites[id] = ancien["boite"]
			places_avant[id] = ancien["cachette"]
		ids.append(id)
	var places := ranger(ids, places_avant, nombre_cachettes(items.size()))
	var elements: Array = []
	for i in items.size():
		var item: Dictionary = (items[i] as Dictionary).duplicate()
		item.erase("bloc")
		elements.append({"id": ids[i], "cachette": places[ids[i]], "boite": boites.get(ids[i], 0), "cle": item})
	donnees["maisons"][cle] = {"type": type, "prochain_id": prochain_id, "elements": elements}
	return elements


## Cachettes utilisées pour `n` éléments : 12 (une pièce), puis 24 (deux pièces), jamais plus.
static func nombre_cachettes(n: int) -> int:
	var pieces := clampi(ceili(n / float(Reglages.CACHETTES_PAR_PIECE)), 1, Reglages.PIECES_MAX)
	return pieces * Reglages.CACHETTES_PAR_PIECE


static func _meme_cle(type: String, a: Dictionary, b: Dictionary) -> bool:
	match type:
		"revision":
			return FormatRevision.meme_cle(a, b)
		"mots":
			return FormatMots.meme_cle(a, b)
		"langue":
			return FormatLangue.meme_cle(a, b)
	return false


static func _meme_seconde_cle(type: String, a: Dictionary, b: Dictionary) -> bool:
	match type:
		"revision":
			return FormatRevision.meme_seconde_cle(a, b)
		"langue":
			return FormatLangue.meme_seconde_cle(a, b)
	return false


## Pour chaque nouvel élément, l'ancien élément qui lui correspond (ou null).
## `anciens` : [{ id, cle, … }] ; `nouveaux` : les éléments lus. Port de updateCardList().
static func associer(anciens: Array, nouveaux: Array, type: String) -> Array:
	var pris := {}
	var reclamer := func(test: Callable) -> Variant:
		for c: Dictionary in anciens:
			if not pris.has(c["id"]) and test.call(c):
				pris[c["id"]] = true
				return c
		return null
	var correspondances: Array = []
	for it: Dictionary in nouveaux:
		correspondances.append(reclamer.call(func(c: Dictionary) -> bool: return _meme_cle(type, c["cle"], it)))
	for i in nouveaux.size():
		if correspondances[i] == null:
			var it: Dictionary = nouveaux[i]
			correspondances[i] = reclamer.call(func(c: Dictionary) -> bool: return _meme_seconde_cle(type, c["cle"], it))
	if type == "revision" and nouveaux.size() == anciens.size():
		for i in nouveaux.size():
			if correspondances[i] == null:
				var it: Dictionary = nouveaux[i]
				var ancien: Dictionary = anciens[i]
				correspondances[i] = reclamer.call(func(c: Dictionary) -> bool:
					return c == ancien and FormatRevision.est_lecon(c["cle"]) == FormatRevision.est_lecon(it))
	return correspondances


## Range les éléments (identifiants, dans l'ordre du texte) dans `nombre` cachettes :
## { id: cachette }. `avant` : { id: cachette } des éléments déjà rangés, qui la gardent.
## Port de rangerListe() (js/monde.js), mode ordonné.
static func ranger(ids: Array, avant: Dictionary, nombre: int) -> Dictionary:
	var places := {}
	for k in ids:
		if avant.has(k) and int(avant[k]) >= 0 and int(avant[k]) < nombre:
			places[k] = int(avant[k])
	var pris := {}
	for v in places.values():
		pris[v] = true
	for i in ids.size():
		var k = ids[i]
		if places.has(k):
			continue
		var depart := 0
		for j in range(i - 1, -1, -1):
			if places.has(ids[j]):
				depart = places[ids[j]] + 1
				break
		var cachette := -1
		for s in range(depart, nombre):
			if not pris.has(s):
				cachette = s
				break
		if cachette < 0:
			for s in nombre:
				if not pris.has(s):
					cachette = s
					break
		# Maison pleine : on partage une cachette.
		if cachette < 0:
			cachette = i % nombre
		places[k] = cachette
		pris[cachette] = true
	# Des cachettes se libèrent : les éléments qui en partageaient une vont chacun sur la sienne.
	var libres: Array = []
	for s in nombre:
		if not pris.has(s):
			libres.append(s)
	if not libres.is_empty():
		var vus := {}
		for k in ids:
			if not vus.has(places[k]):
				vus[places[k]] = true
				continue
			if libres.is_empty():
				continue
			places[k] = libres.pop_front()
			vus[places[k]] = true
	return places


## Écrit `octets` dans `chemin` sans risque de fichier à moitié écrit : fichier temporaire, puis renommage.
static func ecrire_atomique(chemin_fichier: String, octets: PackedByteArray) -> bool:
	var temporaire := chemin_fichier + ".tmp"
	DirAccess.make_dir_recursive_absolute(chemin_fichier.get_base_dir())
	var f := FileAccess.open(temporaire, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(octets)
	f.close()
	return DirAccess.rename_absolute(temporaire, chemin_fichier) == OK
