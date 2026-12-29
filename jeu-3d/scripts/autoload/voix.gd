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

## Débit de la voix par défaut (utterance.rate = 0.8 dans speakWord()). Godot : 1 = débit normal.
## Réglable dans l'espace parents (clé « debit_voix » des réglages de la Sauvegarde).
const DEBIT: float = preload("res://scripts/autoload/sauvegarde.gd").DEBIT_VOIX_DEFAUT
const DEBIT_MIN := 0.5
const DEBIT_MAX := 1.5
## Phrases de « Essayer la voix », par langue (code de Reglages.LANGUES).
const PHRASES_ESSAI := {
	"fr": "Bonjour ! Je suis la voix du palais mental.",
	"en": "Hello! I am the English voice.",
	"es": "¡Hola! Soy la voz en español.",
	"de": "Hallo! Ich bin die deutsche Stimme.",
}
## Repli sans voix : délai avant la suite (speakWord() : setTimeout(onEndCallback, 500)).
const DELAI_SANS_VOIX := 0.5
## Réchauffage du moteur de la voix au démarrage (retour iPad après l'étape 8) : délai après le
## lancement, et le texte dit à volume 0.
const DELAI_PRECHAUFFAGE := 0.8
const TEXTE_PRECHAUFFAGE := "a"
## Qualité d'une voix d'Apple, lue dans son identifiant (rang_voix()), de la meilleure à la pire :
## « Premium » et « améliorée » se téléchargent dans les réglages de l'iPad ; celles livrées
## d'office sont compactes ; les Eloquence (Eddy, Flo, Grandma…) et les voix de fantaisie sont
## robotiques. Une voix d'un autre système, sans ces mots, vaut RANG_ORDINAIRE.
const RANGS_VOIX := [["premium", 0], ["enhanced", 1], ["super-compact", 3], ["eloquence", 4], ["speech.synthesis.voice", 4]]
const RANG_ORDINAIRE := 2
## Écart minimal entre le départ d'un son du jeu et celui de la voix (s).
const ECART_SON: float = preload("res://scripts/autoload/sons.gd").ECART_VOIX

## Vrai si la synthèse vocale peut être utilisée ici.
var disponible := false
## Ce qui a été demandé (pour les tests) : [{ "texte", "langue" }], le plus récent à la fin.
var journal: Array[Dictionary] = []
## Tests et captures : des voix inventées ([{ "id", "name", "language" }]) à la place de celles du
## système. Rien n'est alors dit pour de vrai : chaque énoncé va dans `envoyes`.
var voix_simulees: Array = []
## Ce qui aurait été envoyé au système avec des voix simulées : [{ "texte", "voix", "debit" }].
var envoyes: Array[Dictionary] = []
## L'attente (s) du dernier énoncé après le départ d'un son (attente_avant_parole()), pour les tests.
var derniere_attente := 0.0
## Vrai quand le moteur de la voix a été réchauffé (un énoncé muet au démarrage).
var prechauffee := false

var _voix_par_langue := {}
var _prochain_id := 1
## Utterance en cours d'une suite -> rappel à appeler à la fin.
var _suites := {}
var _jeton := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	disponible = _systeme_a_une_voix()
	Sauvegarde.rechargee.connect(func() -> void: _voix_par_langue.clear())
	if disponible:
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _fin_utterance)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _fin_utterance)
		get_tree().create_timer(DELAI_PRECHAUFFAGE, true).timeout.connect(prechauffer)


## Retour iPad après l'étape 8 : la toute première phrase d'AVSpeechSynthesizer démarre le moteur
## de la voix et active la session audio partagée avec les sons du jeu ; arrivée en même temps que
## le « kling » de la première carte, elle le faisait bégayer. On dit donc, peu après le lancement
## (pendant qu'on regarde le village, sans aucun son), un énoncé muet (volume 0) : le moteur et
## la session sont prêts avant la première carte. Rien si une phrase a déjà été demandée.
func prechauffer() -> void:
	if prechauffee or not disponible or not voix_simulees.is_empty() or not _suites.is_empty():
		return
	prechauffee = true
	var voix := voix_pour("fr-FR")
	if voix != "":
		DisplayServer.tts_speak(TEXTE_PRECHAUFFAGE, voix, 0, 1.0, 1.0, 0, false)


## Secondes qu'un énoncé doit attendre pour ne pas démarrer en même temps qu'un son du jeu (le
## départ du son, puis la voix, jamais dans la même image) : `depuis_son` = secondes depuis le
## départ du dernier son (Sons.depuis_dernier_son()).
static func attente_avant_parole(depuis_son: float) -> float:
	return maxf(0.0, ECART_SON - depuis_son)


## Retour dans le jeu : une voix a pu être téléchargée ou supprimée dans les réglages de l'iPad. Le
## choix automatique est refait au prochain texte.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_RESUMED or quoi == NOTIFICATION_APPLICATION_FOCUS_IN:
		_voix_par_langue.clear()


func _systeme_a_une_voix() -> bool:
	if not ProjectSettings.get_setting("audio/general/text_to_speech", false):
		return false
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return false
	if OS.get_name() in ["Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"] and OS.get_environment("PALAIS_VOIX") != "1":
		return false
	return not DisplayServer.tts_get_voices().is_empty()


## Simule des voix (tests, captures) : `liste` vide revient aux voix du système.
func simuler(liste: Array) -> void:
	voix_simulees = liste
	envoyes.clear()
	_voix_par_langue.clear()
	disponible = not liste.is_empty() or _systeme_a_une_voix()


## Les voix de l'appareil : [{ "id", "name", "language" }] (DisplayServer.tts_get_voices()).
func voix_systeme() -> Array:
	if not voix_simulees.is_empty():
		return voix_simulees
	if not disponible:
		return []
	return DisplayServer.tts_get_voices()


## Les voix d'une langue (code « fr », ou « fr-FR »), la région exacte d'abord, puis par nom :
## [{ "id", "nom", "langue" }]. C'est la liste proposée dans l'espace parents.
func voix_de_langue(langue: String) -> Array[Dictionary]:
	var code := langue.substr(0, 2).to_lower()
	var exacte := str(Reglages.LANGUES.get(code, {}).get("voix", langue)).to_lower()
	var liste: Array[Dictionary] = []
	for v: Dictionary in voix_systeme():
		var l := str(v.get("language", "")).replace("_", "-")
		if l.substr(0, 2).to_lower() == code and str(v.get("id", "")) != "":
			liste.append({"id": str(v["id"]), "nom": str(v.get("name", v["id"])), "langue": l})
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ea: bool = a["langue"].to_lower() == exacte
		var eb: bool = b["langue"].to_lower() == exacte
		if ea != eb:
			return ea
		return a["nom"].naturalnocasecmp_to(b["nom"]) < 0)
	return liste


## La voix choisie par le parent pour une langue (code « fr »), ou "" (choix automatique).
func voix_choisie(code: String) -> String:
	var choix: Variant = Sauvegarde.reglage("voix", {})
	return str(choix.get(code, "")) if choix is Dictionary else ""


## Choisit la voix d'une langue (code « fr ») : "" revient au choix automatique. Enregistré.
func choisir_voix(code: String, id: String) -> void:
	var choix: Variant = Sauvegarde.reglage("voix", {})
	var nouveau: Dictionary = choix.duplicate() if choix is Dictionary else {}
	if id == "":
		nouveau.erase(code)
	else:
		nouveau[code] = id
	Sauvegarde.regler("voix", nouveau)
	_voix_par_langue.clear()


## Le débit de la voix (Godot : 1 = normal), réglé dans l'espace parents.
func debit() -> float:
	return clampf(float(Sauvegarde.reglage("debit_voix", DEBIT)), DEBIT_MIN, DEBIT_MAX)


## Règle le débit. `enregistrer` faux : seulement en mémoire (pendant que le doigt glisse).
func regler_debit(valeur: float, enregistrer := true) -> void:
	var d := clampf(valeur, DEBIT_MIN, DEBIT_MAX)
	if enregistrer:
		Sauvegarde.regler("debit_voix", d)
	else:
		Sauvegarde.donnees["reglages"]["debit_voix"] = d


## « Essayer la voix » : une phrase courte dans la langue (code « fr »), avec la voix et le débit choisis.
func essayer(code := "fr") -> void:
	var langue := str(Reglages.LANGUES.get(code, {}).get("voix", "fr-FR"))
	dire(str(PHRASES_ESSAI.get(code, PHRASES_ESSAI["fr"])), langue)


## Le rang de qualité d'une voix d'après son identifiant (0 = la meilleure) : voir RANGS_VOIX.
static func rang_voix(id: String) -> int:
	var i := id.to_lower()
	for r: Array in RANGS_VOIX:
		if i.contains(r[0]):
			return r[1]
	return RANG_ORDINAIRE


## La voix du système pour une langue (« fr-FR »), ou "" s'il n'y en a pas.
## D'abord celle choisie par le parent (si elle est toujours sur l'appareil) ; sinon la langue
## exacte (fr-FR), sinon une voix de la même langue (fr-CA…). À langue égale, la meilleure qualité
## installée (rang_voix()), puis la première du système.
func voix_pour(langue: String) -> String:
	if not disponible:
		return ""
	if _voix_par_langue.has(langue):
		return _voix_par_langue[langue]
	var code := langue.substr(0, 2)
	var choisie := voix_choisie(code.to_lower())
	if choisie != "":
		for v: Dictionary in voix_de_langue(code):
			if v["id"] == choisie:
				_voix_par_langue[langue] = choisie
				return choisie
	var exacte := ""
	var proche := ""
	for v: Dictionary in voix_systeme():
		var l := str(v.get("language", "")).replace("_", "-")
		var id := str(v.get("id", ""))
		if l.to_lower() == langue.to_lower():
			if exacte == "" or rang_voix(id) < rang_voix(exacte):
				exacte = id
		elif l.substr(0, 2).to_lower() == code:
			if proche == "" or rang_voix(id) < rang_voix(proche):
				proche = id
	if exacte == "" and proche == "" and voix_simulees.is_empty():
		var ids := DisplayServer.tts_get_voices_for_language(code)
		proche = ids[0] if not ids.is_empty() else ""
	_voix_par_langue[langue] = exacte if exacte != "" else proche
	return _voix_par_langue[langue]


## Arrête tout ce qui est en train d'être dit (et oublie les suites en attente).
func arreter() -> void:
	_jeton += 1
	_suites.clear()
	if disponible and voix_simulees.is_empty():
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


## Le texte tel qu'il est envoyé à la voix : le trou « __ » d'une phrase à compléter devient une
## pause (« Il … un chat. »), pour que la voix ne lise pas le nom du signe.
static func pour_la_voix(texte: String) -> String:
	var t := texte
	while t.contains("___"):
		t = t.replace("___", "__")
	return t.replace("__", "…")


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
	var attente := attente_avant_parole(Sons.depuis_dernier_son())
	derniere_attente = attente
	if not voix_simulees.is_empty():
		envoyes.append({"texte": pour_la_voix(texte), "voix": voix, "debit": debit()})
		_fin_utterance(id)
		return
	prechauffee = true
	if attente > 0.0:
		# Un son vient de partir (le « kling » de la carte) : la voix démarre juste après.
		await get_tree().create_timer(attente, true).timeout
		if jeton != _jeton or not _suites.has(id):
			return
	DisplayServer.tts_speak(pour_la_voix(texte), voix, 100, 1.0, debit(), id, false)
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
