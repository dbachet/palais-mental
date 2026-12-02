class_name ChoixPorte
extends CanvasLayer
## Devant la porte d'une maison qui a une liste (étape 4 ; PLAN §3, « les trois façons de jouer ») :
## un petit panneau à gros boutons. « Découvrir » est ouvert ; « Se rappeler » et « Le coffre »
## sont montrés grisés avec « bientôt » (étape 5). « Pas maintenant » referme le panneau.
## Le monde est figé pendant le choix (c'est la scène principale qui s'en charge).

## Le mode choisi (« decouvrir »), ou "" si elle ne veut pas entrer.
signal choisi(mode: String)

var maison := 0
var bouton_decouvrir: Button
var bouton_rappel: Button
var bouton_coffre: Button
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
	cadre.offset_top = -330
	cadre.offset_bottom = 330
	add_child(cadre)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 16)
	pile.alignment = BoxContainer.ALIGNMENT_CENTER
	cadre.add_child(pile)
	_titre = StyleJeu.titre("", 40)
	pile.add_child(_titre)
	_liste = StyleJeu.titre("", 32)
	_liste.add_theme_color_override("font_color", StyleJeu.TEXTE_DOUX)
	pile.add_child(_liste)
	bouton_decouvrir = StyleJeu.bouton("Découvrir", 38, true, "search")
	bouton_decouvrir.name = "Decouvrir"
	bouton_decouvrir.custom_minimum_size.y = 100
	bouton_decouvrir.pressed.connect(func() -> void: _choisir("decouvrir"))
	pile.add_child(bouton_decouvrir)
	bouton_rappel = StyleJeu.bouton("Se rappeler · bientôt", 32, false, "lock")
	bouton_rappel.name = "SeRappeler"
	bouton_rappel.disabled = true
	pile.add_child(bouton_rappel)
	bouton_coffre = StyleJeu.bouton("Le coffre · bientôt", 32, false, "lock")
	bouton_coffre.name = "Coffre"
	bouton_coffre.disabled = true
	pile.add_child(bouton_coffre)
	bouton_annuler = StyleJeu.bouton("Pas maintenant", 30)
	bouton_annuler.name = "Annuler"
	bouton_annuler.pressed.connect(func() -> void: _choisir(""))
	pile.add_child(bouton_annuler)


## Montre le choix pour la maison `n`, dont la liste est `l` (Listes.liste_de_maison()).
func ouvrir(n: int, nom_maison: String, l: Dictionary) -> void:
	maison = n
	_titre.text = nom_maison
	_liste.text = "%s · %s" % [l.get("nom", ""), Listes.NOMS_TYPES.get(l.get("type", ""), "")]
	visible = true


func est_ouvert() -> bool:
	return visible


func _choisir(mode: String) -> void:
	if not visible:
		return
	visible = false
	choisi.emit(mode)
