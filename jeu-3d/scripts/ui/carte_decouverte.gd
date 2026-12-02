class_name CarteDecouverte
extends CanvasLayer
## La carte plein écran du mode « Découvrir » (étape 4), ouverte quand le monde est figé :
## - question : la question, puis « Réponse » et la réponse (htmlApprendre() de js/revision.js) ;
## - leçon : le titre, l'image (un appui l'ouvre en grand, comme zoom()), les paragraphes (htmlLecon()) ;
## - mot : la voix lit le mot, puis il s'anime lettre par lettre (AnimationMot), avec « Rejouer » et
##   le curseur de vitesse (0,5 à 2 s par lettre, mémorisé dans la Sauvegarde) ;
## - langue : le mot montré, dit dans sa langue, puis la traduction animée et dite dans la langue à
##   écrire (speakCurrent() de js/app.js) ;
## - tableau : l'image d'une leçon en grand (zoomable) avec son titre ;
## - fin : « Bravo ! Tu as vu N objets », et les étoiles (finApprendre()).
## Chaque carte a « Écouter » (lecture phrase par phrase, comme lire()) et un seul bouton pour finir.
##
## Calme et lisible : fond crème, texte foncé, 32 px et plus, interligne aéré, une seule consigne.
## Pas d'emoji (l'iPad ne les affiche pas avec la police du jeu) : des icônes Kenney.
## La carte tourne toujours (PROCESS_MODE_ALWAYS) : c'est la scène principale qui fige le monde.

signal fermee

const SON_OUVERTURE := preload("res://assets/kenney/interface-sounds/open_002.ogg")
const SON_TROUVE := preload("res://assets/kenney/interface-sounds/confirmation_002.ogg")
const SON_BRAVO := preload("res://assets/kenney/interface-sounds/confirmation_004.ogg")
## Volume des petits sons (doux, jamais brusque).
const VOLUME_SONS := -12.0
const LARGEUR_TEXTE := 940.0
const OR := Color(1.0, 0.76, 0.25)

## « question », « lecon », « mot », « langue », « tableau », « bravo » ; "" quand fermée.
var type_carte := ""
var animation: AnimationMot
var bouton_fermer: Button
var bouton_ecouter: Button
var bouton_rejouer: Button
var curseur: HSlider
## La vue de l'image en grand (leçon ou tableau), et son image.
var vue_image: Control
var image_grande: TextureRect
var image_agrandie := false
## Les textes de la carte (pour les tests) : étiquettes dans l'ordre.
var textes: PackedStringArray = []

var _racine: Control
var _defile: ScrollContainer
var _colonne: VBoxContainer
var _contenu: VBoxContainer
var _bas: HBoxContainer
var _reglage: VBoxContainer
var _lieu: Label
var _etiquette_vitesse: Label
var _titre_image: Label
var _defile_image: ScrollContainer
var _centre_image: CenterContainer
var _son: AudioStreamPlayer
var _lecture := Callable()
var _fermer_avec_image := false
var _appui_image := Vector2.INF
var _attente_vitesse := 0
var _image_lecon: Texture2D
var _titre_lecon := ""


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_son = AudioStreamPlayer.new()
	_son.volume_db = VOLUME_SONS
	add_child(_son)
	_racine = Control.new()
	_racine.name = "Carte"
	_racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_racine)
	var fond := ColorRect.new()
	fond.color = StyleJeu.FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right"]:
		marges.add_theme_constant_override("margin_" + cote, 40)
	marges.add_theme_constant_override("margin_top", 22)
	marges.add_theme_constant_override("margin_bottom", 26)
	_racine.add_child(marges)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	marges.add_child(pile)
	_lieu = StyleJeu.texte("", 30, StyleJeu.TEXTE_DOUX)
	_lieu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile.add_child(_lieu)
	_defile = ScrollContainer.new()
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pile.add_child(_defile)
	_colonne = VBoxContainer.new()
	_colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	_defile.add_child(_colonne)
	_defile.resized.connect(func() -> void: _colonne.custom_minimum_size.y = _defile.size.y)
	_contenu = VBoxContainer.new()
	_contenu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_contenu.custom_minimum_size.x = LARGEUR_TEXTE
	_contenu.add_theme_constant_override("separation", 22)
	_colonne.add_child(_contenu)
	_reglage = _creer_reglage_vitesse()
	pile.add_child(_reglage)
	_bas = HBoxContainer.new()
	_bas.alignment = BoxContainer.ALIGNMENT_CENTER
	_bas.add_theme_constant_override("separation", 28)
	pile.add_child(_bas)
	bouton_ecouter = StyleJeu.bouton("Écouter", 32, false, "sound")
	bouton_ecouter.name = "Ecouter"
	bouton_ecouter.pressed.connect(func() -> void:
		if _lecture.is_valid():
			_lecture.call())
	_bas.add_child(bouton_ecouter)
	bouton_rejouer = StyleJeu.bouton("Rejouer", 32, false, "arrow_rotate")
	bouton_rejouer.name = "Rejouer"
	bouton_rejouer.pressed.connect(rejouer)
	_bas.add_child(bouton_rejouer)
	bouton_fermer = StyleJeu.bouton("J'ai vu", 34, true, "checkmark")
	bouton_fermer.name = "Fermer"
	bouton_fermer.custom_minimum_size.x = 260
	bouton_fermer.pressed.connect(fermer)
	_bas.add_child(bouton_fermer)
	_creer_vue_image()


func _exit_tree() -> void:
	# Un son encore en cours quand la carte quitte l'arbre resterait en mémoire.
	_son.stop()


func est_ouverte() -> bool:
	return visible


# --- Ouvrir une carte --------------------------------------------------------------

## La carte de l'élément `i` de la liste `l` (Listes.liste_de_maison()). `lieu` : nom de la cachette.
## `trouve` : l'objet vient d'être trouvé pour la première fois (son « trouvé »).
func ouvrir_element(l: Dictionary, i: int, lieu := "", trouve := false) -> void:
	_preparer()
	var item: Dictionary = l["items"][i]
	_lieu.text = "Rangé %s" % lieu if lieu != "" else ""
	match str(l.get("type", "")):
		"mots":
			_carte_mot(str(item.get("mot", "")))
		"langue":
			_carte_langue(l, item)
		_:
			if item.get("kind") == "lecon":
				_carte_lecon(l, item)
			else:
				_carte_question(item)
	_montrer(SON_TROUVE if trouve else SON_OUVERTURE)


## Un tableau : l'image en grand, zoomable, avec le titre de la leçon.
func ouvrir_tableau(texture: Texture2D, titre: String) -> void:
	_preparer()
	type_carte = "tableau"
	_montrer(SON_OUVERTURE)
	_ouvrir_image(texture, titre, true)


## L'écran de fin de « Découvrir » (finApprendre() de js/revision.js).
func ouvrir_bravo(nombre: int, etoiles: int, total_etoiles: int) -> void:
	_preparer()
	type_carte = "bravo"
	bouton_ecouter.visible = false
	bouton_fermer.text = "Continuer"
	bouton_fermer.icon = null
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 18)
	for k in etoiles:
		rangee.add_child(StyleJeu.image_icone("star", 84, OR))
	_contenu.add_child(rangee)
	_ajouter(StyleJeu.titre("Bravo !", 64))
	var phrase := _ajouter(StyleJeu.texte("Tu as vu %d objet%s et ce qui y est rangé." % [nombre, "s" if nombre > 1 else ""], 36))
	phrase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gain := _ajouter(StyleJeu.titre("+%d étoiles" % etoiles, 48))
	gain.add_theme_color_override("font_color", Color(0.78, 0.5, 0.05))
	var total := _ajouter(StyleJeu.texte("Tu as maintenant %d étoiles." % total_etoiles, 32, StyleJeu.TEXTE_DOUX))
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var indice := _ajouter(StyleJeu.texte("Tu peux encore retourner voir les objets.", 30, StyleJeu.TEXTE_DOUX))
	indice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_montrer(SON_BRAVO)


func fermer() -> void:
	if not visible:
		return
	Voix.arreter()
	if animation:
		animation.arreter()
	visible = false
	vue_image.visible = false
	type_carte = ""
	fermee.emit()


func _preparer() -> void:
	Voix.arreter()
	for enfant in _contenu.get_children():
		_contenu.remove_child(enfant)
		enfant.queue_free()
	textes = PackedStringArray()
	animation = null
	_image_lecon = null
	_lecture = Callable()
	_lieu.text = ""
	_reglage.visible = false
	bouton_rejouer.visible = false
	bouton_ecouter.visible = true
	bouton_fermer.text = "J'ai vu"
	bouton_fermer.icon = StyleJeu.icone_png("checkmark")
	vue_image.visible = false
	_fermer_avec_image = false
	_defile.scroll_vertical = 0


func _montrer(son: AudioStream) -> void:
	visible = true
	_son.stream = son
	_son.play()


func _ajouter(etiquette: Label) -> Label:
	_contenu.add_child(etiquette)
	textes.append(etiquette.text)
	return etiquette


# --- Les cartes ---------------------------------------------------------------------

func _carte_question(item: Dictionary) -> void:
	type_carte = "question"
	var q: String = str(item.get("q", ""))
	var a: String = str(item.get("a", ""))
	_ajouter(StyleJeu.texte(q, 40))
	var boite := PanelContainer.new()
	boite.add_theme_stylebox_override("panel", StyleJeu.encadre(Color(1.0, 0.94, 0.8), Color(0.96, 0.8, 0.5)))
	var dedans := VBoxContainer.new()
	dedans.add_theme_constant_override("separation", 8)
	boite.add_child(dedans)
	var etiquette := StyleJeu.texte("Réponse", 30, Color(0.62, 0.42, 0.1))
	dedans.add_child(etiquette)
	dedans.add_child(StyleJeu.texte(a, 40))
	textes.append("Réponse")
	textes.append(a)
	_contenu.add_child(boite)
	_lecture = func() -> void: Voix.lire("%s. %s" % [q, a])


func _carte_lecon(l: Dictionary, item: Dictionary) -> void:
	type_carte = "lecon"
	var titre := str(item.get("titre", "")) if item.get("titre") != null else ""
	var texte := str(item.get("texte", "")) if item.get("texte") != null else ""
	if titre != "":
		_ajouter(StyleJeu.titre(titre, 44))
	if item.get("image") != null and l.get("images", {}).has(int(item["image"])):
		var texture := Listes.charger_image(l["images"][int(item["image"])])
		if texture:
			_image_lecon = texture
			_titre_lecon = titre
			var image := TextureRect.new()
			image.name = "ImageLecon"
			image.texture = texture
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var rapport := float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
			image.custom_minimum_size = Vector2(LARGEUR_TEXTE, clampf(LARGEUR_TEXTE / rapport, 160.0, 250.0))
			image.mouse_filter = Control.MOUSE_FILTER_STOP
			image.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
					zoomer_image_lecon())
			_contenu.add_child(image)
			# Une petite loupe dans le coin : l'image s'ouvre en grand (pas de consigne écrite en plus).
			var loupe := StyleJeu.image_icone("search", 40, StyleJeu.TEXTE_DOUX)
			loupe.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			loupe.offset_left = -image.custom_minimum_size.x * 0.5 + image.custom_minimum_size.y * rapport * 0.5 - 50
			loupe.offset_top = -48
			loupe.offset_right = loupe.offset_left + 40
			loupe.offset_bottom = -8
			image.add_child(loupe)
	for paragraphe in texte.split("\n", false):
		_ajouter(StyleJeu.texte(paragraphe, 32))
	var a_lire: PackedStringArray = []
	for morceau in [titre, texte]:
		if morceau != "":
			a_lire.append(morceau)
	bouton_ecouter.visible = not a_lire.is_empty()
	_lecture = func() -> void: Voix.lire(". ".join(a_lire))


func _carte_mot(mot: String) -> void:
	type_carte = "mot"
	_ajouter_animation(mot)
	_lecture = func() -> void: Voix.dire(mot, "fr-FR")
	# La voix lit d'abord le mot, puis les lettres s'animent (showWordToTrace()).
	Voix.dire_suite([[mot, "fr-FR"]], _lancer_animation)


func _carte_langue(l: Dictionary, item: Dictionary) -> void:
	type_carte = "langue"
	var de := Reglages.LANGUES.get(str(l.get("langue_de", "en")), Reglages.LANGUES["fr"]) as Dictionary
	var vers := Reglages.LANGUES.get(str(l.get("langue_vers", "fr")), Reglages.LANGUES["fr"]) as Dictionary
	var montre := str(item.get("de", ""))
	var a_ecrire := str(item.get("vers", ""))
	# promptHTML() : le mot de départ, puis « en <langue> » (sans drapeau : pas d'emoji sur l'iPad).
	var invite := _ajouter(StyleJeu.titre(montre, 52))
	invite.add_theme_color_override("font_color", StyleJeu.TEXTE)
	var en := _ajouter(StyleJeu.texte("en %s :" % vers["nom"], 32, StyleJeu.TEXTE_DOUX))
	en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ajouter_animation(a_ecrire)
	var suite := [[montre, de["voix"]], [a_ecrire, vers["voix"]]]
	_lecture = func() -> void: Voix.dire_suite(suite)
	Voix.dire_suite(suite, _lancer_animation)


func _ajouter_animation(mot: String) -> void:
	animation = AnimationMot.new()
	animation.name = "AnimationMot"
	animation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	animation.vitesse = vitesse_lettres()
	_contenu.add_child(animation)
	animation.preparer(mot)
	textes.append(mot)
	_reglage.visible = true
	bouton_rejouer.visible = true
	curseur.set_value_no_signal(animation.vitesse)
	_afficher_vitesse(animation.vitesse)


func _lancer_animation() -> void:
	if animation and is_instance_valid(animation) and visible:
		animation.demarrer()


func rejouer() -> void:
	if animation:
		animation.arreter()
		animation.rejouer()


# --- Vitesse des lettres --------------------------------------------------------------

static func vitesse_lettres() -> float:
	return clampf(float(Sauvegarde.reglage("vitesse_lettres", Sauvegarde.VITESSE_LETTRES_DEFAUT)), 0.5, 2.0)


func _creer_reglage_vitesse() -> VBoxContainer:
	var boite := VBoxContainer.new()
	boite.name = "Vitesse"
	boite.add_theme_constant_override("separation", 2)
	_etiquette_vitesse = StyleJeu.texte("", 30, StyleJeu.TEXTE_DOUX)
	_etiquette_vitesse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(_etiquette_vitesse)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 18)
	var rapide := StyleJeu.texte("Rapide", 30, StyleJeu.TEXTE_DOUX)
	rapide.autowrap_mode = TextServer.AUTOWRAP_OFF
	rapide.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rangee.add_child(rapide)
	curseur = HSlider.new()
	curseur.name = "Curseur"
	curseur.min_value = 0.5
	curseur.max_value = 2.0
	curseur.step = 0.1
	curseur.custom_minimum_size = Vector2(460, 56)
	curseur.focus_mode = Control.FOCUS_NONE
	var poignee := StyleJeu.rond(46, Color(1.0, 0.84, 0.9), StyleJeu.ROSE_VIF)
	curseur.add_theme_icon_override("grabber", poignee)
	curseur.add_theme_icon_override("grabber_highlight", poignee)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0.93, 0.88, 0.9)
	rail.set_corner_radius_all(8)
	rail.content_margin_top = 7
	rail.content_margin_bottom = 7
	curseur.add_theme_stylebox_override("slider", rail)
	var plein := rail.duplicate() as StyleBoxFlat
	plein.bg_color = StyleJeu.ROSE
	curseur.add_theme_stylebox_override("grabber_area", plein)
	curseur.add_theme_stylebox_override("grabber_area_highlight", plein)
	curseur.value_changed.connect(_vitesse_changee)
	rangee.add_child(curseur)
	var lent := StyleJeu.texte("Lent", 30, StyleJeu.TEXTE_DOUX)
	lent.autowrap_mode = TextServer.AUTOWRAP_OFF
	lent.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rangee.add_child(lent)
	boite.add_child(rangee)
	boite.visible = false
	return boite


func _afficher_vitesse(v: float) -> void:
	_etiquette_vitesse.text = "Vitesse : %s s par lettre" % String.num(v, 1).replace(".", ",")


## Le curseur bouge : on montre la valeur tout de suite ; on l'applique (mémorisée, et l'animation
## repart si elle était en cours, comme updateSpeed()) quand le doigt s'arrête un instant.
func _vitesse_changee(v: float) -> void:
	_afficher_vitesse(v)
	_attente_vitesse += 1
	var jeton := _attente_vitesse
	get_tree().create_timer(0.35, true).timeout.connect(func() -> void:
		if jeton == _attente_vitesse:
			appliquer_vitesse(v))


func appliquer_vitesse(v: float) -> void:
	v = clampf(snappedf(v, 0.1), 0.5, 2.0)
	Sauvegarde.regler("vitesse_lettres", v)
	if animation and is_instance_valid(animation):
		animation.vitesse = v
		if animation.en_cours:
			rejouer()


# --- L'image en grand --------------------------------------------------------------

func _creer_vue_image() -> void:
	vue_image = Control.new()
	vue_image.name = "VueImage"
	vue_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vue_image.visible = false
	_racine.add_child(vue_image)
	var fond := ColorRect.new()
	fond.color = StyleJeu.FOND.darkened(0.04)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vue_image.add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 24)
	vue_image.add_child(marges)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	marges.add_child(pile)
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 20)
	pile.add_child(haut)
	_titre_image = StyleJeu.texte("", 40)
	_titre_image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	haut.add_child(_titre_image)
	var fermer_image := StyleJeu.bouton("Fermer", 32, true, "cross")
	fermer_image.name = "FermerImage"
	fermer_image.pressed.connect(fermer_vue_image)
	haut.add_child(fermer_image)
	_defile_image = ScrollContainer.new()
	_defile_image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(_defile_image)
	_centre_image = CenterContainer.new()
	_defile_image.add_child(_centre_image)
	image_grande = TextureRect.new()
	image_grande.name = "ImageGrande"
	image_grande.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_grande.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_grande.mouse_filter = Control.MOUSE_FILTER_STOP
	image_grande.gui_input.connect(_appui_sur_image)
	_centre_image.add_child(image_grande)
	var aide := StyleJeu.texte("Touche l'image pour l'agrandir.", 30, StyleJeu.TEXTE_DOUX)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aide.name = "Aide"
	pile.add_child(aide)
	_defile_image.resized.connect(_ajuster_image)


## `seule` : la vue est toute la carte (tableau) ; la fermer ferme la carte.
func _ouvrir_image(texture: Texture2D, titre: String, seule: bool) -> void:
	image_grande.texture = texture
	_titre_image.text = titre
	_fermer_avec_image = seule
	image_agrandie = false
	vue_image.visible = true
	_ajuster_image()


## L'image de la leçon ouverte, en grand (un appui sur l'image ; zoom() de js/revision.js).
func zoomer_image_lecon() -> void:
	if _image_lecon:
		_ouvrir_image(_image_lecon, _titre_lecon, false)


func fermer_vue_image() -> void:
	vue_image.visible = false
	if _fermer_avec_image:
		fermer()


## Un appui sur l'image l'agrandit (×2, on la fait glisser), un autre la remet (zoom()).
func basculer_zoom() -> void:
	image_agrandie = not image_agrandie
	_ajuster_image()


func _appui_sur_image(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_appui_image = e.global_position
		elif _appui_image != Vector2.INF and e.global_position.distance_to(_appui_image) < 24.0:
			_appui_image = Vector2.INF
			basculer_zoom()


func _ajuster_image() -> void:
	var texture := image_grande.texture
	if texture == null:
		return
	var place := _defile_image.size - Vector2(8, 8)
	if place.x <= 0.0 or place.y <= 0.0:
		place = Vector2(1100, 640)
	var rapport := float(texture.get_width()) / maxf(1.0, float(texture.get_height()))
	var taille := Vector2(place.x, place.x / rapport)
	if taille.y > place.y:
		taille = Vector2(place.y * rapport, place.y)
	if image_agrandie:
		taille *= 2.0
	image_grande.custom_minimum_size = taille
	_centre_image.custom_minimum_size = Vector2(maxf(taille.x, place.x), maxf(taille.y, place.y))
	if image_agrandie:
		# On commence au milieu de l'image agrandie.
		_defile_image.set_deferred("scroll_horizontal", int((taille.x - place.x) * 0.5))
		_defile_image.set_deferred("scroll_vertical", int((taille.y - place.y) * 0.5))
