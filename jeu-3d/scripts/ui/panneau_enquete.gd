class_name PanneauEnquete
extends PanelContainer
## Le guide de l'enquête de l'école (lot 12 de la feuille de route 2), en haut au milieu de l'écran pendant
## une enquête : jamais de long texte. En haut, les indices en ronds (le dessin de ceux qu'on a trouvés, un
## rond doré pour celui qu'on cherche, des ronds pâles pour la suite) et Noisette au bout ; en dessous, une
## grosse flèche qui montre où aller (elle tourne avec la caméra) et le nom court du lieu (« La mare »).
## Quand l'indice est dans un autre lieu, la flèche montre la porte (« L'école », « La porte »).
## La scène principale le tient à jour (afficher(), orienter()).

const COTE_ROND := 50
const COULEUR_TROUVE := Color(0.62, 0.42, 0.3)
const COULEUR_ACTUEL := Color(1.0, 0.76, 0.22)
const COULEUR_A_VENIR := Color(0.85, 0.8, 0.84)

## Les ronds des indices (le dernier : Noisette), la flèche et le nom du lieu.
var ronds: Array[TextureRect] = []
var fleche: TextureRect
var nom_lieu: Label
## L'angle de la flèche (radians, 0 : tout droit devant ; positif : à droite).
var angle := 0.0
var _rangee_ronds: HBoxContainer
var _tout_pres := false


func _init() -> void:
	name = "PanneauEnquete"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.98, 0.95, 0.9)
	style.set_corner_radius_all(26)
	style.set_border_width_all(4)
	style.border_color = Color(1.0, 0.78, 0.3)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.shadow_color = Color(0.36, 0.22, 0.36, 0.15)
	style.shadow_size = 4
	add_theme_stylebox_override("panel", style)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 18
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 6)
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pile)
	_rangee_ronds = HBoxContainer.new()
	_rangee_ronds.alignment = BoxContainer.ALIGNMENT_CENTER
	_rangee_ronds.add_theme_constant_override("separation", 10)
	_rangee_ronds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.add_child(_rangee_ronds)
	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	bas.add_theme_constant_override("separation", 14)
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.add_child(bas)
	fleche = Icones.image("fleche", 64, Color(0.95, 0.5, 0.62))
	fleche.name = "Fleche"
	fleche.pivot_offset = Vector2(32, 32)
	bas.add_child(fleche)
	nom_lieu = StyleJeu.texte("", 32, StyleJeu.TEXTE)
	nom_lieu.name = "NomLieu"
	nom_lieu.autowrap_mode = TextServer.AUTOWRAP_OFF
	nom_lieu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	nom_lieu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.add_child(nom_lieu)
	visible = false


## Les ronds : `types` (le type de chaque indice), `etape` (celui qu'on cherche ; types.size() : Noisette).
func afficher(types: Array[String], etape: int, nom: String) -> void:
	if ronds.size() != types.size() + 1:
		for r in ronds:
			r.queue_free()
		ronds.clear()
		for k in types.size() + 1:
			var r := TextureRect.new()
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			r.custom_minimum_size = Vector2(COTE_ROND, COTE_ROND)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.name = "Rond%d" % k
			_rangee_ronds.add_child(r)
			ronds.append(r)
	for k in ronds.size():
		var r := ronds[k]
		var noisette := k == types.size()
		if k < etape:
			r.texture = Icones.texture(types[k])
			r.modulate = COULEUR_TROUVE
		elif noisette:
			r.texture = Icones.texture("hamster")
			r.modulate = COULEUR_ACTUEL if k == etape else COULEUR_A_VENIR
		else:
			r.texture = Icones.texture("loupe") if k == etape else _rond()
			r.modulate = COULEUR_ACTUEL if k == etape else COULEUR_A_VENIR
	nom_lieu.text = nom
	visible = true


## La flèche (`a` : radians, 0 : devant) ; `tout_pres` : l'indice est là (la flèche se change en coche).
func orienter(a: float, tout_pres := false) -> void:
	angle = a
	if tout_pres != _tout_pres:
		_tout_pres = tout_pres
		fleche.texture = Icones.texture("loupe") if tout_pres else Icones.texture("fleche")
	fleche.rotation = 0.0 if tout_pres else a


static var _texture_rond: Texture2D


static func _rond() -> Texture2D:
	if _texture_rond == null:
		_texture_rond = StyleJeu.rond(48, Color(1, 1, 1, 0.0), Color.WHITE)
	return _texture_rond
