extends "res://tests/cas_de_test.gd"
## Joystick virtuel : zone morte, normalisation, moitié gauche seulement, multitouch.


func _joystick() -> Joystick:
	var joystick := Joystick.new()
	add_child(joystick)
	joystick.set_anchors_preset(Control.PRESET_TOP_LEFT)
	joystick.size = Vector2(1180, 820)
	joystick.part_ecran = 0.5
	return joystick


func test_calcul_pur() -> void:
	verifier(Joystick.calculer_sortie(Vector2(10, 0), 100.0, 0.15) == Vector2.ZERO, "dans la zone morte : sortie nulle")
	var plein := Joystick.calculer_sortie(Vector2(0, -100), 100.0, 0.15)
	verifier_proche(plein.length(), 1.0, 0.0001, "au bord : force 1")
	verifier_proche(plein.y, -1.0, 0.0001, "vers le haut : y = -1")
	var loin := Joystick.calculer_sortie(Vector2(300, 400), 100.0, 0.15)
	verifier_proche(loin.length(), 1.0, 0.0001, "au-delà du bord : force limitée à 1")
	verifier_proche(loin.normalized().dot(Vector2(0.6, 0.8)), 1.0, 0.0001, "direction conservée")
	var milieu := Joystick.calculer_sortie(Vector2(57.5, 0), 100.0, 0.15)
	verifier_proche(milieu.x, 0.5, 0.0001, "à mi-chemin entre zone morte et bord : 0,5")


func test_toucher_simule() -> void:
	var joystick := _joystick()
	var r := joystick.rayon
	verifier(not joystick.toucher_debut(0, Vector2(900, 400)), "moitié droite : le joystick ne prend pas le doigt")
	verifier(not joystick.est_actif(), "toujours inactif")
	verifier(joystick.toucher_debut(1, Vector2(200, 600)), "moitié gauche : le joystick apparaît sous le pouce")
	verifier(joystick.sortie == Vector2.ZERO, "sortie nulle au posé")
	joystick.toucher_deplace(1, Vector2(200 + r * 0.1, 600))
	verifier(joystick.sortie == Vector2.ZERO, "petit glissement : zone morte")
	joystick.toucher_deplace(1, Vector2(200 + r * 3.0, 600))
	verifier_proche(joystick.sortie.x, 1.0, 0.0001, "glissé loin à droite : x = 1")
	verifier_proche(joystick.sortie.y, 0.0, 0.0001, "glissé loin à droite : y = 0")
	joystick.toucher_deplace(1, Vector2(200, 600 - r))
	verifier_proche(joystick.sortie.y, -1.0, 0.0001, "glissé vers le haut : y = -1")
	verifier(joystick.sortie.length() <= 1.0001, "longueur jamais au-dessus de 1")


func test_multitouch() -> void:
	var joystick := _joystick()
	joystick.toucher_debut(3, Vector2(150, 500))
	joystick.toucher_deplace(3, Vector2(150, 500 - joystick.rayon))
	verifier(not joystick.toucher_debut(4, Vector2(300, 600)), "un 2e doigt à gauche n'est pas pris")
	verifier(not joystick.toucher_deplace(4, Vector2(500, 600)), "le glissement d'un autre doigt est ignoré")
	verifier_proche(joystick.sortie.y, -1.0, 0.0001, "la sortie suit toujours le 1er doigt")
	verifier(not joystick.toucher_fin(4), "lever un autre doigt ne relâche pas")
	verifier(joystick.est_actif(), "toujours actif")
	verifier(joystick.toucher_fin(3), "lever le bon doigt relâche")
	verifier(joystick.sortie == Vector2.ZERO and not joystick.est_actif(), "sortie remise à zéro")
