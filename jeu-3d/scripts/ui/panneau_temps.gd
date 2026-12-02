class_name PanneauTemps
extends CanvasLayer
## Le temps de jeu du jour (étape 7), en un petit panneau calme à gros boutons :
## - « fin » : le temps vient de finir dans Ma maison. Message gentil, puis « Retour sur la
##   place » (ou +5 min pour 5 étoiles, si c'est encore possible aujourd'hui) ;
## - « ferme » : devant Ma maison, le temps est déjà fini. « +5 min », « Aller à l'atelier »
##   (l'atelier ne consomme pas de temps, comme dans l'app web), « D'accord » ;
## - « info » : en touchant le temps restant. Le temps qui reste et « +5 min ».
## Les phrases reprennent celles de l'app web (raisonTexte() de js/recompenses.js). La révision
## reste toujours ouverte : le message le rappelle.
## Le monde est figé pendant ce panneau (c'est la scène principale qui s'en charge).

## L'action choisie : « acheter », « place », « atelier », « continuer ».
signal choisi(action: String)

var mode := ""
var bouton_acheter: Button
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
	bouton_acheter = StyleJeu.bouton("", 32, false, "star")
	bouton_acheter.name = "Acheter"
	bouton_acheter.pressed.connect(func() -> void: _choisir("acheter"))
	pile.add_child(bouton_acheter)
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
	var achat := TempsJeu.achat_possible()
	bouton_acheter.text = "+%d min pour %d étoiles" % [Reglages.TEMPS_JEU_ACHAT_MINUTES, Reglages.TEMPS_JEU_ACHAT_PRIX]
	bouton_acheter.visible = achat["ok"]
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
	_raison.text = raison(achat)
	if m == "info" and achat.get("raison") == "max":
		_raison.text = "Tu as déjà tout le temps possible pour aujourd'hui."
	_raison.visible = _raison.text != ""
	Sons.jouer("reveler" if m != "info" else "bouton")


## La phrase sous le texte (raisonTexte() de l'app web).
static func raison(achat: Dictionary) -> String:
	if achat["ok"]:
		return "Tu peux ajouter %d minutes pour %d étoiles." % [Reglages.TEMPS_JEU_ACHAT_MINUTES, Reglages.TEMPS_JEU_ACHAT_PRIX]
	if achat.get("raison") == "max":
		return "Tu as assez joué pour aujourd'hui. À demain !"
	return "Il faut %d étoiles pour %d minutes de plus. Va apprendre un peu, et reviens !" % [
			Reglages.TEMPS_JEU_ACHAT_PRIX, Reglages.TEMPS_JEU_ACHAT_MINUTES]


func fermer() -> void:
	visible = false


func _choisir(action: String) -> void:
	visible = false
	choisi.emit(action)
