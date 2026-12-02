class_name ZoneTexte
extends TextEdit
## La grande zone de texte de l'éditeur de liste, faite pour le doigt (retour de Damien sur l'iPad :
## « on ne peut pas scroller facilement dans le champ texte »). Le TextEdit de Godot sélectionne le
## texte quand on y glisse le doigt ; ici :
## - glisser fait défiler le texte, avec un peu d'élan au lâcher ;
## - toucher sans glisser place le curseur et ouvre le clavier (comme avant) ;
## - garder le doigt posé une demi-seconde, puis glisser, sélectionne du texte (comme avant).
## Seuls les événements de souris imités depuis l'écran tactile (iPad : appareil
## InputEvent.DEVICE_ID_EMULATION) sont concernés ; la souris et la molette d'un ordinateur gardent
## leur comportement. La barre de défilement, large, reste utilisable directement.

## Distance (unités d'interface) au-delà de laquelle un toucher devient un défilement.
const SEUIL := 12.0
const APPUI_LONG := 0.5
## Amortissement de l'élan (par seconde) et vitesse en dessous de laquelle il s'arrête (lignes/s).
const FROTTEMENT := 4.0
const VITESSE_MIN := 0.5

enum Geste { AUCUN, ATTENTE, DEFILE, SELECTION }

var geste := Geste.AUCUN
## Vitesse de l'élan, en lignes par seconde (positive : le texte monte).
var elan := 0.0

var _appui: InputEventMouseButton
var _depuis := 0.0
var _dernier_mouvement := 0
## Image où la zone a reçu le focus, et si c'est l'appui en cours qui le lui a donné.
var _image_focus := -1
var _focus_par_appui := false


func _ready() -> void:
	set_process(false)
	StyleParents.barre_defilement(get_v_scroll_bar())
	# Le clavier s'ouvre au lâcher d'un toucher (TextEdit le fait), pas dès qu'on pose le doigt :
	# Godot donne le focus à l'appui, avant de savoir si c'est un défilement.
	virtual_keyboard_show_on_focus = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER:
		_image_focus = Engine.get_process_frames()


func _gui_input(event: InputEvent) -> void:
	if event.device != InputEvent.DEVICE_ID_EMULATION:
		return
	var bouton := event as InputEventMouseButton
	if bouton != null and bouton.button_index == MOUSE_BUTTON_LEFT:
		if bouton.pressed:
			_poser(bouton)
		else:
			_lever()
		return
	var mouvement := event as InputEventMouseMotion
	if mouvement != null:
		_glisser(mouvement)


func _poser(bouton: InputEventMouseButton) -> void:
	geste = Geste.ATTENTE
	# Le viewport vient de donner le focus à la zone pour cet appui (même image) : si c'est un
	# défilement, on le lui reprendra au lâcher (pas de curseur ni de clavier pour un défilement).
	_focus_par_appui = _image_focus == Engine.get_process_frames()
	_appui = bouton.duplicate()
	_depuis = 0.0
	elan = 0.0
	_dernier_mouvement = Time.get_ticks_usec()
	set_process(true)
	accept_event()


func _glisser(mouvement: InputEventMouseMotion) -> void:
	match geste:
		Geste.ATTENTE:
			var ecart := mouvement.position - _appui.position
			if ecart.length() >= SEUIL:
				geste = Geste.DEFILE
				defiler(ecart.y)
			accept_event()
		Geste.DEFILE:
			var maintenant := Time.get_ticks_usec()
			var dt := maxf((maintenant - _dernier_mouvement) / 1000000.0, 0.004)
			_dernier_mouvement = maintenant
			defiler(mouvement.relative.y)
			# Vitesse lissée, pour l'élan au lâcher.
			elan = lerpf(elan, -mouvement.relative.y / get_line_height() / dt, 0.5)
			accept_event()
		# SELECTION : le TextEdit gère lui-même.


func _lever() -> void:
	match geste:
		Geste.ATTENTE:
			# Un simple toucher : on rend l'appui au TextEdit, en différé (on est au milieu du
			# traitement d'un événement), pour qu'il place le curseur et ouvre le clavier.
			accept_event()
			_toucher_simple.call_deferred(_appui)
			elan = 0.0
		Geste.DEFILE:
			accept_event()
			if Time.get_ticks_usec() - _dernier_mouvement > 100000:
				elan = 0.0 # le doigt s'était arrêté avant d'être levé
			if _focus_par_appui:
				release_focus()
	geste = Geste.AUCUN


## Fait défiler de `dy` unités d'interface (dy > 0 : le doigt descend, on remonte dans le texte).
func defiler(dy: float) -> void:
	scroll_vertical = maxf(0.0, scroll_vertical - dy / get_line_height())


func _process(delta: float) -> void:
	match geste:
		Geste.ATTENTE:
			_depuis += delta
			if _depuis >= APPUI_LONG:
				# Appui long : on rend l'appui au TextEdit, la suite du geste sélectionne.
				geste = Geste.SELECTION
				_rejouer(_appui, true)
		Geste.AUCUN:
			if absf(elan) < VITESSE_MIN:
				elan = 0.0
				set_process(false)
				return
			var avant := scroll_vertical
			scroll_vertical = maxf(0.0, scroll_vertical + elan * delta)
			elan *= exp(-FROTTEMENT * delta)
			if is_equal_approx(avant, scroll_vertical):
				elan = 0.0 # bout du texte
		_:
			pass


func _toucher_simple(appui: InputEventMouseButton) -> void:
	_rejouer(appui, true)
	_rejouer(appui, false)


## Renvoie un appui (ou un lâcher) au TextEdit, comme une vraie souris (appareil 0 : ce script le
## laisse passer). push_input attend des coordonnées du viewport : la position globale de l'appui.
func _rejouer(appui: InputEventMouseButton, appuye: bool) -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var e := appui.duplicate() as InputEventMouseButton
	e.device = 0
	e.pressed = appuye
	e.double_click = false
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if appuye else 0
	e.position = appui.global_position
	e.global_position = appui.global_position
	get_viewport().push_input(e, true)
