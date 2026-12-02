extends Node
## Base des fichiers tests/test_*.gd (extends "res://tests/cas_de_test.gd"), sans class_name :
## le dossier tests/ est exclu de l'export iOS. Chaque méthode test_* est lancée par tests/lancer_tests.gd ;
## elle peut attendre (await) des images. Un test échoue dès qu'une vérification échoue.
## Les échecs sont affichés avec print (pas push_error) : le journal reste sans « ERROR »
## et le lanceur décide du code de sortie.

var echecs: PackedStringArray = []


func verifier(condition: bool, message: String) -> bool:
	if not condition:
		echecs.append(message)
	return condition


func verifier_proche(obtenu: float, attendu: float, tolerance: float, message: String) -> bool:
	return verifier(absf(obtenu - attendu) <= tolerance,
			"%s (obtenu %.4f, attendu %.4f ± %.4f)" % [message, obtenu, attendu, tolerance])


## Charge la scène principale dans l'arbre et attend qu'elle soit prête.
func charger_principal() -> Node:
	var principal: Node = load("res://scenes/principal.tscn").instantiate()
	add_child(principal)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return principal


## Simule `secondes` de déplacement de la joueuse, d'un seul coup, à 60 pas par seconde.
## Les pas sont faits pendant une image de physique (move_and_slide y utilise le pas fixe).
func simuler(joueuse: Joueuse, secondes: float) -> void:
	joueuse.set_physics_process(false)
	await get_tree().physics_frame
	var pas := 1.0 / Engine.physics_ticks_per_second
	for i in int(round(secondes / pas)):
		joueuse.pas_de_physique(pas)
