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
## Propositions entre crochets (PLAN, Journal, « Propositions entre crochets ») : le QCM montre toutes
## les propositions écrites (2 colonnes jusqu'à 6, puis 3) ; le relier a la colonne « Propositions »,
## dont une tuile resservie reste à toucher, marquée d'un vert léger ; la question trouvée s'écrit
## remplie (« Il a un chat. »).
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


## Le haut de l'écran ; un lieu long (« …, et 3 autres · Fait 0/10 ») en plus petit, sur une ligne.
func _mettre_entete() -> void:
	_haut.text = _entete
	_haut.add_theme_font_size_override("font_size", 30 if _entete.length() <= 56 else (26 if _entete.length() <= 68 else 22))


func _maj_etoiles() -> void:
	_etoiles.text = str(Sauvegarde.etoiles())


# --- QCM --------------------------------------------------------------------------------

func afficher_qcm() -> void:
	_vider()
	ecran = "qcm"
	var c := partie.carte_actuelle()
	_mettre_entete()
	_maj_etoiles()
	var consigne := _ajouter(StyleJeu.texte("Choisis la bonne réponse", 30, StyleJeu.TEXTE_DOUX))
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var question := _ajouter(StyleJeu.titre(c["q"], 44 if str(c["q"]).length() < 60 else 36))
	question.name = "Question"
	# Propositions écrites par les parents : toutes sont montrées (2 colonnes jusqu'à 6, puis 3, plus petites).
	var n := partie.choix.size()
	var grille := GridContainer.new()
	grille.columns = 3 if n > 6 else 2
	grille.add_theme_constant_override("h_separation", 26)
	grille.add_theme_constant_override("v_separation", 22)
	grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_contenu.add_child(grille)
	for i in partie.choix.size():
		var texte: String = partie.choix[i]
		var b := _bulle(texte)
		if n > 6:
			b.custom_minimum_size = Vector2(340, 96)
		elif n > 4:
			b.custom_minimum_size = Vector2(480, 100)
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
	_mettre_entete()
	var reutilisables := partie.reutilisables
	var consigne := _ajouter(StyleJeu.texte("Relie chaque question à une proposition : elle peut servir plusieurs fois" if reutilisables
			else "Relie chaque question à sa réponse", 28 if reutilisables else 32, StyleJeu.TEXTE_DOUX))
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var colonnes := HBoxContainer.new()
	colonnes.alignment = BoxContainer.ALIGNMENT_CENTER
	colonnes.add_theme_constant_override("separation", 40)
	_contenu.add_child(colonnes)
	var ids: Array = partie.ids_manche()
	var cles_r: Array = partie.reponses_manche.keys()
	# 4 ou 5 questions : tuiles plus serrées ; des phrases longues : un peu plus petites, sur une
	# colonne plus large (5 phrases de deux lignes et 7 propositions tiennent sur l'écran, 820 px).
	var nombreuses := ids.size() > 3
	var longues := ids.any(func(id: int) -> bool: return str(partie.cartes[id]["q"]).length() > 40)
	for cote in ["q", "r"]:
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 10 if nombreuses else 14)
		colonne.custom_minimum_size.x = (600 if longues else 520) if cote == "q" else 420
		colonnes.add_child(colonne)
		var titre := StyleJeu.titre("Questions" if cote == "q" else ("Propositions" if reutilisables else "Réponses"), 32)
		titre.add_theme_color_override("font_color", StyleJeu.TEXTE_DOUX)
		colonne.add_child(titre)
		var boite: Container = colonne
		# Beaucoup de propositions : deux colonnes de tuiles plus basses (tout tient sur l'écran).
		var serre: bool = cote == "r" and cles_r.size() > 5
		if serre:
			var grille := GridContainer.new()
			grille.columns = 2
			grille.add_theme_constant_override("h_separation", 14)
			grille.add_theme_constant_override("v_separation", 12)
			colonne.add_child(grille)
			boite = grille
		for cle in PartieCartes.melanger(ids if cote == "q" else cles_r, partie.alea):
			var texte: String = partie.cartes[cle]["q"] if cote == "q" else partie.reponses_manche[cle]
			var taille := 30
			if cote == "q" and longues:
				taille = 24 if nombreuses else 26
			var b := StyleJeu.bouton(texte, taille)
			b.name = "Tuile_%s_%d" % [cote, cle]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			# Hauteurs réglées pour que 5 questions et 6 propositions tiennent sur l'écran (820 px).
			b.custom_minimum_size = Vector2(203 if serre else 0, 72 if serre else (76 if nombreuses else 92))
			if serre:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var k: int = cle
			b.pressed.connect(func() -> void: toucher(cote, k))
			boite.add_child(b)
			tuiles["%s:%d" % [cote, cle]] = b
			textes.append(texte)


## La question avec sa réponse, une fois reliée : le trou « __ » rempli (« Il a un chat. »), sinon
## « question : réponse ».
static func question_remplie(q: String, a: String) -> String:
	var trou := RegEx.create_from_string("_{2,}")
	var m := trou.search(q)
	if m:
		return q.substr(0, m.get_start()) + a + q.substr(m.get_end())
	return "%s : %s" % [q, a]


## Le style d'une tuile au repos : une proposition déjà servie garde une marque légère.
func _repos(cote: String, cle: int) -> void:
	var b: Button = tuiles["%s:%d" % [cote, cle]]
	if not is_instance_valid(b) or b.disabled:
		return
	_style_tuile(b, "servie" if cote == "r" and partie.utilisees.has(cle) else "")


## tap() : elle touche une tuile.
func toucher(cote: String, id: int) -> Dictionary:
	if ecran != "paires":
		return {}
	var avant: Dictionary = partie.choisie.duplicate()
	var r := partie.toucher(cote, id)
	match r.get("etat", ""):
		"choisie":
			if not avant.is_empty():
				_repos(avant["cote"], avant["id"])
			_style_tuile(tuiles["%s:%d" % [cote, id]], "choisie")
		"lachee":
			_repos(cote, id)
		"fausse":
			var tq: Button = tuiles["q:%d" % r["q"]]
			var tr: Button = tuiles["r:%d" % r["r"]]
			_style_tuile(tq, "fausse")
			_style_tuile(tr, "fausse")
			var rq: int = r["q"]
			var rr: int = r["r"]
			_plus_tard(0.65, func() -> void:
				if is_instance_valid(tq):
					_repos("q", rq)
				if is_instance_valid(tr):
					_repos("r", rr))
		"trouvee":
			var tq: Button = tuiles["q:%d" % r["q"]]
			_style_tuile(tq, "trouvee")
			tq.disabled = true
			tq.text = question_remplie(partie.cartes[r["q"]]["q"], partie.reponses_manche[r["r"]])
			var tr: Button = tuiles["r:%d" % r["r"]]
			if partie.reutilisables:
				# Une proposition peut resservir : marquée légèrement, toujours à toucher.
				_style_tuile(tr, "servie")
			else:
				_style_tuile(tr, "trouvee")
				tr.disabled = true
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
		"servie":
			fond = Color(0.93, 0.98, 0.93)
			bord = Color(VERT_BORD, 0.55)
	_colorer(b, fond, bord)
	if etat == "" or etat == "servie":
		for e in ["normal", "hover", "pressed", "focus"]:
			var style := (b.get_theme_stylebox(e) as StyleBoxFlat)
			style.set_border_width_all(4)
