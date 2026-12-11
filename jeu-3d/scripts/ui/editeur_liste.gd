class_name EditeurListe
extends PanelContainer
## Créer ou modifier la liste d'une maison, dans l'espace parents. C'est l'écran « Nouvelle
## liste » / « Modifier la liste » de l'app web (index.html, js/app.js : setNewListType(),
## fillLangSelects(), swapLangs(), readLangInput(), checkCards() ; js/revision.js : initEditeur(),
## lireSaisie(), apercu(), choisirImage(), imageChoisie(), copierConsigne()).
##
## Mise en page (étape 3b, après l'essai de Damien sur l'iPad) : tout l'écran, sans défilement de la
## fenêtre elle-même.
## - En haut : le titre, puis « Annuler » et « Enregistrer », gros (Enregistrer reste grisé tant
##   qu'il y a une erreur).
## - À gauche (60 %) : le type (Mots, Langue avec ⇄, Questions, QCM, Relier les réponses, QCM + relier),
##   le nom, puis la grande zone de texte
##   sur toute la hauteur qui reste (ZoneTexte : défilement au doigt, barre large).
## - À droite (40 %), séparée par une marge de 32 px : l'aperçu (blocs de révision avec « Image » par
##   leçon, ou les mots reconnus), les erreurs avec les messages de l'app web, « Ajouter un bloc
##   image », « Copier la consigne pour IA » et « Supprimer la liste », dans leur propre zone qui défile.
## - Quand le clavier de l'iPad s'ouvre, le bas de l'écran est réservé à sa hauteur : la zone de
##   texte rapetisse et la ligne du curseur reste visible.
##
## Types de listes (demande de Damien, déc. 2026 : « c'est au moment d'avoir la leçon qu'il faut décider
## le type qui convient le mieux pour le contenu », puis « Questions, QCM, Relier les réponses, ou QCM +
## relier sont des types comme mots ou langue ») : six gros boutons sur deux rangées, Mots, Langue,
## Questions (je savais / à revoir), QCM, Relier les réponses, QCM + relier. Les quatre derniers ont le
## texte des listes « révision » de l'app web (questions, leçons, images) ; ils ne changent que la façon
## d'interroger. Un type qui ne va pas avec le texte saisi est grisé, avec la raison dessous (les règles
## de playable(), PartieCartes.raison_exercice()) ; une liste corrigée qui ne va plus avec son type ne
## s'enregistre pas (Listes.verifier_liste()).
##
## Images : avec le plugin iOS « SelecteurPhotos » (plugins_ios/), « Image » ouvre la photothèque de
## l'iPad. Sans lui (ordinateur, tests, plugin pas compilé), on garde le dossier « images_a_importer »
## de l'app (app Fichiers > Sur l'iPad > Palais mental), montré en vignettes.
## Aucun emoji dans les boutons : iOS ne les affiche pas de façon sûre (Icones).

signal ferme(enregistre: bool)

const PLACEHOLDERS := {
	"mots": "alors\naprès\nassez\naujourd'hui\navant",
	"langue": "cat = le chat\ndog = le chien",
	"revision": "# Le cycle de l'eau\nL'eau s'évapore, forme des nuages, puis retombe en pluie.\n\nCapitale de l'Italie ? = Rome\nCombien de côtés a un hexagone ? = 6",
}
## Exemples des listes QCM, Relier, QCM + relier (propositions entre crochets).
const PLACEHOLDERS_CHOIX := {
	"qcm": "[a, à, as] Il __ un chat. : a\n[ou, où, houx] __ est ton sac ? : où",
	"paires": "[a, à, ou, où, sont, son]\nIl __ un chat. = a\nIl va __ l'école. = à\n__ est ton sac ? = où\nElle __ faim. = a",
	"mixte": "[a, à, as] Il __ un chat. : a\n\n[a, à, ou, où, sont, son]\nIl va __ l'école. = à\n__ est ton sac ? = où",
}
## L'aide sur les propositions, sous l'aperçu (listes QCM, Relier, QCM + relier).
const AIDE_PROPOSITIONS := "Écrire les propositions\nQCM, une question par ligne : les propositions entre crochets, la question, puis « : » et la réponse.\n[a, à, as] Il __ un chat. : a\n\nRelier, un bloc par exercice : une ligne avec seulement les propositions, puis les questions.\n[a, à, ou, où, sont, son]\nIl __ un chat. = a\nIl va __ l'école. = à\nUne proposition peut servir plusieurs fois, d'autres peuvent ne servir à rien. La réponse doit être dans les propositions, avec ses accents. Sans crochets, les mauvaises réponses viennent des autres questions."
const ETIQUETTES := {
	"mots": "Mots (un par ligne ou séparés par des virgules)",
	"revision": "Questions et leçons, séparées par une ligne vide",
}
## [type, texte du bouton, icône].
## [clé du bouton, texte, icône] : « questions », « qcm », « paires », « mixte » sont des listes de type
## interne "revision" avec cet exercice (PartieCartes.EXERCICES).
const TYPES := [["mots", "Mots", "crayon"], ["langue", "Langue", "globe"], ["questions", "Questions (je savais / à revoir)", "livre"],
		["qcm", "QCM", "question"], ["paires", "Relier les réponses", "echanger"], ["mixte", "QCM + relier", "loupe"]]
const TAILLE_VIGNETTE := 150
## Nombre de mots montrés dans l'aperçu d'une liste de mots ou de langue.
const APERCU_MAX := 60
## Écart entre les deux colonnes (au moins 24 px demandés : les deux barres de défilement ne
## doivent pas se toucher).
const ECART_COLONNES := 32
const SINGLETON_PHOTOS := "SelecteurPhotos"

var maison := 1
var type := "mots"
var langue_de := "fr"
var langue_vers := "en"
## Liste de langue : la voix dit aussi le mot montré dans sa langue (FormatLangue.dire_langue_de()).
var dire_langue_de := true
## Liste de questions (type "revision") : son type affiché, la façon d'interroger (PartieCartes.EXERCICES).
var exercice := PartieCartes.EXERCICE_QUESTIONS
## Images de la liste en cours d'édition : { n: chemin } (enAttente de js/revision.js).
var images := {}
var existe := false
## Dernières erreurs calculées (vide : on peut enregistrer).
var erreurs: Array = []
## Hauteur du clavier simulée, en unités d'interface (tests et captures) ; -1 : celle de l'iPad.
var hauteur_clavier_simulee := -1.0

var titre: Label
## Ce qui est au-dessus de la zone de texte et qu'on cache quand le clavier est ouvert sur elle.
var haut_gauche: VBoxContainer
var boutons_type := {}
var champ_nom: LineEdit
var rangee_langues: HBoxContainer
var choix_de: OptionButton
var choix_vers: OptionButton
## « Dire aussi le mot en <langue montrée> » (retour iPad : couper le français en français > anglais).
var case_dire_de: CheckBox
var etiquette_zone: Label
## Sous les types : ce que fait l'enfant avec le type choisi, et pourquoi un type est grisé.
var raisons_type: Label
## L'aide sur les propositions entre crochets (QCM, Relier, QCM + relier).
var aide_propositions: Label
var zone: ZoneTexte
var colonne_droite: VBoxContainer
var defile_droite: ScrollContainer
var boite_revision: VBoxContainer
var apercu_entete: Label
var apercu_lignes: VBoxContainer
var etiquette_erreurs: Label
var etiquette_message: Label
var bouton_annuler: Button
var bouton_enregistrer: Button
var bouton_supprimer: Button
## Réserve en bas de l'écran pour le clavier de l'iPad.
var espace_clavier: Control
var selecteur: PanelContainer
var grille_images: GridContainer
## Le plugin iOS de la photothèque, s'il est là (sinon null).
var photos: Object = null
var _bloc_image := -1
var _confirmer_suppression := false
var _ajuster_curseur := 0


func _ready() -> void:
	var style := StyleParents.style_cadre()
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 8
	offset_right = -8
	offset_top = 8
	offset_bottom = -8
	var racine := VBoxContainer.new()
	racine.name = "Racine"
	racine.add_theme_constant_override("separation", 12)
	add_child(racine)

	# En haut : titre, Annuler, Enregistrer.
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 16)
	titre = StyleParents.texte("", 30)
	titre.autowrap_mode = TextServer.AUTOWRAP_OFF
	titre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	haut.add_child(titre)
	bouton_annuler = StyleParents.gros_bouton("Annuler", "croix")
	bouton_annuler.name = "Annuler"
	bouton_annuler.pressed.connect(annuler_edition)
	haut.add_child(bouton_annuler)
	bouton_enregistrer = StyleParents.gros_bouton("Enregistrer", "coche")
	bouton_enregistrer.name = "Enregistrer"
	bouton_enregistrer.pressed.connect(enregistrer)
	haut.add_child(bouton_enregistrer)
	racine.add_child(haut)

	var colonnes := HBoxContainer.new()
	colonnes.name = "Colonnes"
	colonnes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonnes.add_theme_constant_override("separation", ECART_COLONNES)
	racine.add_child(colonnes)
	colonnes.add_child(_colonne_gauche())
	colonnes.add_child(_colonne_droite())

	espace_clavier = Control.new()
	espace_clavier.name = "EspaceClavier"
	espace_clavier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(espace_clavier)
	_creer_selecteur()

	if Engine.has_singleton(SINGLETON_PHOTOS):
		brancher_photos(Engine.get_singleton(SINGLETON_PHOTOS))


## Branche le sélecteur de photos (le singleton du plugin iOS, ou un faux dans les tests) ;
## null le débranche (retour au dossier « images_a_importer »).
func brancher_photos(source: Object) -> void:
	if photos != null:
		photos.disconnect("photo_choisie", _photo_de_la_phototheque)
		photos.disconnect("annule", _phototheque_fermee)
		photos.disconnect("echec", _phototheque_en_echec)
	photos = source
	if photos != null:
		photos.connect("photo_choisie", _photo_de_la_phototheque)
		photos.connect("annule", _phototheque_fermee)
		photos.connect("echec", _phototheque_en_echec)


func _colonne_gauche() -> Control:
	var gauche := VBoxContainer.new()
	gauche.name = "Gauche"
	gauche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauche.size_flags_stretch_ratio = 3.0
	gauche.add_theme_constant_override("separation", 10)

	haut_gauche = VBoxContainer.new()
	haut_gauche.name = "HautGauche"
	haut_gauche.add_theme_constant_override("separation", 10)
	gauche.add_child(haut_gauche)
	var grille := GridContainer.new()
	grille.name = "Types"
	grille.columns = 3
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 8)
	for t: Array in TYPES:
		var b := StyleParents.bouton(t[1], StyleParents.TAILLE - 3)
		b.name = "Type_" + t[0]
		b.toggle_mode = true
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Icones.poser(b, t[2], 30)
		b.pressed.connect(choisir_type.bind(t[0]))
		boutons_type[t[0]] = b
		grille.add_child(b)
	haut_gauche.add_child(grille)

	champ_nom = StyleParents.champ("Nom de la liste")
	champ_nom.text_changed.connect(func(_t: String) -> void: verifier())
	haut_gauche.add_child(champ_nom)

	rangee_langues = HBoxContainer.new()
	rangee_langues.add_theme_constant_override("separation", 10)
	rangee_langues.add_child(StyleParents.texte_court("Montrée", StyleParents.TAILLE - 4))
	choix_de = _choix_langue()
	rangee_langues.add_child(choix_de)
	var echanger := StyleParents.bouton("")
	echanger.name = "Echanger"
	echanger.tooltip_text = "Échanger les deux langues"
	echanger.custom_minimum_size = Vector2(64, 0)
	Icones.poser(echanger, "echanger", 34)
	echanger.pressed.connect(echanger_langues)
	rangee_langues.add_child(echanger)
	rangee_langues.add_child(StyleParents.texte_court("À écrire", StyleParents.TAILLE - 4))
	choix_vers = _choix_langue()
	rangee_langues.add_child(choix_vers)
	haut_gauche.add_child(rangee_langues)
	case_dire_de = CheckBox.new()
	case_dire_de.name = "DireLangueDe"
	case_dire_de.focus_mode = Control.FOCUS_NONE
	case_dire_de.custom_minimum_size.y = 56
	case_dire_de.add_theme_font_size_override("font_size", StyleParents.TAILLE - 2)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		case_dire_de.add_theme_color_override(etat, StyleParents.COULEUR_TEXTE)
	var cochee := _image_case(true)
	var vide := _image_case(false)
	for nom in ["checked", "checked_disabled"]:
		case_dire_de.add_theme_icon_override(nom, cochee)
	for nom in ["unchecked", "unchecked_disabled"]:
		case_dire_de.add_theme_icon_override(nom, vide)
	case_dire_de.add_theme_constant_override("h_separation", 14)
	case_dire_de.toggled.connect(func(oui: bool) -> void: dire_langue_de = oui)
	haut_gauche.add_child(case_dire_de)

	etiquette_zone = StyleParents.texte("", StyleParents.TAILLE - 4)
	haut_gauche.add_child(etiquette_zone)
	zone = ZoneTexte.new()
	zone.name = "Zone"
	StyleParents.preparer_zone_texte(zone)
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zone.custom_minimum_size.y = 120
	zone.text_changed.connect(verifier)
	gauche.add_child(zone)
	return gauche


func _colonne_droite() -> Control:
	colonne_droite = VBoxContainer.new()
	colonne_droite.name = "Droite"
	colonne_droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne_droite.size_flags_stretch_ratio = 2.0
	colonne_droite.add_theme_constant_override("separation", 8)
	# En haut à droite, face aux types : ce que fait l'enfant avec le type choisi, et les grisés.
	raisons_type = StyleParents.texte("", StyleParents.TAILLE - 6, Color(StyleParents.COULEUR_TEXTE, 0.8))
	raisons_type.name = "RaisonsType"
	colonne_droite.add_child(raisons_type)
	apercu_entete = StyleParents.texte("", StyleParents.TAILLE)
	colonne_droite.add_child(apercu_entete)
	etiquette_message = StyleParents.texte("", StyleParents.TAILLE - 4, StyleParents.COULEUR_SUCCES)
	colonne_droite.add_child(etiquette_message)

	var cadre := PanelContainer.new()
	cadre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(1.0, 0.99, 0.97)
	fond.set_corner_radius_all(14)
	fond.set_border_width_all(2)
	fond.border_color = Color(StyleParents.COULEUR_BORD, 0.6)
	fond.set_content_margin_all(8)
	cadre.add_theme_stylebox_override("panel", fond)
	colonne_droite.add_child(cadre)
	defile_droite = ScrollContainer.new()
	defile_droite.name = "DefileDroite"
	StyleParents.defilement(defile_droite)
	cadre.add_child(defile_droite)
	var contenu := VBoxContainer.new()
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 10)
	defile_droite.add_child(contenu)
	etiquette_erreurs = StyleParents.texte("", StyleParents.TAILLE - 4, StyleParents.COULEUR_ERREUR)
	etiquette_erreurs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_child(etiquette_erreurs)
	apercu_lignes = VBoxContainer.new()
	apercu_lignes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apercu_lignes.add_theme_constant_override("separation", 6)
	contenu.add_child(apercu_lignes)

	boite_revision = VBoxContainer.new()
	boite_revision.add_theme_constant_override("separation", 10)
	var bloc_image := StyleParents.bouton("Ajouter un bloc image", StyleParents.TAILLE - 2)
	bloc_image.name = "BlocImage"
	Icones.poser(bloc_image, "image", 32)
	bloc_image.pressed.connect(choisir_image.bind(-1))
	boite_revision.add_child(bloc_image)
	var consigne := StyleParents.bouton("Copier la consigne pour IA", StyleParents.TAILLE - 2)
	consigne.pressed.connect(copier_consigne)
	boite_revision.add_child(consigne)
	contenu.add_child(boite_revision)
	aide_propositions = StyleParents.texte(AIDE_PROPOSITIONS, StyleParents.TAILLE - 6, Color(StyleParents.COULEUR_TEXTE, 0.85))
	aide_propositions.name = "AidePropositions"
	aide_propositions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aide_propositions.visible = false
	contenu.add_child(aide_propositions)

	bouton_supprimer = StyleParents.bouton("Supprimer la liste", StyleParents.TAILLE - 2)
	bouton_supprimer.add_theme_color_override("font_color", StyleParents.COULEUR_ERREUR)
	bouton_supprimer.pressed.connect(supprimer)
	contenu.add_child(bouton_supprimer)
	return colonne_droite


## La clé du bouton du type de la liste en cours (« mots », « langue », « questions », « qcm »…).
func type_affiche() -> String:
	return exercice if type == "revision" else type


## Grise les types à questions qui ne vont pas avec le texte saisi (rien n'est grisé tant que la zone
## est vide), et dit pourquoi ; dit aussi ce que fait l'enfant avec le type choisi.
func _maj_types() -> void:
	var l := {"type": "revision", "items": FormatRevision.analyser(zone.text)["items"]}
	var vide := TexteJS.trim(zone.text).is_empty()
	var raisons := PackedStringArray()
	for t: Array in TYPES:
		var b: Button = boutons_type[t[0]]
		b.set_pressed_no_signal(t[0] == type_affiche())
		if not PartieCartes.EXERCICES.has(t[0]):
			continue
		var raison := "" if vide else PartieCartes.raison_exercice(l, t[0])
		b.disabled = raison != ""
		if raison != "":
			raisons.append("%s : %s" % [PartieCartes.NOMS_EXERCICES[t[0]], raison.left(1).to_lower() + raison.substr(1)])
	var lignes := PackedStringArray()
	if type == "revision":
		lignes.append(PartieCartes.DESCRIPTIONS_EXERCICES.get(exercice, ""))
	if not raisons.is_empty():
		lignes.append("Grisé : " + " ; ".join(raisons) + ".")
	raisons_type.text = "\n".join(lignes)
	raisons_type.visible = not lignes.is_empty()


func _choix_langue() -> OptionButton:
	var choix := OptionButton.new()
	choix.focus_mode = Control.FOCUS_NONE
	choix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choix.add_theme_font_size_override("font_size", StyleParents.TAILLE - 2)
	choix.get_popup().add_theme_font_size_override("font_size", StyleParents.TAILLE)
	for code: String in Reglages.LANGUES:
		var l: Dictionary = Reglages.LANGUES[code]
		# Sans le drapeau (un emoji, pas affiché de façon sûre sur l'iPad).
		choix.add_item((l["nom"] as String).capitalize())
		choix.set_item_metadata(choix.item_count - 1, code)
	choix.item_selected.connect(func(_i: int) -> void:
		langue_de = choix_de.get_selected_metadata()
		langue_vers = choix_vers.get_selected_metadata()
		_afficher_type())
	return choix


## La case de « Dire aussi le mot en … » (40 px, au doigt) : carré bordé de rose, coche foncée.
static func _image_case(cochee: bool) -> ImageTexture:
	var cote := 40
	var image := Image.create(cote, cote, false, Image.FORMAT_RGBA8)
	for y in cote:
		for x in cote:
			var p := Vector2(x + 0.5, y + 0.5)
			var q := (p - Vector2(cote, cote) * 0.5).abs() - Vector2(cote * 0.5 - 2.0, cote * 0.5 - 2.0) + Vector2(8, 8)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 8.0
			var couleur := Color(0, 0, 0, 0)
			if d <= 0.0:
				couleur = StyleParents.COULEUR_BORD if d > -3.5 else (Color(1.0, 0.82, 0.88) if cochee else Color.WHITE)
				couleur.a = clampf(-d + 0.5, 0.0, 1.0)
			if cochee:
				var t := minf(Geometry2D.get_closest_point_to_segment(p, Vector2(10, 21), Vector2(17, 28)).distance_to(p),
						Geometry2D.get_closest_point_to_segment(p, Vector2(17, 28), Vector2(30, 12)).distance_to(p))
				var a := clampf(3.5 - t, 0.0, 1.0)
				if a > 0.0:
					couleur = couleur.lerp(Color(StyleParents.COULEUR_TEXTE, 1.0), a)
			image.set_pixel(x, y, couleur)
	return ImageTexture.create_from_image(image)


static func _selectionner(choix: OptionButton, code: String) -> void:
	for i in choix.item_count:
		if choix.get_item_metadata(i) == code:
			choix.select(i)


# --- Ouvrir ---------------------------------------------------------------------------

## Ouvre l'éditeur sur la maison `n` : sa liste si elle en a une, sinon une liste vide de mots.
func ouvrir(n: int) -> void:
	maison = n
	var liste = Listes.liste_de_maison(n)
	existe = liste != null
	_confirmer_suppression = false
	bouton_supprimer.text = "Supprimer la liste"
	bouton_supprimer.visible = existe
	etiquette_message.text = ""
	if existe:
		type = liste["type"]
		champ_nom.text = liste["nom"]
		zone.text = liste["texte"]
		images = (liste["images"] as Dictionary).duplicate()
		langue_de = liste["langue_de"] if liste["langue_de"] != "" else "fr"
		langue_vers = liste["langue_vers"] if liste["langue_vers"] != "" else "en"
		dire_langue_de = FormatLangue.dire_langue_de(liste)
		exercice = PartieCartes.exercice_choisi(liste)
	else:
		type = "mots"
		champ_nom.text = ""
		zone.text = ""
		images = {}
		langue_de = "fr"
		langue_vers = "en"
		dire_langue_de = true
		exercice = PartieCartes.EXERCICE_QUESTIONS
	zone.scroll_vertical = 0
	zone.set_caret_line(0)
	zone.set_caret_column(0)
	defile_droite.scroll_vertical = 0
	titre.text = "Maison %d : %s" % [n, "modifier la liste" if existe else "créer la liste"]
	_afficher_type()
	selecteur.visible = false
	visible = true


## setNewListType() : le type change ce qu'on montre (le texte saisi est gardé). Un type grisé est
## refusé (faux).
func choisir_type(nouveau: String) -> bool:
	if nouveau == "revision":
		nouveau = PartieCartes.EXERCICE_QUESTIONS
	if not boutons_type.has(nouveau) or (boutons_type[nouveau] as Button).disabled:
		_afficher_type()
		return false
	if PartieCartes.EXERCICES.has(nouveau):
		type = "revision"
		exercice = nouveau
	else:
		type = nouveau
	_afficher_type()
	return true


func _afficher_type() -> void:
	rangee_langues.visible = type == "langue"
	case_dire_de.visible = type == "langue"
	case_dire_de.text = "Dire aussi le mot en %s" % (Reglages.LANGUES.get(langue_de, Reglages.LANGUES["fr"]) as Dictionary)["nom"]
	case_dire_de.set_pressed_no_signal(dire_langue_de)
	_selectionner(choix_de, langue_de)
	_selectionner(choix_vers, langue_vers)
	boite_revision.visible = type == "revision"
	etiquette_zone.text = FormatLangue.consigne(langue_de, langue_vers) if type == "langue" else ETIQUETTES[type]
	zone.placeholder_text = PLACEHOLDERS_CHOIX.get(exercice, PLACEHOLDERS[type]) if type == "revision" else PLACEHOLDERS[type]
	aide_propositions.visible = type == "revision" and exercice != PartieCartes.EXERCICE_QUESTIONS
	verifier()


## swapLangs() : échange les langues et les deux côtés de chaque ligne déjà saisie.
func echanger_langues() -> void:
	var avant := langue_de
	langue_de = langue_vers
	langue_vers = avant
	zone.text = FormatLangue.inverser(zone.text)
	_afficher_type()


# --- Clavier de l'iPad -------------------------------------------------------------------

## Hauteur du clavier à l'écran, en unités d'interface (0 : pas de clavier).
func hauteur_clavier() -> float:
	if hauteur_clavier_simulee >= 0.0:
		return hauteur_clavier_simulee
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	var pixels := DisplayServer.virtual_keyboard_get_height()
	if pixels <= 0:
		return 0.0
	# Pixels de la fenêtre → unités d'interface (étirement « canvas_items »).
	return pixels / maxf(get_viewport().get_final_transform().get_scale().y, 0.01)


func _process(_delta: float) -> void:
	if not visible:
		return
	# Le clavier couvre le bas de l'écran : on lui réserve sa hauteur, moins ce qui est déjà sous
	# la zone de texte (le bord de l'écran, 8, et la marge du cadre, 18).
	var reserve := maxf(0.0, hauteur_clavier() - 26.0)
	# Clavier ouvert sur la zone de texte : le type, le nom et la consigne sont cachés, pour que
	# la zone garde assez de lignes au-dessus du clavier.
	var compact := reserve > 0.0 and zone.has_focus()
	if not is_equal_approx(espace_clavier.custom_minimum_size.y, reserve) or haut_gauche.visible == compact:
		espace_clavier.custom_minimum_size.y = reserve
		haut_gauche.visible = not compact
		_ajuster_curseur = 2
	# Deux images plus tard (la mise en page a suivi), la ligne du curseur est ramenée en vue.
	if _ajuster_curseur > 0:
		_ajuster_curseur -= 1
		if _ajuster_curseur == 0 and zone.has_focus():
			zone.adjust_viewport_to_caret()


# --- Vérifier et enregistrer --------------------------------------------------------------

func liste_saisie() -> Dictionary:
	return {"nom": champ_nom.text, "type": type, "langue_de": langue_de if type == "langue" else "",
			"langue_vers": langue_vers if type == "langue" else "", "texte": zone.text, "images": images,
			"dire_langue_de": dire_langue_de or type != "langue",
			"exercice": exercice if type == "revision" else PartieCartes.EXERCICE_QUESTIONS}


## Recalcule les erreurs et l'aperçu ; « Enregistrer » n'est possible que sans erreur.
## Tant que la zone est vide, on n'affiche pas « Rien de détecté » (rien n'a encore été écrit).
func verifier() -> void:
	erreurs = Listes.verifier_liste(liste_saisie())
	var vide := TexteJS.trim(zone.text).is_empty()
	var visibles: Array = []
	for e: String in erreurs:
		if vide and (e in [FormatLangue.RIEN, FormatMots.AUCUN_MOT] or (e == "Il faut un nom pour la liste" and champ_nom.text.is_empty())):
			continue
		visibles.append(e)
	_afficher_erreurs(visibles)
	bouton_enregistrer.disabled = not erreurs.is_empty()
	_maj_types()
	_remplir_apercu()


func _afficher_erreurs(liste: Array) -> void:
	etiquette_erreurs.text = "\n".join(PackedStringArray(liste.map(func(e: String) -> String: return "• " + e)))
	etiquette_erreurs.visible = not liste.is_empty()


func enregistrer() -> bool:
	var resultat := Listes.enregistrer_liste(maison, liste_saisie())
	if not resultat.is_empty():
		erreurs = resultat
		_afficher_erreurs(resultat)
		return false
	_fermer_clavier()
	visible = false
	ferme.emit(true)
	return true


func annuler_edition() -> void:
	Listes.oublier_images_en_attente(maison)
	_fermer_clavier()
	visible = false
	ferme.emit(false)


func _fermer_clavier() -> void:
	if zone.has_focus():
		zone.release_focus()
	if champ_nom.has_focus():
		champ_nom.release_focus()


## Premier appui : demande confirmation ; second appui : supprime.
func supprimer() -> void:
	if not _confirmer_suppression:
		_confirmer_suppression = true
		bouton_supprimer.text = "Toucher encore pour supprimer définitivement"
		return
	Listes.supprimer_liste(maison)
	_fermer_clavier()
	visible = false
	ferme.emit(true)


func copier_consigne() -> void:
	DisplayServer.clipboard_set(FormatRevision.consigne_pour(exercice))
	etiquette_message.text = _sans_emoji(FormatRevision.CONSIGNE_COPIEE)


## Retire un emoji final d'un message de l'app web (« Consigne copiée ! … 📋 »).
static func _sans_emoji(texte: String) -> String:
	var mots := texte.split(" ")
	if mots.size() > 1 and mots[-1].unicode_at(0) > 0x2000:
		mots.remove_at(mots.size() - 1)
	return " ".join(mots)


# --- Aperçu ----------------------------------------------------------------------------

func _vider(boite: Control) -> void:
	for enfant in boite.get_children():
		boite.remove_child(enfant)
		enfant.queue_free()


func _remplir_apercu() -> void:
	_vider(apercu_lignes)
	match type:
		"revision":
			_apercu_revision()
		"mots":
			var mots: Array = FormatMots.analyser(zone.text)["items"].map(func(it: Dictionary) -> String: return it["mot"])
			apercu_entete.text = "Aperçu : %d mot%s" % [mots.size(), "s" if mots.size() > 1 else ""]
			_apercu_texte(" · ".join(PackedStringArray(mots.slice(0, APERCU_MAX))), mots.size())
		"langue":
			var items: Array = FormatLangue.analyser(zone.text, langue_de, langue_vers)["items"]
			apercu_entete.text = "Aperçu : %d mot%s" % [items.size(), "s" if items.size() > 1 else ""]
			var lignes: Array = items.slice(0, APERCU_MAX).map(func(it: Dictionary) -> String: return "%s  ›  %s" % [it["de"], it["vers"]])
			_apercu_texte("\n".join(PackedStringArray(lignes)), items.size())


func _apercu_texte(texte: String, nombre: int) -> void:
	if texte == "":
		return
	if nombre > APERCU_MAX:
		texte += " …"
	var etiquette := StyleParents.texte(texte, StyleParents.TAILLE - 4)
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apercu_lignes.add_child(etiquette)


## apercu() de js/revision.js : une ligne par bloc, avec « Image » sur chaque leçon.
func _apercu_revision() -> void:
	var a := FormatRevision.apercu(FormatRevision.analyser(zone.text)["items"])
	apercu_entete.text = "Aperçu : " + a["entete"]
	for ligne: Dictionary in a["lignes"]:
		# Une ligne par bloc : pictogramme et texte ; dessous, pour une leçon, sa vignette et
		# le bouton « Image » (la colonne est étroite : tout sur une ligne écraserait le texte).
		var bloc := VBoxContainer.new()
		bloc.add_theme_constant_override("separation", 4)
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 8)
		var icone := "question"
		if ligne["lecon"]:
			icone = "livre" if ligne["icone"] == "📖" else "image"
		var picto := Icones.image(icone, 28)
		picto.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rangee.add_child(picto)
		var titre_bloc: String = ligne["titre"] + " · " if ligne["titre"] != "" and ligne["texte"] != "" else ligne["titre"]
		var texte := StyleParents.texte(titre_bloc + ligne["texte"], StyleParents.TAILLE - 4)
		texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rangee.add_child(texte)
		bloc.add_child(rangee)
		if ligne["lecon"]:
			var dessous := HBoxContainer.new()
			dessous.add_theme_constant_override("separation", 10)
			dessous.alignment = BoxContainer.ALIGNMENT_END
			var image = ligne["image"]
			if TexteJS.vrai(image) and images.has(int(image)):
				var vignette := TextureRect.new()
				vignette.texture = Listes.charger_image(images[int(image)])
				vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				vignette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				vignette.custom_minimum_size = Vector2(90, 60)
				dessous.add_child(vignette)
			var b := StyleParents.bouton("Changer l'image" if TexteJS.vrai(image) else "Image", StyleParents.TAILLE - 4)
			Icones.poser(b, "appareil_photo", 28)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(choisir_image.bind(ligne["bloc"]))
			dessous.add_child(b)
			bloc.add_child(dessous)
		apercu_lignes.add_child(bloc)
		apercu_lignes.add_child(HSeparator.new())


# --- Choisir une image -----------------------------------------------------------------

## choisirImage() : `bloc` reçoit l'image (-1 : un nouveau bloc image à la fin).
## Avec le plugin iOS : la photothèque de l'iPad. Sinon : le dossier « images_a_importer ».
func choisir_image(bloc: int) -> void:
	_bloc_image = bloc
	_fermer_clavier()
	if photos != null:
		if photos.call("ouvrir"):
			etiquette_message.text = "Choisis une photo…"
			return
		# La photothèque n'a pas pu s'ouvrir : on retombe sur le dossier.
	selecteur.visible = true
	_remplir_selecteur()


func _photo_de_la_phototheque(chemin: String) -> void:
	etiquette_message.text = ""
	image_choisie(chemin)
	# Le JPEG temporaire du plugin a été copié (réduit) avec la liste : on l'efface.
	DirAccess.remove_absolute(chemin)


func _phototheque_fermee() -> void:
	etiquette_message.text = ""


func _phototheque_en_echec(message: String) -> void:
	etiquette_message.text = ""
	_afficher_erreurs([message])


func _creer_selecteur() -> void:
	selecteur = PanelContainer.new()
	selecteur.name = "SelecteurImage"
	selecteur.add_theme_stylebox_override("panel", StyleParents.style_cadre())
	selecteur.visible = false
	add_child(selecteur)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 10)
	selecteur.add_child(boite)
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 16)
	var titre_selecteur := StyleParents.texte("Choisir une image", 30)
	titre_selecteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre_selecteur)
	var actualiser := StyleParents.gros_bouton("Actualiser", "actualiser")
	actualiser.pressed.connect(_remplir_selecteur)
	haut.add_child(actualiser)
	var fermer := StyleParents.gros_bouton("Annuler", "croix")
	fermer.pressed.connect(func() -> void: selecteur.visible = false)
	haut.add_child(fermer)
	boite.add_child(haut)
	boite.add_child(StyleParents.texte("Pour ajouter une photo : dans l'app Fichiers de l'iPad, ouvrir « Sur l'iPad », puis « Palais mental », puis « images_a_importer », et y déposer la photo (JPEG ou PNG). Revenir ici et toucher « Actualiser ».", StyleParents.TAILLE - 2))
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	StyleParents.defilement(defile)
	boite.add_child(defile)
	grille_images = GridContainer.new()
	grille_images.columns = 5
	grille_images.add_theme_constant_override("h_separation", 12)
	grille_images.add_theme_constant_override("v_separation", 12)
	defile.add_child(grille_images)


func _remplir_selecteur() -> void:
	_vider(grille_images)
	var chemins := Listes.images_a_importer()
	if chemins.is_empty():
		grille_images.add_child(StyleParents.texte_court("Aucune image dans « images_a_importer » pour l'instant."))
		return
	for chemin in chemins:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(TAILLE_VIGNETTE, TAILLE_VIGNETTE)
		b.tooltip_text = chemin.get_file()
		var image := StockageListes.lire_image(chemin)
		if image != null:
			var k := float(TAILLE_VIGNETTE) / maxi(image.get_width(), image.get_height())
			image.resize(maxi(1, int(image.get_width() * k)), maxi(1, int(image.get_height() * k)), Image.INTERPOLATE_BILINEAR)
			b.icon = ImageTexture.create_from_image(image)
			b.expand_icon = true
		else:
			b.text = chemin.get_file()
		b.pressed.connect(image_choisie.bind(chemin))
		grille_images.add_child(b)


## imageChoisie() : l'image est réduite et rangée, son marqueur [📷 n] va dans le texte.
func image_choisie(source: String) -> bool:
	var chemin := Listes.importer_image(maison, source)
	selecteur.visible = false
	if chemin == "":
		etiquette_message.text = ""
		_afficher_erreurs(["Cette image ne peut pas être lue"])
		return false
	var n := FormatRevision.prochain_numero_image(images)
	images[n] = chemin
	zone.text = FormatRevision.inserer_image(zone.text, _bloc_image, n)
	verifier()
	etiquette_message.text = "Image ajoutée"
	return true
