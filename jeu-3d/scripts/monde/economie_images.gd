class_name EconomieImages
extends Node
## Économie d'énergie (PLAN §7 : « 30 images/s quand le monde est en pause et quand un menu est
## ouvert »). Monde figé (carte, choix de la porte, atelier, décoration, espace parents…) et aucun
## doigt sur l'écran depuis REPOS secondes : 30 images/s. Dès qu'un doigt se pose, ou quand le monde
## repart : 60 images/s. Ainsi un glissé, un pincement ou l'élan d'une liste restent fluides, et
## une carte qu'on lit ne fait pas chauffer l'iPad.
## Sans écran (tests, budget) : ne change rien.

const IMAGES_JEU := 60
const IMAGES_REPOS := 30
## Secondes sans toucher, monde figé, avant de passer à 30 images/s (l'élan d'une liste dure moins).
const REPOS := 1.5

var _depuis_toucher := 0.0
var _actif := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_actif = DisplayServer.get_name() != "headless"


func _process(delta: float) -> void:
	if not _actif:
		return
	if Input.is_anything_pressed():
		_depuis_toucher = 0.0
	else:
		_depuis_toucher += delta
	var voulu := images_voulues(get_tree().paused, _depuis_toucher)
	if Engine.max_fps != voulu:
		Engine.max_fps = voulu


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton \
			or event is InputEventMagnifyGesture or event is InputEventKey:
		_depuis_toucher = 0.0


func _exit_tree() -> void:
	if _actif:
		Engine.max_fps = IMAGES_JEU


## Les images par seconde voulues : 30 seulement si le monde est figé et qu'on ne touche plus l'écran.
static func images_voulues(monde_fige: bool, depuis_toucher: float) -> int:
	return IMAGES_REPOS if monde_fige and depuis_toucher >= REPOS else IMAGES_JEU
