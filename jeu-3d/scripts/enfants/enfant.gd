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
## « libre », « poste », « cache » (il se cache, ou il la cherche), « maison » (rentré chez lui la nuit),
## « rentre », « sort », « revient » (il revient sur l'aire après un jeu loin d'elle).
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
## Retours iPad : sa vitesse vraiment vue (m/s, lissée), celle que suit l'animation des jambes (0 :
## immobile), sa place à l'image d'avant ; vrai quand il est assis par terre dans sa cachette.
var vitesse_vue := 0.0
var vitesse_animee := 0.0
var accroupi := false
var _derniere_place := Vector2.INF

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
## Retours iPad (« la fille ne bouge pas les jambes ») : la vitesse de l'animation est celle de son vrai
## déplacement (`delta` : le pas de temps depuis la dernière fois ; 0 : celle du Promeneur), jamais un
## glissement immobile ; un geste (coucou, joie) s'arrête dès qu'il se met à courir. Quand il se déplace
## vite sans que le Promeneur tourne (il s'écarte d'elle), il regarde où il va.
func suivre_promeneur(delta := 0.0) -> void:
	if promeneur == null:
		return
	var p := promeneur.position
	var allure := promeneur.vitesse
	# (Un saut de plus de 0,8 m d'un coup : il a été posé ailleurs, ce n'est pas une course.)
	if delta > 0.0 and _derniere_place != Vector2.INF and p.distance_to(_derniere_place) < 0.8:
		var vraie := p.distance_to(_derniere_place) / delta
		vitesse_vue = lerpf(vitesse_vue, vraie, 1.0 - exp(-10.0 * delta))
		allure = maxf(allure, vitesse_vue)
		if vraie > 0.3 and promeneur.vitesse < 0.1:
			var dir := p - _derniere_place
			promeneur.cap = lerp_angle(promeneur.cap, atan2(dir.x, dir.y), 1.0 - exp(-8.0 * delta))
	_derniere_place = p
	global_position = Vector3(p.x, sol, p.y)
	rotation = Vector3(0, promeneur.cap, 0)
	if accroupi or personnage == null:
		return
	if personnage.en_action() and personnage.etat() not in PersonnageQuaternius.ACTIONS_TENUES and allure > 0.35:
		personnage.finir_action()
		_temps_joie = -1.0
		personnage.position.y = 0.0
	personnage.definir_vitesse(allure)
	vitesse_animee = allure if personnage.etat() in ["marche", "course"] else 0.0


## Retours iPad (cache-cache) : caché, il s'assied par terre derrière sa cachette, les jambes tendues
## devant lui (PoseAssise : Sitting_Idle, mollets dans le prolongement des cuisses), la tête plus bas que
## le haut d'un buisson. Faux : il se relève.
func accroupir(oui: bool) -> void:
	if oui == accroupi or personnage == null:
		accroupi = oui
		return
	accroupi = oui
	if oui:
		personnage.jouer_action("assise")
		if personnage.pose_assise:
			personnage.pose_assise.mollets = 1.57
			personnage.pose_assise.pieds_suivent = true
			personnage.pose_assise.cuisses = 0.0
			personnage.pose_assise.pencher = 0.0
		personnage.position.y = -AireDeJeux.FESSES + personnage.epaisseur_dessous() + 0.01
		personnage.position.z = -0.05
	else:
		personnage.finir_action()
		if personnage.pose_assise:
			personnage.pose_assise.mollets = 0.0
			personnage.pose_assise.pieds_suivent = false
		personnage.position = Vector3.ZERO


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
	if personnage and mode in ["libre", "cache"] and not accroupi:
		personnage.jouer_action("interagir")


## Petit bond de joie (deux bonds, un coucou).
func rejouir() -> void:
	accroupir(false)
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
