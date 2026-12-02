class_name StyleParents
extends RefCounted
## Les petits éléments d'interface de l'espace parents (textes, boutons, champs, cadres),
## dans les couleurs du jeu : texte foncé sur fond crème, bords roses.

const COULEUR_TEXTE := Color(0.27, 0.18, 0.27)
const COULEUR_FOND := Color(1.0, 0.97, 0.92, 0.98)
const COULEUR_BORD := Color(0.95, 0.6, 0.72)
const COULEUR_ERREUR := Color(0.7, 0.18, 0.25)
const COULEUR_SUCCES := Color(0.2, 0.5, 0.3)
const TAILLE := 26


static func style_cadre() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COULEUR_FOND
	style.set_corner_radius_all(28)
	style.set_border_width_all(5)
	style.border_color = COULEUR_BORD
	style.set_content_margin_all(24)
	return style


## Un cadre centré de taille fixe (largeur × hauteur, en unités d'interface).
static func cadre(nom: String, largeur: float, hauteur: float) -> PanelContainer:
	var c := PanelContainer.new()
	c.name = nom
	c.add_theme_stylebox_override("panel", style_cadre())
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -largeur * 0.5
	c.offset_right = largeur * 0.5
	c.offset_top = -hauteur * 0.5
	c.offset_bottom = hauteur * 0.5
	c.visible = false
	return c


static func texte(contenu: String, taille := TAILLE, couleur := COULEUR_TEXTE) -> Label:
	var etiquette := Label.new()
	etiquette.text = contenu
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", couleur)
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiquette


## Une étiquette sur une seule ligne (dans une rangée, le retour à la ligne la mettrait en colonne).
static func texte_court(contenu: String, taille := TAILLE) -> Label:
	var etiquette := texte(contenu, taille)
	etiquette.autowrap_mode = TextServer.AUTOWRAP_OFF
	etiquette.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return etiquette


static func bouton(contenu: String, taille := TAILLE) -> Button:
	var b := Button.new()
	b.text = contenu
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", taille)
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		match etat:
			"pressed":
				style.bg_color = Color(1.0, 0.82, 0.88)
			"disabled":
				style.bg_color = Color(0.93, 0.91, 0.9)
			_:
				style.bg_color = Color(1.0, 0.93, 0.95)
		style.set_corner_radius_all(18)
		style.set_border_width_all(3)
		style.border_color = COULEUR_BORD if etat != "disabled" else Color(0.8, 0.78, 0.78)
		style.set_content_margin_all(10)
		b.add_theme_stylebox_override(etat, style)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, COULEUR_TEXTE)
	b.add_theme_color_override("font_disabled_color", Color(COULEUR_TEXTE, 0.4))
	return b


static func _style_champ(epais: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(12)
	style.set_border_width_all(3 if epais else 2)
	style.border_color = COULEUR_BORD
	style.set_content_margin_all(10)
	return style


static func _couleurs_champ(champ: Control) -> void:
	champ.add_theme_font_size_override("font_size", TAILLE)
	for etat in ["normal", "focus", "read_only"]:
		champ.add_theme_stylebox_override(etat, _style_champ(etat == "focus"))
	champ.add_theme_color_override("font_color", COULEUR_TEXTE)
	champ.add_theme_color_override("caret_color", COULEUR_TEXTE)
	champ.add_theme_color_override("font_placeholder_color", Color(COULEUR_TEXTE, 0.45))


static func champ(indication: String) -> LineEdit:
	var c := LineEdit.new()
	c.placeholder_text = indication
	_couleurs_champ(c)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


static func zone_texte(indication: String) -> TextEdit:
	var z := TextEdit.new()
	z.placeholder_text = indication
	preparer_zone_texte(z)
	return z


## Couleurs, retour à la ligne et barre de défilement large d'une zone de texte déjà créée.
static func preparer_zone_texte(z: TextEdit) -> void:
	_couleurs_champ(z)
	z.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	z.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barre_defilement(z.get_v_scroll_bar())


## Une barre de défilement verticale large (28 px au moins) et contrastée, facile à saisir au
## doigt : piste gris rosé, poignée rose foncé bordée de blanc.
const LARGEUR_BARRE := 30


static func barre_defilement(barre: ScrollBar) -> void:
	barre.custom_minimum_size.x = LARGEUR_BARRE
	var piste := StyleBoxFlat.new()
	piste.bg_color = Color(0.9, 0.86, 0.88)
	piste.set_corner_radius_all(LARGEUR_BARRE / 2)
	piste.content_margin_left = LARGEUR_BARRE / 2.0
	piste.content_margin_right = LARGEUR_BARRE / 2.0
	barre.add_theme_stylebox_override("scroll", piste)
	barre.add_theme_stylebox_override("scroll_focus", piste)
	for etat: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var poignee := StyleBoxFlat.new()
		poignee.bg_color = Color(0.62, 0.25, 0.42) if etat != "grabber_pressed" else Color(0.48, 0.16, 0.32)
		poignee.set_corner_radius_all(LARGEUR_BARRE / 2)
		poignee.set_border_width_all(3)
		poignee.border_color = Color.WHITE
		poignee.content_margin_top = 30
		poignee.content_margin_bottom = 30
		barre.add_theme_stylebox_override(etat, poignee)


## Le même style pour la barre verticale d'un ScrollContainer (la barre horizontale est coupée).
static func defilement(conteneur: ScrollContainer) -> void:
	conteneur.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	barre_defilement(conteneur.get_v_scroll_bar())


## Un gros bouton d'action (en haut des écrans de l'espace parents), avec une icône.
static func gros_bouton(contenu: String, icone: String) -> Button:
	var b := bouton(contenu, 30)
	b.custom_minimum_size = Vector2(200, 72)
	Icones.poser(b, icone, 36)
	return b


## Un curseur large, facile à prendre au doigt : rail gris rosé, partie remplie rose, poignée
## ronde rose foncé bordée de blanc (comme la poignée des barres de défilement).
static func curseur(minimum: float, maximum: float, pas: float) -> HSlider:
	var c := HSlider.new()
	c.min_value = minimum
	c.max_value = maximum
	c.step = pas
	c.focus_mode = Control.FOCUS_NONE
	c.custom_minimum_size = Vector2(360, 56)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var image := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	for y in 44:
		for x in 44:
			var d := Vector2(x + 0.5 - 22, y + 0.5 - 22).length()
			var couleur := Color(0.62, 0.25, 0.42) if d <= 18.5 else Color.WHITE
			couleur.a = clampf(22.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, couleur)
	var poignee := ImageTexture.create_from_image(image)
	c.add_theme_icon_override("grabber", poignee)
	c.add_theme_icon_override("grabber_highlight", poignee)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0.9, 0.86, 0.88)
	rail.set_corner_radius_all(8)
	rail.content_margin_top = 7
	rail.content_margin_bottom = 7
	c.add_theme_stylebox_override("slider", rail)
	var plein := rail.duplicate() as StyleBoxFlat
	plein.bg_color = COULEUR_BORD
	c.add_theme_stylebox_override("grabber_area", plein)
	c.add_theme_stylebox_override("grabber_area_highlight", plein)
	return c


## Un bouton à deux états d'un groupe (« Oui » / « Non ») : le bouton choisi reste rose.
static func bouton_choix(contenu: String, groupe: ButtonGroup) -> Button:
	var b := bouton(contenu)
	b.toggle_mode = true
	b.button_group = groupe
	b.custom_minimum_size = Vector2(110, 56)
	b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed"))
	b.add_theme_color_override("font_hover_pressed_color", COULEUR_TEXTE)
	return b
