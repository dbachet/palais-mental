class_name CompteurPerfs
extends PanelContainer
## Compteur de performances : images/s, appels de dessin, primitives, objets, mémoire.
## S'affiche ou se cache par un toucher à 3 doigts, ou la touche F3.
## Valeurs lues dans les moniteurs `Performance` (PLAN §7 : Damien les relève sur l'iPad).

## Nombre de doigts posés en même temps qui bascule l'affichage.
@export var doigts := 3
@export var intervalle := 0.25

var _texte: Label
var _doigts_poses := {}
var _attente := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(16, 16)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.98, 0.93, 0.88)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	add_theme_stylebox_override("panel", style)
	_texte = Label.new()
	_texte.add_theme_font_size_override("font_size", 22)
	_texte.add_theme_color_override("font_color", Color(0.25, 0.2, 0.3))
	add_child(_texte)
	visible = false


func basculer() -> void:
	visible = not visible
	if visible:
		_mettre_a_jour()


func _input(evenement: InputEvent) -> void:
	if evenement is InputEventScreenTouch:
		if evenement.pressed:
			_doigts_poses[evenement.index] = true
			if _doigts_poses.size() == doigts:
				basculer()
		else:
			_doigts_poses.erase(evenement.index)
	elif evenement.is_action_pressed("compteur_perfs"):
		basculer()


func _process(delta: float) -> void:
	if not visible:
		return
	_attente -= delta
	if _attente <= 0.0:
		_attente = intervalle
		_mettre_a_jour()


func _mettre_a_jour() -> void:
	var memoire_mo := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var video_mo := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	_texte.text = "\n".join([
		"Images/s : %d" % Performance.get_monitor(Performance.TIME_FPS),
		"Appels de dessin : %d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"Primitives : %d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"Objets dessinés : %d" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"Mémoire : %.0f Mo (+ vidéo %.0f Mo)" % [memoire_mo, video_mo],
	])
