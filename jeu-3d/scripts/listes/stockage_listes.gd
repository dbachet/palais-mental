class_name StockageListes
extends RefCounted
## Les listes des maisons, saisies à la main dans l'espace parents (comme dans l'app web),
## rangées dans `racine` (user://listes/ pour le jeu) ; tout reste après une réinstallation
## par-dessus (PLAN §4) :
##   <n>/liste.json   { nom, type, langue_de, langue_vers, texte, images: { "n": chemin }, date, origine,
##                      dire_langue_de }
##                    type : « mots », « langue », ou un des types à questions (même texte, questions et
##                    leçons, que les listes « révision » de l'app web) : « questions » (je savais / à
##                    revoir), « qcm », « paires » (relier les réponses), « mixte » (QCM + relier). Dans
##                    le jeu, ces quatre-là se lisent { type: "revision", exercice: … } (la famille
##                    du texte, et la façon de l'interroger) ; une liste.json d'avant (« revision »)
##                    devient « questions ».
##                    dire_langue_de (listes de langue) : la voix dit aussi le mot montré dans sa
##                    langue (vrai par défaut : une liste écrite avant ce réglage le garde).
##   <n>/images/      les images des leçons, réduites (1600 px au plus, JPEG 0,85, comme js/images.js)
##   initialise       marque : les listes d'exemple ont été installées une fois (elles ne reviennent
##                    pas si les parents les suppriment)
## Le texte est gardé tel qu'il a été saisi : il est relu par les parseurs à chaque lancement,
## et l'éditeur le montre tel quel. Écritures atomiques (fichier temporaire, puis renommage).
## Aucune requête réseau.

var racine := "user://listes/"


func _init(dossier := "user://listes/") -> void:
	racine = dossier if dossier.ends_with("/") else dossier + "/"


func dossier_maison(n: int) -> String:
	return "%s%d/" % [racine, n]


func dossier_images(n: int) -> String:
	return dossier_maison(n) + "images/"


## La liste enregistrée de la maison `n` ({} s'il n'y en a pas).
func lire(n: int) -> Dictionary:
	var chemin := dossier_maison(n) + "liste.json"
	if not FileAccess.file_exists(chemin):
		return {}
	var lu = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not lu is Dictionary:
		return {}
	var images := {}
	for cle in lu.get("images", {}):
		images[int(cle)] = str(lu["images"][cle])
	var type := str(lu.get("type", ""))
	var exercice := PartieCartes.EXERCICE_QUESTIONS
	if PartieCartes.EXERCICES.has(type):
		exercice = type
		type = "revision"
	return {"nom": str(lu.get("nom", "")), "type": type, "langue_de": str(lu.get("langue_de", "")),
			"langue_vers": str(lu.get("langue_vers", "")), "texte": str(lu.get("texte", "")), "images": images,
			"date": str(lu.get("date", "")), "origine": str(lu.get("origine", "parents")),
			"dire_langue_de": lu.get("dire_langue_de", true) != false, "exercice": exercice}


## Enregistre la liste de la maison `n` (après vérification par l'appelant), puis efface les
## images de la maison dont elle ne se sert plus. Vrai si l'écriture a réussi.
func ecrire(n: int, liste: Dictionary) -> bool:
	var images := {}
	for cle in liste.get("images", {}):
		images[str(cle)] = liste["images"][cle]
	var type: String = PartieCartes.exercice_choisi(liste) if liste["type"] == "revision" else liste["type"]
	var donnees := {"nom": liste["nom"], "type": type, "langue_de": liste.get("langue_de", ""),
			"langue_vers": liste.get("langue_vers", ""), "texte": liste["texte"], "images": images,
			"date": liste.get("date", Time.get_datetime_string_from_system(false, true)),
			"origine": liste.get("origine", "parents"), "dire_langue_de": liste.get("dire_langue_de", true) != false}
	var ok := ProgressionListes.ecrire_atomique(dossier_maison(n) + "liste.json", JSON.stringify(donnees, "\t").to_utf8_buffer())
	if ok:
		nettoyer_images(n, images.values())
	return ok


## Supprime la liste de la maison `n` et ses images.
func supprimer(n: int) -> void:
	nettoyer_images(n, [])
	DirAccess.remove_absolute(dossier_maison(n) + "liste.json")


## Efface les images de la maison qui ne sont pas dans `gardees` (chemins).
func nettoyer_images(n: int, gardees: Array) -> void:
	var dossier := dossier_images(n)
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for nom in DirAccess.get_files_at(dossier):
		if not gardees.has(dossier + nom):
			DirAccess.remove_absolute(dossier + nom)


func est_initialise() -> bool:
	return FileAccess.file_exists(racine + "initialise")


func marquer_initialise() -> void:
	ProgressionListes.ecrire_atomique(racine + "initialise", "1".to_utf8_buffer())


## Range une image choisie (fichier `source`, jpg, png ou webp) dans les images de la maison `n` :
## réduite à IMAGES_MAX_PX de côté, en JPEG. Renvoie son chemin, ou "" si l'image est illisible.
## Le nom est unique : une image en attente (liste pas encore enregistrée) ne remplace rien.
func importer_image(n: int, source: String) -> String:
	var image := lire_image(source)
	if image == null:
		return ""
	var chemin := "%s%d_%d.jpg" % [dossier_images(n), Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(dossier_images(n))
	var octets := reduire(image).save_jpg_to_buffer(Reglages.IMAGES_QUALITE)
	return chemin if ProgressionListes.ecrire_atomique(chemin, octets) else ""


## Lit une image depuis ses octets (jpg, png, webp), sans passer par les ressources importées.
static func lire_image(chemin: String) -> Image:
	var octets := FileAccess.get_file_as_bytes(chemin)
	if octets.size() < 12:
		return null
	var image := Image.new()
	var erreur := ERR_FILE_UNRECOGNIZED
	if octets[0] == 0x89 and octets[1] == 0x50:
		erreur = image.load_png_from_buffer(octets)
	elif octets[0] == 0xFF and octets[1] == 0xD8:
		erreur = image.load_jpg_from_buffer(octets)
	elif octets.slice(0, 4).get_string_from_ascii() == "RIFF" and octets.slice(8, 12).get_string_from_ascii() == "WEBP":
		erreur = image.load_webp_from_buffer(octets)
	return image if erreur == OK else null


## reduire() de js/images.js : au plus IMAGES_MAX_PX de côté, fond blanc sous la transparence.
static func reduire(image: Image) -> Image:
	var k := minf(1.0, Reglages.IMAGES_MAX_PX / float(maxi(image.get_width(), image.get_height())))
	var largeur := maxi(1, roundi(image.get_width() * k))
	var hauteur := maxi(1, roundi(image.get_height() * k))
	var source := image.duplicate() as Image
	source.convert(Image.FORMAT_RGBA8)
	if largeur != source.get_width() or hauteur != source.get_height():
		source.resize(largeur, hauteur, Image.INTERPOLATE_LANCZOS)
	var sortie := Image.create(largeur, hauteur, false, Image.FORMAT_RGBA8)
	sortie.fill(Color.WHITE)
	sortie.blend_rect(source, Rect2i(0, 0, largeur, hauteur), Vector2i.ZERO)
	sortie.convert(Image.FORMAT_RGB8)
	return sortie


## Vérifie le texte d'une liste comme l'app web au moment de l'enregistrer : { items, errors }.
## `liste` : { type, langue_de, langue_vers } ; `images` : { n: chemin } des images de la liste.
## Révision : parse(), puis lireSaisie() (images introuvables) et checkCards() (« Rien de détecté »).
## Mots : découpage de createListFromManualInput() (« Aucun mot valide détecté »).
## Langue : parseCards(), readLangInput() et checkCards().
static func analyser_liste(liste: Dictionary, texte: String, images: Dictionary) -> Dictionary:
	match liste["type"]:
		"mots":
			return FormatMots.analyser(texte)
		"langue":
			return FormatLangue.analyser(texte, liste["langue_de"], liste["langue_vers"])
	var lu := FormatRevision.analyser(texte)
	for it: Dictionary in lu["items"]:
		if TexteJS.vrai(it.get("image")) and not images.has(int(it["image"])):
			lu["errors"].append("Image %d introuvable : ajoute-la avec « 📷 »" % it["image"])
	if lu["errors"].is_empty() and lu["items"].is_empty():
		lu["errors"].append(FormatLangue.RIEN)
	return lu
