extends Node
## Autoload « Voix » : la synthèse vocale du système (DisplayServer.tts_*, AVSpeechSynthesizer sur
## l'iPad), comme speakWord() de js/app.js (branche `monde-virtuel`) : une langue par texte
## (« fr-FR », « en-GB »… : Reglages.LANGUES), débit 0,8, et une suite de textes dits l'un après
## l'autre (speakCurrent() : le mot de départ dans sa langue, puis la traduction dans la sienne).
##
## Sans voix (Linux sans speech-dispatcher, conteneur de tests) : rien n'est dit, aucune erreur,
## et la suite continue après un petit délai, comme le repli de speakWord() (500 ms).
## Sur Linux, la synthèse n'est essayée que si PALAIS_VOIX=1 : sans libspeechd, Godot écrit des
## erreurs à chaque appel (on ne peut pas le savoir avant d'appeler).

## Débit de la voix (utterance.rate = 0.8 dans speakWord()). Godot : 1 = débit normal.
const DEBIT := 0.8
## Repli sans voix : délai avant la suite (speakWord() : setTimeout(onEndCallback, 500)).
const DELAI_SANS_VOIX := 0.5

## Vrai si la synthèse vocale peut être utilisée ici.
var disponible := false
## Ce qui a été demandé (pour les tests) : [{ "texte", "langue" }], le plus récent à la fin.
var journal: Array[Dictionary] = []

var _voix_par_langue := {}
var _prochain_id := 1
## Utterance en cours d'une suite -> rappel à appeler à la fin.
var _suites := {}
var _jeton := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	disponible = _systeme_a_une_voix()
	if disponible:
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _fin_utterance)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _fin_utterance)


func _systeme_a_une_voix() -> bool:
	if not ProjectSettings.get_setting("audio/general/text_to_speech", false):
		return false
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return false
	if OS.get_name() in ["Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"] and OS.get_environment("PALAIS_VOIX") != "1":
		return false
	return not DisplayServer.tts_get_voices().is_empty()


## La voix du système pour une langue (« fr-FR »), ou "" s'il n'y en a pas.
## On préfère la langue exacte (fr-FR), sinon une voix de la même langue (fr-CA…).
func voix_pour(langue: String) -> String:
	if not disponible:
		return ""
	if _voix_par_langue.has(langue):
		return _voix_par_langue[langue]
	var exacte := ""
	var proche := ""
	var code := langue.substr(0, 2)
	for v: Dictionary in DisplayServer.tts_get_voices():
		var l := str(v.get("language", "")).replace("_", "-")
		if l.to_lower() == langue.to_lower() and exacte == "":
			exacte = str(v.get("id", ""))
		elif l.substr(0, 2).to_lower() == code and proche == "":
			proche = str(v.get("id", ""))
	if exacte == "" and proche == "":
		var ids := DisplayServer.tts_get_voices_for_language(code)
		proche = ids[0] if not ids.is_empty() else ""
	_voix_par_langue[langue] = exacte if exacte != "" else proche
	return _voix_par_langue[langue]


## Arrête tout ce qui est en train d'être dit (et oublie les suites en attente).
func arreter() -> void:
	_jeton += 1
	_suites.clear()
	if disponible:
		DisplayServer.tts_stop()


## Dit un texte dans une langue. Sans voix pour cette langue : rien.
func dire(texte: String, langue := "fr-FR") -> void:
	dire_suite([[texte, langue]])


## Dit plusieurs textes l'un après l'autre ([[texte, langue], …]), puis appelle `fin` (si donné).
## Interrompt ce qui était en cours.
func dire_suite(textes: Array, fin := Callable()) -> void:
	arreter()
	var jeton := _jeton
	_dire_depuis(textes, 0, fin, jeton)


## Lecture phrase par phrase, comme lire() de js/revision.js (Safari coupe les textes longs) :
## les retours à la ligne deviennent des points, puis on coupe après . ! ? ….
func lire(texte: String, langue := "fr-FR") -> void:
	var textes: Array = []
	for phrase in phrases(texte):
		textes.append([phrase, langue])
	dire_suite(textes)


## Découpe en phrases comme lire() : texte.replace(/\n+/g, '. ').split(/(?<=[.!?…])\s+/).
static func phrases(texte: String) -> PackedStringArray:
	var morceaux := PackedStringArray()
	var t := texte
	while t.contains("\n\n"):
		t = t.replace("\n\n", "\n")
	t = t.replace("\n", ". ")
	var courant := ""
	var i := 0
	while i < t.length():
		var c := t[i]
		courant += c
		if c in [".", "!", "?", "…"] and i + 1 < t.length() and TexteJS.est_espace(t.unicode_at(i + 1)):
			while i + 1 < t.length() and TexteJS.est_espace(t.unicode_at(i + 1)):
				i += 1
			if TexteJS.trim(courant) != "":
				morceaux.append(TexteJS.trim(courant))
			courant = ""
		i += 1
	if TexteJS.trim(courant) != "":
		morceaux.append(TexteJS.trim(courant))
	return morceaux


func _dire_depuis(textes: Array, i: int, fin: Callable, jeton: int) -> void:
	if jeton != _jeton:
		return
	if i >= textes.size():
		if fin.is_valid():
			fin.call()
		return
	var texte := str(textes[i][0])
	var langue := str(textes[i][1])
	journal.append({"texte": texte, "langue": langue})
	if journal.size() > 50:
		journal.pop_front()
	var suite := func() -> void: _dire_depuis(textes, i + 1, fin, jeton)
	var voix := voix_pour(langue)
	if voix == "" or texte.strip_edges() == "":
		# Pas de voix : la suite continue quand même, après un petit délai.
		get_tree().create_timer(DELAI_SANS_VOIX, true).timeout.connect(suite)
		return
	var id := _prochain_id
	_prochain_id += 1
	_suites[id] = suite
	DisplayServer.tts_speak(texte, voix, 100, 1.0, DEBIT, id, false)
	# Filet de sécurité : si le système ne signale jamais la fin, on continue quand même.
	get_tree().create_timer(2.0 + texte.length() * 0.12, true).timeout.connect(func() -> void:
		if _suites.has(id):
			_suites.erase(id)
			suite.call())


func _fin_utterance(id: int) -> void:
	if _suites.has(id):
		var suite: Callable = _suites[id]
		_suites.erase(id)
		# Petit délai, comme startWordAnimation après la voix (200 ms).
		get_tree().create_timer(0.2, true).timeout.connect(suite)
