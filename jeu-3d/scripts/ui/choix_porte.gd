class_name ChoixPorte
extends CanvasLayer
## Devant la porte d'une maison qui a une liste (étapes 4 et 5 ; PLAN §3, « les trois façons de
## jouer ») : un petit panneau à gros boutons : « Apprendre », « Interrogation » (les noms de l'app
## web ; d'abord « Découvrir » et « Se rappeler », retour de Damien sur l'iPad), « M'interroger sur
## ceux-là » s'il y a des éléments à revoir (seulement ceux-là, sans changement de niveau d'une
## révision), « Le coffre » (grisé avec une phrase courte si aucun jeu ne se joue avec
## cette liste, par exemple une liste de mots), « Pas maintenant ».
## Le monde est figé pendant le choix (c'est la scène principale qui s'en charge).

## Le mode choisi (« decouvrir », « rappel », « rappel_revoir », « coffre »), ou "".
signal choisi(mode: String)

var maison := 0
var bouton_decouvrir: Button
var bouton_rappel: Button
var bouton_revoir: Button
var bouton_coffre: Button
## Sous « Le coffre » grisé : pourquoi.
var raison_coffre: Label
var bouton_annuler: Button

var _titre: Label
var _liste: Label


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var voile := ColorRect.new()
	voile.color = Color(0.3, 0.2, 0.3, 0.35)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var cadre := PanelContainer.new()
	cadre.name = "Cadre"
	cadre.add_theme_stylebox_override("panel", StyleJeu.encadre(StyleJeu.FOND, StyleJeu.ROSE))
	cadre.set_anchors_preset(Control.PRESET_CENTER)
	cadre.offset_left = -330
	cadre.offset_right = 330
	cadre.offset_top = -395
	cadre.offset_bottom = 395
	add_child(cadre)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 12)
	pile.alignment = BoxContainer.ALIGNMENT_CENTER
	cadre.add_child(pile)
	_titre = StyleJeu.titre("", 40)
	pile.add_child(_titre)
	_liste = StyleJeu.titre("", 32)
	_liste.add_theme_color_override("font_color", StyleJeu.TEXTE_DOUX)
	pile.add_child(_liste)
	bouton_decouvrir = StyleJeu.bouton("Apprendre", 38, true, "search")
	bouton_decouvrir.name = "Decouvrir"
	bouton_decouvrir.custom_minimum_size.y = 100
	bouton_decouvrir.pressed.connect(func() -> void: _choisir("decouvrir"))
	pile.add_child(bouton_decouvrir)
	bouton_rappel = StyleJeu.bouton("Interrogation", 36, true, "arrow_rotate")
	bouton_rappel.name = "Interrogation"
	bouton_rappel.custom_minimum_size.y = 96
	bouton_rappel.pressed.connect(func() -> void: _choisir("rappel"))
	pile.add_child(bouton_rappel)
	bouton_revoir = StyleJeu.bouton("M'interroger sur ceux-là", 32, false, "arrow_rotate")
	bouton_revoir.name = "Revoir"
	bouton_revoir.pressed.connect(func() -> void: _choisir("rappel_revoir"))
	# Orange doux, comme les repères des éléments à revoir.
	for etat in ["normal", "hover", "focus"]:
		var style := (bouton_revoir.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.bg_color = Color(1.0, 0.92, 0.82)
		style.border_color = Color(1.0, 0.6, 0.25)
		bouton_revoir.add_theme_stylebox_override(etat, style)
	pile.add_child(bouton_revoir)
	bouton_coffre = StyleJeu.bouton("Le coffre", 36, true, "star")
	bouton_coffre.name = "Coffre"
	bouton_coffre.custom_minimum_size.y = 96
	bouton_coffre.pressed.connect(func() -> void: _choisir("coffre"))
	pile.add_child(bouton_coffre)
	raison_coffre = StyleJeu.texte("", 28, StyleJeu.TEXTE_DOUX)
	raison_coffre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile.add_child(raison_coffre)
	bouton_annuler = StyleJeu.bouton("Pas maintenant", 30)
	bouton_annuler.name = "Annuler"
	bouton_annuler.pressed.connect(func() -> void: _choisir(""))
	pile.add_child(bouton_annuler)


## Montre le choix pour la maison `n`, dont la liste est `l` (Listes.liste_de_maison()).
func ouvrir(n: int, nom_maison: String, l: Dictionary) -> void:
	maison = n
	_titre.text = nom_maison
	_liste.text = "%s · %s · %s" % [l.get("nom", ""), Listes.NOMS_TYPES.get(l.get("type", ""), ""), Listes.nom_niveau(n)]
	var a_revoir := Listes.a_revoir(n).size()
	bouton_revoir.visible = a_revoir > 0
	bouton_revoir.text = "M'interroger sur ceux-là (%d à revoir)" % a_revoir
	var raison_qcm := PartieCartes.raison_pas_jouable(l, PartieCartes.QCM)
	var raison_paires := PartieCartes.raison_pas_jouable(l, PartieCartes.PAIRES)
	bouton_coffre.disabled = raison_qcm != "" and raison_paires != ""
	raison_coffre.text = raison_paires if bouton_coffre.disabled else ""
	raison_coffre.visible = bouton_coffre.disabled
	visible = true


func est_ouvert() -> bool:
	return visible


func _choisir(mode: String) -> void:
	if not visible:
		return
	visible = false
	choisi.emit(mode)
