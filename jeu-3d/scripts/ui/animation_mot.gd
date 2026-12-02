class_name AnimationMot
extends Control
## Le mot qui s'anime lettre par lettre, comme prepareWordAnimation() / startWordAnimation() de
## js/app.js (branche `monde-virtuel`) :
## - au départ, toutes les lettres sont grises (#B9B5CC), à leur taille ;
## - toutes les `vitesse` secondes, la lettre suivante devient active : elle grandit (×1,6, avec le
##   petit rebond de smoothPulse : 1 → 1,7 → 1,55 → 1,6 en 0,5 s) et passe au rose vif (#E8479A),
##   avec un halo rose ; elle le reste (stopWordAnimation ne retire pas « active ») ;
## - une espace devient « ␣ » quand elle est active (dessiné en traits : la police du jeu n'a pas
##   ce caractère sur l'iPad).
## Le dessin est fait à la main (_draw) : un conteneur remettrait l'échelle des lettres à 1.
## Le temps avance dans _process (le nœud tourne aussi quand le monde est en pause), ou par
## avancer() dans les tests.

signal finie

## Secondes par lettre (curseur de 0,5 à 2, AppState.animationSpeed).
var vitesse := 1.5
## Taille de la police au repos (réduite pour que le mot tienne en largeur).
var taille_max := 76
var mot := ""
## Vrai pendant l'animation (AppState.isAnimating).
var en_cours := false

var _temps := 0.0
var _lettres := PackedStringArray()
var _police: Font


func _ready() -> void:
	_police = get_theme_default_font()
	custom_minimum_size.y = 200
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Prépare le mot : toutes les lettres grises, rien d'actif.
func preparer(nouveau_mot: String) -> void:
	mot = nouveau_mot
	_lettres = PackedStringArray()
	for i in mot.length():
		_lettres.append(mot[i])
	_temps = -1.0
	en_cours = false
	queue_redraw()


func demarrer() -> void:
	_temps = 0.0
	en_cours = true
	set_process(true)
	queue_redraw()


## Arrête l'animation : les lettres déjà actives le restent.
func arreter() -> void:
	en_cours = false


## Remet toutes les lettres en gris et relance (replayWord(), avec ses 200 ms de pause).
func rejouer() -> void:
	preparer(mot)
	get_tree().create_timer(0.2, true).timeout.connect(func() -> void:
		if is_inside_tree() and _temps < 0.0:
			demarrer())


## Nombre de lettres déjà actives.
func lettres_actives() -> int:
	if _temps < 0.0:
		return 0
	return mini(_lettres.size(), int(floor(_temps / vitesse + 0.0001)) + 1)


## Fait avancer le temps de l'animation (tests).
func avancer(secondes: float) -> void:
	if not en_cours:
		return
	_temps += secondes
	if _temps >= (_lettres.size() - 1) * vitesse + 0.5:
		en_cours = false
		finie.emit()
	queue_redraw()


func _process(delta: float) -> void:
	if en_cours:
		avancer(delta)


## Échelle d'une lettre activée depuis `age` secondes (smoothPulse, puis scale(1.6)).
static func echelle(age: float) -> float:
	if age < 0.0:
		return 1.0
	var t := age / 0.5
	if t >= 1.0:
		return 1.6
	if t < 0.3:
		return lerpf(1.0, 1.7, _rebond(t / 0.3))
	if t < 0.6:
		return lerpf(1.7, 1.55, (t - 0.3) / 0.3)
	return lerpf(1.55, 1.6, (t - 0.6) / 0.4)


static func _rebond(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


## Taille de police qui fait tenir le mot dans la largeur (chaque lettre réserve sa place agrandie).
func _taille_police() -> int:
	var taille := taille_max
	var largeur := maxf(size.x - 40.0, 200.0)
	while taille > 34 and _largeur_mot(taille) > largeur:
		taille -= 4
	return taille


func _place(lettre: String, taille: int) -> float:
	var l := lettre if lettre != " " else "n"
	return _police.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x * 1.62 + taille * 0.05


func _largeur_mot(taille: int) -> float:
	var total := 0.0
	for l in _lettres:
		total += _place(l, taille)
	return total


func _draw() -> void:
	if _lettres.is_empty() or _police == null:
		return
	var taille := _taille_police()
	var x := (size.x - _largeur_mot(taille)) * 0.5
	var milieu := size.y * 0.5
	var montee := _police.get_ascent(taille)
	var descente := _police.get_descent(taille)
	for i in _lettres.size():
		var place := _place(_lettres[i], taille)
		var age := _temps - i * vitesse if _temps >= 0.0 else -1.0
		var active := age >= 0.0
		var lettre := _lettres[i]
		if lettre == " ":
			if active:
				_dessiner_espace(Vector2(x + place * 0.5, milieu), taille, echelle(age), couleur_lettre(age))
			lettre = ""
		if lettre != "":
			var s := echelle(age)
			var couleur := couleur_lettre(age)
			var largeur := _police.get_string_size(lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
			var centre := Vector2(x + place * 0.5, milieu)
			draw_set_transform(centre, 0.0, Vector2(s, s))
			var origine := Vector2(-largeur * 0.5, (montee - descente) * 0.5)
			if active:
				# Le halo rose (text-shadow: 0 0 24px rgba(232, 71, 154, 0.55)), en contour doux.
				var force := clampf(age / 0.3, 0.0, 1.0)
				draw_string_outline(_police, origine, lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 12,
						Color(StyleJeu.ROSE_VIF, 0.08 * force))
				draw_string_outline(_police, origine, lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 5,
						Color(StyleJeu.ROSE_VIF, 0.12 * force))
			draw_string(_police, origine, lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		x += place


## « ␣ » : un petit crochet couché sous la ligne.
func _dessiner_espace(centre: Vector2, taille: int, s: float, couleur: Color) -> void:
	var l := taille * 0.28 * s
	var bas := centre.y + taille * 0.3 * s
	var h := taille * 0.14 * s
	draw_polyline(PackedVector2Array([Vector2(centre.x - l, bas - h), Vector2(centre.x - l, bas),
			Vector2(centre.x + l, bas), Vector2(centre.x + l, bas - h)]), couleur, maxf(3.0, taille * 0.07), true)


## Couleur d'une lettre : gris, puis rose vif en 0,3 s une fois active (transition: color 0.3s).
static func couleur_lettre(age: float) -> Color:
	if age < 0.0:
		return StyleJeu.GRIS_LETTRE
	return StyleJeu.GRIS_LETTRE.lerp(StyleJeu.ROSE_VIF, clampf(age / 0.3, 0.0, 1.0))


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_RESIZED:
		queue_redraw()
