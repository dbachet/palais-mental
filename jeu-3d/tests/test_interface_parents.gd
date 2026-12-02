extends "res://tests/cas_de_test.gd"
## Étape 3b (retours de Damien sur l'iPad) : pas d'emoji dans les boutons, éditeur de liste en
## plein écran à deux colonnes, défilement au doigt dans la zone de texte, place laissée au
## clavier, photothèque iOS (plugin « SelecteurPhotos ») ou repli sur le dossier d'import.


## Un faux plugin « SelecteurPhotos » : mêmes signaux et même méthode que le vrai.
class FauxSelecteur:
	extends Object
	signal photo_choisie(chemin: String)
	signal annule
	signal echec(message: String)
	var ouvertures := 0

	func ouvrir() -> bool:
		ouvertures += 1
		return true


func _ouvrir_editeur(principal: Node, n: int) -> EditeurListe:
	var espace: EspaceParents = principal.get_node("EspaceParents")
	espace.ouvrir()
	espace.afficher_panneau()
	espace.modifier_maison(n)
	await get_tree().process_frame
	await get_tree().process_frame
	return espace.editeur


## Un caractère « emoji » ou symbole que la police par défaut n'a pas (flèches, pictogrammes…).
static func _a_un_symbole(texte: String) -> bool:
	for i in texte.length():
		if texte.unicode_at(i) >= 0x2190:
			return true
	return false


func test_icones() -> void:
	for nom in Icones.DESSINEES + Icones.KENNEY.keys():
		var t := Icones.texture(nom)
		verifier(t != null and t.get_width() == 96 and t.get_height() == 96, "icône %s : 96 × 96" % nom)
		if t != null:
			var image := t.get_image()
			var pleins := 0
			for y in range(0, 96, 4):
				for x in range(0, 96, 4):
					if image.get_pixel(x, y).a > 0.5:
						pleins += 1
			verifier(pleins > 40 and pleins < 500, "icône %s : dessinée (%d points pleins sur 576)" % [nom, pleins])
	verifier(Icones.texture("livre") == Icones.texture("livre"), "icônes gardées en cache")


func test_pas_d_emoji_dans_les_boutons() -> void:
	var principal: Node = await charger_principal()
	var espace: EspaceParents = principal.get_node("EspaceParents")
	verifier(espace.bouton_secret.text == "" and espace.bouton_secret.icon != null, "bouton des parents : le rouage Kenney, sans texte")
	var editeur := await _ouvrir_editeur(principal, 1) # « Les volcans » : révision, avec une image
	editeur.selecteur.visible = true
	var boutons := espace.find_children("*", "Button", true, false)
	verifier(boutons.size() > 20, "boutons trouvés (%d)" % boutons.size())
	for b: Button in boutons:
		verifier(not _a_un_symbole(b.text), "bouton sans emoji : « %s »" % b.text)
		if b is OptionButton:
			for i in (b as OptionButton).item_count:
				verifier(not _a_un_symbole((b as OptionButton).get_item_text(i)), "choix sans emoji : « %s »" % (b as OptionButton).get_item_text(i))
	editeur.selecteur.visible = false
	for nom in ["Enregistrer", "Annuler"]:
		var b: Button = editeur.find_child(nom, true, false)
		verifier(b != null and b.icon != null and b.size.y >= 72, "« %s » : gros bouton avec icône" % nom)
	editeur.annuler_edition()
	espace.fermer()


func test_mise_en_page_de_l_editeur() -> void:
	var principal: Node = await charger_principal()
	var editeur := await _ouvrir_editeur(principal, 1)
	var ecran := editeur.get_viewport_rect().size
	verifier(editeur.find_children("*", "ScrollContainer", true, false).all(func(s: ScrollContainer) -> bool: return not s.is_ancestor_of(editeur.zone)),
			"la zone de texte n'est dans aucune zone qui défile (la fenêtre ne défile pas)")
	var cadre := editeur.get_global_rect()
	verifier(cadre.size.x >= ecran.x - 20 and cadre.size.y >= ecran.y - 20, "éditeur plein écran (%s pour %s)" % [cadre.size, ecran])
	var zone := editeur.zone.get_global_rect()
	var droite := editeur.colonne_droite.get_global_rect()
	verifier(zone.size.y >= ecran.y * 0.55, "grande zone de texte : %d de haut" % zone.size.y)
	verifier(zone.end.y <= cadre.end.y, "la zone de texte tient dans l'écran")
	verifier(droite.position.x - zone.end.x >= 24, "colonnes séparées d'au moins 24 px (%d)" % (droite.position.x - zone.end.x))
	verifier(droite.size.x >= (zone.size.x + droite.size.x) * 0.35 and droite.size.x <= (zone.size.x + droite.size.x) * 0.45,
			"colonne de droite ≈ 40 %% (%d / %d)" % [droite.size.x, zone.size.x + droite.size.x])
	verifier(editeur.zone.get_v_scroll_bar().size.x >= 28 and editeur.defile_droite.get_v_scroll_bar().get_combined_minimum_size().x >= 28,
			"barres de défilement larges (%d et %d)" % [editeur.zone.get_v_scroll_bar().size.x, editeur.defile_droite.get_v_scroll_bar().get_combined_minimum_size().x])
	verifier(editeur.apercu_lignes.get_child_count() > 0 and editeur.defile_droite.is_ancestor_of(editeur.apercu_lignes),
			"l'aperçu est dans la colonne de droite, qui défile")
	# Mots : l'aperçu montre les mots reconnus.
	editeur.choisir_type("mots")
	editeur.zone.text = "beaucoup, toujours\nparfois"
	editeur.verifier()
	verifier(editeur.apercu_entete.text == "Aperçu : 3 mots", "aperçu des mots : %s" % editeur.apercu_entete.text)
	editeur.annuler_edition()
	principal.get_node("EspaceParents").fermer()


func test_clavier_de_l_ipad() -> void:
	var principal: Node = await charger_principal()
	var editeur := await _ouvrir_editeur(principal, 1)
	var hauteur_avant := editeur.zone.size.y
	editeur.zone.grab_focus()
	editeur.zone.set_caret_line(editeur.zone.get_line_count() - 1)
	editeur.hauteur_clavier_simulee = 400.0
	for i in 4:
		await get_tree().process_frame
	var ecran := editeur.get_viewport_rect().size
	var zone := editeur.zone.get_global_rect()
	verifier(zone.end.y <= ecran.y - 400 + 1, "la zone de texte s'arrête au-dessus du clavier (%d ≤ %d)" % [zone.end.y, ecran.y - 400])
	verifier(not editeur.haut_gauche.visible and zone.size.y >= 240, "clavier ouvert : type et nom cachés, la zone garde %d de haut" % zone.size.y)
	var curseur := editeur.zone.get_caret_draw_pos()
	verifier(curseur.y > 0.0 and curseur.y <= editeur.zone.size.y, "le curseur reste visible (y = %d dans une zone de %d)" % [curseur.y, editeur.zone.size.y])
	editeur.hauteur_clavier_simulee = -1.0
	for i in 4:
		await get_tree().process_frame
	verifier(editeur.haut_gauche.visible and is_equal_approx(editeur.zone.size.y, hauteur_avant), "clavier fermé : tout revient")
	editeur.annuler_edition()
	principal.get_node("EspaceParents").fermer()


## Un événement de souris imité depuis l'écran tactile, comme sur l'iPad.
func _souris(editeur: EditeurListe, position_zone: Vector2, appuye: Variant, relatif := Vector2.ZERO) -> void:
	var global := editeur.zone.get_global_transform() * position_zone
	var e: InputEventMouse
	if appuye == null:
		var m := InputEventMouseMotion.new()
		m.relative = relatif
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		e = m
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = appuye
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if appuye else 0
		e = b
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.position = global
	e.global_position = global
	get_viewport().push_input(e, true)


func test_defilement_au_doigt() -> void:
	var principal: Node = await charger_principal()
	var editeur := await _ouvrir_editeur(principal, 1)
	var zone := editeur.zone
	zone.release_focus()
	zone.scroll_vertical = 0
	var depart := Vector2(zone.size.x * 0.4, zone.size.y * 0.8)
	# Glisser vers le haut de 300 : le texte défile, rien n'est sélectionné.
	_souris(editeur, depart, true)
	var p := depart
	for i in 10:
		p += Vector2(0, -30)
		_souris(editeur, p, null, Vector2(0, -30))
	_souris(editeur, p, false)
	verifier(zone.scroll_vertical > 5.0, "le doigt fait défiler le texte (%.1f lignes)" % zone.scroll_vertical)
	verifier(not zone.has_selection(), "glisser ne sélectionne pas")
	verifier(not zone.has_focus(), "glisser n'ouvre pas le clavier")
	# Toucher sans glisser : curseur placé et clavier demandé (le focus), au lâcher.
	var avant := zone.scroll_vertical
	zone.elan = 0.0
	_souris(editeur, Vector2(40, 30), true)
	_souris(editeur, Vector2(40, 30), false)
	await get_tree().process_frame
	await get_tree().process_frame
	verifier(zone.has_focus(), "un toucher donne le focus à la zone (le clavier s'ouvre sur l'iPad)")
	verifier(zone.get_caret_line() == zone.get_line_column_at_pos(Vector2i(40, 30)).y, "curseur sous le doigt (ligne %d)" % zone.get_caret_line())
	verifier(absf(zone.scroll_vertical - avant) < 0.01 and not zone.has_selection(), "le toucher ne fait ni défiler ni sélectionner")
	editeur.annuler_edition()
	principal.get_node("EspaceParents").fermer()


func test_phototheque_ou_dossier() -> void:
	var principal: Node = await charger_principal()
	var editeur := await _ouvrir_editeur(principal, 5)
	verifier(editeur.photos == null, "pas de plugin iOS ici : repli sur le dossier « images_a_importer »")
	editeur.choisir_type("revision")
	editeur.champ_nom.text = "Essai"
	editeur.zone.text = "# Titre\nUne leçon."
	editeur.choisir_image(0)
	verifier(editeur.selecteur.visible, "sans plugin : le sélecteur du dossier s'ouvre")
	editeur.selecteur.visible = false
	# Avec le plugin (ici un faux) : la photothèque, puis le JPEG rendu par le plugin.
	var faux := FauxSelecteur.new()
	editeur.brancher_photos(faux)
	editeur.choisir_image(0)
	verifier(faux.ouvertures == 1 and not editeur.selecteur.visible, "avec le plugin : la photothèque s'ouvre, pas le dossier")
	var chemin := OS.get_user_data_dir().path_join("photo_test_%d.jpg" % Time.get_ticks_usec())
	var image := Image.create(320, 200, false, Image.FORMAT_RGB8)
	image.fill(Color(0.3, 0.6, 0.9))
	image.save_jpg(chemin, 0.85)
	faux.photo_choisie.emit(chemin)
	verifier(editeur.zone.text == "# Titre\nUne leçon.\n[📷 1]" and editeur.images.has(1), "photo ajoutée à la leçon : %s" % editeur.zone.text.c_escape())
	verifier(not FileAccess.file_exists(chemin), "le JPEG temporaire du plugin est effacé")
	faux.echec.emit("Cette photo ne peut pas être lue.")
	verifier(editeur.etiquette_erreurs.text.contains("Cette photo ne peut pas être lue."), "échec du plugin : message affiché")
	faux.annule.emit()
	verifier(editeur.etiquette_message.text == "", "annulé : rien")
	editeur.brancher_photos(null)
	faux.free()
	editeur.annuler_edition()
	principal.get_node("EspaceParents").fermer()


func test_repli_emoji_de_la_police() -> void:
	Polices.installer_repli_emoji()
	var replis := ThemeDB.fallback_font.fallbacks.filter(func(f: Font) -> bool: return f is SystemFont)
	if Polices.familles.is_empty():
		verifier(replis.is_empty(), "aucune police d'emoji sur cette machine : pas de repli ajouté")
	else:
		verifier(replis.size() == 1 and Array((replis[0] as SystemFont).font_names) == Array(Polices.familles),
				"repli SystemFont ajouté une seule fois : %s" % [Polices.familles])
