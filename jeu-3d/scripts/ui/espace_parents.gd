class_name EspaceParents
extends CanvasLayer
## Espace parents (étape 3) :
##   1. un petit bouton discret en bas à droite (⚙), qu'il faut garder appuyé 2 s ;
##   2. un calcul à résoudre (par exemple 7 × 8, nombres tirés au hasard), au pavé numérique
##      à l'écran : c'est le parent qui tape (comme la barrière de l'app web) ;
##   3. le panneau : les 5 maisons, avec leur liste (nom, type, nombre d'éléments, date), et pour
##      chacune « Créer la liste » ou « Modifier la liste » (EditeurListe) ; en bas, les réglages :
##      volume des sons (curseur), bruits de pas (oui / non), vitesse de la voix (curseur),
##      « Essayer la voix », et la voix de chaque langue (française, anglaise, espagnole,
##      allemande) parmi celles de l'appareil ; tout est gardé dans la Sauvegarde.
##   Demande du parent (3 déc. 2026, « possibilité de modifier le temps de jeu depuis la partie
##   parents ») : la section « Temps de jeu », entre les listes et les réglages : minutes offertes
##   chaque jour (15 au départ), gagnées par séance terminée (5), maximum par jour (45), avec de gros
##   boutons − et + (de 5 en 5, dans les bornes de Reglages ; le maximum jamais sous les offertes),
##   et « Temps de jeu illimité » (Oui / Non, Non au départ). Chaque appui est écrit tout de suite
##   (TempsJeu.changer_reglages()) et le temps qui reste aujourd'hui est montré, recalculé.
##   Demande de Damien (déc. 2026, « dans l'ancienne version, il y avait une barre de progression pour
##   le timing ») : « Chronomètre de la dictée » (Oui / Non, Oui au départ) dans « Réglages » : la barre
##   de temps de la dictée et la validation d'elle-même quand elle est vide (ChronoDictee).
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
## Réglages de la voix (étape 8) : débit, essai, et une rangée par langue de Reglages.LANGUES.
var curseur_debit: HSlider
var bouton_essayer_voix: Button
## Code de langue (« fr ») -> { "nom": Label, "avant": Button, "apres": Button, "ecouter": Button }.
var rangees_voix := {}
## Temps de jeu (demande du parent, 3 déc. 2026) : réglage (« offert », « seance », « max ») ->
## { "valeur": Label, "moins": Button, "plus": Button }, « Illimité » oui / non, et ce qui reste aujourd'hui.
var rangees_temps := {}
var bouton_illimite_oui: Button
var bouton_illimite_non: Button
var _etiquette_reste: Label
## « Chronomètre de la dictée » : oui / non.
var bouton_chrono_oui: Button
var bouton_chrono_non: Button
const NOMS_TEMPS := {"offert": "Minutes offertes chaque jour", "seance": "Gagnées par séance terminée",
		"max": "Maximum par jour"}
## Ordre des langues dans les réglages (le français d'abord).
const ORDRE_LANGUES := ["fr", "en", "es", "de"]
const NOMS_VOIX := {"fr": "Voix française", "en": "Voix anglaise", "es": "Voix espagnole", "de": "Voix allemande"}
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
var _debit_a_enregistrer := false
var _etiquette_debit: Label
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
	_enregistrer_debit()
	Voix.arreter()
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
	var titre := StyleParents.texte("Espace parents : listes, temps de jeu, réglages", 32)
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
	colonne.add_child(_creer_temps_jeu())
	colonne.add_child(_creer_reglages())


## La section « Temps de jeu » (demande du parent, 3 déc. 2026) : trois réglages en minutes avec de gros
## boutons - et +, « Temps de jeu illimité » oui / non, et ce qui reste aujourd'hui.
func _creer_temps_jeu() -> Control:
	var boite := VBoxContainer.new()
	boite.name = "TempsDeJeu"
	boite.add_theme_constant_override("separation", 10)
	boite.add_child(StyleParents.texte("Temps de jeu", 30))
	for nom: String in ["offert", "seance", "max"]:
		var ligne := HBoxContainer.new()
		ligne.name = "Temps_" + nom
		ligne.add_theme_constant_override("separation", 16)
		var etiquette := StyleParents.texte_court(NOMS_TEMPS[nom])
		etiquette.custom_minimum_size.x = 420
		ligne.add_child(etiquette)
		var moins := StyleParents.bouton("-", 52)
		moins.name = "Moins"
		moins.custom_minimum_size = Vector2(96, 66)
		moins.pressed.connect(changer_temps.bind(nom, -1))
		ligne.add_child(moins)
		var valeur := StyleParents.texte_court("", 32)
		valeur.name = "Valeur"
		valeur.custom_minimum_size.x = 150
		valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ligne.add_child(valeur)
		var plus := StyleParents.bouton("+", 44)
		plus.name = "Plus"
		plus.custom_minimum_size = Vector2(96, 66)
		plus.pressed.connect(changer_temps.bind(nom, 1))
		ligne.add_child(plus)
		boite.add_child(ligne)
		rangees_temps[nom] = {"valeur": valeur, "moins": moins, "plus": plus}
	var ligne_illimite := HBoxContainer.new()
	ligne_illimite.name = "Temps_illimite"
	ligne_illimite.add_theme_constant_override("separation", 16)
	var nom_illimite := StyleParents.texte_court("Temps de jeu illimité")
	nom_illimite.custom_minimum_size.x = 420
	ligne_illimite.add_child(nom_illimite)
	var groupe := ButtonGroup.new()
	bouton_illimite_oui = StyleParents.bouton_choix("Oui", groupe)
	bouton_illimite_oui.name = "IllimiteOui"
	bouton_illimite_oui.toggled.connect(func(oui: bool) -> void:
		if oui:
			regler_illimite(true))
	ligne_illimite.add_child(bouton_illimite_oui)
	bouton_illimite_non = StyleParents.bouton_choix("Non", groupe)
	bouton_illimite_non.name = "IllimiteNon"
	bouton_illimite_non.toggled.connect(func(non: bool) -> void:
		if non:
			regler_illimite(false))
	ligne_illimite.add_child(bouton_illimite_non)
	boite.add_child(ligne_illimite)
	_etiquette_reste = StyleParents.texte("", StyleParents.TAILLE - 2, StyleParents.COULEUR_SUCCES)
	_etiquette_reste.name = "Reste"
	boite.add_child(_etiquette_reste)
	return boite


## Les réglages du temps de jeu après un appui sur - (`sens` -1) ou + (1) pour `nom` (« offert »,
## « seance », « max ») : de Reglages.TEMPS_JEU_PAS_MINUTES, dans les bornes ; plus d'offertes que le
## maximum le remonte, et le maximum ne descend jamais sous les offertes.
static func temps_apres(t: Dictionary, nom: String, sens: int) -> Dictionary:
	var r := t.duplicate()
	var bornes: Vector2i = {"offert": Reglages.TEMPS_JEU_OFFERT_BORNES, "seance": Reglages.TEMPS_JEU_SEANCE_BORNES,
			"max": Reglages.TEMPS_JEU_MAX_BORNES}[nom]
	var bas := bornes.x if nom != "max" else maxi(bornes.x, int(r["offert"]))
	r[nom] = clampi(int(r[nom]) + sens * Reglages.TEMPS_JEU_PAS_MINUTES, bas, bornes.y)
	if nom == "offert" and int(r["offert"]) > int(r["max"]):
		r["max"] = mini(int(r["offert"]), Reglages.TEMPS_JEU_MAX_BORNES.y)
	return r


## - ou + sur un réglage du temps de jeu : écrit tout de suite, le temps du jour est recalculé.
func changer_temps(nom: String, sens: int) -> void:
	var t := TempsJeu.reglages()
	if bool(t["illimite"]):
		return
	var r := temps_apres(t, nom, sens)
	if r != t:
		TempsJeu.changer_reglages(r)
		Sons.jouer("bouton")
	_remplir_temps()


## « Temps de jeu illimité » : oui, le temps ne compte plus ; non, il compte de nouveau.
func regler_illimite(oui: bool) -> void:
	var t := TempsJeu.reglages()
	if bool(t["illimite"]) != oui:
		t["illimite"] = oui
		TempsJeu.changer_reglages(t)
	_remplir_temps()


## « 15 min » ; « 1 h » ; « 1 h 30 ».
static func texte_minutes(m: int) -> String:
	if m < 60:
		return "%d min" % m
	return "%d h" % (m / 60) if m % 60 == 0 else "%d h %02d" % [m / 60, m % 60]


func _remplir_temps() -> void:
	var t := TempsJeu.reglages()
	var illimite := bool(t["illimite"])
	for nom: String in rangees_temps:
		var r: Dictionary = rangees_temps[nom]
		r["valeur"].text = texte_minutes(int(t[nom])) if nom != "seance" else "+" + texte_minutes(int(t[nom]))
		r["valeur"].modulate.a = 0.4 if illimite else 1.0
		r["moins"].disabled = illimite or temps_apres(t, nom, -1) == t
		r["plus"].disabled = illimite or temps_apres(t, nom, 1) == t
	bouton_illimite_oui.set_pressed_no_signal(illimite)
	bouton_illimite_non.set_pressed_no_signal(not illimite)
	if illimite:
		_etiquette_reste.text = "Le temps de jeu ne compte pas : on joue autant qu'on veut."
	else:
		var reste := int(ceil(TempsJeu.restant() / 60.0))
		_etiquette_reste.text = "Aujourd'hui : %s de jeu en tout, il reste %s." % [texte_minutes(TempsJeu.minutes_du_jour()),
				texte_minutes(reste)]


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
	nom_pas.custom_minimum_size.x = 340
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
	_creer_reglage_chrono(boite)
	_creer_reglages_voix(boite)
	return boite


## « Chronomètre de la dictée » (Oui / Non) et une ligne qui dit ce qu'il fait.
func _creer_reglage_chrono(boite: VBoxContainer) -> void:
	var ligne := HBoxContainer.new()
	ligne.name = "Chrono"
	ligne.add_theme_constant_override("separation", 16)
	var nom := StyleParents.texte_court("Chronomètre de la dictée")
	nom.custom_minimum_size.x = 340
	ligne.add_child(nom)
	var groupe := ButtonGroup.new()
	bouton_chrono_oui = StyleParents.bouton_choix("Oui", groupe)
	bouton_chrono_oui.name = "ChronoOui"
	bouton_chrono_oui.toggled.connect(func(oui: bool) -> void:
		if oui:
			ChronoDictee.regler(true))
	ligne.add_child(bouton_chrono_oui)
	bouton_chrono_non = StyleParents.bouton_choix("Non", groupe)
	bouton_chrono_non.name = "ChronoNon"
	bouton_chrono_non.toggled.connect(func(non: bool) -> void:
		if non:
			ChronoDictee.regler(false))
	ligne.add_child(bouton_chrono_non)
	boite.add_child(ligne)
	var aide := StyleParents.texte("Mots et langues : une barre se vide pendant chaque mot (30 s + 5 s par lettre) ; vide, la réponse est validée.",
			StyleParents.TAILLE - 4)
	aide.name = "AideChrono"
	boite.add_child(aide)


## Vitesse de la voix, « Essayer la voix », puis la voix de chaque langue (autoload Voix).
func _creer_reglages_voix(boite: VBoxContainer) -> void:
	var ligne_debit := HBoxContainer.new()
	ligne_debit.add_theme_constant_override("separation", 16)
	var nom_debit := StyleParents.texte_court("Vitesse de la voix")
	nom_debit.custom_minimum_size.x = 260
	ligne_debit.add_child(nom_debit)
	curseur_debit = StyleParents.curseur(Voix.DEBIT_MIN, Voix.DEBIT_MAX, 0.05)
	curseur_debit.name = "DebitVoix"
	curseur_debit.custom_minimum_size.x = 260
	curseur_debit.value_changed.connect(_debit_change)
	# Le doigt lâche le curseur : le débit est enregistré, et la voix le fait entendre.
	curseur_debit.drag_ended.connect(func(_change: bool) -> void:
		_enregistrer_debit()
		Voix.essayer("fr"))
	ligne_debit.add_child(curseur_debit)
	_etiquette_debit = StyleParents.texte_court("")
	_etiquette_debit.custom_minimum_size.x = 170
	ligne_debit.add_child(_etiquette_debit)
	bouton_essayer_voix = StyleParents.bouton("Essayer la voix")
	bouton_essayer_voix.name = "EssayerVoix"
	Icones.poser(bouton_essayer_voix, "son", 30)
	bouton_essayer_voix.add_theme_constant_override("h_separation", 10)
	bouton_essayer_voix.custom_minimum_size.y = 56
	bouton_essayer_voix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bouton_essayer_voix.pressed.connect(func() -> void:
		_enregistrer_debit()
		Voix.essayer("fr"))
	ligne_debit.add_child(bouton_essayer_voix)
	boite.add_child(ligne_debit)
	boite.add_child(StyleParents.texte("Voix de l'iPad pour chaque langue (« Automatique » : la plus naturelle de celles installées). Pour une voix plus naturelle en français, télécharger « Audrey (Premium) » dans les réglages de l'iPad : Accessibilité > Lire et énoncer (ou Contenu énoncé) > Voix.", StyleParents.TAILLE - 4))
	for code: String in ORDRE_LANGUES:
		var ligne := HBoxContainer.new()
		ligne.name = "Voix_" + code
		ligne.add_theme_constant_override("separation", 12)
		var nom := StyleParents.texte_court(NOMS_VOIX[code])
		nom.custom_minimum_size.x = 260
		ligne.add_child(nom)
		var avant := StyleParents.bouton("<", 30)
		avant.name = "Avant"
		avant.custom_minimum_size = Vector2(64, 56)
		avant.pressed.connect(changer_voix.bind(code, -1))
		ligne.add_child(avant)
		var choisie := StyleParents.texte_court("")
		choisie.name = "Choisie"
		choisie.custom_minimum_size.x = 330
		choisie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choisie.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		choisie.clip_text = true
		ligne.add_child(choisie)
		var apres := StyleParents.bouton(">", 30)
		apres.name = "Apres"
		apres.custom_minimum_size = Vector2(64, 56)
		apres.pressed.connect(changer_voix.bind(code, 1))
		ligne.add_child(apres)
		var ecouter := StyleParents.bouton("Écouter")
		ecouter.name = "Ecouter"
		Icones.poser(ecouter, "son", 30)
		ecouter.add_theme_constant_override("h_separation", 10)
		ecouter.custom_minimum_size.y = 56
		ecouter.pressed.connect(func() -> void:
			_enregistrer_debit()
			Voix.essayer(code))
		ligne.add_child(ecouter)
		boite.add_child(ligne)
		rangees_voix[code] = {"nom": choisie, "avant": avant, "apres": apres, "ecouter": ecouter}


## Les choix d'une langue : "" (automatique), puis les voix de l'appareil pour cette langue.
static func choix_voix(code: String) -> Array:
	var choix: Array = [""]
	for v: Dictionary in Voix.voix_de_langue(code):
		choix.append(v["id"])
	return choix


## Passe à la voix suivante (sens 1) ou précédente (sens -1) d'une langue, l'enregistre et la fait entendre.
func changer_voix(code: String, sens: int) -> void:
	var choix := choix_voix(code)
	if choix.size() <= 1:
		return
	var i := choix.find(Voix.voix_choisie(code))
	i = 0 if i < 0 else i
	Voix.choisir_voix(code, choix[posmod(i + sens, choix.size())])
	_remplir_voix()
	_enregistrer_debit()
	Voix.essayer(code)


## Le texte affiché pour la voix d'une langue : son nom (et sa région), ou « Automatique ».
func texte_voix(code: String) -> String:
	var voix := Voix.voix_de_langue(code)
	if voix.is_empty():
		return "aucune sur l'appareil"
	var id := Voix.voix_choisie(code)
	if id == "" or not voix.any(func(v: Dictionary) -> bool: return v["id"] == id):
		var auto := Voix.voix_pour(str(Reglages.LANGUES[code]["voix"]))
		for v: Dictionary in voix:
			if v["id"] == auto:
				return "Automatique (%s)" % v["nom"]
		return "Automatique"
	for v: Dictionary in voix:
		if v["id"] == id:
			return "%s (%s)" % [v["nom"], v["langue"]]
	return "Automatique"


func _remplir_voix() -> void:
	for code: String in rangees_voix:
		var r: Dictionary = rangees_voix[code]
		var plusieurs := choix_voix(code).size() > 2
		r["nom"].text = texte_voix(code)
		r["avant"].disabled = not plusieurs
		r["apres"].disabled = not plusieurs
		r["ecouter"].disabled = Voix.voix_de_langue(code).is_empty()
	bouton_essayer_voix.disabled = Voix.voix_de_langue("fr").is_empty()


## Remet les réglages affichés sur ceux de la Sauvegarde (à chaque ouverture du panneau).
func _remplir_reglages() -> void:
	curseur_volume.set_value_no_signal(Sons.volume())
	_etiquette_volume.text = "%d %%" % roundi(Sons.volume() * 100)
	var pas := Sons.bruits_pas()
	bouton_pas_oui.set_pressed_no_signal(pas)
	bouton_pas_non.set_pressed_no_signal(not pas)
	var chrono := ChronoDictee.actif()
	bouton_chrono_oui.set_pressed_no_signal(chrono)
	bouton_chrono_non.set_pressed_no_signal(not chrono)
	curseur_debit.set_value_no_signal(Voix.debit())
	_etiquette_debit.text = texte_debit(Voix.debit())
	_remplir_voix()
	_remplir_temps()


## « 0,8 · un peu lente » : le débit (1 = normal sur l'iPad) et un mot pour le parent.
static func texte_debit(d: float) -> String:
	var mot := "normale"
	if d < 0.7:
		mot = "lente"
	elif d < 0.95:
		mot = "un peu lente"
	elif d > 1.2:
		mot = "rapide"
	elif d > 1.05:
		mot = "un peu rapide"
	return "%s · %s" % [String.num(d, 2).replace(".", ","), mot]


func _debit_change(valeur: float) -> void:
	Voix.regler_debit(valeur, false)
	_debit_a_enregistrer = true
	_etiquette_debit.text = texte_debit(Voix.debit())


func _enregistrer_debit() -> void:
	if _debit_a_enregistrer:
		_debit_a_enregistrer = false
		Voix.regler_debit(Voix.debit())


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
					etat["nom_type"], etat["nombre"], "s" if etat["nombre"] > 1 else ""]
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
