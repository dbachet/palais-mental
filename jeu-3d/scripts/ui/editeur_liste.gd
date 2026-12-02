class_name EditeurListe
extends PanelContainer
## Créer ou modifier la liste d'une maison, dans l'espace parents. C'est l'écran « Nouvelle
## liste » / « Modifier la liste » de l'app web (index.html, js/app.js : setNewListType(),
## fillLangSelects(), swapLangs(), readLangInput(), checkCards() ; js/revision.js : initEditeur(),
## lireSaisie(), apercu(), choisirImage(), imageChoisie(), copierConsigne()) :
## - le type : ✏️ Mots, 🌍 Langue (langue montrée ⇄ langue à écrire), 📖 Révision ;
## - le nom, puis une grande zone de texte (clavier de l'iPad ; on peut y coller un texte) ;
## - révision : l'aperçu des blocs, un bouton « 📷 Image » par leçon, « 🖼️ Ajouter un bloc image »
##   et « 📋 Copier la consigne pour IA » ;
## - les erreurs, avec les messages de l'app web ; « Enregistrer » reste grisé tant qu'il y en a ;
## - « Supprimer la liste », avec une confirmation.
## Images : Godot 4.7 n'a pas de sélecteur de fichiers natif sur iOS (FEATURE_NATIVE_DIALOG_FILE
## n'est pas géré par DisplayServerAppleEmbedded). Les parents déposent les images dans le dossier
## « images_a_importer » de l'app (app Fichiers > Sur l'iPad > Palais mental), et l'éditeur les montre
## en vignettes pour en choisir une.

signal ferme(enregistre: bool)

const PLACEHOLDERS := {
	"mots": "alors\naprès\nassez\naujourd'hui\navant",
	"langue": "cat = le chat\ndog = le chien",
	"revision": "# Le cycle de l'eau\nL'eau s'évapore, forme des nuages, puis retombe en pluie.\n\nCapitale de l'Italie ? = Rome\nCombien de côtés a un hexagone ? = 6",
}
const ETIQUETTES := {
	"mots": "Mots (un par ligne ou séparés par des virgules)",
	"revision": "Questions et leçons, séparées par une ligne vide",
}
const TYPES := [["mots", "✏️ Mots"], ["langue", "🌍 Langue"], ["revision", "📖 Révision"]]
const TAILLE_VIGNETTE := 150

var maison := 1
var type := "mots"
var langue_de := "fr"
var langue_vers := "en"
## Images de la liste en cours d'édition : { n: chemin } (enAttente de js/revision.js).
var images := {}
var existe := false
## Dernières erreurs calculées (vide : on peut enregistrer).
var erreurs: Array = []

var titre: Label
var boutons_type := {}
var champ_nom: LineEdit
var rangee_langues: HBoxContainer
var choix_de: OptionButton
var choix_vers: OptionButton
var etiquette_zone: Label
var zone: TextEdit
var boite_revision: VBoxContainer
var apercu_entete: Label
var apercu_lignes: VBoxContainer
var etiquette_erreurs: Label
var etiquette_message: Label
var bouton_enregistrer: Button
var bouton_supprimer: Button
var selecteur: PanelContainer
var grille_images: GridContainer
var _bloc_image := -1
var _confirmer_suppression := false


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleParents.style_cadre())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 24
	offset_right = -24
	offset_top = 16
	offset_bottom = -16
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defile)
	var boite := VBoxContainer.new()
	boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boite.add_theme_constant_override("separation", 10)
	defile.add_child(boite)

	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 10)
	titre = StyleParents.texte("", 30)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre)
	var annuler := StyleParents.bouton("Annuler")
	annuler.pressed.connect(annuler_edition)
	haut.add_child(annuler)
	bouton_enregistrer = StyleParents.bouton("✅ Enregistrer")
	bouton_enregistrer.name = "Enregistrer"
	bouton_enregistrer.pressed.connect(enregistrer)
	haut.add_child(bouton_enregistrer)
	boite.add_child(haut)

	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	for t: Array in TYPES:
		var b := StyleParents.bouton(t[1])
		b.toggle_mode = true
		b.pressed.connect(choisir_type.bind(t[0]))
		boutons_type[t[0]] = b
		rangee.add_child(b)
	champ_nom = StyleParents.champ("Nom de la liste")
	champ_nom.text_changed.connect(func(_t: String) -> void: verifier())
	rangee.add_child(champ_nom)
	boite.add_child(rangee)

	rangee_langues = HBoxContainer.new()
	rangee_langues.add_theme_constant_override("separation", 10)
	rangee_langues.add_child(StyleParents.texte_court("Langue montrée"))
	choix_de = _choix_langue()
	rangee_langues.add_child(choix_de)
	var echanger := StyleParents.bouton("⇄")
	echanger.pressed.connect(echanger_langues)
	rangee_langues.add_child(echanger)
	rangee_langues.add_child(StyleParents.texte_court("langue à écrire"))
	choix_vers = _choix_langue()
	rangee_langues.add_child(choix_vers)
	boite.add_child(rangee_langues)

	etiquette_zone = StyleParents.texte("")
	boite.add_child(etiquette_zone)
	zone = StyleParents.zone_texte("")
	zone.custom_minimum_size.y = 260
	zone.text_changed.connect(verifier)
	boite.add_child(zone)
	etiquette_erreurs = StyleParents.texte("", StyleParents.TAILLE - 2, StyleParents.COULEUR_ERREUR)
	boite.add_child(etiquette_erreurs)
	etiquette_message = StyleParents.texte("", StyleParents.TAILLE - 2, StyleParents.COULEUR_SUCCES)
	boite.add_child(etiquette_message)

	boite_revision = VBoxContainer.new()
	boite_revision.add_theme_constant_override("separation", 8)
	apercu_entete = StyleParents.texte("")
	boite_revision.add_child(apercu_entete)
	apercu_lignes = VBoxContainer.new()
	apercu_lignes.add_theme_constant_override("separation", 6)
	boite_revision.add_child(apercu_lignes)
	var bloc_image := StyleParents.bouton("🖼️ Ajouter un bloc image")
	bloc_image.pressed.connect(choisir_image.bind(-1))
	boite_revision.add_child(bloc_image)
	var consigne := StyleParents.bouton("📋 Copier la consigne pour IA")
	consigne.pressed.connect(copier_consigne)
	boite_revision.add_child(consigne)
	boite.add_child(boite_revision)

	bouton_supprimer = StyleParents.bouton("🗑️ Supprimer la liste")
	bouton_supprimer.pressed.connect(supprimer)
	boite.add_child(bouton_supprimer)
	_creer_selecteur()


func _choix_langue() -> OptionButton:
	var choix := OptionButton.new()
	choix.focus_mode = Control.FOCUS_NONE
	choix.add_theme_font_size_override("font_size", StyleParents.TAILLE)
	choix.get_popup().add_theme_font_size_override("font_size", StyleParents.TAILLE)
	for code: String in Reglages.LANGUES:
		var l: Dictionary = Reglages.LANGUES[code]
		choix.add_item("%s %s" % [l["drapeau"], (l["nom"] as String).capitalize()])
		choix.set_item_metadata(choix.item_count - 1, code)
	choix.item_selected.connect(func(_i: int) -> void:
		langue_de = choix_de.get_selected_metadata()
		langue_vers = choix_vers.get_selected_metadata()
		_afficher_type())
	return choix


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
	bouton_supprimer.text = "🗑️ Supprimer la liste"
	bouton_supprimer.visible = existe
	etiquette_message.text = ""
	if existe:
		type = liste["type"]
		champ_nom.text = liste["nom"]
		zone.text = liste["texte"]
		images = (liste["images"] as Dictionary).duplicate()
		langue_de = liste["langue_de"] if liste["langue_de"] != "" else "fr"
		langue_vers = liste["langue_vers"] if liste["langue_vers"] != "" else "en"
	else:
		type = "mots"
		champ_nom.text = ""
		zone.text = ""
		images = {}
		langue_de = "fr"
		langue_vers = "en"
	titre.text = "Maison %d : %s" % [n, "modifier la liste" if existe else "créer la liste"]
	_afficher_type()
	selecteur.visible = false
	visible = true


## setNewListType() : le type change ce qu'on montre (le texte saisi est gardé).
func choisir_type(nouveau: String) -> void:
	type = nouveau
	_afficher_type()


func _afficher_type() -> void:
	for t in boutons_type:
		boutons_type[t].button_pressed = t == type
	rangee_langues.visible = type == "langue"
	_selectionner(choix_de, langue_de)
	_selectionner(choix_vers, langue_vers)
	boite_revision.visible = type == "revision"
	etiquette_zone.text = FormatLangue.consigne(langue_de, langue_vers) if type == "langue" else ETIQUETTES[type]
	zone.placeholder_text = PLACEHOLDERS[type]
	verifier()


## swapLangs() : échange les langues et les deux côtés de chaque ligne déjà saisie.
func echanger_langues() -> void:
	var avant := langue_de
	langue_de = langue_vers
	langue_vers = avant
	zone.text = FormatLangue.inverser(zone.text)
	_afficher_type()


# --- Vérifier et enregistrer --------------------------------------------------------------

func liste_saisie() -> Dictionary:
	return {"nom": champ_nom.text, "type": type, "langue_de": langue_de if type == "langue" else "",
			"langue_vers": langue_vers if type == "langue" else "", "texte": zone.text, "images": images}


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
	etiquette_erreurs.text = "\n".join(PackedStringArray(visibles.map(func(e: String) -> String: return "⚠️ " + e)))
	bouton_enregistrer.disabled = not erreurs.is_empty()
	if type == "revision":
		_remplir_apercu()


func enregistrer() -> bool:
	var resultat := Listes.enregistrer_liste(maison, liste_saisie())
	if not resultat.is_empty():
		erreurs = resultat
		etiquette_erreurs.text = "\n".join(PackedStringArray(resultat.map(func(e: String) -> String: return "⚠️ " + e)))
		return false
	visible = false
	ferme.emit(true)
	return true


func annuler_edition() -> void:
	Listes.oublier_images_en_attente(maison)
	visible = false
	ferme.emit(false)


## Premier appui : demande confirmation ; second appui : supprime.
func supprimer() -> void:
	if not _confirmer_suppression:
		_confirmer_suppression = true
		bouton_supprimer.text = "Toucher encore pour supprimer définitivement cette liste"
		return
	Listes.supprimer_liste(maison)
	visible = false
	ferme.emit(true)


func copier_consigne() -> void:
	DisplayServer.clipboard_set(FormatRevision.CONSIGNE)
	etiquette_message.text = FormatRevision.CONSIGNE_COPIEE


# --- Aperçu des blocs ----------------------------------------------------------------

func _remplir_apercu() -> void:
	for enfant in apercu_lignes.get_children():
		apercu_lignes.remove_child(enfant)
		enfant.queue_free()
	var a := FormatRevision.apercu(FormatRevision.analyser(zone.text)["items"])
	apercu_entete.text = a["entete"]
	for ligne: Dictionary in a["lignes"]:
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 10)
		var texte := StyleParents.texte("%s  %s%s" % [ligne["icone"], ligne["titre"] + " · " if ligne["titre"] != "" and ligne["texte"] != "" else ligne["titre"], ligne["texte"]], StyleParents.TAILLE - 2)
		texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rangee.add_child(texte)
		var image = ligne["image"]
		if TexteJS.vrai(image) and images.has(int(image)):
			var vignette := TextureRect.new()
			vignette.texture = Listes.charger_image(images[int(image)])
			vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			vignette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			vignette.custom_minimum_size = Vector2(90, 60)
			rangee.add_child(vignette)
		if ligne["lecon"]:
			var b := StyleParents.bouton("📷 %s" % ("Changer" if TexteJS.vrai(image) else "Image"), StyleParents.TAILLE - 4)
			b.pressed.connect(choisir_image.bind(ligne["bloc"]))
			rangee.add_child(b)
		apercu_lignes.add_child(rangee)


# --- Choisir une image -----------------------------------------------------------------

func _creer_selecteur() -> void:
	selecteur = PanelContainer.new()
	selecteur.name = "SelecteurImage"
	selecteur.add_theme_stylebox_override("panel", StyleParents.style_cadre())
	selecteur.visible = false
	add_child(selecteur)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 10)
	selecteur.add_child(boite)
	boite.add_child(StyleParents.texte("Choisir une image", 30))
	boite.add_child(StyleParents.texte("Pour ajouter une photo : dans l'app Fichiers de l'iPad, ouvrir « Sur l'iPad », puis « Palais mental », puis « images_a_importer », et y déposer la photo (JPEG ou PNG). Revenir ici et toucher « Actualiser ».", StyleParents.TAILLE - 2))
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 10)
	var actualiser := StyleParents.bouton("🔄 Actualiser")
	actualiser.pressed.connect(_remplir_selecteur)
	rangee.add_child(actualiser)
	var fermer := StyleParents.bouton("Annuler")
	fermer.pressed.connect(func() -> void: selecteur.visible = false)
	rangee.add_child(fermer)
	boite.add_child(rangee)
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	boite.add_child(defile)
	grille_images = GridContainer.new()
	grille_images.columns = 5
	grille_images.add_theme_constant_override("h_separation", 12)
	grille_images.add_theme_constant_override("v_separation", 12)
	defile.add_child(grille_images)


## choisirImage() : `bloc` reçoit l'image (-1 : un nouveau bloc image à la fin).
func choisir_image(bloc: int) -> void:
	_bloc_image = bloc
	selecteur.visible = true
	_remplir_selecteur()


func _remplir_selecteur() -> void:
	for enfant in grille_images.get_children():
		grille_images.remove_child(enfant)
		enfant.queue_free()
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
		etiquette_erreurs.text = "⚠️ Cette image ne peut pas être lue"
		return false
	var n := FormatRevision.prochain_numero_image(images)
	images[n] = chemin
	zone.text = FormatRevision.inserer_image(zone.text, _bloc_image, n)
	verifier()
	etiquette_message.text = "Image ajoutée 📷"
	return true
