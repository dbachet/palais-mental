class_name EspaceParents
extends CanvasLayer
## Espace parents (étape 3) :
##   1. un petit bouton discret en bas à droite (⚙), qu'il faut garder appuyé 2 s ;
##   2. un calcul à résoudre (par exemple 7 × 8, nombres tirés au hasard), au pavé numérique
##      à l'écran : c'est le parent qui tape (comme la barrière de l'app web) ;
##   3. le panneau : les 5 maisons, avec leur liste (nom, type, nombre d'éléments, date), et pour
##      chacune « Créer la liste » ou « Modifier la liste » (EditeurListe) ; en bas, les réglages :
##      volume des sons (curseur) et bruits de pas (oui / non), gardés dans la Sauvegarde.
## Le jeu est en pause tant que l'espace est ouvert ; l'espace, lui, tourne toujours.
## Pas d'emoji dans les boutons (iOS ne les affiche pas de façon sûre) : icônes de Icones.

signal ouvert_change(ouvert: bool)

const APPUI_LONG := 2.0

var bouton_secret: Button
var calcul: Control
var panneau: Control
var editeur: EditeurListe
## Réglages : le volume des sons (0 à 1) et les bruits de pas.
var curseur_volume: HSlider
var bouton_pas_oui: Button
var bouton_pas_non: Button
## Le calcul demandé : x × y.
var question := Vector2i(7, 8)
## Ce que le parent a tapé.
var saisie := ""

var _alea := RandomNumberGenerator.new()
var _temps_appui := -1.0
var _fond: ColorRect
var _etiquette_question: Label
var _etiquette_saisie: Label
var _etiquette_message: Label
var _contenu_etat: VBoxContainer
var _etiquette_volume: Label
var _volume_a_enregistrer := false
var _pause_avant := false


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_alea.randomize()
	Polices.installer_repli_emoji()
	_creer_bouton_secret()
	_fond = ColorRect.new()
	_fond.name = "Fond"
	# Ouvert par-dessus Décorer ou l'atelier : leurs listes ne suivent plus le doigt.
	_fond.add_to_group(DefilementTactile.GROUPE_PAR_DESSUS)
	_fond.color = Color(0.3, 0.22, 0.3, 0.55)
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.visible = false
	add_child(_fond)
	_creer_calcul()
	_creer_panneau()
	editeur = EditeurListe.new()
	editeur.name = "Editeur"
	editeur.visible = false
	add_child(editeur)
	editeur.ferme.connect(_editeur_ferme)
	Listes.listes_pretes.connect(_remplir_etat)


func est_ouvert() -> bool:
	return _fond.visible


# --- Appui long sur le bouton discret ------------------------------------------------

func _creer_bouton_secret() -> void:
	bouton_secret = Button.new()
	bouton_secret.name = "BoutonParents"
	bouton_secret.focus_mode = Control.FOCUS_NONE
	# Le rouage de Kenney (l'emoji ⚙ n'apparaissait pas sur l'iPad : un rond blanc vide).
	bouton_secret.icon = Icones.texture("rouage")
	bouton_secret.expand_icon = true
	bouton_secret.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		bouton_secret.add_theme_color_override(etat, StyleParents.COULEUR_TEXTE)
	bouton_secret.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bouton_secret.offset_left = -76
	bouton_secret.offset_top = -76
	bouton_secret.offset_right = -12
	bouton_secret.offset_bottom = -12
	bouton_secret.modulate = Color(1, 1, 1, 0.35)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.25)
	style.set_corner_radius_all(32)
	style.set_content_margin_all(10)
	for etat in ["normal", "hover", "pressed", "focus"]:
		bouton_secret.add_theme_stylebox_override(etat, style)
	bouton_secret.add_theme_color_override("font_color", StyleParents.COULEUR_TEXTE)
	bouton_secret.button_down.connect(func() -> void: _temps_appui = 0.0)
	bouton_secret.button_up.connect(func() -> void:
		_temps_appui = -1.0
		bouton_secret.modulate.a = 0.35)
	add_child(bouton_secret)


func _process(delta: float) -> void:
	if _temps_appui < 0.0:
		return
	_temps_appui += delta
	bouton_secret.modulate.a = lerpf(0.35, 1.0, clampf(_temps_appui / APPUI_LONG, 0.0, 1.0))
	if _temps_appui >= APPUI_LONG:
		_temps_appui = -1.0
		bouton_secret.modulate.a = 0.35
		ouvrir()


# --- Ouvrir et fermer ------------------------------------------------------------------

## Ouvre l'espace sur le calcul (le jeu se met en pause).
func ouvrir() -> void:
	if est_ouvert():
		return
	_pause_avant = get_tree().paused
	get_tree().paused = true
	_fond.visible = true
	bouton_secret.visible = false
	nouvelle_question()
	calcul.visible = true
	panneau.visible = false
	editeur.visible = false
	ouvert_change.emit(true)


func fermer() -> void:
	if not est_ouvert():
		return
	_enregistrer_volume()
	_fond.visible = false
	calcul.visible = false
	panneau.visible = false
	editeur.visible = false
	bouton_secret.visible = true
	get_tree().paused = _pause_avant
	ouvert_change.emit(false)


func nouvelle_question() -> void:
	question = Vector2i(_alea.randi_range(3, 9), _alea.randi_range(3, 9))
	saisie = ""
	_etiquette_question.text = "Combien font %d × %d ?" % [question.x, question.y]
	_afficher_saisie()


## Le pavé numérique : un chiffre de plus (3 au plus).
func taper(chiffre: String) -> void:
	if saisie.length() < 3:
		saisie += chiffre
	_afficher_saisie()


func effacer() -> void:
	saisie = saisie.left(-1)
	_afficher_saisie()


## Vérifie la réponse : juste, le panneau s'ouvre ; fausse, une autre question.
func valider() -> bool:
	if saisie.is_valid_int() and saisie.to_int() == question.x * question.y:
		afficher_panneau()
		return true
	nouvelle_question()
	_etiquette_saisie.text = "Ce n'est pas ça : une autre question."
	return false


func afficher_panneau() -> void:
	calcul.visible = false
	editeur.visible = false
	panneau.visible = true
	_remplir_etat()
	_remplir_reglages()


## Ouvre l'éditeur de la liste de la maison `n`.
func modifier_maison(n: int) -> void:
	panneau.visible = false
	editeur.ouvrir(n)


func _editeur_ferme(enregistre: bool) -> void:
	afficher_panneau()
	_etiquette_message.text = "Liste enregistrée !" if enregistre else ""


func _afficher_saisie() -> void:
	_etiquette_saisie.text = saisie if saisie != "" else "…"


# --- Construction de l'interface ---------------------------------------------------------

func _creer_calcul() -> void:
	calcul = StyleParents.cadre("Calcul", 460, 700)
	add_child(calcul)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 12)
	calcul.add_child(boite)
	var titre := StyleParents.texte("Espace parents", 32)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(titre)
	_etiquette_question = StyleParents.texte("", 30)
	_etiquette_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(_etiquette_question)
	_etiquette_saisie = StyleParents.texte("…", 34)
	_etiquette_saisie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiquette_saisie.custom_minimum_size.y = 56
	boite.add_child(_etiquette_saisie)
	var pave := GridContainer.new()
	pave.name = "Pave"
	pave.columns = 3
	pave.add_theme_constant_override("h_separation", 10)
	pave.add_theme_constant_override("v_separation", 10)
	boite.add_child(pave)
	for touche in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "effacer", "0", "OK"]:
		var bouton := StyleParents.bouton(touche if touche != "effacer" else "", 34)
		bouton.custom_minimum_size = Vector2(130, 82)
		match touche:
			"effacer":
				bouton.name = "Effacer"
				Icones.poser(bouton, "effacer", 44)
				bouton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				bouton.pressed.connect(effacer)
			"OK":
				bouton.pressed.connect(valider)
			_:
				bouton.pressed.connect(taper.bind(touche))
		pave.add_child(bouton)
	var annuler := StyleParents.bouton("Annuler")
	annuler.pressed.connect(fermer)
	boite.add_child(annuler)


func _creer_panneau() -> void:
	panneau = StyleParents.cadre("Panneau", 1080, 740)
	add_child(panneau)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 12)
	panneau.add_child(boite)
	var haut := HBoxContainer.new()
	var titre := StyleParents.texte("Espace parents : les listes des maisons", 32)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre)
	var fermer_bouton := StyleParents.gros_bouton("Fermer", "croix")
	fermer_bouton.pressed.connect(fermer)
	haut.add_child(fermer_bouton)
	boite.add_child(haut)
	boite.add_child(StyleParents.texte("Chaque maison de 1 à 5 reçoit une liste : mots à réécrire, mots de langue, ou révision (questions et leçons). Le texte suit la même syntaxe que l'app web : on peut le copier-coller.", StyleParents.TAILLE - 2))
	_etiquette_message = StyleParents.texte("", StyleParents.TAILLE - 2, StyleParents.COULEUR_SUCCES)
	boite.add_child(_etiquette_message)
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	StyleParents.defilement(defile)
	boite.add_child(defile)
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override("separation", 22)
	defile.add_child(colonne)
	_contenu_etat = VBoxContainer.new()
	_contenu_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenu_etat.add_theme_constant_override("separation", 10)
	colonne.add_child(_contenu_etat)
	colonne.add_child(_creer_reglages())


## La petite section « Réglages » : volume des sons et bruits de pas (autoload Sons).
func _creer_reglages() -> Control:
	var boite := VBoxContainer.new()
	boite.name = "Reglages"
	boite.add_theme_constant_override("separation", 10)
	boite.add_child(StyleParents.texte("Réglages", 30))
	var ligne_volume := HBoxContainer.new()
	ligne_volume.add_theme_constant_override("separation", 16)
	var nom_volume := StyleParents.texte_court("Volume des sons")
	nom_volume.custom_minimum_size.x = 260
	ligne_volume.add_child(nom_volume)
	curseur_volume = StyleParents.curseur(0.0, 1.0, 0.05)
	curseur_volume.name = "VolumeSons"
	curseur_volume.value_changed.connect(_volume_change)
	# Le doigt lâche le curseur : le volume est enregistré, et un petit son d'essai le fait entendre.
	curseur_volume.drag_ended.connect(func(_change: bool) -> void:
		_enregistrer_volume()
		Sons.jouer("juste"))
	ligne_volume.add_child(curseur_volume)
	_etiquette_volume = StyleParents.texte_court("")
	ligne_volume.add_child(_etiquette_volume)
	boite.add_child(ligne_volume)
	var ligne_pas := HBoxContainer.new()
	ligne_pas.add_theme_constant_override("separation", 16)
	var nom_pas := StyleParents.texte_court("Bruits de pas")
	nom_pas.custom_minimum_size.x = 260
	ligne_pas.add_child(nom_pas)
	var groupe := ButtonGroup.new()
	bouton_pas_oui = StyleParents.bouton_choix("Oui", groupe)
	bouton_pas_oui.name = "PasOui"
	bouton_pas_oui.toggled.connect(func(oui: bool) -> void:
		if oui:
			Sons.regler_bruits_pas(true))
	ligne_pas.add_child(bouton_pas_oui)
	bouton_pas_non = StyleParents.bouton_choix("Non", groupe)
	bouton_pas_non.name = "PasNon"
	bouton_pas_non.toggled.connect(func(non: bool) -> void:
		if non:
			Sons.regler_bruits_pas(false))
	ligne_pas.add_child(bouton_pas_non)
	boite.add_child(ligne_pas)
	return boite


## Remet les réglages affichés sur ceux de la Sauvegarde (à chaque ouverture du panneau).
func _remplir_reglages() -> void:
	curseur_volume.set_value_no_signal(Sons.volume())
	_etiquette_volume.text = "%d %%" % roundi(Sons.volume() * 100)
	var pas := Sons.bruits_pas()
	bouton_pas_oui.set_pressed_no_signal(pas)
	bouton_pas_non.set_pressed_no_signal(not pas)


func _volume_change(valeur: float) -> void:
	Sons.regler_volume(valeur, false)
	_volume_a_enregistrer = true
	_etiquette_volume.text = "%d %%" % roundi(Sons.volume() * 100)


func _enregistrer_volume() -> void:
	if _volume_a_enregistrer:
		_volume_a_enregistrer = false
		Sons.regler_volume(Sons.volume())


## Une ligne par maison : sa liste, et le bouton pour la créer ou la modifier.
func _remplir_etat() -> void:
	if not is_node_ready() or not panneau.visible:
		return
	for enfant in _contenu_etat.get_children():
		_contenu_etat.remove_child(enfant)
		enfant.queue_free()
	for etat: Dictionary in Listes.etat_maisons():
		var rangee := HBoxContainer.new()
		rangee.add_theme_constant_override("separation", 12)
		var ligne := "Maison %d : " % etat["maison"]
		if etat["nom"] == "":
			ligne += "pas de liste"
		else:
			ligne += "%s · %s · %d élément%s" % [etat["nom"],
					Listes.NOMS_TYPES[etat["type"]], etat["nombre"], "s" if etat["nombre"] > 1 else ""]
			if etat["origine"] == Listes.ORIGINE_EXEMPLE:
				ligne += " · exemple du jeu"
			elif etat["date"] != "":
				ligne += " · modifiée le %s" % _date(etat["date"])
		if etat["nom"] != "":
			rangee.add_child(Icones.image(Icones.PAR_TYPE[etat["type"]], 34))
		else:
			var vide := Control.new()
			vide.custom_minimum_size = Vector2(34, 34)
			rangee.add_child(vide)
		var texte := StyleParents.texte(ligne)
		texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rangee.add_child(texte)
		var bouton := StyleParents.bouton("Modifier la liste" if etat["nom"] != "" else "Créer la liste")
		bouton.name = "Maison%d" % etat["maison"]
		bouton.custom_minimum_size.y = 64
		bouton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bouton.pressed.connect(modifier_maison.bind(etat["maison"]))
		rangee.add_child(bouton)
		_contenu_etat.add_child(rangee)


## « 2026-12-02 14:05:00 » → « 02/12/2026 à 14h05 ».
static func _date(date: String) -> String:
	var morceaux := date.replace("T", " ").split(" ")
	var jour := morceaux[0].split("-")
	if jour.size() != 3:
		return date
	var texte := "%s/%s/%s" % [jour[2], jour[1], jour[0]]
	if morceaux.size() > 1 and morceaux[1].length() >= 5:
		texte += " à %sh%s" % [morceaux[1].substr(0, 2), morceaux[1].substr(3, 2)]
	return texte
