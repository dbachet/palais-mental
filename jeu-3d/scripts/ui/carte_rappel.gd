class_name CarteRappel
extends CarteDecouverte
## La carte plein écran de « Interrogation » (étape 5), ouverte quand le monde est figé. Même allure
## que la carte d'Apprendre (elle en hérite : texte, voix, image, lettres animées, vitesse), avec
## les étapes de htmlRappel() de js/revision.js et de l'interrogation des mots de js/app.js :
## - question : la question et « Écouter » ; « Voir la réponse » ; puis « À revoir » / « Je savais » ;
## - leçon : l'indice du niveau (indice() : titre et 5 premiers mots, titre seul, rien en Ninja :
##   « Qu'est-ce qui est rangé ici ? »), « Raconte ce que tu sais, à voix haute ou dans ta tête » ;
##   « Voir le cours » ; puis « Presque rien » / « Une partie » / « L'essentiel » (0, ½, 1 point) ;
##   leçon avec une image (retour iPad : « on ne voit pas les images dans les volcans en mode
##   interro ») : l'image est montrée dès le début, à tous les niveaux (zoomable comme en Apprendre),
##   sous « Sais-tu expliquer cette image ? » et au-dessus des indices ; après « Voir le cours » :
##   « Je ne savais pas » / « Un peu » / « Je savais » (mêmes points, sous « Savais-tu
##   expliquer l'image ? ») ;
## - mot (étape 5b, la dictée de l'app web : showInterrogationQuestion(), validateAnswer()) : le mot
##   est dit à voix haute (« Réécouter ») ; « Complète le mot », la ligne du niveau (« Niveau 1
##   (Facile) · 2 lettres à trouver · 1 étoile par mot ») ; les cases (CasesLettres : lettres
##   montrées, cases à remplir en rose, cases pièges au niveau Ninja) ; le clavier à l'écran
##   (ClavierDictee) et « Valider ». Juste : le mot en vert, « Bravo ! » et les étoiles. Faux : les
##   bonnes lettres en vert ou en rouge (animateWordError()), puis le mot juste dit et animé lettre
##   par lettre. Puis « Continuer » ;
## - langue : « Traduis en français : » et le mot montré, dit dans sa langue ; on écrit la traduction.
## - chronomètre de la dictée (demande de Damien, déc. 2026, la barre de l'app web ; d'abord retiré
##   pour le trouble de la double tâche) : en haut de la carte d'un mot ou d'une langue, une barre
##   (ChronoDictee) qui se vide en 30 s + 5 s par lettre à trouver, menthe puis corail doux sous 30 % ;
##   à zéro, ce qui est tapé est validé (même vide, comme validateAnswer()). Elle repart pleine à chaque
##   mot, ne compte ni carte fermée (« Plus tard »), ni app en arrière-plan, ni espace parents ouvert
##   (`en_pause`), et s'arrête à la validation (pas pendant l'animation). L'espace parents peut la
##   retirer (« Chronomètre de la dictée » : non) : ni barre, ni validation d'elle-même. Jamais pour
##   les questions, les leçons, Apprendre, le QCM ni le relier.
## Et l'écran de fin (resultats() de js/revision.js) : points, étoiles, niveau gagné, meuble offert,
## coffre rare, « À retravailler ».

## La consigne d'une leçon avec image, au-dessus de l'image et des indices.
const QUESTION_IMAGE := "Sais-tu expliquer cette image ?"

## Elle s'est évaluée (ou la dictée est jugée) : `points` vaut 1, 0,5 ou 0.
signal verdict_donne(points: float)
## « Rejouer » sur l'écran de fin.
signal rejouer_demande

## Vrai quand la réponse (ou le cours, ou le mot) est montrée.
var revele := false
var bouton_reveler: Button
var bouton_plus_tard: Button
var bouton_rejouer_session: Button
## Les boutons de verdict (2 ou 3), et les points de chacun.
var boutons_verdict: Array[Button] = []
var cases: CasesLettres
## La dictée (mots et langue) : le clavier, « Continuer » après la validation, le résultat.
var clavier: ClavierDictee
var bouton_continuer: Button
var en_dictee := false
var juste := false
## La dernière dictée validée : { saisie, attendu, motif } (vide pour une révision).
var derniere_reponse := {}
var _mot_dictee := ""
var _voix_dictee := "fr-FR"
var _marges: MarginContainer
## L'élément en cours : liste, indice, lieu, niveau, motif des lettres.
var _liste: Dictionary = {}
var _indice := -1
var _nom_lieu := ""
var _niveau := 0
var _motif := {}
var _rangee_verdict: HBoxContainer
## La barre de temps de la dictée en cours (null : pas de dictée, ou chronomètre désactivé).
var chrono: ChronoDictee
## Vrai quand le temps ne doit pas compter en plus (la scène principale : l'espace parents ouvert).
var en_pause := Callable()


func _ready() -> void:
	super._ready()
	bouton_plus_tard = StyleJeu.bouton("Plus tard", 30)
	bouton_plus_tard.name = "PlusTard"
	bouton_plus_tard.pressed.connect(fermer)
	_bas.add_child(bouton_plus_tard)
	_bas.move_child(bouton_plus_tard, 0)
	bouton_reveler = StyleJeu.bouton("Voir la réponse", 36, true, "search")
	bouton_reveler.name = "Reveler"
	bouton_reveler.custom_minimum_size.x = 340
	bouton_reveler.pressed.connect(reveler)
	_bas.add_child(bouton_reveler)
	bouton_rejouer_session = StyleJeu.bouton("Rejouer", 32, false, "arrow_rotate")
	bouton_rejouer_session.name = "RejouerSession"
	bouton_rejouer_session.pressed.connect(func() -> void:
		visible = false
		type_carte = ""
		rejouer_demande.emit())
	_bas.add_child(bouton_rejouer_session)
	_bas.move_child(bouton_rejouer_session, 0)
	bouton_continuer = StyleJeu.bouton("Continuer", 34, true, "checkmark")
	bouton_continuer.name = "Continuer"
	bouton_continuer.custom_minimum_size.x = 300
	bouton_continuer.pressed.connect(func() -> void: donner_verdict(1.0 if juste else 0.0))
	_bas.add_child(bouton_continuer)
	# Le clavier de la dictée, en bas de l'écran sur toute la largeur ; la carte se range au-dessus.
	_marges = _lieu.get_parent().get_parent() as MarginContainer
	clavier = ClavierDictee.new()
	clavier.name = "Clavier"
	clavier.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	clavier.offset_left = 10
	clavier.offset_right = -10
	clavier.offset_bottom = -10
	clavier.grow_vertical = Control.GROW_DIRECTION_BEGIN
	clavier.visible = false
	clavier.touche.connect(_touche_dictee)
	_racine.add_child(clavier)
	_rangee_verdict = HBoxContainer.new()
	_rangee_verdict.name = "Verdict"
	_rangee_verdict.alignment = BoxContainer.ALIGNMENT_CENTER
	_rangee_verdict.add_theme_constant_override("separation", 24)
	_bas.add_child(_rangee_verdict)


func _preparer() -> void:
	super._preparer()
	revele = false
	cases = null
	bouton_ecouter.text = "Écouter"
	bouton_fermer.visible = false
	bouton_reveler.visible = false
	bouton_plus_tard.visible = false
	bouton_rejouer_session.visible = false
	bouton_continuer.visible = false
	en_dictee = false
	juste = false
	derniere_reponse = {}
	# La barre est dans _contenu, libérée par super._preparer().
	chrono = null
	clavier.visible = false
	_marges.add_theme_constant_override("margin_bottom", 26)
	_contenu.add_theme_constant_override("separation", 22)
	for b in boutons_verdict:
		b.queue_free()
	boutons_verdict.clear()


# --- Ouvrir un élément ------------------------------------------------------------------

## La carte de l'élément `i` de la liste `l`. `lieu` : nom de la cachette ; `niveau` : le niveau
## de jeu de la liste (Listes.niveau()) ; `motif` : l'indice des lettres (SeRappeler.motif()) ;
## `objet` : l'objet touché (ObjetsATrouver), nommé avec le lieu ; `entete` (lot 12, l'enquête de
## l'école) : le texte du haut à la place du lieu (« Indice 2 sur 4 »).
func ouvrir_rappel(l: Dictionary, i: int, lieu: String, niveau: int, motif := {}, objet := "", entete := "") -> void:
	_liste = l
	_indice = i
	_nom_lieu = entete if entete != "" else ObjetsATrouver.texte_lieu(lieu, objet)
	_niveau = niveau
	_motif = motif
	_preparer()
	_lieu.text = _nom_lieu
	var item: Dictionary = l["items"][i]
	match str(l.get("type", "")):
		"mots", "langue":
			_dictee(l, item)
		_:
			if item.get("kind") == "lecon":
				_avant_lecon(item)
			else:
				_avant_question(item)
			bouton_reveler.visible = true
	bouton_plus_tard.visible = true
	_montrer("carte")


func _consigne(texte: String) -> Label:
	var etiquette := _ajouter(StyleJeu.texte(texte, 30, StyleJeu.TEXTE_DOUX))
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return etiquette


func _avant_question(item: Dictionary) -> void:
	type_carte = "question"
	var q := str(item.get("q", ""))
	var question := _ajouter(StyleJeu.texte(q, 44))
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consigne("Dis ta réponse à voix haute, puis regarde.")
	bouton_reveler.text = "Voir la réponse"
	_lecture = func() -> void: Voix.lire(q)


func _avant_lecon(item: Dictionary) -> void:
	type_carte = "lecon"
	var aide := ReglesRappel.indice_lecon(item, _niveau)
	# L'image de la leçon, dès le début (le titre de la visionneuse suit l'indice du niveau).
	if item.get("image") != null and _liste.get("images", {}).has(int(item["image"])):
		_ajouter(StyleJeu.titre(QUESTION_IMAGE, 42))
		_ajouter_image_lecon(_liste, item, aide["titre"])
	if aide["titre"] != "":
		_ajouter(StyleJeu.titre(aide["titre"], 48))
	if aide["debut"] != "":
		var debut := _ajouter(StyleJeu.texte(aide["debut"], 36, StyleJeu.TEXTE_DOUX))
		debut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if aide["titre"] == "" and aide["debut"] == "" and _image_lecon == null:
		# Ninja : aucun indice, l'objet qu'elle a choisi suffit.
		_ajouter(StyleJeu.titre("Qu'est-ce qui est rangé ici ?", 44))
	_consigne("Raconte ce que tu sais, à voix haute ou dans ta tête.")
	bouton_reveler.text = "Voir le cours"
	bouton_ecouter.visible = false


# --- La dictée (mots et langue, étape 5b) -------------------------------------------------

## showInterrogationQuestion() : le titre, la ligne du niveau, les cases, le clavier ; la voix dit
## le mot (ou, pour une langue, le mot de départ dans sa langue : speakQuestion() ; rien n'est dit
## si la liste ne dit pas sa langue de départ, FormatLangue.dire_langue_de(), et « Réécouter » est
## caché jusqu'à la validation).
func _dictee(l: Dictionary, item: Dictionary) -> void:
	var langue := str(l.get("type", "")) == "langue"
	type_carte = "langue" if langue else "mot"
	en_dictee = true
	_contenu.add_theme_constant_override("separation", 10)
	if ChronoDictee.actif():
		chrono = ChronoDictee.new()
		chrono.name = "Chrono"
		_contenu.add_child(chrono)
		chrono.fini.connect(_temps_ecoule)
		chrono.demarrer(ChronoDictee.duree_pour(int(_motif.get("nombre", 0))))
	var vers := Reglages.LANGUES.get(str(l.get("langue_vers", "fr")), Reglages.LANGUES["fr"]) as Dictionary
	var question := ""
	var voix_question := "fr-FR"
	if langue:
		var de := Reglages.LANGUES.get(str(l.get("langue_de", "en")), Reglages.LANGUES["fr"]) as Dictionary
		_mot_dictee = str(item.get("vers", ""))
		_voix_dictee = vers["voix"]
		question = str(item.get("de", ""))
		voix_question = de["voix"]
		# promptHTML() : le mot de départ, et la langue à écrire (sans drapeau : pas d'emoji).
		var ligne := HBoxContainer.new()
		ligne.alignment = BoxContainer.ALIGNMENT_CENTER
		ligne.add_theme_constant_override("separation", 18)
		var consigne := StyleJeu.texte("Traduis en %s :" % vers["nom"], 34, StyleJeu.TEXTE_DOUX)
		consigne.autowrap_mode = TextServer.AUTOWRAP_OFF
		consigne.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ligne.add_child(consigne)
		var montre := StyleJeu.titre(question, 56)
		montre.add_theme_color_override("font_color", StyleJeu.TEXTE)
		montre.autowrap_mode = TextServer.AUTOWRAP_OFF
		montre.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ligne.add_child(montre)
		_contenu.add_child(ligne)
		textes.append(consigne.text)
		textes.append(question)
	else:
		_mot_dictee = str(item.get("mot", ""))
		_voix_dictee = "fr-FR"
		question = _mot_dictee
		_ajouter(StyleJeu.titre("Complète le mot", 42))
	var aide := _ajouter(StyleJeu.texte(ReglesRappel.texte_difficulte(_motif), 26, StyleJeu.TEXTE_DOUX))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cases = CasesLettres.new()
	cases.name = "Cases"
	cases.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenu.add_child(cases)
	cases.preparer(_mot_dictee, _motif)
	textes.append(cases.texte())
	clavier.preparer(str(l.get("langue_vers", "fr")) if langue else "fr")
	clavier.activer(true)
	clavier.bouton_valider.disabled = true
	clavier.visible = true
	var rangees := clavier.get_node("Rangees").get_child_count()
	_marges.add_theme_constant_override("margin_bottom", 10 + rangees * ClavierDictee.HAUTEUR + (rangees - 1) * ClavierDictee.ECART + 14)
	bouton_ecouter.text = "Réécouter"
	if langue and not FormatLangue.dire_langue_de(l):
		bouton_ecouter.visible = false
		return
	_lecture = func() -> void: Voix.dire(question, voix_question)
	Voix.dire(question, voix_question)


## Une touche du clavier (handleKeyPress()) : une lettre dans la case suivante, « Effacer »,
## ou « Valider ». « Valider » attend au moins une lettre (pas de validation par mégarde).
func _touche_dictee(t: String) -> void:
	if not visible or not en_dictee or revele:
		return
	match t:
		"EFFACER":
			cases.effacer()
		"VALIDER":
			valider()
			return
		_:
			cases.taper(t)
	clavier.bouton_valider.disabled = cases.saisie.is_empty()


## Vrai si le temps de la dictée compte maintenant : la carte ouverte, le mot pas encore validé, l'app
## au premier plan, et rien par-dessus (espace parents).
func chrono_compte() -> bool:
	return chrono != null and chrono.en_marche and visible and en_dictee and not revele \
			and TempsJeu.au_premier_plan and not (en_pause.is_valid() and bool(en_pause.call()))


func _process(delta: float) -> void:
	if chrono_compte():
		chrono.avancer(delta)


## La barre est vide : ce qui est tapé est validé (startInterrogationTimer() -> validateAnswer()).
func _temps_ecoule() -> void:
	valider()


## Tape une suite de caractères (tests, captures).
func taper(texte: String) -> void:
	for c in texte:
		_touche_dictee(c)


## validateAnswer() : juste si la saisie est exactement les lettres attendues (minuscules et
## apostrophes normalisées). Juste : le mot en vert et les étoiles ; faux : les bonnes lettres en
## vert ou en rouge, puis le mot juste dit et animé lettre par lettre. Puis « Continuer ».
func valider() -> void:
	if not visible or not en_dictee or revele:
		return
	var attendu := ReglesRappel.lettres_attendues(_mot_dictee, _motif)
	juste = ReglesRappel.reponse_juste(cases.saisie, attendu)
	derniere_reponse = {"saisie": cases.saisie, "attendu": attendu, "motif": _motif}
	revele = true
	if chrono != null:
		chrono.arreter()
	clavier.visible = false
	_marges.add_theme_constant_override("margin_bottom", 26)
	bouton_plus_tard.visible = false
	Sons.jouer("juste" if juste else "a_revoir")
	if juste:
		cases.montrer_juste()
		var bravo := _ajouter(StyleJeu.titre("Bravo !", 52))
		bravo.add_theme_color_override("font_color", StyleJeu.VERT)
		var n := int(_motif.get("etoiles", 0))
		if n > 0:
			var rangee := HBoxContainer.new()
			rangee.alignment = BoxContainer.ALIGNMENT_CENTER
			rangee.add_theme_constant_override("separation", 12)
			rangee.add_child(StyleJeu.image_icone("star", 48, OR))
			var gain := StyleJeu.texte("+%d étoile%s" % [n, "s" if n > 1 else ""], 36, Color(0.78, 0.5, 0.05))
			gain.autowrap_mode = TextServer.AUTOWRAP_OFF
			gain.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			rangee.add_child(gain)
			textes.append(gain.text)
			_contenu.add_child(rangee)
		_lecture = func() -> void: Voix.dire(_mot_dictee, _voix_dictee)
	else:
		cases.montrer_faux()
		var mot := _mot_dictee
		var voix := _voix_dictee
		var phrase := _ajouter(StyleJeu.texte("Regarde bien comment il s'écrit :", 32, StyleJeu.TEXTE_DOUX))
		phrase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ajouter_animation(mot)
		_lecture = func() -> void: Voix.dire(mot, voix)
		Voix.dire_suite([[mot, voix]], _lancer_animation)
	textes.append(cases.texte())
	# Le mot juste (dans la langue apprise) peut toujours être réécouté.
	bouton_ecouter.visible = true
	bouton_continuer.visible = true


func _unhandled_input(evenement: InputEvent) -> void:
	# Sur ordinateur : le vrai clavier tape aussi dans les cases.
	if not visible or not en_dictee or revele or not evenement is InputEventKey:
		return
	var e := evenement as InputEventKey
	if not e.pressed or e.echo:
		return
	if e.keycode == KEY_BACKSPACE:
		_touche_dictee("EFFACER")
	elif e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER:
		if not cases.saisie.is_empty():
			valider()
	elif e.unicode >= 32:
		_touche_dictee(String.chr(e.unicode).to_lower())
	else:
		return
	get_viewport().set_input_as_handled()


# --- Révéler, puis s'évaluer --------------------------------------------------------------

## reveler() : la réponse, le cours, le mot animé ou la traduction ; puis les boutons de verdict.
func reveler() -> void:
	if not visible or revele or _indice < 0 or en_dictee:
		return
	var item: Dictionary = _liste["items"][_indice]
	_preparer()
	revele = true
	Sons.jouer("reveler")
	_lieu.text = _nom_lieu
	var lecon := false
	match str(_liste.get("type", "")):
		"mots":
			_carte_mot(str(item.get("mot", "")))
		"langue":
			_carte_langue(_liste, item)
		_:
			if item.get("kind") == "lecon":
				_carte_lecon(_liste, item)
				lecon = true
			else:
				_carte_question(item)
	if lecon and _image_lecon != null:
		_consigne("Savais-tu expliquer l'image ?")
		_bouton_verdict("Je ne savais pas", 0.0, Color(1.0, 0.9, 0.82), Color(0.95, 0.6, 0.35))
		_bouton_verdict("Un peu", 0.5, Color(1.0, 0.96, 0.84), Color(0.92, 0.76, 0.35))
		_bouton_verdict("Je savais", 1.0, Color(0.88, 0.97, 0.88), Color(0.4, 0.72, 0.45))
	elif lecon:
		_consigne("Qu'est-ce que tu savais ?")
		_bouton_verdict("Presque rien", 0.0, Color(1.0, 0.9, 0.82), Color(0.95, 0.6, 0.35))
		_bouton_verdict("Une partie", 0.5, Color(1.0, 0.96, 0.84), Color(0.92, 0.76, 0.35))
		_bouton_verdict("L'essentiel", 1.0, Color(0.88, 0.97, 0.88), Color(0.4, 0.72, 0.45))
	else:
		_bouton_verdict("À revoir", 0.0, Color(1.0, 0.9, 0.82), Color(0.95, 0.6, 0.35), "arrow_rotate")
		_bouton_verdict("Je savais", 1.0, Color(0.88, 0.97, 0.88), Color(0.4, 0.72, 0.45), "checkmark")


func _bouton_verdict(texte: String, points: float, fond: Color, bord: Color, icone := "") -> void:
	var b := StyleJeu.bouton(texte, 34, false, icone)
	b.name = "Verdict%d" % boutons_verdict.size()
	b.custom_minimum_size.x = 250
	for etat in ["normal", "hover", "focus"]:
		var style := (b.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.bg_color = fond
		style.border_color = bord
		b.add_theme_stylebox_override(etat, style)
	b.pressed.connect(func() -> void: donner_verdict(points))
	b.set_meta("points", points)
	_rangee_verdict.add_child(b)
	boutons_verdict.append(b)


## verdict() : elle a donné ses points ; la carte se ferme (la scène principale range la boîte).
func donner_verdict(points: float) -> void:
	if not visible or not revele:
		return
	Voix.arreter()
	if animation:
		animation.arreter()
	visible = false
	type_carte = ""
	# « À revoir » (ou « Presque rien ») : un son neutre, jamais un son d'échec. La dictée l'a
	# déjà joué à la validation.
	if not en_dictee:
		Sons.jouer("juste" if points >= 1.0 else "a_revoir")
	verdict_donne.emit(points)


## Le bouton de verdict qui donne `points` (tests).
func bouton_pour(points: float) -> Button:
	for b in boutons_verdict:
		if is_equal_approx(float(b.get_meta("points")), points):
			return b
	return null


# --- Fin de la session -------------------------------------------------------------------

## L'écran de fin (resultats()) : `r` vient de SeRappeler.terminer().
func ouvrir_resultats(r: Dictionary, nom_liste: String) -> void:
	_preparer()
	type_carte = "resultats"
	bouton_ecouter.visible = false
	bouton_fermer.visible = true
	bouton_fermer.text = "Continuer"
	bouton_fermer.icon = null
	bouton_rejouer_session.visible = true
	_lieu.text = nom_liste
	var parfait: bool = r.get("parfait", false)
	_ajouter(StyleJeu.titre("Parfait !" if parfait else "Bien joué !", 56))
	# Le score et son unité sur une ligne : « 11 / 12 points ».
	var ligne_score := HBoxContainer.new()
	ligne_score.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne_score.add_theme_constant_override("separation", 14)
	var score := StyleJeu.titre("%s / %d" % [ReglesRappel.points_texte(r["points"]), r["total"]], 52)
	score.add_theme_color_override("font_color", StyleJeu.TEXTE)
	score.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	score.autowrap_mode = TextServer.AUTOWRAP_OFF
	ligne_score.add_child(score)
	textes.append(score.text)
	var unite := ("point" if float(r["points"]) <= 1.0 else "points") if r["type"] == "revision" \
			else ("mot su" if float(r["points"]) <= 1.0 else "mots sus")
	var sous := StyleJeu.texte(unite, 32, StyleJeu.TEXTE_DOUX)
	sous.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sous.size_flags_vertical = Control.SIZE_SHRINK_END
	sous.autowrap_mode = TextServer.AUTOWRAP_OFF
	ligne_score.add_child(sous)
	textes.append(sous.text)
	_contenu.add_child(ligne_score)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 14)
	rangee.add_child(StyleJeu.image_icone("star", 56, OR))
	var gain := StyleJeu.texte("+%d étoiles gagnées" % int(r["etoiles"]), 40, Color(0.78, 0.5, 0.05))
	gain.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gain.autowrap_mode = TextServer.AUTOWRAP_OFF
	rangee.add_child(gain)
	textes.append(gain.text)
	_contenu.add_child(rangee)
	# Temps par séance : « +5 min » discret (r["minutes"], donné par la scène principale).
	if int(r.get("minutes", 0)) > 0:
		_ajouter(StyleJeu.minutes_gagnees(int(r["minutes"])))
	if str(r.get("ligne_niveau", "")) != "":
		_encadre_niveau(r)
	if not r.get("monte", false) and not (r.get("coffres", []) as Array).is_empty():
		# Mots sans faute : un coffre rare par paquet, sans niveau gagné.
		var boite_coffre := _encadre(Color(1.0, 0.95, 0.78), OR)
		for c: Dictionary in r["coffres"]:
			_ligne_coffre(boite_coffre.get_child(0), c)
	if not r["a_retravailler"].is_empty():
		var boite := _encadre(Color(1.0, 0.94, 0.88), Color(0.95, 0.66, 0.4))
		var dedans: VBoxContainer = boite.get_child(0)
		var titre := StyleJeu.texte("À retravailler (%d)" % r["a_retravailler"].size(), 34, Color(0.7, 0.36, 0.1))
		dedans.add_child(titre)
		textes.append(titre.text)
		for e: Dictionary in r["a_retravailler"]:
			var ligne := StyleJeu.texte(e["titre"], 32)
			dedans.add_child(ligne)
			textes.append(ligne.text)
			if e["detail"] != "":
				var detail := StyleJeu.texte(e["detail"], 30, StyleJeu.TEXTE_DOUX)
				dedans.add_child(detail)
				textes.append(detail.text)
		var aide := StyleJeu.texte("Leurs objets ont un repère orange dans la maison.", 30, StyleJeu.TEXTE_DOUX)
		dedans.add_child(aide)
		textes.append(aide.text)
	else:
		var tout := _ajouter(StyleJeu.titre("Tout est là !", 40))
		tout.add_theme_color_override("font_color", StyleJeu.VERT)
	# Liste Ninja : la montée scintillante ; niveau gagné : la petite fanfare ; sinon les étoiles.
	_montrer("ninja" if r.get("ninja", false) else ("niveau" if r.get("monte", false) else "etoiles"))
	if int(r.get("minutes", 0)) > 0:
		StyleJeu.annoncer_minutes(self, 2.6 if r.get("monte", false) and not r.get("ninja", false) else StyleJeu.DELAI_SON_MINUTES)


func _encadre(fond: Color, bord: Color) -> PanelContainer:
	var boite := PanelContainer.new()
	boite.add_theme_stylebox_override("panel", StyleJeu.encadre(fond, bord))
	var dedans := VBoxContainer.new()
	dedans.add_theme_constant_override("separation", 10)
	boite.add_child(dedans)
	_contenu.add_child(boite)
	return boite


func _encadre_niveau(r: Dictionary) -> void:
	var monte: bool = r.get("monte", false)
	if not monte:
		var calme := _ajouter(StyleJeu.texte(r["ligne_niveau"], 32, StyleJeu.TEXTE_DOUX))
		calme.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var boite := _encadre(Color(1.0, 0.95, 0.78), OR)
	var dedans: VBoxContainer = boite.get_child(0)
	dedans.alignment = BoxContainer.ALIGNMENT_CENTER
	var titre := StyleJeu.titre(r["ligne_niveau"], 46)
	titre.add_theme_color_override("font_color", Color(0.62, 0.38, 0.02))
	dedans.add_child(titre)
	textes.append(titre.text)
	if str(r.get("sous_titre", "")) != "":
		var sous := StyleJeu.titre(r["sous_titre"], 32)
		sous.add_theme_color_override("font_color", StyleJeu.TEXTE_DOUX)
		dedans.add_child(sous)
		textes.append(sous.text)
	if str(r.get("meuble", "")) != "":
		var meuble := StyleJeu.titre("Nouveau meuble : %s, rangé dans ton sac" % Recompenses.nom_meuble(r["meuble"]), 32)
		dedans.add_child(meuble)
		textes.append(meuble.text)
	if r.get("ninja", false):
		var dore := StyleJeu.titre("Ta maison devient dorée !", 32)
		dedans.add_child(dore)
		textes.append(dore.text)
	for c: Dictionary in r.get("coffres", []):
		_ligne_coffre(dedans, c)


func _ligne_coffre(dedans: VBoxContainer, c: Dictionary) -> void:
	var coffre := StyleJeu.titre("Coffre rare : +%d étoiles et %s, dans ton sac" % [c["etoiles"], ObjetsATrouver.NOMS.get(c["objet"], c["objet"])], 32)
	dedans.add_child(coffre)
	textes.append(coffre.text)
