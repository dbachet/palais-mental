class_name NomsFichiers
extends RefCounted
## Nom de fichier → maison et type de liste (PLAN §5) :
##   « 1-Les volcans.revision.txt »          maison 1, révision (questions et leçons)
##   « 2-Mots invariables.mots.txt »         maison 2, mots à réécrire
##   « 3-Anglais animaux.langue-en-fr.txt »  maison 3, langue : on montre l'anglais (en),
##                                           elle trouve le français (fr)
##   « 1-Les volcans/3.jpg » (ou 3.png)      image [📷 3] de la liste de la maison 1
## Le chiffre du début donne la maison (1 à 5), le texte entre le tiret et le suffixe donne
## le nom affiché. Un fichier qui ne suit pas ce format est ignoré, avec un message pour les
## parents. Deux listes pour la même maison : la première par ordre alphabétique gagne.

const TYPES := ["revision", "mots", "langue"]
const EXTENSIONS_IMAGES := ["jpg", "jpeg", "png"]
const EXEMPLE := "« 1-Les volcans.revision.txt »"


## Fichiers rangés sans message : README, licence, fichiers cachés (« .gitignore »…).
static func ignore_sans_message(chemin: String) -> bool:
	for segment in chemin.split("/"):
		if segment.begins_with("."):
			return true
	var nom := chemin.get_file().to_lower()
	return not chemin.contains("/") and (nom.begins_with("readme") or nom.begins_with("licen"))


## Numéro de maison au début de « N-… », ou 0 s'il n'y en a pas.
static func _numero(nom: String) -> int:
	var tiret := nom.find("-")
	if tiret <= 0 or not TexteJS.que_des_chiffres(nom.substr(0, tiret)):
		return 0
	return nom.substr(0, tiret).to_int()


const ACCENTS := {"à": "a", "â": "a", "ä": "a", "é": "e", "è": "e", "ê": "e", "ë": "e", "î": "i", "ï": "i",
		"ô": "o", "ö": "o", "ù": "u", "û": "u", "ü": "u", "ç": "c", "ÿ": "y", "ñ": "n", "œ": "oe", "æ": "ae"}


## Nom simplifié pour rapprocher un dossier de sa liste : minuscules, sans accents (ni lettres
## accentuées toutes faites, ni accents combinés U+0300 à U+036F), sans espaces au bord.
static func cle_souple(nom: String) -> String:
	var sortie := ""
	for c in TexteJS.trim(nom).to_lower():
		var code := c.unicode_at(0)
		if code >= 0x300 and code <= 0x36F:
			continue
		sortie += ACCENTS.get(c, c)
	return sortie


## Analyse le nom d'une liste (fichier à la racine du dépôt).
## Bon nom : { maison, nom, type, langue_de, langue_vers, chemin, base } (base : sans le suffixe,
## c'est aussi le nom du dossier des images). Sinon : { erreur: message pour les parents }.
static func analyser_nom(chemin: String) -> Dictionary:
	var fichier := chemin.get_file()
	if fichier.get_extension().to_lower() != "txt":
		return {"erreur": "« %s » est ignoré : une liste est un fichier texte qui finit par « .revision.txt », « .mots.txt » ou « .langue-en-fr.txt » (par exemple %s)." % [fichier, EXEMPLE]}
	var sans_txt := fichier.get_basename()
	var suffixe := sans_txt.get_extension().to_lower()
	var base := sans_txt.get_basename()
	var type := ""
	var langue_de := ""
	var langue_vers := ""
	if suffixe == "revision" or suffixe == "mots":
		type = suffixe
	elif suffixe.begins_with("langue-"):
		var codes := suffixe.split("-")
		if codes.size() != 3:
			return {"erreur": "« %s » est ignoré : pour une liste de langue, le nom finit par « .langue-xx-yy.txt », avec la langue montrée puis la langue à écrire (par exemple « .langue-en-fr.txt »)." % fichier}
		for code in [codes[1], codes[2]]:
			if not Reglages.LANGUES.has(code):
				return {"erreur": "« %s » est ignoré : la langue « %s » est inconnue. Langues possibles : %s." % [fichier, code, ", ".join(PackedStringArray(Reglages.LANGUES.keys()))]}
		type = "langue"
		langue_de = codes[1]
		langue_vers = codes[2]
	else:
		return {"erreur": "« %s » est ignoré : le nom doit finir par « .revision.txt », « .mots.txt » ou « .langue-en-fr.txt » (par exemple %s)." % [fichier, EXEMPLE]}
	var maison := _numero(base)
	if maison < Reglages.MAISON_MIN or maison > Reglages.MAISON_MAX:
		return {"erreur": "« %s » est ignoré : le nom doit commencer par le numéro de la maison, de %d à %d, puis un tiret (par exemple %s)." % [fichier, Reglages.MAISON_MIN, Reglages.MAISON_MAX, EXEMPLE]}
	var nom := TexteJS.trim(base.substr(base.find("-") + 1))
	if nom.is_empty():
		return {"erreur": "« %s » est ignoré : il manque le nom de la liste après « %d- »." % [fichier, maison]}
	return {"maison": maison, "nom": nom, "type": type, "langue_de": langue_de, "langue_vers": langue_vers,
			"chemin": chemin, "base": base}


## Numéro d'une image « n.jpg », « n.jpeg » ou « n.png », ou 0 si le nom ne convient pas.
static func numero_image(fichier: String) -> int:
	if not fichier.get_extension().to_lower() in EXTENSIONS_IMAGES:
		return 0
	var n := fichier.get_basename()
	if not TexteJS.que_des_chiffres(n) or n.length() > 6:
		return 0
	return n.to_int()


## Répartit les fichiers d'un dépôt (chemins depuis sa racine) entre les maisons :
## { listes: { maison: analyse du nom }, images: { maison: { n: chemin } }, messages: [] }.
static func repartir(chemins: Array) -> Dictionary:
	var tries: Array = chemins.duplicate()
	tries.sort()
	var listes := {}
	var messages: Array = []
	var par_dossier := {}  # dossier → [fichiers]
	for chemin: String in tries:
		if ignore_sans_message(chemin):
			continue
		var segments := chemin.split("/")
		if segments.size() == 1:
			var info := analyser_nom(chemin)
			if info.has("erreur"):
				messages.append(info["erreur"])
				continue
			var n: int = info["maison"]
			if listes.has(n):
				messages.append("« %s » est ignoré : la maison %d a déjà la liste « %s » (s'il y en a deux, la première par ordre alphabétique gagne)." % [chemin, n, listes[n]["chemin"]])
				continue
			listes[n] = info
		elif segments.size() == 2:
			if not par_dossier.has(segments[0]):
				par_dossier[segments[0]] = []
			par_dossier[segments[0]].append(chemin)
		else:
			messages.append("« %s » est ignoré : les images vont directement dans le dossier de la liste, sans sous-dossier." % chemin)

	# Les dossiers d'images : celui qui porte exactement le nom de la liste, sinon un dossier au
	# nom presque identique (majuscules, ou lettre accentuée écrite autrement : « é » ou « e » + accent).
	var images := {}
	var dossiers: Array = par_dossier.keys()
	dossiers.sort()
	var dossier_de := {}  # maison → dossier retenu
	for n: int in listes:
		var base: String = listes[n]["base"]
		if par_dossier.has(base):
			dossier_de[n] = base
			continue
		for d: String in dossiers:
			if cle_souple(d) == cle_souple(base) and not dossier_de.values().has(d):
				dossier_de[n] = d
				messages.append("Le dossier « %s » sert aux images de « %s », mais son nom n'est pas exactement celui de la liste (« %s »)." % [d, listes[n]["chemin"], base])
				break
	for d: String in dossiers:
		var n := 0
		for m: int in dossier_de:
			if dossier_de[m] == d:
				n = m
		if n == 0:
			messages.append("Le dossier « %s » est ignoré : il n'y a pas de liste « %s.….txt » à qui donner ses images." % [d, d])
			continue
		images[n] = {}
		for chemin: String in par_dossier[d]:
			var numero := numero_image(chemin.get_file())
			if numero == 0:
				messages.append("« %s » est ignoré : une image doit s'appeler par son numéro, « 1.jpg » ou « 1.png » (pour [📷 1])." % chemin)
			elif images[n].has(numero):
				messages.append("« %s » est ignoré : l'image %d est déjà « %s »." % [chemin, numero, images[n][numero]])
			else:
				images[n][numero] = chemin
	return {"listes": listes, "images": images, "messages": messages}
