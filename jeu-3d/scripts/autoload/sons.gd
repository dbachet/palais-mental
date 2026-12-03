extends Node
## Autoload « Sons » : les petits sons doux du jeu (retour de Damien du 2 déc. 2026 : les sons
## Kenney étaient désagréables). Les fichiers sont synthétisés par `outils/sons.py`
## (assets/sons/*.wav : clochette et marimba, gamme pentatonique majeure, comme playTone(),
## playGlide() et playStarSound() de l'app web), jamais téléchargés.
##
## - jouer(nom) : un son de NOMS (« carte », « juste », « a_revoir »…), au volume général ;
## - jouer_bouton() : le tout petit « tok » d'un bouton de l'enfant, sauf si un autre son part
##   dans la même image (le bouton « Je savais » ne joue que le son de la bonne réponse) ;
## - jouer_pas(surface) : un pas très feutré (« herbe » ou « bois »), seulement si les bruits de
##   pas sont activés dans l'espace parents (désactivés par défaut).
## Réglages, dans la Sauvegarde (clé « reglages ») : « volume_sons » (0 à 1) et « bruits_pas ».
## Les sons tournent même quand le monde est figé (PROCESS_MODE_ALWAYS).
##
## Retour iPad après l'étape 8 (« le premier son de l'interrogation, un kling, a buggé, saccadé
## et lent ») : à la première carte, le « kling » de la carte et la première phrase de la voix
## (AVSpeechSynthesizer, qui démarre son moteur et active la session audio partagée) partaient
## dans la même image, avec le son chargé à ce moment-là et la carte construite. D'où :
## - tous les sons sont chargés au démarrage et « réchauffés » sans bruit (chaque lecteur joue une
##   fois un son à -80 dB) : aucun chargement ni première lecture au milieu du jeu ;
## - les WAV sont importés sans compression (PCM 16 bits, pas de décodage QOA pendant le mélange) ;
## - la voix attend ECART_VOIX après le départ d'un son (Voix) et son moteur est réchauffé au
##   démarrage (Voix.prechauffer()).

signal reglages_changes
## Émis à chaque son lancé (les compagnons se réjouissent d'une bonne réponse : SuiteCompagnons).
signal son_joue(nom: String)

const DOSSIER := "res://assets/sons/"
## Les sons du jeu (assets/sons/<nom>.wav).
const NOMS: PackedStringArray = ["carte", "trouve", "bouton", "juste", "a_revoir", "reveler", "niveau",
		"ninja", "etoiles", "coffre", "entrer", "sortir", "saut", "croquer", "lampe", "minutes", "bonbon",
		"plouf", "ronron", "ouaf", "coin", "piou", "caresse", "rire", "coucou", "nuit", "matin", "boing",
		"feu", "crepite", "siffle"]
const SURFACES: PackedStringArray = ["herbe", "bois"]
## Variantes de chaque bruit de pas (pas_herbe_1.wav à pas_herbe_4.wav).
const VARIANTES_PAS := 4
const LECTEURS := 4
## La voix ne démarre pas moins de ECART_VOIX s après le départ d'un son (Voix.attente_avant_parole()).
const ECART_VOIX := 0.18
## Volume du réchauffage (inaudible).
const DB_SILENCE := -80.0

## Nombre de fois que chaque son a vraiment été lancé (tests) : nom -> nombre.
var joues := {}
## Le dernier son lancé (tests).
var dernier := ""

var _flux := {}
var _lecteurs: Array[AudioStreamPlayer] = []
var _lecteur_pas: AudioStreamPlayer
## Lot 11 : le son d'ambiance en boucle (le feu de camp qui crépite), son nom ("" : aucun) et sa force (0 à 1).
var _lecteur_boucle: AudioStreamPlayer
var boucle := ""
var force_boucle := 0.0
var _suivant := 0
var _image_dernier_son := -1
var _bouton_en_attente := false
var _hasard := RandomNumberGenerator.new()
## Instant (ms, Time.get_ticks_msec()) du dernier son lancé, ou -1.
var _ms_dernier_son := -1
## Vrai quand tous les sons sont chargés (au démarrage).
var precharges := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hasard.randomize()
	for i in LECTEURS:
		var l := AudioStreamPlayer.new()
		l.name = "Lecteur%d" % i
		add_child(l)
		_lecteurs.append(l)
	_lecteur_pas = AudioStreamPlayer.new()
	_lecteur_pas.name = "Pas"
	_lecteur_pas.max_polyphony = 2
	add_child(_lecteur_pas)
	_lecteur_boucle = AudioStreamPlayer.new()
	_lecteur_boucle.name = "Boucle"
	add_child(_lecteur_boucle)
	precharger()
	_rechauffer.call_deferred()


## Charge tous les sons (sons et pas) : plus aucun chargement à la demande pendant le jeu.
func precharger() -> void:
	for nom in tous_les_noms():
		flux(nom)
	precharges = true


## Chaque lecteur joue une fois un son très court, inaudible : le mélangeur et ses lecteurs sont
## prêts avant le premier vrai son (rien n'est compté dans `joues`).
func _rechauffer() -> void:
	var son := flux("bouton")
	if son == null:
		return
	for l in _lecteurs + [_lecteur_pas]:
		l.stream = son
		l.volume_db = DB_SILENCE
		l.play()


## Secondes écoulées depuis le départ du dernier son (INF si aucun).
func depuis_dernier_son() -> float:
	return INF if _ms_dernier_son < 0 else (Time.get_ticks_msec() - _ms_dernier_son) / 1000.0


## Le fichier d'un son (chargé une fois), ou null s'il n'existe pas.
func flux(nom: String) -> AudioStream:
	if not _flux.has(nom):
		var chemin := DOSSIER + nom + ".wav"
		_flux[nom] = load(chemin) as AudioStream if ResourceLoader.exists(chemin) else null
	return _flux[nom]


## Tous les fichiers attendus (sons et pas), sans « .wav ».
static func tous_les_noms() -> PackedStringArray:
	var noms := NOMS.duplicate()
	for surface in SURFACES:
		for k in range(1, VARIANTES_PAS + 1):
			noms.append("pas_%s_%d" % [surface, k])
	return noms


## Joue un son (nom de NOMS). Vrai s'il a été lancé.
func jouer(nom: String) -> bool:
	var son := flux(nom)
	if son == null:
		push_warning("Sons : son inconnu « %s »" % nom)
		return false
	_image_dernier_son = Engine.get_process_frames()
	_ms_dernier_son = Time.get_ticks_msec()
	var l := _lecteurs[_suivant]
	_suivant = (_suivant + 1) % _lecteurs.size()
	l.stream = son
	l.volume_db = _db(volume())
	l.play()
	_compter(nom)
	son_joue.emit(nom)
	return true


## Le « tok » d'un bouton : joué à la fin de l'image, seulement si aucun autre son n'est parti.
## Lot 11 : joue `nom` en boucle, doucement (`force` : 0 à 1, multipliée par le volume du jeu) ; un seul son
## en boucle à la fois (le feu de camp). Vrai s'il joue.
func jouer_boucle(nom: String, force := 1.0) -> bool:
	if boucle == nom and _lecteur_boucle.playing:
		regler_boucle(force)
		return true
	var son := flux(nom)
	if son == null:
		return false
	var w := son as AudioStreamWAV
	if w and w.loop_mode != AudioStreamWAV.LOOP_FORWARD:
		# Le fichier n'a pas de boucle : une copie qui boucle sur tout le son (16 bits mono).
		w = w.duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() >> 1
		_flux[nom] = w
		son = w
	boucle = nom
	_lecteur_boucle.stream = son
	regler_boucle(force)
	_lecteur_boucle.play()
	_compter(nom)
	return true


## La force (0 à 1) du son en boucle : plus fort près du feu, presque rien loin.
func regler_boucle(force: float) -> void:
	force_boucle = clampf(force, 0.0, 1.0)
	_lecteur_boucle.volume_db = _db(volume() * force_boucle)


## Arrête le son en boucle.
func arreter_boucle() -> void:
	_lecteur_boucle.stop()
	_lecteur_boucle.stream = null
	boucle = ""


## Vrai pendant que le son en boucle joue (tests).
func boucle_joue() -> bool:
	return boucle != "" and _lecteur_boucle.playing


func jouer_bouton() -> void:
	if _bouton_en_attente:
		return
	_bouton_en_attente = true
	_bouton_differe.call_deferred(Engine.get_process_frames())


func _bouton_differe(image: int) -> void:
	_bouton_en_attente = false
	if _image_dernier_son != image:
		jouer("bouton")


## Un bruit de pas sur `surface` (« herbe » ou « bois ») ; rien si les pas sont désactivés.
## Vrai s'il a été lancé.
func jouer_pas(surface: String) -> bool:
	if not bruits_pas():
		return false
	var nom := "pas_%s_%d" % [surface, _hasard.randi_range(1, VARIANTES_PAS)]
	var son := flux(nom)
	if son == null:
		return false
	_lecteur_pas.stream = son
	_lecteur_pas.volume_db = _db(volume())
	_lecteur_pas.pitch_scale = _hasard.randf_range(0.94, 1.06)
	_lecteur_pas.play()
	_compter("pas_" + surface)
	return true


func _compter(nom: String) -> void:
	joues[nom] = int(joues.get(nom, 0)) + 1
	dernier = nom


static func _db(lineaire: float) -> float:
	return linear_to_db(maxf(lineaire, 0.0001))


# --- Réglages (Sauvegarde, clé « reglages ») ---------------------------------------------------

func volume() -> float:
	return clampf(float(Sauvegarde.reglage("volume_sons", Sauvegarde.VOLUME_SONS_DEFAUT)), 0.0, 1.0)


## Règle le volume général (0 à 1). `enregistrer` faux : seulement en mémoire (pendant que le doigt
## glisse sur le curseur, pour ne pas écrire le fichier à chaque cran) ; enregistrer() ensuite.
func regler_volume(v: float, enregistrer := true) -> void:
	var valeur := snappedf(clampf(v, 0.0, 1.0), 0.01)
	if enregistrer:
		Sauvegarde.regler("volume_sons", valeur)
	else:
		Sauvegarde.donnees["reglages"]["volume_sons"] = valeur
	for l in _lecteurs:
		l.volume_db = _db(volume())
	if _lecteur_boucle:
		regler_boucle(force_boucle)
	reglages_changes.emit()


func bruits_pas() -> bool:
	return bool(Sauvegarde.reglage("bruits_pas", Sauvegarde.BRUITS_PAS_DEFAUT))


func regler_bruits_pas(oui: bool) -> void:
	Sauvegarde.regler("bruits_pas", oui)
	if not oui:
		_lecteur_pas.stop()
	reglages_changes.emit()


## Coupe tout (tests, fin du jeu).
func arreter() -> void:
	for l in _lecteurs + [_lecteur_pas]:
		l.stop()
		l.stream = null
	if _lecteur_boucle:
		arreter_boucle()


func _exit_tree() -> void:
	# Un son encore en cours quand le jeu se ferme resterait en mémoire (fuite signalée par Godot).
	arreter()
	# Le mélangeur ne libère un son arrêté qu'à son passage suivant (quelques ms) : on lui en laisse le
	# temps, sinon un son lancé juste avant la fermeture (un enfant qui glisse…) resterait en mémoire.
	OS.delay_msec(60)
