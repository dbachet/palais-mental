class_name VisionneuseImage
extends Control
## La visionneuse d'image commune (image d'une leçon, tableau), au doigt, en multitouch réel
## (retour de Damien sur l'iPad : on ne pouvait pas se déplacer dans une image agrandie) :
## - glisser à un doigt déplace l'image, avec des bornes : elle ne sort jamais de l'écran (une
##   image plus petite que la vue reste centrée) ;
## - pincer à deux doigts zoome de ×1 à ×4, centré entre les doigts (le point sous les doigts reste
##   sous les doigts), et déplace en même temps ;
## - double-toucher bascule entre ×1 et ×2,5, à l'endroit touché ;
## - sur ordinateur, la molette zoome (la souris imite déjà un doigt : emulate_touch_from_mouse).
## Les événements sont InputEventScreenTouch / InputEventScreenDrag avec leur index ; les
## événements de souris imités depuis l'écran tactile sont ignorés (pas de double traitement).
## Le dessin est fait à la main (_draw) : l'image tient dans la vue à ×1 (rapport gardé).

signal zoom_change(zoom: float)

const ZOOM_MIN := 1.0
const ZOOM_MAX := 4.0
const ZOOM_DOUBLE := 2.5

var texture: Texture2D:
	set(t):
		texture = t
		reinitialiser()
var zoom := 1.0
## Décalage du centre de l'image par rapport au centre de la vue (pixels d'interface).
var decalage := Vector2.ZERO

## Doigts posés : index -> position.
var _doigts := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(func() -> void:
		_borner()
		queue_redraw())


func reinitialiser() -> void:
	zoom = 1.0
	decalage = Vector2.ZERO
	_doigts.clear()
	queue_redraw()


func est_agrandie() -> bool:
	return zoom > 1.01


## Taille de l'image à ×1 : elle tient dans la vue, rapport gardé.
func taille_ajustee() -> Vector2:
	if texture == null:
		return Vector2.ZERO
	var place := size if size.x > 0.0 and size.y > 0.0 else Vector2(1100, 640)
	var rapport := float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
	var t := Vector2(place.x, place.x / rapport)
	if t.y > place.y:
		t = Vector2(place.y * rapport, place.y)
	return t


## Le rectangle de l'image dans la vue, au zoom actuel.
func rectangle_image() -> Rect2:
	var t := taille_ajustee() * zoom
	return Rect2(size * 0.5 + decalage - t * 0.5, t)


## Remet le décalage dans les bornes : l'image ne sort pas de l'écran.
func _borner() -> void:
	var t := taille_ajustee() * zoom
	var marge := ((t - size) * 0.5).max(Vector2.ZERO)
	decalage = decalage.clamp(-marge, marge)


## Change le zoom en gardant le point `ancre` (coordonnées de la vue) sous le doigt.
func zoomer_vers(nouveau: float, ancre: Vector2) -> void:
	nouveau = clampf(nouveau, ZOOM_MIN, ZOOM_MAX)
	var centre := size * 0.5
	# Point de l'image (à ×1, depuis son centre) sous l'ancre, qui doit y rester.
	var u := (ancre - centre - decalage) / zoom
	zoom = nouveau
	decalage = ancre - centre - u * zoom
	_borner()
	queue_redraw()
	zoom_change.emit(zoom)


## Double-toucher : ×1 <-> ×2,5 à l'endroit touché.
func basculer(ancre := Vector2.INF) -> void:
	if ancre == Vector2.INF:
		ancre = size * 0.5
	if est_agrandie():
		zoom = 1.0
		decalage = Vector2.ZERO
		queue_redraw()
		zoom_change.emit(zoom)
	else:
		zoomer_vers(ZOOM_DOUBLE, ancre)


func deplacer(delta: Vector2) -> void:
	decalage += delta
	_borner()
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_toucher(e as InputEventScreenTouch)
		accept_event()
	elif e is InputEventScreenDrag:
		_glisser(e as InputEventScreenDrag)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoomer_vers(zoom * 1.15, e.position)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoomer_vers(zoom / 1.15, e.position)
			accept_event()


func _toucher(e: InputEventScreenTouch) -> void:
	if e.pressed:
		_doigts[e.index] = e.position
		if e.double_tap and _doigts.size() == 1:
			basculer(e.position)
	else:
		_doigts.erase(e.index)


func _glisser(e: InputEventScreenDrag) -> void:
	if not _doigts.has(e.index):
		_doigts[e.index] = e.position - e.relative
	var avant: Vector2 = _doigts[e.index]
	_doigts[e.index] = e.position
	if _doigts.size() == 1:
		deplacer(e.position - avant)
		return
	# Deux doigts : l'autre doigt reste en place pendant cet événement.
	var autre := -1
	for i in _doigts:
		if i != e.index:
			autre = i
			break
	if autre < 0:
		return
	var fixe: Vector2 = _doigts[autre]
	var ecart_avant := avant.distance_to(fixe)
	var ecart_apres := e.position.distance_to(fixe)
	var milieu_avant := (avant + fixe) * 0.5
	var milieu_apres := (e.position + fixe) * 0.5
	if ecart_avant > 4.0:
		zoomer_vers(zoom * ecart_apres / ecart_avant, milieu_avant)
	deplacer(milieu_apres - milieu_avant)


func _draw() -> void:
	if texture == null:
		return
	draw_texture_rect(texture, rectangle_image(), false)
