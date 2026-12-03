class_name CarteEnquete
extends CanvasLayer
## Le panneau de l'enquête de l'école (lot 12 de la feuille de route 2), en bas de l'écran, le monde figé
## (la classe reste visible au-dessus) : une seule chose à la fois, de gros boutons, chaque phrase dite à
## voix haute (trouble de la double tâche, dysgraphie : jamais rien à écrire ici, jamais de chronomètre).
## Les pages :
## - « intro » : ce que dit la maîtresse, une phrase à la fois (« Suite » ; « Écouter » la redit) ; la
##   phrase s'affiche aussi dans sa bulle (signal `dit`, la scène principale la fait parler) ;
## - « choix » : « Avec quelle liste ? » : un gros bouton par liste (son dessin, son nom), « Pas
##   maintenant » ; sans liste : une phrase pour demander à un parent, « D'accord » ;
## - « indice » : le dessin de l'indice trouvé et sa phrase (dite), « Continuer » ;
## - « rappel » : auprès de la maîtresse pendant l'enquête : où aller, « Continuer l'enquête »,
##   « Arrêter l'enquête » ;
## - « fin » : « Bravo, détective ! », les étoiles, les minutes de jeu et, la première fois, le badge.

## Une phrase de la maîtresse à dire (bulle et voix).
signal dit(texte: String)
## La liste choisie (sa maison, 1 à 5) ; 0 : « Pas maintenant ».
signal liste_choisie(maison: int)
## « Continuer » (après un indice, ou « Continuer l'enquête »).
signal continuer
## « Arrêter l'enquête ».
signal arreter
## Le panneau se ferme (fin, rien à choisir).
signal fermee

const LARGEUR := 820.0

## La page montrée (« intro », « choix », « indice », « rappel », « fin »), "" : fermé.
var page := ""
## Intro : les phrases, et celle qui est montrée.
var phrases: Array = []
var phrase_montree := 0
## Les gros boutons de la page (tests).
var boutons: Array[Button] = []
## Le texte de la page (tests, captures).
var texte := ""

var _voile: ColorRect
var _cadre: PanelContainer
var _pile: VBoxContainer
var _lecture := Callable()


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_voile = ColorRect.new()
	_voile.color = Color(0.3, 0.2, 0.3, 0.12)
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_voile)
	_cadre = PanelContainer.new()
	_cadre.name = "Cadre"
	_cadre.add_theme_stylebox_override("panel", StyleJeu.encadre(StyleJeu.FOND, StyleJeu.ROSE))
	_cadre.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cadre.offset_left = -LARGEUR * 0.5
	_cadre.offset_right = LARGEUR * 0.5
	_cadre.offset_bottom = -24
	_cadre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_cadre)
	_pile = VBoxContainer.new()
	_pile.add_theme_constant_override("separation", 16)
	_pile.alignment = BoxContainer.ALIGNMENT_CENTER
	_cadre.add_child(_pile)


func est_ouverte() -> bool:
	return visible


func _vider(nouvelle_page: String) -> void:
	for n in _pile.get_children():
		_pile.remove_child(n)
		n.queue_free()
	boutons.clear()
	page = nouvelle_page
	texte = ""
	_lecture = Callable()
	_cadre.offset_top = 0
	visible = true


func _phrase(contenu: String, taille := 36) -> Label:
	var l := StyleJeu.titre(contenu, taille)
	l.custom_minimum_size.x = LARGEUR - 80
	_pile.add_child(l)
	texte += ("\n" if texte != "" else "") + contenu
	return l


func _dessin(nom: String, cote := 110, couleur := Color(0.62, 0.42, 0.3)) -> TextureRect:
	var r := Icones.image(nom, cote, couleur)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.name = "Dessin"
	_pile.add_child(r)
	return r


func _rangee() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 24)
	_pile.add_child(r)
	return r


func _bouton(parent: Control, contenu: String, principal: bool, action: Callable, icone := "", taille := 34) -> Button:
	var b := StyleJeu.bouton(contenu, taille, principal, icone)
	b.custom_minimum_size = Vector2(280, 96)
	b.pressed.connect(action)
	parent.add_child(b)
	boutons.append(b)
	return b


func _bouton_ecouter(parent: Control) -> void:
	var b := _bouton(parent, "Écouter", false, func() -> void: _lecture.call() if _lecture.is_valid() else null, "sound", 30)
	b.name = "Ecouter"
	b.custom_minimum_size.x = 220


# --- Intro : la maîtresse explique -----------------------------------------------------------------

## Les phrases de la maîtresse (deux ou trois), une à la fois.
func ouvrir_intro(liste_phrases: Array) -> void:
	phrases = liste_phrases
	phrase_montree = 0
	_montrer_phrase()


func _montrer_phrase() -> void:
	_vider("intro")
	_dessin("loupe", 84)
	var p := str(phrases[phrase_montree])
	_phrase(p, 38)
	_lecture = func() -> void: dit.emit(p)
	var r := _rangee()
	_bouton_ecouter(r)
	var suite := _bouton(r, "Suite", true, suivant, "checkmark")
	suite.name = "Suite"
	dit.emit(p)


## « Suite » : la phrase suivante, puis le choix de la liste.
func suivant() -> void:
	if page != "intro":
		return
	phrase_montree += 1
	if phrase_montree < phrases.size():
		_montrer_phrase()
	else:
		ouvrir_choix(Enquete.listes_possibles())


# --- Choisir une liste -----------------------------------------------------------------------

## Un gros bouton par liste (`possibles` : Enquete.listes_possibles()).
func ouvrir_choix(possibles: Array[Dictionary], sans_liste := "") -> void:
	_vider("choix")
	if possibles.is_empty():
		_dessin("livre", 84)
		var phrase := sans_liste if sans_liste != "" else "Il faut d'abord une liste dans une maison. Demande à un parent de t'en ranger une."
		_phrase(phrase, 34)
		Voix.dire(phrase)
		var b := _bouton(_rangee(), "D'accord", true, func() -> void: _choisir(0), "checkmark")
		b.name = "Daccord"
		return
	_phrase("Avec quelle liste ?", 40)
	Voix.dire("Avec quelle liste ?")
	for p: Dictionary in possibles:
		var l: Dictionary = p["liste"]
		var n: int = p["maison"]
		var b := _bouton(_pile, str(l.get("nom", "")), false, func() -> void: _choisir(n), "", 34)
		b.name = "Liste%d" % n
		b.custom_minimum_size = Vector2(LARGEUR - 120, 92)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.icon = Icones.texture(Icones.PAR_TYPE.get(l.get("type", ""), "livre"))
		b.add_theme_constant_override("icon_max_width", 48)
		b.add_theme_constant_override("h_separation", 18)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(etat, StyleJeu.TEXTE)
	var non := _bouton(_rangee(), "Pas maintenant", false, func() -> void: _choisir(0), "", 30)
	non.name = "PasMaintenant"


## Choisit la liste de la maison `n` (0 : rien) et ferme le panneau.
func _choisir(n: int) -> void:
	if page != "choix":
		return
	_fermer()
	liste_choisie.emit(n)


## Tests : le bouton de la liste de la maison `n`.
func bouton_liste(n: int) -> Button:
	for b in boutons:
		if b.name == "Liste%d" % n:
			return b
	return null


# --- Un indice trouvé ------------------------------------------------------------------------

## Le dessin de l'indice et sa phrase (dite), puis « Continuer ».
func ouvrir_indice(icone: String, phrase: String) -> void:
	_vider("indice")
	Sons.jouer("trouve")
	_dessin(icone, 120)
	_phrase(phrase, 36)
	_lecture = func() -> void: Voix.dire(phrase)
	var r := _rangee()
	_bouton_ecouter(r)
	var b := _bouton(r, "Continuer", true, _continuer, "checkmark")
	b.name = "Continuer"
	Voix.dire(phrase)


func _continuer() -> void:
	if page != "indice" and page != "rappel":
		return
	_fermer()
	continuer.emit()


# --- Pendant l'enquête, auprès de la maîtresse --------------------------------------------------

func ouvrir_rappel(phrase: String) -> void:
	_vider("rappel")
	_dessin("loupe", 84)
	_phrase(phrase, 36)
	_lecture = func() -> void: dit.emit(phrase)
	dit.emit(phrase)
	var r := _rangee()
	var b := _bouton(r, "Continuer l'enquête", true, _continuer, "checkmark", 32)
	b.name = "Continuer"
	b.custom_minimum_size.x = 360
	var stop := _bouton(r, "Arrêter l'enquête", false, func() -> void:
		if page != "rappel":
			return
		_fermer()
		arreter.emit(), "", 30)
	stop.name = "Arreter"


# --- La fin --------------------------------------------------------------------------------

## `r` vient d'Enquete.terminer() : { etoiles, minutes, badge, justes, total, coffre }.
func ouvrir_fin(r: Dictionary) -> void:
	_vider("fin")
	Sons.jouer("etoiles")
	_phrase("Bravo, détective !", 46)
	# Les gains sur une seule rangée (Noisette, elle, est dans son panier, au-dessus).
	var rangee := _rangee()
	rangee.add_theme_constant_override("separation", 12)
	var n := int(r.get("etoiles", 0))
	if n > 0:
		rangee.add_child(StyleJeu.image_icone("star", 48, Color(0.98, 0.72, 0.18)))
		var gain := StyleJeu.texte("+%d étoile%s" % [n, "s" if n > 1 else ""], 36, Color(0.78, 0.5, 0.05))
		gain.autowrap_mode = TextServer.AUTOWRAP_OFF
		gain.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rangee.add_child(gain)
		texte += "\n" + gain.text
	if bool(r.get("badge", false)):
		var espace := Control.new()
		espace.custom_minimum_size.x = 28
		rangee.add_child(espace)
		var badge := Icones.image("badge", 52, Color(0.95, 0.62, 0.2))
		badge.name = "Badge"
		rangee.add_child(badge)
		var mot := StyleJeu.texte("Badge de détective", 34, StyleJeu.TEXTE)
		mot.autowrap_mode = TextServer.AUTOWRAP_OFF
		mot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rangee.add_child(mot)
		texte += "\n" + mot.text
	var minutes := int(r.get("minutes", 0))
	var bas := _rangee()
	if minutes > 0:
		var m := StyleJeu.minutes_gagnees(minutes)
		m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		m.autowrap_mode = TextServer.AUTOWRAP_OFF
		bas.add_child(m)
		texte += "\n+%d min de jeu" % minutes
		StyleJeu.annoncer_minutes(self)
	var b := _bouton(bas, "Merci !", true, func() -> void:
		if page != "fin":
			return
		_fermer()
		fermee.emit(), "checkmark")
	b.name = "Merci"
	Voix.dire("Bravo, détective !")


func _fermer() -> void:
	Voix.arreter()
	visible = false
	page = ""


## Tests : le bouton nommé `nom` de la page.
func bouton(nom: String) -> Button:
	for b in boutons:
		if b.name == nom:
			return b
	return null
