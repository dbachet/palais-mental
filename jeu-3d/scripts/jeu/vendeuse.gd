class_name Vendeuse
extends Node3D
## La vendeuse d'un magasin (lot 8 de la feuille de route 2) : le personnage du jeu (PersonnageQuaternius)
## avec une autre tenue, une autre coiffure et d'autres couleurs, qui respire (animation Idle) derrière
## son comptoir. Quand la joueuse approche la première fois, elle fait un petit signe de la main et dit
## une phrase douce : une bulle au-dessus de sa tête (toujours) et la voix du jeu (Voix, en français).
## Elle parle aussi quand on prend ou qu'on garde quelque chose (parler()). Jamais de prix.

## Distance (m) à laquelle elle dit bonjour, et durée (s) de la bulle.
const DISTANCE_BONJOUR := 3.0
const DUREE_BULLE := 3.5
## Rayon de sa collision (cylindre) : on ne la traverse pas.
const RAYON := 0.3

var personnage: PersonnageQuaternius
var bulle: Label3D
## Qui elle accueille (la joueuse).
var joueuse: Node3D
var bonjour := ""
## Vrai quand elle a déjà dit bonjour pendant cette visite.
var a_dit_bonjour := false
## La dernière phrase dite (tests).
var derniere_phrase := ""
var _temps_bulle := 0.0


## Une vendeuse habillée de `tenue` (tenue de GardeRobe, complétée par celle de départ), qui dit
## `phrase_bonjour` quand la joueuse approche.
static func creer(tenue: Dictionary, phrase_bonjour: String) -> Vendeuse:
	var v := Vendeuse.new()
	v.name = "Vendeuse"
	v.bonjour = phrase_bonjour
	var p := PersonnageQuaternius.new()
	p.name = "Personnage"
	var t := GardeRobe.tenue_propre(tenue)
	p.coiffure = str(t.get("coiffure", "couettes"))
	if p.assembler():
		v.personnage = p
		v.add_child(p)
		GardeRobe.appliquer(p, t)
	else:
		p.free()
	v.bulle = Label3D.new()
	v.bulle.name = "Bulle"
	v.bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	v.bulle.font_size = 40
	v.bulle.pixel_size = 0.0045
	v.bulle.modulate = Color(0.36, 0.22, 0.36)
	v.bulle.outline_modulate = Color(1.0, 0.98, 0.95)
	v.bulle.outline_size = 24
	v.bulle.width = 400.0
	v.bulle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.bulle.position = Vector3(0, 1.45, 0)
	v.bulle.no_depth_test = true
	v.bulle.render_priority = 2
	v.bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.bulle.visible = false
	v.add_child(v.bulle)
	var corps := StaticBody3D.new()
	corps.name = "Collision"
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = RAYON
	cylindre.height = 1.2
	forme.shape = cylindre
	forme.position.y = 0.6
	corps.add_child(forme)
	v.add_child(corps)
	return v


func _process(delta: float) -> void:
	if personnage:
		personnage.definir_vitesse(0.0)
	if _temps_bulle > 0.0:
		_temps_bulle -= delta
		if _temps_bulle <= 0.0:
			bulle.visible = false
	if not a_dit_bonjour and joueuse and is_instance_valid(joueuse) and bonjour != "":
		var d := joueuse.global_position - global_position
		if Vector2(d.x, d.z).length() < DISTANCE_BONJOUR:
			a_dit_bonjour = true
			parler(bonjour, true)


## Dit `phrase` : la bulle au-dessus de sa tête et la voix ; `signe` : un petit signe de la main.
func parler(phrase: String, signe := false) -> void:
	derniere_phrase = phrase
	bulle.text = phrase
	bulle.visible = true
	_temps_bulle = DUREE_BULLE
	if signe and personnage:
		personnage.jouer_action("interagir")
	var voix := get_node_or_null("/root/Voix")
	if voix:
		voix.dire(phrase, "fr-FR")
