class_name DefilementTactile
extends Node
## Défilement au doigt d'une liste de l'interface de l'enfant (un ScrollContainer vertical) :
## Décorer, l'atelier, les cartes « Apprendre », le coffre.
##
## Le ScrollContainer de Godot ne défile au doigt que si le doigt part d'un endroit vide : partie
## d'une vignette (un bouton), la glissade est prise par le bouton et la liste ne bouge pas ; il
## faut alors viser la fine barre. Ce nœud, enfant du ScrollContainer, écoute le doigt avant
## l'interface (_input) :
## - un doigt posé sur la liste est suivi ; le bouton dessous est enfoncé normalement ;
## - au-delà de SEUIL (unités d'interface), c'est un glissé : le bouton enfoncé est annulé (il ne
##   se déclenchera pas au lâcher), la liste suit le doigt exactement, et les mouvements ne vont
##   plus aux boutons ;
## - au lâcher, la liste continue sur son élan et ralentit (FROTTEMENT) ;
## - un toucher court reste un choix : rien n'est détourné ;
## - un toucher pendant que la liste file l'arrête, sans choisir ce qui passe sous le doigt.
## On suit les événements tactiles (InputEventScreenTouch / ScreenDrag) : sur l'iPad ils arrivent
## avec leur souris imitée ; sur un ordinateur, la souris est imitée en toucher
## (pointing/emulate_touch_from_mouse). La molette et la barre (élargie, LARGEUR_BARRE) gardent leur
## comportement normal.

## Distance (unités d'interface, base 820 de haut) au-delà de laquelle un toucher devient un glissé.
const SEUIL := 12.0
## Ralentissement de l'élan (par seconde, exponentiel) ; vitesse en dessous de laquelle il s'arrête.
const FROTTEMENT := 3.5
const ELAN_MIN := 25.0
const ELAN_MAX := 6000.0
## Un doigt arrêté plus longtemps que ça avant le lâcher : pas d'élan (s).
const ARRET := 0.08
## Largeur de la barre de défilement (unités d'interface) : assez large pour le doigt.
const LARGEUR_BARRE := 28
## Les écrans qui passent par-dessus toutes les listes (l'espace parents) : visibles, les listes
## ne suivent plus le doigt.
const GROUPE_PAR_DESSUS := "par_dessus_les_listes"

var conteneur: ScrollContainer
## Facultatif : renvoie faux quand quelque chose couvre la liste (confirmation de l'atelier, image
## en grand d'une leçon).
var actif := Callable()
## Vitesse de l'élan (unités d'interface par seconde ; positive : le contenu monte).
var elan := 0.0

var _suivi := false
var _glisse := false
var _index := -1
var _depart := Vector2.ZERO
var _dernier := Vector2.ZERO
var _instant := 0
var _fin_glisse := -10


## Rend `c` facile à faire défiler au doigt (et sa barre facile à prendre). Renvoie le nœud ajouté.
static func installer(c: ScrollContainer, quand_actif := Callable()) -> DefilementTactile:
	var d := DefilementTactile.new()
	d.name = "DefilementTactile"
	d.conteneur = c
	d.actif = quand_actif
	c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Le glissé intégré du ScrollContainer ne démarre plus : c'est ce nœud qui fait défiler.
	c.scroll_deadzone = 1000000
	StyleJeu.barre_defilement(c.get_v_scroll_bar(), LARGEUR_BARRE)
	c.add_child(d)
	return d


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Vrai pendant un glissé et juste après (le lâcher d'un glissé ne doit rien ouvrir : image d'une
## leçon, qui s'ouvre au lâcher).
func vient_de_glisser() -> bool:
	return _glisse or Engine.get_process_frames() - _fin_glisse <= 1


## Fait défiler de `dy` unités (positif : vers le bas de la liste). Faux si on est déjà au bout.
func defiler(dy: float) -> bool:
	var barre := conteneur.get_v_scroll_bar()
	var avant := barre.value
	var maximum := maxf(0.0, barre.max_value - barre.page)
	barre.value = clampf(avant + dy, 0.0, maximum)
	return not is_equal_approx(barre.value, avant)


func _input(evenement: InputEvent) -> void:
	if not is_instance_valid(conteneur) or not conteneur.is_visible_in_tree():
		_suivi = false
		_glisse = false
		elan = 0.0
		return
	if evenement is InputEventScreenTouch:
		var t := evenement as InputEventScreenTouch
		if t.pressed:
			if _suivi or not _sur_la_liste(t.position):
				return
			# Un toucher pendant que la liste file l'arrête, sans rien choisir.
			if absf(elan) > 150.0:
				_annuler_boutons.call_deferred()
			elan = 0.0
			_suivi = true
			_glisse = false
			_index = t.index
			_depart = t.position
			_dernier = t.position
			_instant = Time.get_ticks_usec()
		elif _suivi and t.index == _index:
			_suivi = false
			if _glisse:
				_glisse = false
				_fin_glisse = Engine.get_process_frames()
				if (Time.get_ticks_usec() - _instant) / 1000000.0 > ARRET:
					elan = 0.0
			else:
				elan = 0.0
	elif evenement is InputEventScreenDrag:
		var g := evenement as InputEventScreenDrag
		if not _suivi or g.index != _index:
			return
		if not _glisse and g.position.distance_to(_depart) > SEUIL * _echelle():
			_glisse = true
			_annuler_boutons()
			# La liste rattrape le chemin déjà fait : elle suit le doigt exactement.
			_dernier = _depart
		if _glisse:
			var dy := _dernier.y - g.position.y
			defiler(dy)
			var maintenant := Time.get_ticks_usec()
			var dt := maxf((maintenant - _instant) / 1000000.0, 1.0 / 240.0)
			elan = clampf(lerpf(elan, dy / dt, 0.6), -ELAN_MAX, ELAN_MAX)
			_dernier = g.position
			_instant = maintenant
			get_viewport().set_input_as_handled()
	elif evenement is InputEventMouseMotion and _glisse:
		# Pendant le glissé, les boutons ne voient pas le doigt bouger.
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _suivi or absf(elan) < ELAN_MIN:
		if not _suivi:
			elan = 0.0
		return
	if not defiler(elan * delta):
		elan = 0.0
		return
	elan *= exp(-FROTTEMENT * delta)


func _sur_la_liste(p: Vector2) -> bool:
	if not conteneur.get_global_rect().has_point(p):
		return false
	var barre := conteneur.get_v_scroll_bar()
	if barre.is_visible_in_tree() and barre.get_global_rect().has_point(p):
		return false
	for n in get_tree().get_nodes_in_group(GROUPE_PAR_DESSUS):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return false
	return actif.is_null() or bool(actif.call())


## Le bouton enfoncé sous le doigt est relâché sans se déclencher (désactivé un instant : Godot
## oublie alors l'appui en cours).
func _annuler_boutons() -> void:
	if not is_instance_valid(conteneur):
		return
	for b in conteneur.find_children("*", "BaseButton", true, false):
		var bouton := b as BaseButton
		if bouton.disabled or bouton.toggle_mode or not bouton.is_pressed():
			continue
		bouton.disabled = true
		bouton.disabled = false


func _echelle() -> float:
	return get_viewport().get_visible_rect().size.y / 820.0
