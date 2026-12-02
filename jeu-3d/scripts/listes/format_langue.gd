class_name FormatLangue
extends RefCounted
## Le format « mots de langue », porté à l'identique de js/app.js (branche `monde-virtuel`) :
## parseCards() (l. 2628), les vérifications de readLangInput() (l. 2594) et de checkCards(),
## translationsOf() (l. 840).
## Une ligne par mot : « mot montré = mot à écrire ». Avec un « | » dans la ligne, c'est lui
## qui sépare (le « = » peut alors servir dans le texte). Mot de langue : { de, vers }
## (de : le mot montré, dans la langue xx du nom de fichier ; vers : la traduction, langue yy).
## La traduction est la clé du mot (cachette, progression) : pas de doublon.

## Message de checkCards() quand rien n'est détecté.
const RIEN := "Rien de détecté"
## Message de readLangInput() quand les deux langues sont les mêmes.
const MEMES_LANGUES := "Choisis deux langues différentes"


## `parseCards(text)` : { pairs: [{ q, a }], errors }.
static func analyser_cartes(texte: String) -> Dictionary:
	var pairs: Array = []
	var errors: Array = []
	var lignes := texte.split("\n")
	for i in lignes.size():
		var ligne := TexteJS.normaliser_apostrophes(TexteJS.trim(lignes[i]))
		if ligne.is_empty():
			continue
		var sep := "|" if ligne.contains("|") else "="
		var parts := ligne.split(sep)
		var q := TexteJS.espaces_en_un(TexteJS.trim(parts[0]))
		var a := TexteJS.espaces_en_un(TexteJS.trim(sep.join(parts.slice(1))))
		if parts.size() < 2:
			errors.append("Ligne %d : il manque le « = » entre la question et la réponse" % (i + 1))
		elif parts.size() > 2:
			errors.append("Ligne %d : plusieurs « %s ». Sépare la question et la réponse par un seul « | »" % [i + 1, sep])
		elif q.is_empty() or a.is_empty():
			errors.append("Ligne %d : question ou réponse vide" % (i + 1))
		else:
			pairs.append({"q": q, "a": a})
	return {"pairs": pairs, "errors": errors}


## swapLangs() : inverse les deux côtés de chaque ligne (les langues sont échangées à côté).
static func inverser(texte: String) -> String:
	var lignes := PackedStringArray()
	for ligne in texte.split("\n"):
		var sep := "|" if ligne.contains("|") else "="
		var parts := ligne.split(sep)
		lignes.append("%s %s %s" % [TexteJS.trim(parts[1]), sep, TexteJS.trim(parts[0])] if parts.size() == 2 else ligne)
	return "\n".join(lignes)


## Phrase au-dessus de la zone de saisie (renderLangLabel(), sans les drapeaux : pas d'emoji sur l'iPad).
static func consigne(langue_de: String, langue_vers: String) -> String:
	var de: Dictionary = Reglages.LANGUES.get(langue_de, Reglages.LANGUES["fr"])
	var vers: Dictionary = Reglages.LANGUES.get(langue_vers, Reglages.LANGUES["fr"])
	return "Une ligne par mot : mot en %s = mot en %s" % [de["nom"], vers["nom"]]


## `translationsOf(pairs)` : { traduction: mot de départ }.
static func traductions_de(pairs: Array) -> Dictionary:
	var traductions := {}
	for p: Dictionary in pairs:
		traductions[p["a"]] = p["q"]
	return traductions


## Le texte d'une liste de langue, avec ses deux langues (codes de Reglages.LANGUES) :
## { items: [{ de, vers }], errors }, avec les règles de readLangInput() et de checkCards().
static func analyser(texte: String, langue_de: String, langue_vers: String) -> Dictionary:
	var parsed := analyser_cartes(texte)
	var errors: Array = parsed["errors"]
	if langue_de == langue_vers:
		errors.push_front(MEMES_LANGUES)
	var vus := {}
	for p: Dictionary in parsed["pairs"]:
		if vus.has(p["a"]):
			errors.append("« %s » est écrit deux fois comme traduction" % p["a"])
		vus[p["a"]] = true
	var items: Array = []
	for p: Dictionary in parsed["pairs"]:
		items.append({"de": p["q"], "vers": p["a"]})
	if errors.is_empty() and items.is_empty():
		errors.append(RIEN)
	return {"items": items, "errors": errors}


## Même élément : la même traduction (la clé du mot dans l'app web).
static func meme_cle(a: Dictionary, b: Dictionary) -> bool:
	return a.has("vers") and b.has("vers") and a["vers"] == b["vers"]


## Retour iPad (« couper le français quand on fait français > anglais ») : vrai si la voix dit
## aussi le mot montré dans sa langue de départ (langue_de). Réglage de chaque liste de langue
## (case de l'éditeur de liste), vrai par défaut et pour une liste enregistrée avant le réglage.
## Le texte reste toujours affiché ; seule la voix dans la langue de départ se tait.
static func dire_langue_de(liste: Dictionary) -> bool:
	return liste.get("dire_langue_de", true) != false


## Seconde clé (comme memeSecondeCle() des questions) : le même mot montré.
static func meme_seconde_cle(a: Dictionary, b: Dictionary) -> bool:
	return a.has("de") and b.has("de") and a["de"] == b["de"]
