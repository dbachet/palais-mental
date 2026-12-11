class_name EcranExercice
extends CanvasLayer
## L'écran plein écran des listes « QCM », « Relier les réponses » et « QCM + relier » (types de listes,
## demande de Damien, déc. 2026), quand le monde est figé. Il sert à l'Interrogation dans la maison et
## à l'enquête de l'école (ouvrir()) ; il remplace le coffre de l'étape 5 (retiré), dont il garde
## l'allure et les règles (PartieCartes, portées de js/jeux-cartes.js) :
## - QCM : en haut le lieu (« Une pomme, sur l'oreiller · Fait 3/9 ») ou l'indice ; la question
##   (« Écouter »), 4 grosses bulles ; juste : la bulle devient verte, on continue tout seul ;
##   fausse : la bonne bulle devient verte, la touchée rose, et « Continuer » (elle lit la bonne
##   réponse, puis continue quand elle veut) ;
## - relier : deux colonnes (questions, réponses) ; toucher une question puis sa réponse ; une paire
##   trouvée devient verte ; une erreur clignote doucement ; la manche finie, on continue tout seul ;
## - « Plus tard » ferme sans rien noter (signal `fermee`) ; à la fin, l'écran se ferme et `fini`
##   donne les réponses, qui sont notées par SeRappeler (ou l'enquête) : pas d'étoile ni de boîte ici.
## Pas de chronomètre.

signal fermee
## Fin de l'exercice : `resultats` (identifiant -> juste du premier coup), `jeu` (« qcm », « paires »).
signal fini(resultats: Dictionary, jeu: String)

const VERT_FOND := Color(0.84, 0.96, 0.84)
const VERT_BORD := Color(0.36, 0.7, 0.42)
const ROSE_FOND := Color(1.0, 0.86, 0.86)
const ROSE_BORD := Color(0.9, 0.45, 0.5)
const OR := Color(1.0, 0.76, 0.25)
## Délai avant la suite après une bonne réponse, et après une manche finie (secondes).
const DELAI_SUIVANTE := 1.1
const DELAI_MANCHE := 0.9

## « qcm », « paires » ; "" quand fermé.
var ecran := ""
var liste: Dictionary = {}
var partie: PartieCartes
var bouton_fermer: Button
var bouton_suivant: Button
var bouton_ecouter: Button
var bulles: Array[Button] = []
## Relier : "q:3" / "r:3" -> tuile.
var tuiles := {}
var textes: PackedStringArray = []
## Mettre à 0 dans les tests : la suite vient tout de suite (pas de minuterie).
var delai := 1.0

var _contenu: VBoxContainer
var _haut: Label
var _etoiles: Label
var _bas: HBoxContainer
var _jeton := 0
var _entete := ""


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var racine := Control.new()
	racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(racine)
	var fond := ColorRect.new()
	fond.color = StyleJeu.FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	racine.add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right"]:
		marges.add_theme_constant_override("margin_" + cote, 40)
	marges.add_theme_constant_override("margin_top", 20)
	marges.add_theme_constant_override("margin_bottom", 24)
	racine.add_child(marges)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	marges.add_child(pile)
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 16)
	pile.add_child(tete)
	_haut = StyleJeu.texte("", 30, StyleJeu.TEXTE_DOUX)
	_haut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(_haut)
	var etoile := StyleJeu.image_icone("star", 40, OR)
	tete.add_child(etoile)
	_etoiles = StyleJeu.texte("0", 32)
	_etoiles.autowrap_mode = TextServer.AUTOWRAP_OFF
	_etoiles.size_flags_horizontal = Control.SIZE_SHRINK_END
	tete.add_child(_etoiles)
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pile.add_child(defile)
	DefilementTactile.installer(defile)
	var colonne := VBoxContainer.new()
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	defile.add_child(colonne)
	defile.resized.connect(func() -> void: colonne.custom_minimum_size.y = defile.size.y)
	_contenu = VBoxContainer.new()
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenu.add_theme_constant_override("separation", 20)
	colonne.add_child(_contenu)
	_bas = HBoxContainer.new()
	_bas.alignment = BoxContainer.ALIGNMENT_CENTER
	_bas.add_theme_constant_override("separation", 28)
	pile.add_child(_bas)
	bouton_ecouter = StyleJeu.bouton("Écouter", 32, false, "sound")
	bouton_ecouter.name = "Ecouter"
	bouton_ecouter.pressed.connect(ecouter)
	_bas.add_child(bouton_ecouter)
	bouton_suivant = StyleJeu.bouton("Continuer", 34, true)
	bouton_suivant.name = "Suivant"
	bouton_suivant.custom_minimum_size.x = 260
	bouton_suivant.pressed.connect(suivant)
	_bas.add_child(bouton_suivant)
	bouton_fermer = StyleJeu.bouton("Plus tard", 32)
	bouton_fermer.name = "PlusTard"
	bouton_fermer.pressed.connect(fermer)
	_bas.add_child(bouton_fermer)


func est_ouvert() -> bool:
	return visible


## « Plus tard » : rien n'est noté.
func fermer() -> void:
	if not visible:
		return
	_jeton += 1
	Voix.arreter()
	visible = false
	ecran = ""
	fermee.emit()


func _vider() -> void:
	_jeton += 1
	Voix.arreter()
	for enfant in _contenu.get_children():
		_contenu.remove_child(enfant)
		enfant.queue_free()
	bulles.clear()
	tuiles.clear()
	textes = PackedStringArray()
	bouton_suivant.visible = false
	bouton_ecouter.visible = false
	bouton_fermer.visible = true


func _ajouter(etiquette: Label) -> Label:
	_contenu.add_child(etiquette)
	textes.append(etiquette.text)
	return etiquette


## Exécute `fn` après `secondes` (monde en pause compris), seulement si rien n'a changé entre-temps.
func _plus_tard(secondes: float, fn: Callable) -> void:
	if delai <= 0.0:
		fn.call()
		return
	var jeton := _jeton
	get_tree().create_timer(secondes * delai, true).timeout.connect(func() -> void:
		if jeton == _jeton and visible:
			fn.call())


## Ouvre l'exercice : le QCM de la carte `ids[0]`, ou une manche de relier sur les cartes `ids`, de la
## liste `l` (Listes.liste_de_maison()) ; `entete` : le haut de l'écran. Faux si le jeu ne se joue pas
## avec cette liste (rien ne s'ouvre).
func ouvrir(l: Dictionary, jeu: String, ids: Array, entete: String, graine := -1) -> bool:
	var p := PartieCartes.new()
	if not p.commencer_avec(l, jeu, ids.slice(0, 1) if jeu == PartieCartes.QCM else ids, null, graine):
		return false
	liste = l
	partie = p
	_entete = entete
	if jeu == PartieCartes.PAIRES:
		afficher_paires()
	else:
		afficher_qcm()
	visible = true
	Sons.jouer("carte")
	return true


func _finir() -> void:
	if not visible:
		return
	var r := partie.resultats()
	var jeu := partie.jeu
	_jeton += 1
	Voix.arreter()
	visible = false
	ecran = ""
	fini.emit(r, jeu)


func _maj_etoiles() -> void:
	_etoiles.text = str(Sauvegarde.etoiles())


# --- QCM --------------------------------------------------------------------------------

func afficher_qcm() -> void:
	_vider()
	ecran = "qcm"
	var c := partie.carte_actuelle()
	_haut.text = _entete
	_maj_etoiles()
	var consigne := _ajouter(StyleJeu.texte("Choisis la bonne réponse", 30, StyleJeu.TEXTE_DOUX))
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var question := _ajouter(StyleJeu.titre(c["q"], 44 if str(c["q"]).length() < 60 else 36))
	question.name = "Question"
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 26)
	grille.add_theme_constant_override("v_separation", 22)
	grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_contenu.add_child(grille)
	for i in partie.choix.size():
		var texte: String = partie.choix[i]
		var b := _bulle(texte)
		b.name = "Bulle%d" % i
		b.pressed.connect(func() -> void: choisir(i))
		grille.add_child(b)
		bulles.append(b)
		textes.append(texte)
	bouton_ecouter.visible = true


func _bulle(texte: String) -> Button:
	var b := StyleJeu.bouton(texte, 34 if texte.length() <= 22 else 28)
	b.custom_minimum_size = Vector2(480, 120)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := (b.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.set_corner_radius_all(60)
		if etat == "disabled":
			style.bg_color = Color(1.0, 0.99, 0.97)
			style.border_color = Color(0.88, 0.84, 0.86)
		b.add_theme_stylebox_override(etat, style)
	b.add_theme_color_override("font_disabled_color", Color(StyleJeu.TEXTE, 0.6))
	return b


func _colorer(b: Button, fond: Color, bord: Color) -> void:
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := (b.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.bg_color = fond
		style.border_color = bord
		style.set_border_width_all(6)
		b.add_theme_stylebox_override(etat, style)
	b.add_theme_color_override("font_disabled_color", StyleJeu.TEXTE)


func ecouter() -> void:
	if ecran != "qcm" or partie == null:
		return
	var c := partie.carte_actuelle()
	if not c.is_empty():
		Voix.dire(c["q"], "fr-FR")


## choose() : elle touche la bulle `i`.
func choisir(i: int) -> Dictionary:
	if ecran != "qcm":
		return {}
	var r := partie.repondre(i)
	if r.is_empty():
		return r
	for k in bulles.size():
		bulles[k].disabled = true
		if k == r["bonne"]:
			_colorer(bulles[k], VERT_FOND, VERT_BORD)
		elif k == i:
			_colorer(bulles[k], ROSE_FOND, ROSE_BORD)
	bouton_fermer.visible = false
	if r["ok"]:
		Sons.jouer("juste")
		_plus_tard(DELAI_SUIVANTE, suivant)
	else:
		# Après une erreur : un son neutre ; elle lit la bonne réponse, puis continue quand elle veut.
		Sons.jouer("a_revoir")
		bouton_suivant.visible = true
	return r


## « Continuer » (ou tout seul après une bonne réponse) : l'exercice est fini.
func suivant() -> void:
	if ecran == "qcm" and partie.repondu:
		_finir()


# --- Relier -----------------------------------------------------------------------------------

func afficher_paires() -> void:
	_vider()
	ecran = "paires"
	_maj_etoiles()
	_haut.text = _entete
	var consigne := _ajouter(StyleJeu.texte("Relie chaque question à sa réponse", 32, StyleJeu.TEXTE_DOUX))
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var colonnes := HBoxContainer.new()
	colonnes.alignment = BoxContainer.ALIGNMENT_CENTER
	colonnes.add_theme_constant_override("separation", 40)
	_contenu.add_child(colonnes)
	var ids: Array = partie.ids_manche()
	for cote in ["q", "r"]:
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 14)
		colonne.custom_minimum_size.x = 520 if cote == "q" else 420
		colonnes.add_child(colonne)
		var titre := StyleJeu.titre("Questions" if cote == "q" else "Réponses", 32)
		titre.add_theme_color_override("font_color", StyleJeu.TEXTE_DOUX)
		colonne.add_child(titre)
		for id in PartieCartes.melanger(ids, partie.alea):
			var carte: Dictionary = partie.cartes[id]
			var texte: String = carte["q"] if cote == "q" else carte["a"]
			var b := StyleJeu.bouton(texte, 30 if texte.length() <= 40 else 26)
			b.name = "Tuile_%s_%d" % [cote, id]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(0, 92)
			b.pressed.connect(func() -> void: toucher(cote, id))
			colonne.add_child(b)
			tuiles["%s:%d" % [cote, id]] = b
			textes.append(texte)


## tap() : elle touche une tuile.
func toucher(cote: String, id: int) -> Dictionary:
	if ecran != "paires":
		return {}
	var avant: Dictionary = partie.choisie.duplicate()
	var r := partie.toucher(cote, id)
	match r.get("etat", ""):
		"choisie":
			if not avant.is_empty():
				_style_tuile(tuiles["%s:%d" % [avant["cote"], avant["id"]]], "")
			_style_tuile(tuiles["%s:%d" % [cote, id]], "choisie")
		"lachee":
			_style_tuile(tuiles["%s:%d" % [cote, id]], "")
		"fausse":
			var tq: Button = tuiles["q:%d" % r["q"]]
			var tr: Button = tuiles["r:%d" % r["r"]]
			_style_tuile(tq, "fausse")
			_style_tuile(tr, "fausse")
			_plus_tard(0.65, func() -> void:
				if is_instance_valid(tq) and not tq.disabled:
					_style_tuile(tq, "")
				if is_instance_valid(tr) and not tr.disabled:
					_style_tuile(tr, ""))
		"trouvee":
			for cle in ["q:%d" % r["q"], "r:%d" % r["r"]]:
				_style_tuile(tuiles[cle], "trouvee")
				(tuiles[cle] as Button).disabled = true
			Sons.jouer("juste")
			if partie.manche_finie():
				bouton_fermer.visible = false
				_plus_tard(DELAI_MANCHE, _finir)
	return r


func _style_tuile(b: Button, etat: String) -> void:
	var fond := Color(1.0, 0.99, 0.97)
	var bord := StyleJeu.ROSE
	match etat:
		"choisie":
			fond = Color(1.0, 0.84, 0.9)
			bord = StyleJeu.ROSE_VIF
		"fausse":
			fond = ROSE_FOND
			bord = ROSE_BORD
		"trouvee":
			fond = VERT_FOND
			bord = VERT_BORD
	_colorer(b, fond, bord)
	if etat == "":
		for e in ["normal", "hover", "pressed", "focus"]:
			var style := (b.get_theme_stylebox(e) as StyleBoxFlat)
			style.set_border_width_all(4)
