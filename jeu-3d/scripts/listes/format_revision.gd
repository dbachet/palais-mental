class_name FormatRevision
extends RefCounted
## Le format « révision » (questions et leçons), porté à l'identique de js/revision.js
## (branche `monde-virtuel`) : blocs(), parse(), texteDe(), memeCle(), memeSecondeCle().
## Mêmes structures, mêmes messages d'erreur, même normalisation ; tests/test_listes_parseurs.gd
## compare les résultats avec le JS d'origine exécuté par node.
##
## Le texte se découpe en blocs séparés par une ligne vide :
##   # Titre          → une leçon (le titre, puis le texte du bloc)
##   q = r            → un bloc dont chaque ligne a un « = » (ou un « | ») : une question par ligne
##   autre chose      → une leçon sans titre
##   [📷 n]           → l'image n, dans une leçon ou seule dans son bloc
## Question : { q, a, bloc } ; leçon : { kind: "lecon", titre, texte, image, bloc }
## (image : un entier, ou null ; bloc : numéro du bloc, à partir de 0).
## Ajout du jeu 3D (pas dans l'app web) : les propositions entre crochets d'un QCM ou d'un relier
## (analyser_crochets() ; une question porte alors `propositions` et, sur une ligne, `qcm_ligne`).

const MARQUE_IMAGE := "[📷"

## Consigne à coller dans une IA pour fabriquer une liste de révision (copierConsigne(), mot pour mot).
const CONSIGNE := "Prépare une fiche de révision pour une élève de 6e sur : [THÈME].\nFormat strict, des blocs séparés par une ligne vide :\n- Une leçon : une première ligne « # Titre », puis 2 à 5 phrases simples.\n- Des questions : un bloc où chaque ligne est « question = réponse » (réponse unique et courte, un fait).\nJamais de « = » dans une question ou une réponse (si c'est indispensable, sépare alors par « | »).\nPas de numéros, pas de puces, pas de gras."
## Consignes du jeu 3D pour les listes QCM, Relier les réponses et QCM + relier (propositions entre
## crochets, pas dans l'app web ; consigne_pour()).
const FIN_CONSIGNE := "Dans une phrase à compléter, écris « __ » à la place du mot qui manque.\nLa réponse est recopiée exactement (mêmes accents) parmi les propositions.\nUne leçon peut venir avant : une première ligne « # Titre », puis 2 à 5 phrases simples, puis une ligne vide.\nPas de numéros, pas de puces, pas de gras."
const CONSIGNE_QCM := "Prépare un QCM pour une élève de 6e sur : [THÈME].\nFormat strict : une question par ligne, sous la forme « [proposition, proposition, proposition] question : réponse », avec 2 à 5 propositions séparées par des virgules.\nExemple :\n[a, à, as] Il __ un chat. : a\n[ou, où, houx] __ est ton sac ? : où\n" + FIN_CONSIGNE
const CONSIGNE_RELIER := "Prépare des exercices « relier les réponses » pour une élève de 6e sur : [THÈME].\nFormat strict, des blocs séparés par une ligne vide. Un bloc est un exercice :\n- une première ligne avec seulement les propositions entre crochets, séparées par des virgules ;\n- puis 2 à 5 lignes « question = réponse ».\nUne proposition peut servir à plusieurs questions, et une ou deux peuvent ne servir à rien.\nExemple :\n[a, à, ou, où, sont, son]\nIl __ un chat. = a\nIl va __ l'école. = à\n__ est ton sac ? = où\nElle __ faim. = a\n" + FIN_CONSIGNE
const CONSIGNE_MIXTE := "Prépare des exercices pour une élève de 6e sur : [THÈME], en mélangeant deux formes, avec une ligne vide entre deux exercices :\n- un QCM : une seule ligne « [proposition, proposition, proposition] question : réponse », par exemple « [a, à, as] Il __ un chat. : a » ;\n- un exercice à relier : une ligne avec seulement les propositions entre crochets, par exemple « [a, à, ou, où] », puis 2 à 5 lignes « question = réponse » ; une proposition peut servir à plusieurs questions.\n" + FIN_CONSIGNE


## La consigne pour IA selon l'exercice de la liste (« questions » : celle de l'app web, mot pour mot).
static func consigne_pour(exercice: String) -> String:
	match exercice:
		"qcm":
			return CONSIGNE_QCM
		"paires":
			return CONSIGNE_RELIER
		"mixte":
			return CONSIGNE_MIXTE
	return CONSIGNE


## Message affiché après la copie (showFeedback de copierConsigne()).
const CONSIGNE_COPIEE := "Consigne copiée ! Colle-la dans ton IA 📋"


## `IMAGE.test(t)` et `Number(IMAGE.exec(t)[1])` avec IMAGE = /^\[📷\s*(\d+)\]$/ :
## le numéro de l'image, ou null si la ligne n'est pas une image.
static func numero_image(t: String) -> Variant:
	if not t.begins_with(MARQUE_IMAGE) or not t.ends_with("]"):
		return null
	var milieu := t.substr(MARQUE_IMAGE.length(), t.length() - MARQUE_IMAGE.length() - 1)
	var i := 0
	while i < milieu.length() and TexteJS.est_espace(milieu.unicode_at(i)):
		i += 1
	var chiffres := milieu.substr(i)
	if not TexteJS.que_des_chiffres(chiffres):
		return null
	return TexteJS.nombre(chiffres)


## `aSeparateur` : la ligne a un « = » ou un « | ».
static func a_separateur(ligne: String) -> bool:
	return ligne.contains("=") or ligne.contains("|")


## `blocs(texte)` : [{ lignes: [{ t, n }] }] (n : numéro de ligne, pour les erreurs).
static func blocs(texte: String) -> Array:
	var sortie: Array = []
	var courant = null
	var lignes := texte.replace("\r", "").split("\n")
	for i in lignes.size():
		var t := TexteJS.normaliser_apostrophes(TexteJS.trim(lignes[i]))
		if t.is_empty():
			courant = null
			continue
		if courant == null:
			courant = {"lignes": []}
			sortie.append(courant)
		courant["lignes"].append({"t": t, "n": i + 1})
	return sortie


## `parse(texte)` : { items, errors } ; chaque élément garde son numéro de bloc (bloc).
static func analyser(texte: String) -> Dictionary:
	var items: Array = []
	var errors: Array = []
	var tous := blocs(texte)
	for bloc in tous.size():
		var b: Dictionary = tous[bloc]
		var images: Array = []
		var lignes: Array = []
		for l: Dictionary in b["lignes"]:
			if numero_image(l["t"]) != null:
				images.append(l)
			else:
				lignes.append(l)
		var image = numero_image(images[0]["t"]) if images.size() > 0 else null
		if images.size() > 1:
			errors.append("Ligne %d : une seule image par leçon" % images[1]["n"])

		var titre: bool = lignes.size() > 0 and (lignes[0]["t"] as String).begins_with("#")
		# Propositions entre crochets (ajout du jeu 3D, pas dans l'app web) : un bloc sans titre qui a
		# une ligne commençant par « [ » (hors image) se lit avec analyser_crochets().
		if not titre and a_crochets(lignes):
			if images.size() > 0:
				errors.append("Ligne %d : une image va dans une leçon. Ajoute un titre « # … » au bloc, ou sépare l'image par une ligne vide" % images[0]["n"])
			analyser_crochets(lignes, bloc, items, errors)
			continue
		var toutes_separees := lignes.size() > 0
		for l: Dictionary in lignes:
			if not a_separateur(l["t"]):
				toutes_separees = false
				break
		if not titre and toutes_separees:
			if images.size() > 0:
				errors.append("Ligne %d : une image va dans une leçon. Ajoute un titre « # … » au bloc, ou sépare l'image par une ligne vide" % images[0]["n"])
			for l: Dictionary in lignes:
				var t: String = l["t"]
				var sep := "|" if t.contains("|") else "="
				var parts := t.split(sep)
				var q := TexteJS.espaces_en_un(TexteJS.trim(parts[0]))
				var a := TexteJS.espaces_en_un(TexteJS.trim(sep.join(parts.slice(1))))
				if parts.size() > 2:
					errors.append("Ligne %d : plusieurs « %s ». Sépare la question et la réponse par un seul « | »" % [l["n"], sep])
				elif q.is_empty() or a.is_empty():
					errors.append("Ligne %d : question ou réponse vide" % l["n"])
				else:
					items.append({"q": q, "a": a, "bloc": bloc})
			continue
		var corps: Array = lignes.slice(1) if titre else lignes
		var textes := PackedStringArray()
		for l: Dictionary in corps:
			textes.append(l["t"])
		items.append({
			"kind": "lecon",
			"titre": TexteJS.sans_dieses(lignes[0]["t"]) if titre else "",
			"texte": "\n".join(textes),
			"image": image,
			"bloc": bloc,
		})
	return {"items": items, "errors": errors}


# --- Propositions entre crochets (jeu 3D, demande de Damien, déc. 2026) ---------------------------
# Pas dans l'app web : un texte sans ligne commençant par « [ » (hors image) se lit exactement comme
# parse() du JS (tests/test_listes_node.gd). Deux formes :
#   [a, à, as] Il __ un chat. : a     → une question de QCM avec ses propositions (réponse après le
#                                      dernier « : », ou après « = » ou « | »)
#   [a, à, ou, où]                    → seule sur sa ligne : les propositions du bloc, pour les lignes
#   Il __ un chat. = a                  « question = réponse » (ou « question : réponse ») du bloc
#   Il va __ l'école. = à               (relier : une proposition peut servir plusieurs fois)
# Les propositions se séparent par des virgules (ou par « ; » : « [1,5 ; 2,5] »). La réponse doit être
# l'une d'elles (accents compris, PartieCartes.cle_choix()). Une question porte alors
# `propositions` (textes) et, pour la forme sur une ligne, `qcm_ligne: true`.

const SANS_FERMETURE := "il manque le « ] » qui ferme les propositions"
const DEUX_PROPOSITIONS := "il faut au moins 2 propositions entre [ ], séparées par des virgules"


## Vrai si la ligne commence par des propositions « [ … » (pas un marqueur d'image « [📷 … »).
static func est_ligne_crochets(t: String) -> bool:
	return t.begins_with("[") and not t.begins_with(MARQUE_IMAGE)


static func a_crochets(lignes: Array) -> bool:
	for l: Dictionary in lignes:
		if est_ligne_crochets(l["t"]):
			return true
	return false


## Les propositions entre les crochets : virgules, ou « ; » s'il y en a ; vides et doublons retirés.
static func propositions_de(dedans: String) -> Array:
	var sep := ";" if dedans.contains(";") else ","
	var r: Array = []
	var vues := {}
	for morceau in dedans.split(sep):
		var p := TexteJS.espaces_en_un(TexteJS.trim(morceau))
		if p.is_empty() or vues.has(PartieCartes.cle_choix(p)):
			continue
		vues[PartieCartes.cle_choix(p)] = true
		r.append(p)
	return r


## « question = réponse », « question | réponse », ou « question : réponse » (le dernier « : ») :
## { q, a } ou { erreur }.
static func couper_question(t: String, n: int) -> Dictionary:
	var sep := "|" if t.contains("|") else ("=" if t.contains("=") else (":" if t.contains(":") else ""))
	if sep == "":
		return {"erreur": "Ligne %d : il manque la réponse. Écris « question : réponse » (ou « question = réponse »)" % n}
	var q: String
	var a: String
	if sep == ":":
		var i := t.rfind(":")
		q = t.substr(0, i)
		a = t.substr(i + 1)
	else:
		var parts := t.split(sep)
		if parts.size() > 2:
			return {"erreur": "Ligne %d : plusieurs « %s ». Sépare la question et la réponse par un seul « | »" % [n, sep]}
		q = parts[0]
		a = parts[1]
	q = TexteJS.espaces_en_un(TexteJS.trim(q))
	a = TexteJS.espaces_en_un(TexteJS.trim(a))
	if q.is_empty() or a.is_empty():
		return {"erreur": "Ligne %d : question ou réponse vide" % n}
	return {"q": q, "a": a}


static func _dans(propositions: Array, reponse: String) -> bool:
	for p: String in propositions:
		if PartieCartes.cle_choix(p) == PartieCartes.cle_choix(reponse):
			return true
	return false


## Un bloc sans titre avec des propositions entre crochets (`lignes` sans les images).
static func analyser_crochets(lignes: Array, bloc: int, items: Array, errors: Array) -> void:
	# Les propositions du bloc : une ligne « [ … ] » seule.
	var communes: Array = []
	var ligne_communes := -1
	for l: Dictionary in lignes:
		var t: String = l["t"]
		if not est_ligne_crochets(t) or not t.ends_with("]") or t.find("]") != t.length() - 1:
			continue
		if ligne_communes >= 0:
			errors.append("Ligne %d : une seule ligne de propositions [ … ] par bloc" % l["n"])
			continue
		ligne_communes = l["n"]
		communes = propositions_de(t.substr(1, t.length() - 2))
		if communes.size() < 2:
			errors.append("Ligne %d : %s" % [l["n"], DEUX_PROPOSITIONS])
			communes = []
	var questions := 0
	for l: Dictionary in lignes:
		var t: String = l["t"]
		var n: int = l["n"]
		if n == ligne_communes or (est_ligne_crochets(t) and t.find("]") == t.length() - 1):
			continue
		var propres: Array = []
		var reste := t
		var qcm := est_ligne_crochets(t)
		if qcm:
			var fin := t.find("]")
			if fin < 0:
				errors.append("Ligne %d : %s" % [n, SANS_FERMETURE])
				continue
			propres = propositions_de(t.substr(1, fin - 1))
			reste = TexteJS.trim(t.substr(fin + 1))
			if propres.size() < 2:
				errors.append("Ligne %d : %s" % [n, DEUX_PROPOSITIONS])
				continue
		elif not a_separateur(t) and not t.contains(":"):
			errors.append("Ligne %d : il manque la réponse. Écris « question = réponse »" % n)
			continue
		var c := couper_question(reste, n)
		if c.has("erreur"):
			errors.append(c["erreur"])
			continue
		questions += 1
		var props: Array = propres if qcm else communes
		if not props.is_empty() and not _dans(props, c["a"]):
			errors.append("Ligne %d : la réponse « %s » n'est pas dans les propositions" % [n, c["a"]])
			continue
		var item := {"q": c["q"], "a": c["a"], "bloc": bloc}
		if not props.is_empty():
			item["propositions"] = props.duplicate()
		if qcm:
			item["qcm_ligne"] = true
		items.append(item)
	if ligne_communes >= 0 and questions == 0:
		errors.append("Ligne %d : des propositions sans question. Ajoute dessous des lignes « question = réponse »" % ligne_communes)


## Le marqueur de l'image n dans le texte : « [📷 n] ».
static func marqueur(n: int) -> String:
	return "[📷 %d]" % n


## Ce que fait imageChoisie() au texte : le marqueur de l'image `n` va dans le bloc `bloc`
## (il remplace l'image d'avant), ou dans un nouveau bloc à la fin si `bloc` vaut -1 ou n'existe pas.
## Comme dans l'app web, le texte est réécrit depuis ses blocs (lignes nettoyées, une ligne vide entre deux blocs).
static func inserer_image(texte: String, bloc: int, n: int) -> String:
	var parts: Array = []
	for b: Dictionary in blocs(texte):
		var lignes := PackedStringArray()
		for l: Dictionary in b["lignes"]:
			lignes.append(l["t"])
		parts.append(lignes)
	if bloc >= 0 and bloc < parts.size():
		var gardees := PackedStringArray()
		for t: String in parts[bloc]:
			if numero_image(t) == null:
				gardees.append(t)
		gardees.append(marqueur(n))
		parts[bloc] = gardees
	else:
		parts.append(PackedStringArray([marqueur(n)]))
	var textes := PackedStringArray()
	for p: PackedStringArray in parts:
		textes.append("\n".join(p))
	return "\n\n".join(textes)


## Numéro de la prochaine image : `Math.max(0, ...Object.keys(map).map(Number)) + 1`.
static func prochain_numero_image(images: Dictionary) -> int:
	var plus_grand := 0
	for n in images:
		plus_grand = maxi(plus_grand, int(n))
	return plus_grand + 1


## `resume(text, n)` : les n premiers mots, et « … » s'il y en a d'autres.
static func resume(texte: String, n: int) -> String:
	var mots := PackedStringArray()
	var mot := ""
	for c in texte:
		if TexteJS.est_espace(c.unicode_at(0)):
			if mot != "":
				mots.append(mot)
			mot = ""
		else:
			mot += c
	if mot != "":
		mots.append(mot)
	return " ".join(mots.slice(0, n)) + ("…" if mots.size() > n else "")


## L'aperçu des blocs sous la zone de saisie (apercu() de js/revision.js) :
## { entete: « n questions · n leçons », lignes: [{ icone, titre, texte, image, bloc, lecon }] }.
## Un bloc de questions = une ligne ; une leçon = une ligne (avec son bouton « 📷 » dans l'interface).
static func apercu(items: Array) -> Dictionary:
	var nq := 0
	for it: Dictionary in items:
		if not est_lecon(it):
			nq += 1
	var nl := items.size() - nq
	var lignes: Array = []
	var vus := {}
	for it: Dictionary in items:
		if not est_lecon(it):
			if vus.has(it["bloc"]):
				continue
			vus[it["bloc"]] = true
			var du_bloc := items.filter(func(x: Dictionary) -> bool: return x["bloc"] == it["bloc"])
			var n := du_bloc.size()
			var texte_q := "%d question%s · %s" % [n, "s" if n > 1 else "", resume(it["q"], 8)]
			# Propositions entre crochets (jeu 3D) : on montre aux parents ce qui a été compris.
			var communes: Array = []
			var avec_choix := 0
			for x: Dictionary in du_bloc:
				if x.get("qcm_ligne", false):
					avec_choix += 1
				elif x.has("propositions") and communes.is_empty():
					communes = x["propositions"]
			if not communes.is_empty():
				texte_q += " · propositions : " + ", ".join(PackedStringArray(communes))
			if avec_choix > 0:
				texte_q += " · %d avec ses propositions" % avec_choix
			lignes.append({"icone": "❓", "titre": "", "texte": texte_q,
					"image": null, "bloc": it["bloc"], "lecon": false})
			continue
		var texte := resume(it["texte"], 10)
		if texte == "" and it["titre"] == "":
			texte = "Image seule"
		lignes.append({"icone": "📖" if it["titre"] != "" or it["texte"] != "" else "🖼️", "titre": it["titre"], "texte": texte,
				"image": it["image"], "bloc": it["bloc"], "lecon": true})
	return {"entete": "%d question%s · %d leçon%s" % [nq, "s" if nq > 1 else "", nl, "s" if nl > 1 else ""], "lignes": lignes}


## `ligneQuestion(c)`.
static func ligne_question(c: Dictionary) -> String:
	if (c["q"] + c["a"]).contains("="):
		return "%s | %s" % [c["q"], c["a"]]
	return "%s = %s" % [c["q"], c["a"]]


## `texteDe(cards)` : éléments → texte ; les questions qui se suivent forment un bloc.
static func texte_de(cartes: Array) -> String:
	var parts := PackedStringArray()
	var questions := PackedStringArray()
	for c: Dictionary in cartes:
		if not est_lecon(c):
			questions.append(ligne_question(c))
			continue
		if questions.size() > 0:
			parts.append("\n".join(questions))
			questions = PackedStringArray()
		var morceaux := PackedStringArray()
		for m in ["# %s" % c["titre"] if TexteJS.vrai(c.get("titre")) else "", c.get("texte", ""),
				"[📷 %s]" % str(c["image"]) if TexteJS.vrai(c.get("image")) else ""]:
			if TexteJS.vrai(m):
				morceaux.append(m)
		parts.append("\n".join(morceaux))
	if questions.size() > 0:
		parts.append("\n".join(questions))
	return "\n\n".join(parts)


static func est_lecon(c: Dictionary) -> bool:
	return c.get("kind", "") == "lecon"


## `memeCle(a, b)` : même élément ? (pour garder son identifiant, donc sa cachette et sa progression)
static func meme_cle(a: Dictionary, b: Dictionary) -> bool:
	if est_lecon(a) != est_lecon(b):
		return false
	if not est_lecon(a):
		return a["q"] == b["q"]
	return (TexteJS.vrai(a.get("titre")) and a.get("titre") == b.get("titre")) \
			or (TexteJS.vrai(a.get("texte")) and a.get("texte") == b.get("texte")) \
			or (TexteJS.vrai(a.get("image")) and _meme_nombre(a.get("image"), b.get("image")))


## `memeSecondeCle(a, b)` : deux questions qui ont la même réponse.
static func meme_seconde_cle(a: Dictionary, b: Dictionary) -> bool:
	if est_lecon(a) or est_lecon(b):
		return false
	return a["a"] == b["a"]


## `a === b` pour deux numéros d'image (un JSON relu donne des décimaux : 3.0 vaut 3).
static func _meme_nombre(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return false
	if typeof(a) in [TYPE_INT, TYPE_FLOAT] and typeof(b) in [TYPE_INT, TYPE_FLOAT]:
		return float(a) == float(b)
	return false
