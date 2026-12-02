class_name ClavierDictee
extends HBoxContainer
## Le clavier à l'écran de la dictée (étape 5b), fait en Godot (pas le clavier de l'iPad, qui
## cacherait les cases) : le .virtual-keyboard de l'app web (index.html, branche `monde-virtuel`),
## avec les lettres en AZERTY :
##   a z e r t y u i o p
##   q s d f g h j k l m
##   w x c v b n ' - ( )
##   ç à â é è ê ë î ï ô ù û ü ÿ (+ œ ; + les lettres de l'espagnol ou de l'allemand)
##   [   espace   ] [ effacer ]
## et « Valider » à droite, sur toute la hauteur. Les accents sont toujours visibles (pas d'appui
## long). Toutes les touches font au moins 64 px de côté (unités d'interface, base 1180 x 820).
## Pas de son par touche : le seul retour est la lettre qui apparaît dans sa case.

## Une touche : une lettre ou un signe, « ESPACE » donne " ", « EFFACER », « VALIDER ».
signal touche(t: String)

const RANGEES_LETTRES := ["azertyuiop", "qsdfghjklm", "wxcvbn"]
## Plus petite touche (côté, en unités d'interface).
const COTE_MIN := 64
const HAUTEUR := 66
## Au plus ce nombre de touches d'accent par rangée (au-delà, une 2e rangée).
const ACCENTS_PAR_RANGEE := 15
const ECART := 5
const LARGEUR_VALIDER := 122

var bouton_valider: Button
var bouton_effacer: Button
var bouton_espace: Button
## Les touches de caractère : caractère -> Button.
var touches := {}

var _rangees: VBoxContainer


## Construit le clavier pour écrire dans la langue `langue` (« fr », « en », « es », « de »).
func preparer(langue := "fr") -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	touches.clear()
	add_theme_constant_override("separation", 8)
	_rangees = VBoxContainer.new()
	_rangees.name = "Rangees"
	_rangees.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rangees.add_theme_constant_override("separation", ECART)
	add_child(_rangees)
	_rangee(RANGEES_LETTRES[0].split(""))
	_rangee(RANGEES_LETTRES[1].split(""))
	var troisieme: Array = Array(RANGEES_LETTRES[2].split(""))
	troisieme.append_array(Reglages.CLAVIER_SIGNES)
	_rangee(troisieme, true)
	var accents: Array = Reglages.CLAVIER_ACCENTS.duplicate()
	for c: String in Reglages.CLAVIER_ACCENTS_LANGUE.get(langue, []):
		if not accents.has(c):
			accents.append(c)
	if langue != "fr":
		for c: String in Reglages.CLAVIER_ACCENTS_LANGUE["fr"]:
			if not accents.has(c):
				accents.append(c)
	var par_rangee := ceili(accents.size() / ceilf(accents.size() / float(ACCENTS_PAR_RANGEE)))
	for debut in range(0, accents.size(), par_rangee):
		_rangee(accents.slice(debut, debut + par_rangee), true)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", ECART)
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	_rangees.add_child(bas)
	bouton_espace = _touche("espace", 30)
	bouton_espace.name = "Espace"
	bouton_espace.custom_minimum_size.x = 420
	bouton_espace.pressed.connect(func() -> void: touche.emit(" "))
	bas.add_child(bouton_espace)
	bouton_effacer = _touche("Effacer", 30)
	bouton_effacer.name = "Effacer"
	bouton_effacer.custom_minimum_size.x = 220
	Icones.poser(bouton_effacer, "effacer", 36, StyleJeu.TEXTE)
	bouton_effacer.pressed.connect(func() -> void: touche.emit("EFFACER"))
	bas.add_child(bouton_effacer)
	bouton_valider = StyleJeu.bouton("Valider", 28, true, "checkmark")
	bouton_valider.name = "Valider"
	bouton_valider.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bouton_valider.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	bouton_valider.custom_minimum_size = Vector2(LARGEUR_VALIDER, HAUTEUR * 2)
	bouton_valider.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := (bouton_valider.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.content_margin_left = 6
		style.content_margin_right = 6
		bouton_valider.add_theme_stylebox_override(etat, style)
	bouton_valider.pressed.connect(func() -> void: touche.emit("VALIDER"))
	add_child(bouton_valider)


## Les touches de caractère, sans Valider : actives ou non (disableInterrogationInputs()).
func activer(oui: bool) -> void:
	for b: Button in touches.values():
		b.disabled = not oui
	if bouton_espace:
		bouton_espace.disabled = not oui
		bouton_effacer.disabled = not oui
		bouton_valider.disabled = not oui


## Le bouton d'un caractère (tests).
func bouton(c: String) -> Button:
	return touches.get(c)


## Hauteur totale du clavier.
func hauteur() -> float:
	return get_combined_minimum_size().y


func _rangee(caracteres: Array, signes := false) -> void:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", ECART)
	_rangees.add_child(rangee)
	for c: String in caracteres:
		var b := _touche(c, 36 if not signes else 34)
		b.name = "Touche_%d" % c.unicode_at(0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: touche.emit(c))
		rangee.add_child(b)
		touches[c] = b


func _touche(texte: String, taille: int) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(COTE_MIN, HAUTEUR)
	b.add_theme_font_size_override("font_size", taille)
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		match etat:
			"pressed":
				style.bg_color = Color(1.0, 0.8, 0.9)
			"disabled":
				style.bg_color = Color(0.95, 0.93, 0.92)
			_:
				style.bg_color = Color(1.0, 1.0, 1.0)
		style.set_corner_radius_all(14)
		style.set_border_width_all(2)
		style.border_color = Color(0.88, 0.74, 0.8) if etat != "disabled" else Color(0.86, 0.84, 0.84)
		style.content_margin_left = 4
		style.content_margin_right = 4
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		if etat != "disabled" and etat != "pressed":
			style.shadow_color = Color(0.4, 0.2, 0.3, 0.14)
			style.shadow_size = 2
			style.shadow_offset = Vector2(0, 2)
		b.add_theme_stylebox_override(etat, style)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(etat, StyleJeu.TEXTE)
	b.add_theme_color_override("font_disabled_color", Color(StyleJeu.TEXTE, 0.35))
	return b
