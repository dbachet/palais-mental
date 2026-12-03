class_name PanneauTemps
extends CanvasLayer
## Le temps de jeu du jour (étape 7), en un petit panneau calme à gros boutons. Plus rien ne
## s'achète (règle de Damien du 2 déc. 2026) : une séance terminée dans une maison de révision
## donne 5 minutes de plus (45 minutes par jour au plus), et le panneau le propose :
## - « fin » : le temps vient de finir dans Ma maison. Message gentil, la phrase de la séance,
##   puis « Retour sur la place » ;
## - « ferme » : devant Ma maison, le temps est déjà fini. « Aller réviser » (sur la place, près
##   des maisons de révision), « Aller à l'atelier » (l'atelier ne consomme pas de temps), « D'accord » ;
## - « info » : en touchant le temps restant. Le temps qui reste et la règle des séances.
## La révision reste toujours ouverte : le message le rappelle.
## Le monde est figé pendant ce panneau (c'est la scène principale qui s'en charge).

## L'action choisie : « reviser » (sur la place), « place », « atelier », « continuer ».
signal choisi(action: String)

var mode := ""
var bouton_reviser: Button
var bouton_atelier: Button
var bouton_ok: Button

var _titre: Label
var _texte: Label
var _raison: Label


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var voile := ColorRect.new()
	voile.color = Color(0.3, 0.2, 0.3, 0.35)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var cadre := PanelContainer.new()
	cadre.name = "Cadre"
	cadre.add_theme_stylebox_override("panel", StyleJeu.encadre(StyleJeu.FOND, StyleJeu.ROSE))
	# Au centre, à la hauteur de son contenu.
	cadre.custom_minimum_size = Vector2(760, 0)
	cadre.set_anchors_preset(Control.PRESET_CENTER)
	cadre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cadre.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(cadre)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	pile.alignment = BoxContainer.ALIGNMENT_CENTER
	cadre.add_child(pile)
	_titre = StyleJeu.titre("", 40)
	_titre.name = "Titre"
	pile.add_child(_titre)
	_texte = StyleJeu.texte("", 30)
	_texte.name = "Texte"
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile.add_child(_texte)
	_raison = StyleJeu.texte("", 28, StyleJeu.TEXTE_DOUX)
	_raison.name = "Raison"
	_raison.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile.add_child(_raison)
	bouton_reviser = StyleJeu.bouton("Aller réviser", 32, false, "search")
	bouton_reviser.name = "Reviser"
	bouton_reviser.pressed.connect(func() -> void: _choisir("reviser"))
	pile.add_child(bouton_reviser)
	bouton_atelier = StyleJeu.bouton("Aller à l'atelier", 32)
	bouton_atelier.name = "Atelier"
	bouton_atelier.pressed.connect(func() -> void: _choisir("atelier"))
	pile.add_child(bouton_atelier)
	bouton_ok = StyleJeu.bouton("", 34, true, "checkmark")
	bouton_ok.name = "Ok"
	bouton_ok.custom_minimum_size.y = 96
	bouton_ok.pressed.connect(func() -> void: _choisir("place" if mode == "fin" else "continuer"))
	pile.add_child(bouton_ok)


## Ouvre le panneau dans le mode `m` (« fin », « ferme » ou « info »).
func ouvrir(m: String) -> void:
	mode = m
	visible = true
	var gain := TempsJeu.minutes_a_gagner()
	bouton_reviser.visible = m == "ferme" and gain > 0
	bouton_atelier.visible = m == "ferme"
	match m:
		"fin":
			_titre.text = "C'est l'heure de te reposer"
			_texte.text = "Tu as bien joué dans ta maison aujourd'hui. Les autres maisons restent ouvertes pour réviser."
			bouton_ok.text = "Retour sur la place"
		"ferme":
			_titre.text = "Ma maison se repose"
			_texte.text = "Le temps de jeu est fini pour aujourd'hui. Les autres maisons restent ouvertes pour réviser."
			bouton_ok.text = "D'accord"
		_:
			_titre.text = "Ton temps de jeu"
			var r := TempsJeu.restant()
			_texte.text = "Il te reste moins d'une minute aujourd'hui." if r < 60.0 \
					else "Il te reste %d minutes aujourd'hui." % int(ceil(r / 60.0))
			bouton_ok.text = "Continuer"
	_raison.text = raison(gain, m == "info")
	_raison.visible = _raison.text != ""
	Sons.jouer("reveler" if m != "info" else "bouton")


## La phrase sous le texte : une séance donne du temps (`gain` : minutes qu'elle donnerait), ou
## c'est fini pour aujourd'hui. `info` : en touchant le temps restant (il en reste).
static func raison(gain: int, info := false) -> String:
	if gain <= 0:
		return "Tu as déjà tout le temps possible pour aujourd'hui." if info else "Tu as assez joué pour aujourd'hui. À demain !"
	if info:
		return "Chaque séance terminée dans une autre maison te donne %d minutes de plus (%d minutes par jour au plus)." % [
				gain, int(TempsJeu.reglages()["max"])]
	return "Termine une séance dans une autre maison : elle te donne %d minutes de plus." % gain


func fermer() -> void:
	visible = false


func _choisir(action: String) -> void:
	visible = false
	choisi.emit(action)
