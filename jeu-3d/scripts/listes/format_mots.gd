class_name FormatMots
extends RefCounted
## Le format « mots à réécrire », porté à l'identique de js/app.js (branche `monde-virtuel`,
## createListFromManualInput() et saveEditedList(), l. 2694 et 2805) :
##   wordsText.split(/[\n,]+/).map(w => normalizeApostrophes(w.trim())).filter(w => w)
## Un mot par ligne, ou des mots séparés par des virgules. Mot : { mot }.

## Message de l'app web quand il ne reste aucun mot (alert de createListFromManualInput()).
const AUCUN_MOT := "Aucun mot valide détecté"


## Le découpage du JS : les mots, dans l'ordre, doublons compris (comme l'app web).
static func decouper(texte: String) -> PackedStringArray:
	var mots := PackedStringArray()
	# split(/[\n,]+/) puis filter(w => w) : les morceaux vides disparaissent de toute façon,
	# donc couper à chaque « \n » ou « , » donne le même résultat.
	for morceau in texte.replace(",", "\n").split("\n"):
		var mot := TexteJS.normaliser_apostrophes(TexteJS.trim(morceau))
		if not mot.is_empty():
			mots.append(mot)
	return mots


## { items: [{ mot }], errors } ; une liste vide est une erreur, comme dans l'app web.
static func analyser(texte: String) -> Dictionary:
	var items: Array = []
	for mot in decouper(texte):
		items.append({"mot": mot})
	var errors: Array = []
	if items.is_empty():
		errors.append(AUCUN_MOT)
	return {"items": items, "errors": errors}


## Même élément : le même mot (dans l'app web, la progression d'un mot est rangée sous le mot).
static func meme_cle(a: Dictionary, b: Dictionary) -> bool:
	return a.has("mot") and b.has("mot") and a["mot"] == b["mot"]
