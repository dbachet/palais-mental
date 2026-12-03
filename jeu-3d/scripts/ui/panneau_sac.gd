class_name PanneauSac
extends CanvasLayer
## Lot « Sac à dos, valise, cuisine et salle de bain » : ce qu'il y a dans ses bagages, en grand. Le
## bouton « Mon sac » (en haut à gauche, seulement quand elle porte un bagage) l'ouvre ; le monde est
## figé pendant ce temps (la scène principale s'en charge).
## - Une rangée de cases par bagage porté (6 pour le sac à dos, 12 pour la valise) : chaque objet est
##   une grosse vignette ; les cases vides sont des ronds pâles (on voit la place qui reste).
## - Toucher un objet le choisit (bord rose vif) ; « Sortir » le sort : dans Ma maison, il est posé
##   devant elle ; dans le village, à la piscine et à la montagne (demande du parent, 3 déc. 2026), par
##   terre devant elle. Ailleurs, « Sortir » n'est pas proposé : un
##   petit message dit où on peut sortir les objets.
## - Dans Ma maison, « Laisser à la maison » sous chaque bagage le range dans son coin, avec ce qu'il
##   contient.
## Rien n'est écrit ici : la scène principale fait le travail (Bagages) et ferme le panneau.

## « Sortir » l'objet de rang `rang` du bagage `id`.
signal sortir_demande(id: String, rang: int)
## « Laisser à la maison » le bagage `id`.
signal laisser_demande(id: String)
signal ferme

const TAILLE_CASE := 112
const COLONNES := 6
const MESSAGE_AILLEURS := "On sort les objets dans Ma maison, dans le village, à la piscine ou à la montagne."
const MESSAGE_CHOISIR := "Touche un objet, puis « Sortir »."
const MESSAGE_VIDE := "Ton sac est vide. Près d'un petit objet, « Mettre dans le sac »."

## Le lieu : « maison » (Ma maison), « dehors » (le village, la piscine, la montagne) ou "" (ailleurs : on
## ne sort rien).
var lieu := ""
## L'objet choisi : bagage et rang (-1 : rien).
var choix_bagage := ""
var choix_rang := -1
var bouton_sortir: Button
var bouton_fermer: Button
## Les boutons « Laisser à la maison » : id du bagage -> Button.
var boutons_laisser := {}

var _pile: VBoxContainer
var _bagages: VBoxContainer
var _message: Label


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var voile := ColorRect.new()
	voile.color = Color(0.3, 0.2, 0.3, 0.35)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var cadre := PanelContainer.new()
	cadre.name = "Cadre"
	cadre.add_theme_stylebox_override("panel", StyleJeu.encadre(StyleJeu.FOND, StyleJeu.ROSE))
	cadre.custom_minimum_size = Vector2(COLONNES * (TAILLE_CASE + 12) + 60, 0)
	cadre.set_anchors_preset(Control.PRESET_CENTER)
	cadre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cadre.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(cadre)
	_pile = VBoxContainer.new()
	_pile.add_theme_constant_override("separation", 12)
	cadre.add_child(_pile)
	var titre := StyleJeu.titre("Mes bagages", 40)
	titre.name = "Titre"
	_pile.add_child(titre)
	_bagages = VBoxContainer.new()
	_bagages.name = "Bagages"
	_bagages.add_theme_constant_override("separation", 8)
	_pile.add_child(_bagages)
	_message = StyleJeu.texte("", 26, StyleJeu.TEXTE_DOUX)
	_message.name = "Message"
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pile.add_child(_message)
	var boutons := HBoxContainer.new()
	boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	boutons.add_theme_constant_override("separation", 24)
	_pile.add_child(boutons)
	bouton_sortir = StyleJeu.bouton("Sortir", 34, true)
	bouton_sortir.name = "Sortir"
	bouton_sortir.custom_minimum_size = Vector2(260, 92)
	bouton_sortir.pressed.connect(_sortir)
	boutons.add_child(bouton_sortir)
	bouton_fermer = StyleJeu.bouton("Fermer", 34, false, "cross")
	bouton_fermer.name = "Fermer"
	bouton_fermer.custom_minimum_size = Vector2(240, 92)
	bouton_fermer.pressed.connect(fermer)
	boutons.add_child(bouton_fermer)


func est_ouvert() -> bool:
	return visible


## Ouvre le panneau ; `l` : « maison », « dehors » ou "" (on ne sort rien ici).
func ouvrir(l: String) -> void:
	lieu = l
	choix_bagage = ""
	choix_rang = -1
	visible = true
	remplir()


func fermer() -> void:
	if not visible:
		return
	visible = false
	ferme.emit()


## Refait les cases (après un changement des bagages).
func remplir() -> void:
	for enfant in _bagages.get_children():
		_bagages.remove_child(enfant)
		enfant.queue_free()
	boutons_laisser.clear()
	var total := 0
	for id: String in Bagages.portes():
		var contenu := Bagages.contenu(id)
		total += contenu.size()
		var entete := HBoxContainer.new()
		entete.name = "Entete_" + id
		entete.add_theme_constant_override("separation", 16)
		_bagages.add_child(entete)
		var nom := StyleJeu.texte("%s : %d / %d" % [_majuscule(Bagages.NOMS[id]),
				contenu.size(), int(Bagages.CAPACITE[id])], 30)
		nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		entete.add_child(nom)
		if lieu == "maison":
			var laisser := StyleJeu.bouton("Laisser à la maison", 24)
			laisser.name = "Laisser_" + id
			laisser.custom_minimum_size = Vector2(0, 64)
			laisser.pressed.connect(func() -> void: laisser_demande.emit(id))
			entete.add_child(laisser)
			boutons_laisser[id] = laisser
		var grille := GridContainer.new()
		grille.name = "Cases_" + id
		grille.columns = COLONNES
		grille.add_theme_constant_override("h_separation", 12)
		grille.add_theme_constant_override("v_separation", 12)
		_bagages.add_child(grille)
		for k in int(Bagages.CAPACITE[id]):
			grille.add_child(_case(id, k, str(contenu[k]) if k < contenu.size() else ""))
	if choix_bagage == "" or not Bagages.porte(choix_bagage) or choix_rang >= Bagages.contenu(choix_bagage).size():
		choix_bagage = ""
		choix_rang = -1
	bouton_sortir.visible = lieu != ""
	bouton_sortir.disabled = choix_rang < 0
	if lieu == "":
		_message.text = MESSAGE_AILLEURS
	elif total == 0:
		_message.text = MESSAGE_VIDE
	else:
		_message.text = MESSAGE_CHOISIR


static func _majuscule(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


## Une case : l'objet `cle` (un bouton) ou une place vide.
func _case(id: String, k: int, cle: String) -> Control:
	if cle == "":
		var vide := Panel.new()
		vide.name = "Vide_%s_%d" % [id, k]
		vide.custom_minimum_size = Vector2(TAILLE_CASE, TAILLE_CASE)
		var sb := StyleBoxFlat.new()
		sb.bg_color = StyleJeu.ROSE.lightened(0.7)
		sb.set_corner_radius_all(TAILLE_CASE / 2)
		sb.set_border_width_all(3)
		sb.border_color = StyleJeu.ROSE.lightened(0.4)
		vide.add_theme_stylebox_override("panel", sb)
		vide.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return vide
	var choisi := id == choix_bagage and k == choix_rang
	var b := StyleJeu.bouton("", 20, choisi)
	b.name = "Objet_%s_%d" % [id, k]
	b.set_meta("cle", cle)
	b.tooltip_text = MaMaison.nom(cle)
	b.custom_minimum_size = Vector2(TAILLE_CASE, TAILLE_CASE)
	var image := MaMaison.vignette(cle)
	b.icon = image if image else StyleJeu.icone_png("star")
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(etat, Color.WHITE if image else StyleJeu.ROSE)
	for etat in ["normal", "hover", "pressed", "focus"]:
		var sb := (b.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.set_content_margin_all(8)
		if choisi:
			sb.border_color = StyleJeu.ROSE_VIF
			sb.set_border_width_all(7)
		b.add_theme_stylebox_override(etat, sb)
	b.pressed.connect(choisir.bind(id, k))
	return b


## Choisit l'objet de rang `k` du bagage `id` (le toucher encore : il n'est plus choisi).
func choisir(id: String, k: int) -> void:
	if id == choix_bagage and k == choix_rang:
		choix_bagage = ""
		choix_rang = -1
	else:
		choix_bagage = id
		choix_rang = k
	Sons.jouer("bouton")
	remplir()


## Le bouton d'un objet (tests) : celui du bagage `id` au rang `k`, ou null.
func case_objet(id: String, k: int) -> Button:
	return _bagages.get_node_or_null("Cases_%s/Objet_%s_%d" % [id, id, k]) as Button


func _sortir() -> void:
	if choix_rang < 0 or lieu == "":
		return
	sortir_demande.emit(choix_bagage, choix_rang)


## Un petit message (« Pas de place ici… »), à la place de la consigne.
func dire(texte: String) -> void:
	_message.text = texte
