class_name SonsPas
extends Node
## Bruits de pas de la joueuse, calés sur l'animation de marche :
## un pas sonne quand un pied touche le sol, c'est-à-dire quand l'os du pied (foot_l, foot_r)
## passe par son point le plus bas. Le son lui-même (très feutré, synthétisé par outils/sons.py)
## est joué par l'autoload Sons, seulement si les bruits de pas sont activés dans l'espace
## parents (désactivés par défaut, retour de Damien du 2 déc. 2026).
## Sans squelette (joueuse de repli en formes simples), un pas toutes les 0,4 s en marchant.
##
## À placer comme enfant de la joueuse. `surface` : « herbe » dehors, « bois » dans les maisons.

const OS_PIEDS: PackedStringArray = ["foot_l", "foot_r"]

@export var surface := "herbe"
## Vitesse (m/s) en dessous de laquelle on ne fait pas de bruit de pas.
@export var vitesse_min := 0.2

## Nombre de pas faits depuis le début, qu'ils sonnent ou non (pour les tests).
var pas_joues := 0
## Nombre de pas qui ont vraiment sonné (pour les tests).
var pas_sonnes := 0

var _precedent: Array[float] = [0.0, 0.0]
var _descend: Array[bool] = [false, false]
var _bas: Array[float] = [INF, INF]
var _haut: Array[float] = [-INF, -INF]
var _minuterie := 0.0


func _physics_process(delta: float) -> void:
	var joueuse := get_parent() as CharacterBody3D
	if joueuse == null:
		return
	var vitesse := Vector2(joueuse.velocity.x, joueuse.velocity.z).length()
	if not joueuse.is_on_floor() or str(joueuse.get("etat_eau")) not in ["", "<null>"]:
		vitesse = 0.0  # en l'air (saut) ou dans l'eau (lot 5) : pas de bruit de pas
	var squelette := _squelette(joueuse)
	if squelette == null:
		_minuterie += delta
		if vitesse > vitesse_min and _minuterie >= 0.4:
			_minuterie = 0.0
			jouer_pas()
		return
	for i in OS_PIEDS.size():
		var os := squelette.find_bone(OS_PIEDS[i])
		if os < 0:
			continue
		var y := squelette.get_bone_global_pose(os).origin.y
		# Bas et haut de la foulée, qui oublient doucement les anciennes valeurs.
		_bas[i] = minf(_bas[i] + 0.2 * delta, y)
		_haut[i] = maxf(_haut[i] - 0.2 * delta, y)
		var remonte := y > _precedent[i] + 0.0005
		if _descend[i] and remonte and vitesse > vitesse_min:
			var amplitude := _haut[i] - _bas[i]
			if amplitude > 0.02 and _precedent[i] <= _bas[i] + amplitude * 0.3:
				jouer_pas()
		if y < _precedent[i] - 0.0005:
			_descend[i] = true
		elif remonte:
			_descend[i] = false
		_precedent[i] = y


func jouer_pas() -> void:
	pas_joues += 1
	if Sons.jouer_pas(surface):
		pas_sonnes += 1


func _squelette(joueuse: Node) -> Skeleton3D:
	var modele := joueuse.get_node_or_null("Modele")
	if modele and "personnage" in modele and modele.personnage and modele.personnage.squelette:
		return modele.personnage.squelette
	return null
