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

const MARQUE_IMAGE := "[📷"

## Consigne à coller dans une IA pour fabriquer une liste de révision (copierConsigne(), mot pour mot).
const CONSIGNE := "Prépare une fiche de révision pour une élève de 6e sur : [THÈME].\nFormat strict, des blocs séparés par une ligne vide :\n- Une leçon : une première ligne « # Titre », puis 2 à 5 phrases simples.\n- Des questions : un bloc où chaque ligne est « question = réponse » (réponse unique et courte, un fait).\nJamais de « = » dans une question ou une réponse (si c'est indispensable, sépare alors par « | »).\nPas de numéros, pas de puces, pas de gras."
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
			var n := items.filter(func(x: Dictionary) -> bool: return x["bloc"] == it["bloc"]).size()
			lignes.append({"icone": "❓", "titre": "", "texte": "%d question%s · %s" % [n, "s" if n > 1 else "", resume(it["q"], 8)],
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
