class_name JeuCoffre
extends CanvasLayer
## Les jeux du coffre (étape 5), plein écran, quand le monde est figé :
## - le choix : « QCM » et « Paires », proposés seulement si la liste s'y prête (playable()) ;
##   sinon grisés, avec une phrase courte (« Il faut au moins 4 réponses différentes »,
##   « Les mots se révisent en se rappelant ») ;
## - QCM : la question (« Écouter »), 4 grosses bulles ; juste : la bulle devient verte, une étoile,
##   on passe à la suite ; fausse : la bonne bulle devient verte, la touchée rose, et « Suivant »
##   (elle lit la bonne réponse, puis continue quand elle veut) ;
## - paires : deux colonnes (questions et réponses, ou mots et traductions) ; toucher une
##   question puis sa réponse ; une paire trouvée devient verte ; une erreur clignote doucement ;
## - la fin : réponses justes du premier coup, étoiles, « À revoir », « Encore une partie »,
##   « Changer de jeu », « Fermer ».
## Pas de chronomètre. La logique est dans PartieCartes ; les boîtes passent par l'autoload Listes.

signal fermee

const VERT_FOND := Color(0.84, 0.96, 0.84)
const VERT_BORD := Color(0.36, 0.7, 0.42)
const ROSE_FOND := Color(1.0, 0.86, 0.86)
const ROSE_BORD := Color(0.9, 0.45, 0.5)
const OR := Color(1.0, 0.76, 0.25)
## Délai avant la carte suivante après une bonne réponse, et avant la manche suivante (secondes).
const DELAI_SUIVANTE := 1.1
const DELAI_MANCHE := 0.9

## « menu », « qcm », « paires », « resultats » ; "" quand fermé.
var ecran := ""
var maison := 0
var liste: Dictionary = {}
var partie: PartieCartes
var bouton_qcm: Button
var bouton_paires: Button
var bouton_fermer: Button
var bouton_suivant: Button
var bouton_ecouter: Button
var bulles: Array[Button] = []
## Paires : "q:3" / "r:3" -> tuile.
var tuiles := {}
var textes: PackedStringArray = []
## Mettre à 0 dans les tests : la suite vient tout de suite (pas de minuterie).
var delai := 1.0
## Minutes de jeu gagnées par la dernière partie terminée (temps par séance), 0 au plafond.
var minutes_gagnees := 0

var _contenu: VBoxContainer
var _haut: Label
var _etoiles: Label
var _bas: HBoxContainer
var _jeton := 0
## Le « magasin » de la partie : étoiles dans la Sauvegarde, boîtes dans Listes.
var _magasin: Magasin
## La partie déjà comptée comme séance (une seule fois, même si l'écran de fin revient).
var _partie_comptee: PartieCartes


## Relie PartieCartes à la sauvegarde : étoiles et boîtes de la maison.
class Magasin:
	extends RefCounted
	var maison := 0

	func ajouter_etoiles(n: int) -> void:
		Sauvegarde.ajouter_etoiles(n)

	func regler_boite(id: int, boite: int) -> bool:
		return Listes.regler_boite(maison, id, boite)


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
	bouton_suivant = StyleJeu.bouton("Suivant", 34, true)
	bouton_suivant.name = "Suivant"
	bouton_suivant.custom_minimum_size.x = 260
	bouton_suivant.pressed.connect(suivant)
	_bas.add_child(bouton_suivant)
	bouton_fermer = StyleJeu.bouton("Fermer", 32, false, "cross")
	bouton_fermer.name = "Fermer"
	bouton_fermer.pressed.connect(fermer)
	_bas.add_child(bouton_fermer)


func est_ouvert() -> bool:
	return visible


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
	bouton_fermer.text = "Fermer"


func _ajouter(etiquette: Label) -> Label:
	_contenu.add_child(etiquette)
	textes.append(etiquette.text)
	return etiquette


## Un petit son doux (autoload Sons).
func _jouer(son: String) -> void:
	Sons.jouer(son)


## Exécute `fn` après `secondes` (monde en pause compris), seulement si rien n'a changé entre-temps.
func _plus_tard(secondes: float, fn: Callable) -> void:
	if delai <= 0.0:
		fn.call()
		return
	var jeton := _jeton
	get_tree().create_timer(secondes * delai, true).timeout.connect(func() -> void:
		if jeton == _jeton and visible:
			fn.call())


# --- Le choix du jeu ----------------------------------------------------------------------

## Ouvre le coffre de la maison `n` (liste `l` de Listes.liste_de_maison()).
func ouvrir(n: int, l: Dictionary) -> void:
	maison = n
	liste = l
	_magasin = Magasin.new()
	_magasin.maison = n
	afficher_menu()
	visible = true
	_jouer("coffre")


func afficher_menu() -> void:
	_vider()
	ecran = "menu"
	_haut.text = "Le coffre · %s" % liste.get("nom", "")
	_etoiles.text = str(Sauvegarde.etoiles())
	_ajouter(StyleJeu.titre("Le coffre", 60))
	var sous := _ajouter(StyleJeu.texte("Choisis un jeu.", 34, StyleJeu.TEXTE_DOUX))
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if liste.get("type") == "langue":
		var echauffement := _ajouter(StyleJeu.texte("Un échauffement : il rapporte des étoiles sans changer tes niveaux.", 30, StyleJeu.TEXTE_DOUX))
		echauffement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 40)
	_contenu.add_child(rangee)
	bouton_qcm = _tuile_jeu(rangee, "QCM", "Choisis la bonne réponse", PartieCartes.QCM)
	bouton_paires = _tuile_jeu(rangee, "Paires", "Relie chaque question à sa réponse", PartieCartes.PAIRES)


func _tuile_jeu(rangee: HBoxContainer, nom: String, consigne: String, jeu: String) -> Button:
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 10)
	pile.custom_minimum_size.x = 400
	rangee.add_child(pile)
	var b := StyleJeu.bouton(nom, 44, true)
	b.name = "Jeu" + nom
	b.custom_minimum_size = Vector2(400, 130)
	b.pressed.connect(func() -> void: commencer(jeu))
	pile.add_child(b)
	var raison := PartieCartes.raison_pas_jouable(liste, jeu)
	b.disabled = raison != ""
	var texte := StyleJeu.texte(raison if raison != "" else (consigne if liste.get("type") != "langue" or jeu == PartieCartes.QCM
			else "Relie chaque mot à sa traduction"), 30, StyleJeu.TEXTE_DOUX)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile.add_child(texte)
	textes.append(nom)
	textes.append(texte.text)
	return b


## start() : une partie de `jeu` (« qcm » ou « paires »).
func commencer(jeu: String, graine := -1) -> bool:
	partie = PartieCartes.new()
	if not partie.commencer(liste, jeu, _magasin, graine):
		return false
	if jeu == PartieCartes.PAIRES:
		afficher_paires()
	else:
		afficher_qcm()
	return true


func _maj_etoiles() -> void:
	_etoiles.text = str(Sauvegarde.etoiles())


# --- QCM --------------------------------------------------------------------------------

func afficher_qcm() -> void:
	_vider()
	ecran = "qcm"
	var c := partie.carte_actuelle()
	_haut.text = "On la revoit" if partie.revient() else "QCM · carte %d/%d" % [mini(partie.faites + 1, partie.total), partie.total]
	_maj_etoiles()
	var langue: bool = liste.get("type") == "langue"
	var vers := Reglages.LANGUES.get(str(liste.get("langue_vers", "fr")), Reglages.LANGUES["fr"]) as Dictionary
	var consigne := _ajouter(StyleJeu.texte("Choisis la traduction en %s" % vers["nom"] if langue else "Choisis la bonne réponse", 30, StyleJeu.TEXTE_DOUX))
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
	# Liste de langue qui ne dit pas sa langue de départ : la question n'est pas lue.
	bouton_ecouter.visible = not langue or FormatLangue.dire_langue_de(liste)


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
	if c.is_empty():
		return
	if liste.get("type") == "langue" and not FormatLangue.dire_langue_de(liste):
		return
	var de := Reglages.LANGUES.get(str(liste.get("langue_de", "fr")), Reglages.LANGUES["fr"]) as Dictionary
	Voix.dire(c["q"], de["voix"] if liste.get("type") == "langue" else "fr-FR")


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
	_maj_etoiles()
	if r["ok"]:
		_jouer("juste")
		_plus_tard(DELAI_SUIVANTE, suivant)
	else:
		# Après une erreur : un son neutre ; elle lit la bonne réponse, puis continue quand elle veut.
		_jouer("a_revoir")
		bouton_suivant.visible = true
	return r


## next() : la carte suivante, ou la fin.
func suivant() -> void:
	if ecran != "qcm":
		return
	if partie.suivante():
		afficher_qcm()
	else:
		afficher_resultats()


# --- Paires ---------------------------------------------------------------------------------

func afficher_paires() -> void:
	_vider()
	ecran = "paires"
	_maj_etoiles()
	var manche := " · manche %d/%d" % [partie.manche + 1, partie.manches.size()] if partie.manches.size() > 1 else ""
	_haut.text = "Paires%s · paire %d/%d" % [manche, mini(partie.faites + 1, partie.total), partie.total]
	var langue: bool = liste.get("type") == "langue"
	var consigne := _ajouter(StyleJeu.texte(("Relie chaque mot à sa traduction" if langue else "Relie chaque question à sa réponse"), 32, StyleJeu.TEXTE_DOUX))
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var colonnes := HBoxContainer.new()
	colonnes.alignment = BoxContainer.ALIGNMENT_CENTER
	colonnes.add_theme_constant_override("separation", 40)
	_contenu.add_child(colonnes)
	var de := Reglages.LANGUES.get(str(liste.get("langue_de", "en")), Reglages.LANGUES["fr"]) as Dictionary
	var vers := Reglages.LANGUES.get(str(liste.get("langue_vers", "fr")), Reglages.LANGUES["fr"]) as Dictionary
	var titres := [str(de["nom"]).capitalize(), str(vers["nom"]).capitalize()] if langue else ["Questions", "Réponses"]
	var ids: Array = partie.ids_manche()
	for cote in ["q", "r"]:
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 14)
		colonne.custom_minimum_size.x = 520 if cote == "q" else 420
		colonnes.add_child(colonne)
		var titre := StyleJeu.titre(titres[0] if cote == "q" else titres[1], 32)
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
			_jouer("juste")
			_maj_etoiles()
			_haut.text = _haut.text.left(_haut.text.rfind("paire")) + "paire %d/%d" % [mini(partie.faites + 1, partie.total), partie.total]
			if partie.manche_finie():
				_plus_tard(DELAI_MANCHE, manche_suivante)
	return r


func manche_suivante() -> void:
	if ecran != "paires":
		return
	if partie.manche_suivante():
		afficher_paires()
	else:
		afficher_resultats()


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


# --- Fin -----------------------------------------------------------------------------------

func afficher_resultats() -> void:
	_vider()
	ecran = "resultats"
	_maj_etoiles()
	var nom := "QCM" if partie.jeu == PartieCartes.QCM else "Paires"
	_haut.text = "%s · %s" % [nom, liste.get("nom", "")]
	var parfait := partie.a_revoir.is_empty()
	_ajouter(StyleJeu.titre("Parfait !" if parfait else "Bien joué !", 60))
	_ajouter(StyleJeu.titre("%d / %d" % [partie.justes, partie.total], 52))
	var unite := ("paire" if partie.jeu == PartieCartes.PAIRES else "réponse") + ("s" if partie.justes > 1 else "")
	var trouve := ("trouvée" if partie.jeu == PartieCartes.PAIRES else "juste") + ("s" if partie.justes > 1 else "")
	var sous := _ajouter(StyleJeu.texte("%s %s du premier coup" % [unite, trouve], 30, StyleJeu.TEXTE_DOUX))
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gagnees := partie.etoiles + partie.bonus
	if gagnees > 0:
		var gain := _ajouter(StyleJeu.titre("+%d étoiles gagnées" % gagnees, 40))
		gain.add_theme_color_override("font_color", Color(0.78, 0.5, 0.05))
	# Temps par séance : une partie du coffre terminée est une séance (+5 min, 45 par jour au plus).
	if partie != _partie_comptee:
		_partie_comptee = partie
		minutes_gagnees = TempsJeu.gagner_seance()
	if minutes_gagnees > 0:
		_ajouter(StyleJeu.minutes_gagnees(minutes_gagnees))
	if partie.devenue_ninja:
		var ninja := _ajouter(StyleJeu.titre("Liste Ninja ! Tu connais toutes les cartes de cette liste.", 36))
		ninja.add_theme_color_override("font_color", Color(0.62, 0.38, 0.02))
	if not partie.a_revoir.is_empty():
		var boite := PanelContainer.new()
		boite.add_theme_stylebox_override("panel", StyleJeu.encadre(Color(1.0, 0.94, 0.88), Color(0.95, 0.66, 0.4)))
		var dedans := VBoxContainer.new()
		dedans.add_theme_constant_override("separation", 8)
		boite.add_child(dedans)
		var titre := StyleJeu.texte("À revoir (%d)" % partie.a_revoir.size(), 34, Color(0.7, 0.36, 0.1))
		dedans.add_child(titre)
		textes.append(titre.text)
		for id in partie.a_revoir:
			var c: Dictionary = partie.cartes[id]
			var q := StyleJeu.texte(c["q"], 30)
			dedans.add_child(q)
			var a := StyleJeu.texte("Réponse : %s" % c["a"], 30, StyleJeu.TEXTE_DOUX)
			dedans.add_child(a)
			textes.append(q.text)
			textes.append(a.text)
		_contenu.add_child(boite)
	else:
		var aucune := _ajouter(StyleJeu.titre("Aucune erreur !", 40))
		aucune.add_theme_color_override("font_color", StyleJeu.VERT)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 28)
	var encore := StyleJeu.bouton("Encore une partie", 32, true, "arrow_rotate")
	encore.name = "Encore"
	var jeu := partie.jeu
	encore.pressed.connect(func() -> void: commencer(jeu))
	rangee.add_child(encore)
	var changer := StyleJeu.bouton("Changer de jeu", 32)
	changer.name = "Changer"
	changer.pressed.connect(afficher_menu)
	rangee.add_child(changer)
	_contenu.add_child(rangee)
	_jouer("etoiles")
	if minutes_gagnees > 0:
		StyleJeu.annoncer_minutes(self)
