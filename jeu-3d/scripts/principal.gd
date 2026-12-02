extends Node3D
## Scène principale de l'étape 1 : le village vide, la joueuse, la caméra et l'interface.
## Les nœuds sont déclarés dans scenes/principal.tscn ; ici on les relie entre eux.

@onready var joueuse: Joueuse = $Joueuse
@onready var camera: CameraSuivi = $CameraSuivi
@onready var joystick: Joystick = $Interface/Joystick


func _init() -> void:
	Entrees.installer()


func _ready() -> void:
	joueuse.joystick = joystick
	joueuse.camera = camera
	camera.definir_cible(joueuse)
