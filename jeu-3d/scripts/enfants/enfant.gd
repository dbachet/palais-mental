class_name Enfant
extends Node3D
## Un enfant du village (lot 9 de la feuille de route 2, demande de l'enfant : « enfants (balançoire,
## toboggan) » ; fait pour resservir à la piscine, lot 10, et à l'école, lot 12) : le personnage du jeu
## (PersonnageQuaternius, comme la vendeuse des magasins) avec sa propre tenue, sa coiffure et ses
## couleurs (format de la garde-robe), un « cerveau » Promeneur qui le promène sur une CartePassage, une
## bulle de paroles (Label3D, comme la vendeuse) et quelques gestes : coucou de la main, petit bond de
## joie, bras levés quand il applaudit.
##
## Le nœud regarde vers +z local, l'origine à ses pieds. Deux façons de le mener :
## - « libre » : suivre_promeneur() pose le nœud sur la position du Promeneur, à la hauteur du sol, et
##   choisit repos, marche ou course selon sa vitesse ;
## - « poste » : un autre nœud le pose (AireDeJeux : balançoire, toboggan, tape-cul) ; il ne fait rien
##   d'autre que ses gestes.
##
## Budget (PLAN §7) : un enfant de près fait 5 ou 6 appels de dessin, 16 000 à 23 000 triangles, sans
## ombre portée (une ombre douce peinte sous lui, par EnfantsVillage) ; au-delà de DISTANCE_ANIMEE m de
## la caméra il n'est plus animé (son squelette garde la dernière pose), au-delà de DISTANCE_MAX il
## n'est plus dessiné. Les maillages et les matières des pièces viennent des mêmes fichiers .res que
## la joueuse (chargés une fois par Godot pour tous).

const DUREE_BULLE := 3.2
const DISTANCE_ANIMEE := 16.0
const DISTANCE_MAX := 34.0
const DUREE_JOIE := 1.1
## Les enfants courent plus tôt que la joueuse (ils sont plus lents : la course commence à 1,2 m/s).
const SEUIL_COURSE := 1.2

var nom := ""
var garcon := false
var personnage: PersonnageQuaternius
var bulle: Label3D
var promeneur: Promeneur
## « libre », « poste », « cache », « maison » (rentré chez lui la nuit), « rentre », « sort ».
var mode := "libre"
## Hauteur du sol sous lui (m).
var sol := 0.0
## La dernière phrase dite (tests), et le nombre de phrases.
var derniere_phrase := ""
var phrases := 0
## Vrai quand il est loin de la caméra (plus animé), et plus dessiné du tout.
var lointain := false
var _temps_bulle := 0.0
var _temps_joie := -1.0

## Pour EnfantsVillage (et les lieux des lots 10 et 12) : le poste où il va ou qu'il occupe (-1 : aucun)
## et s'il y prend le second siège ; son envie d'y aller (s, décompte) ; le temps passé sur le poste ;
## le prochain jeu qu'il propose ; l'attente avant un nouveau coucou ; le chemin de sa maison (x, z),
## l'étape où il en est, et la porte de sa maison.
var poste := -1
var second := false
var envie := 0.0
var temps_poste := 0.0
var duree_poste := 0.0
var prochain_jeu := "chat"
var attente_coucou := 0.0
var chemin: Array[Vector2] = []
var etape := 0
var temps_mode := 0.0
var etat_avant := ""


## Un enfant `fiche` = { nom, garcon, tenue (format de GardeRobe) }.
static func creer(fiche: Dictionary) -> Enfant:
	var e := Enfant.new()
	e.nom = str(fiche.get("nom", "Enfant"))
	e.garcon = bool(fiche.get("garcon", false))
	e.name = "Enfant_" + e.nom.to_lower().replace("é", "e").replace("è", "e").replace("ï", "i")
	var p := PersonnageQuaternius.new()
	p.name = "Personnage"
	var t := GardeRobe.tenue_propre(fiche.get("tenue", {}))
	p.coiffure = str(t.get("coiffure", "couettes"))
	p.seuil_course = SEUIL_COURSE
	if p.assembler():
		e.personnage = p
		e.add_child(p)
		GardeRobe.appliquer(p, t)
		e._sans_ombre(p)
	else:
		p.free()
	e.bulle = Label3D.new()
	e.bulle.name = "Bulle"
	e.bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	e.bulle.font_size = 38
	e.bulle.pixel_size = 0.0042
	e.bulle.modulate = Color(0.36, 0.22, 0.36)
	e.bulle.outline_modulate = Color(1.0, 0.98, 0.95)
	e.bulle.outline_size = 22
	e.bulle.width = 380.0
	e.bulle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.bulle.position = Vector3(0, 1.2, 0)
	e.bulle.no_depth_test = true
	e.bulle.render_priority = 2
	e.bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.bulle.visible = false
	e.add_child(e.bulle)
	return e


## Aucune ombre portée (le budget : une ombre douce peinte sous lui suffit).
func _sans_ombre(n: Node) -> void:
	for enfant in n.get_children():
		if enfant is GeometryInstance3D:
			(enfant as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sans_ombre(enfant)


## Libre : sa place et son cap sont ceux du Promeneur ; repos, marche ou course selon sa vitesse.
func suivre_promeneur() -> void:
	if promeneur == null:
		return
	var p := promeneur.position
	global_position = Vector3(p.x, sol, p.y)
	rotation = Vector3(0, promeneur.cap, 0)
	if personnage and not personnage.en_action():
		personnage.definir_vitesse(promeneur.vitesse)


## Un pas de `delta` s pour ses gestes et sa bulle (appelé par EnfantsVillage).
func avancer(delta: float) -> void:
	if _temps_bulle > 0.0:
		_temps_bulle -= delta
		if _temps_bulle <= 0.0:
			bulle.visible = false
	if _temps_joie >= 0.0 and personnage:
		_temps_joie += delta
		# Deux petits bonds (le corps seul : sa place ne change pas).
		var u := clampf(_temps_joie / DUREE_JOIE, 0.0, 1.0)
		personnage.position.y = absf(sin(u * TAU)) * 0.12 * (1.0 - u * 0.5)
		if _temps_joie >= DUREE_JOIE:
			_temps_joie = -1.0
			personnage.position.y = 0.0


## Dit `phrase` : la bulle au-dessus de sa tête (et la voix du jeu si `voix`, pour ce qui s'adresse à elle).
func dire(phrase: String, voix := false) -> void:
	derniere_phrase = phrase
	phrases += 1
	bulle.text = phrase
	bulle.visible = true
	_temps_bulle = DUREE_BULLE
	if voix:
		var v := get_node_or_null("/root/Voix")
		if v:
			v.dire(phrase, "fr-FR")


## Coucou de la main (l'animation Interact du personnage).
func saluer() -> void:
	if personnage and mode in ["libre", "cache"]:
		personnage.jouer_action("interagir")


## Petit bond de joie (deux bonds, un coucou).
func rejouir() -> void:
	_temps_joie = 0.0
	if personnage and mode in ["libre", "cache"]:
		personnage.jouer_action("interagir")


func est_joyeux() -> bool:
	return _temps_joie >= 0.0


## Le détail selon la distance `d` (m) à la caméra : animé de près, figé plus loin, caché très loin.
func regler_detail(d: float) -> void:
	var loin := d > DISTANCE_ANIMEE
	if personnage and personnage.lecteur and loin != lointain:
		personnage.lecteur.active = not loin
	lointain = loin
	var montre := d < DISTANCE_MAX and mode != "maison"
	if visible != montre:
		visible = montre


## Le point de sa tête (monde), pour les cibles au toucher.
func point_tete() -> Vector3:
	return global_transform * Vector3(0, 0.8, 0)
