class_name StyleJeu
extends RefCounted
## L'allure des écrans de l'enfant (cartes, choix devant la porte, écran de fin) : calme et très
## lisible (PLAN §4) : fond crème, texte foncé, police intégrée de 30 px au moins, interligne aéré
## (environ 1,4), jamais d'italique ni de majuscules, de gros boutons arrondis.

const FOND := Color(1.0, 0.97, 0.92)
const TEXTE := Color(0.24, 0.16, 0.24)
const TEXTE_DOUX := Color(0.48, 0.38, 0.48)
const ROSE := Color(0.95, 0.6, 0.72)
## Le rose vif des lettres animées (--rose-fonce: #E8479A dans css/style.css de l'app web).
const ROSE_VIF := Color("#E8479A")
## Le gris des lettres pas encore animées (.animated-word .letter : #B9B5CC).
const GRIS_LETTRE := Color("#B9B5CC")
const VERT := Color(0.2, 0.55, 0.35)
const TAILLE := 32
## Espace ajouté entre deux lignes, en pixels (≈ 1,4 × la taille du texte en tout).
const INTERLIGNE := 13
## Le son « minutes » part ce temps (s) après celui de l'écran de fin (les étoiles durent 0,95 s).
const DELAI_SON_MINUTES := 1.0


static func texte(contenu: String, taille := TAILLE, couleur := TEXTE) -> Label:
	var etiquette := Label.new()
	etiquette.text = contenu
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", couleur)
	etiquette.add_theme_constant_override("line_spacing", int(round(taille * INTERLIGNE / float(TAILLE))))
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return etiquette


## « +5 min » discret de fin de séance (temps par séance, 2 déc. 2026) : le temps de jeu gagné pour
## Ma maison. Le son doux « minutes » part juste après (StyleJeu.annoncer_minutes()).
static func minutes_gagnees(minutes: int) -> Label:
	var etiquette := texte("+%d min de jeu" % minutes, 28, Color(0.26, 0.5, 0.46))
	etiquette.name = "MinutesGagnees"
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return etiquette


## Le petit son des minutes gagnées, après le son de l'écran de fin (monde figé compris).
static func annoncer_minutes(noeud: Node, delai := DELAI_SON_MINUTES) -> void:
	if not noeud.is_inside_tree():
		return
	var sons := noeud.get_node_or_null("/root/Sons")
	if sons:
		noeud.get_tree().create_timer(delai, true).timeout.connect(sons.jouer.bind("minutes"))


static func titre(contenu: String, taille := 44) -> Label:
	var etiquette := texte(contenu, taille)
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return etiquette


## Un gros bouton. `principal` : rose plein (l'action attendue) ; sinon crème bordé de rose.
## `icone` : nom d'une icône de assets/kenney/mobile-controls/ (« search », « sound »…), teintée
## de la couleur du texte. Jamais d'emoji : l'iPad ne les affiche pas avec la police du jeu.
static func bouton(contenu: String, taille := TAILLE, principal := false, icone := "") -> Button:
	var b := Button.new()
	b.text = contenu
	if icone != "":
		b.icon = icone_png(icone)
		b.add_theme_constant_override("icon_max_width", int(taille * 1.3))
		b.add_theme_constant_override("h_separation", 14)
		for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(etat, TEXTE)
		b.add_theme_color_override("icon_disabled_color", Color(TEXTE, 0.3))
	b.focus_mode = Control.FOCUS_NONE
	# Un tout petit « tok » très doux, sauf si le bouton lance lui-même un son (Sons.jouer_bouton()).
	b.pressed.connect(Sons.jouer_bouton)
	b.add_theme_font_size_override("font_size", taille)
	b.custom_minimum_size = Vector2(0, 84)
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		match etat:
			"pressed":
				style.bg_color = Color(1.0, 0.78, 0.86) if principal else Color(1.0, 0.86, 0.9)
			"disabled":
				style.bg_color = Color(0.94, 0.92, 0.91)
			_:
				style.bg_color = Color(1.0, 0.84, 0.9) if principal else Color(1.0, 0.99, 0.97)
		style.set_corner_radius_all(30)
		style.set_border_width_all(4)
		style.border_color = ROSE if etat != "disabled" else Color(0.82, 0.8, 0.8)
		style.content_margin_left = 30
		style.content_margin_right = 30
		style.content_margin_top = 12
		style.content_margin_bottom = 12
		if etat != "disabled":
			style.shadow_color = Color(0.4, 0.2, 0.3, 0.16)
			style.shadow_size = 4
		b.add_theme_stylebox_override(etat, style)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(etat, TEXTE)
	b.add_theme_color_override("font_disabled_color", Color(TEXTE, 0.38))
	return b


## Une icône blanche du Kenney Mobile Controls (assets/kenney/mobile-controls/icon_<nom>.png).
static func icone_png(nom: String) -> Texture2D:
	return load("res://assets/kenney/mobile-controls/icon_%s.png" % nom)


## Une icône seule, teintée, de `taille` pixels.
static func image_icone(nom: String, taille: float, couleur := TEXTE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icone_png(nom)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(taille, taille)
	r.modulate = couleur
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func encadre(couleur: Color, bord: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = couleur
	style.set_corner_radius_all(28)
	style.set_border_width_all(4)
	style.border_color = bord
	style.set_content_margin_all(28)
	return style


## Une barre de défilement verticale large (`largeur` unités) et douce, facile à prendre au doigt :
## piste rose très pâle, poignée rose bordée de blanc (DefilementTactile.installer()).
static func barre_defilement(barre: ScrollBar, largeur := 28) -> void:
	barre.custom_minimum_size.x = largeur
	var piste := StyleBoxFlat.new()
	piste.bg_color = Color(0.95, 0.89, 0.91)
	piste.set_corner_radius_all(largeur / 2)
	piste.content_margin_left = largeur / 2.0
	piste.content_margin_right = largeur / 2.0
	barre.add_theme_stylebox_override("scroll", piste)
	barre.add_theme_stylebox_override("scroll_focus", piste)
	for etat: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var poignee := StyleBoxFlat.new()
		poignee.bg_color = ROSE if etat == "grabber" else ROSE_VIF
		poignee.set_corner_radius_all(largeur / 2)
		poignee.set_border_width_all(3)
		poignee.border_color = Color.WHITE
		poignee.content_margin_top = 30
		poignee.content_margin_bottom = 30
		barre.add_theme_stylebox_override(etat, poignee)


## Une bulle d'étiquette discrète (compteur « Vus 3/12 »).
static func pastille(contenu: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = contenu
	etiquette.add_theme_font_size_override("font_size", 30)
	etiquette.add_theme_color_override("font_color", TEXTE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.98, 0.95, 0.85)
	style.set_corner_radius_all(26)
	style.set_border_width_all(3)
	style.border_color = Color(ROSE, 0.8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	etiquette.add_theme_stylebox_override("normal", style)
	return etiquette


## Rond plein (texture générée), pour la poignée du curseur de vitesse : assez gros pour le doigt.
static func rond(diametre: int, couleur: Color, bord: Color) -> ImageTexture:
	var image := Image.create(diametre, diametre, false, Image.FORMAT_RGBA8)
	var r := diametre * 0.5
	for y in diametre:
		for x in diametre:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a := clampf(r - d, 0.0, 1.0)
			var c := couleur if d < r - 4.0 else bord
			image.set_pixel(x, y, Color(c, a))
	return ImageTexture.create_from_image(image)
