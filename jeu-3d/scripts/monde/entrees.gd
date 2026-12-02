class_name Entrees
extends RefCounted
## Actions du clavier, déclarées par code (pas d'éditeur).
## Les touches sont « physiques » : W A S D sur un clavier QWERTY
## correspondent à Z Q S D sur un clavier AZERTY.

const ACTIONS := {
	"avancer": [KEY_W, KEY_UP],
	"reculer": [KEY_S, KEY_DOWN],
	"gauche": [KEY_A, KEY_LEFT],
	"droite": [KEY_D, KEY_RIGHT],
	"courir": [KEY_SHIFT],
	"sauter": [KEY_SPACE],
	"compteur_perfs": [KEY_F3],
}


## Ajoute les actions si elles n'existent pas encore (appel sans danger plusieurs fois).
static func installer() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for touche: Key in ACTIONS[action]:
			var evenement := InputEventKey.new()
			evenement.physical_keycode = touche
			InputMap.action_add_event(action, evenement)


## Direction demandée au clavier (x : droite, y : bas de l'écran, donc -1 = avancer).
static func direction_clavier() -> Vector2:
	if not InputMap.has_action("avancer"):
		return Vector2.ZERO
	var direction := Input.get_vector("gauche", "droite", "avancer", "reculer")
	if direction != Vector2.ZERO and not Input.is_action_pressed("courir"):
		# Au clavier, on marche ; Maj fait courir.
		direction = direction.normalized() * 0.7
	return direction
