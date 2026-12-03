class_name Vendeuse
extends Node3D
## La vendeuse d'un magasin (lot 8 de la feuille de route 2) : le personnage du jeu (PersonnageQuaternius)
## avec une autre tenue, une autre coiffure et d'autres couleurs, qui respire (animation Idle) derrière
## son comptoir. Quand la joueuse approche la première fois, elle fait un petit signe de la main et dit
## une phrase douce : une bulle au-dessus de sa tête (toujours ; BulleEcran, toujours entière à
## l'écran) et la voix du jeu (Voix, en français). Elle se tient sur une marche derrière son comptoir
## (Boutique) : on voit son visage, ses épaules et son signe de la main.
## Elle parle aussi quand on prend ou qu'on garde quelque chose (parler()). Jamais de prix.

## Distance (m) à laquelle elle dit bonjour, et durée (s) de la bulle.
const DISTANCE_BONJOUR := 3.0
const DUREE_BULLE := 3.5
## Rayon de sa collision (cylindre) : on ne la traverse pas.
const RAYON := 0.3
## Hauteur (m, au-dessus de ses pieds) du point où se pose sa bulle : juste au-dessus de sa tête.
const HAUTEUR_BULLE := 1.1

var personnage: PersonnageQuaternius
var bulle: BulleEcran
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
	# La bulle est dessinée à l'écran (BulleEcran) : elle passe à la ligne et ne sort jamais de l'écran.
	v.bulle = BulleEcran.creer(v, HAUTEUR_BULLE)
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
