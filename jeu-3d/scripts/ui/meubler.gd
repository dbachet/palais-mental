class_name Meubler
extends CanvasLayer
## Décorer Ma maison (jeu libre, étape 7 ; PLAN §3) : la pièce vue de haut, sa grille, et à droite
## ce qu'elle peut poser (vignettes à gros doigts, sans texte à lire sauf la consigne).
## - Choisir une vignette, puis **toucher une case** : l'objet y est posé (« taper pour poser »).
## - **Glisser** un objet posé vers une autre case : il y va (« glisser pour déplacer »).
## - **Garder le doigt** sur un objet posé : la case se remplit d'orange, puis il retourne à droite
##   (« appui long pour ranger »).
## - Toucher un objet posé : il tourne d'un quart de tour.
## Le monde est figé pendant la décoration (joystick caché), mais c'est du jeu libre : le temps de
## jeu du jour tourne (TempsJeu, condition donnée par la scène principale).
## La pièce a sa propre caméra, de haut, décalée vers la gauche pour laisser la place au panneau.

signal ferme

const LARGEUR_PANNEAU := 400
## Au-delà de ce déplacement du doigt (unités d'interface), c'est un glissé, pas un toucher.
const SEUIL_GLISSER := 14.0
## Durée de l'appui long pour ranger (s).
const DUREE_RANGER := 0.6

var maison: MaMaison
## L'élément choisi dans le panneau (« offert:id »…), ou "".
var choix := ""
var camera: Camera3D

var _ouvert := false
var _camera_avant: Camera3D
var _joueuse: Node3D
var _zone: Control
var _grille_vignettes: GridContainer
var _consigne: Label
var _temps: Label
var bouton_fini: Button
## Le doigt posé : { position, case, objet (indice ou -1), duree, glisse }, ou {}.
var _doigt := {}


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_construire()
	TempsJeu.temps_change.connect(func(_r: float) -> void: _mettre_a_jour_temps())


func est_ouvert() -> bool:
	return _ouvert


## Ouvre la décoration de `m` ; `monde` reçoit la caméra de haut (le monde est déjà figé) ;
## `joueuse` est cachée pendant la décoration.
func ouvrir(m: MaMaison, monde: Node3D, joueuse: Node3D = null) -> void:
	if _ouvert or m == null:
		return
	maison = m
	_ouvert = true
	visible = true
	choix = ""
	_doigt = {}
	maison.afficher_grille(true)
	_camera_avant = get_viewport().get_camera_3d()
	camera = Camera3D.new()
	camera.name = "CameraDecorer"
	camera.fov = 46.0
	monde.add_child(camera)
	var centre := maison.interieur.global_position
	camera.look_at_from_position(centre + Vector3(0, 10.6, 3.6), centre + Vector3(0, 0, 0.45))
	# La pièce à gauche, le panneau à droite.
	camera.h_offset = 1.45
	camera.make_current()
	# La joueuse est cachée : vue de haut, elle masquerait les cases.
	_joueuse = joueuse
	if is_instance_valid(_joueuse):
		_joueuse.visible = false
	_remplir()
	_mettre_a_jour_consigne()
	_mettre_a_jour_temps()


func fermer() -> void:
	if not _ouvert:
		return
	_ouvert = false
	visible = false
	_doigt = {}
	if is_instance_valid(maison):
		maison.apercu(-1, Vector2i.ZERO)
		maison.afficher_grille(false)
	if is_instance_valid(camera):
		camera.queue_free()
	if is_instance_valid(_joueuse):
		_joueuse.visible = true
	if is_instance_valid(_camera_avant):
		_camera_avant.make_current()
	ferme.emit()


# ---------------------------------------------------------------------------------------
# Le doigt sur la pièce
# ---------------------------------------------------------------------------------------

## La case sous le point d'écran `p`, ou Vector2i(-1, -1).
func case_a_l_ecran(p: Vector2) -> Vector2i:
	if not is_instance_valid(camera):
		return Vector2i(-1, -1)
	var origine := camera.project_ray_origin(p)
	var direction := camera.project_ray_normal(p)
	if absf(direction.y) < 0.001:
		return Vector2i(-1, -1)
	var sol := maison.interieur.global_position.y
	var t := (sol - origine.y) / direction.y
	if t <= 0.0:
		return Vector2i(-1, -1)
	var point := maison.interieur.to_local(origine + direction * t)
	return maison.case_de(point)


## Le point d'écran du centre de la case `c` (tests, captures).
func ecran_de_case(c: Vector2i) -> Vector2:
	return camera.unproject_position(maison.interieur.to_global(maison.centre_case(c)))


func appui(p: Vector2) -> void:
	if not _ouvert:
		return
	var c := case_a_l_ecran(p)
	_doigt = {"position": p, "case": c, "objet": maison.objet_en(c) if c.x >= 0 else -1, "duree": 0.0, "glisse": false}
	maison.surligner(c, c.x >= 0 and (maison.case_libre(c) or _doigt["objet"] >= 0))


func glisser(p: Vector2) -> void:
	if _doigt.is_empty():
		return
	if not _doigt["glisse"] and p.distance_to(_doigt["position"]) > SEUIL_GLISSER * _echelle():
		_doigt["glisse"] = true
	if _doigt["glisse"] and _doigt["objet"] >= 0:
		var c := case_a_l_ecran(p)
		var possible: bool = c == maison.objets[_doigt["objet"]]["case"] or maison.case_libre(c)
		maison.surligner(c, possible)
		# L'objet suit le doigt, de case libre en case libre.
		if possible:
			maison.apercu(_doigt["objet"], c)


func relacher(p: Vector2) -> void:
	if _doigt.is_empty():
		return
	var d := _doigt
	_doigt = {}
	maison.surligner(Vector2i(-1, -1))
	maison.apercu(-1, Vector2i.ZERO)
	var c := case_a_l_ecran(p)
	if d["objet"] >= 0:
		if d["glisse"]:
			if c.x >= 0 and maison.deplacer(d["objet"], c):
				Sons.jouer("bouton")
			else:
				_dire("Cette case est prise.")
		else:
			maison.tourner(d["objet"])
			Sons.jouer("bouton")
		_mettre_a_jour_consigne()
		return
	if d["glisse"] or c.x < 0 or c != d["case"]:
		return
	if not maison.case_libre(c):
		_dire("On ne peut rien poser ici.")
		return
	if choix == "":
		_dire("Choisis d'abord un objet, à droite.")
		return
	if maison.poser(choix, c):
		Sons.jouer("trouve")
		if maison.disponibles(choix) <= 0:
			choix = ""
		_remplir()
		_mettre_a_jour_consigne()


## Fait passer le temps de l'appui (appui long : ranger).
func avancer(delta: float) -> void:
	if _doigt.is_empty() or _doigt["glisse"] or _doigt["objet"] < 0:
		return
	_doigt["duree"] = float(_doigt["duree"]) + delta
	var force := float(_doigt["duree"]) / DUREE_RANGER
	maison.surligner(_doigt["case"], true, force)
	if force >= 1.0:
		var cle := maison.ranger(_doigt["objet"])
		_doigt = {}
		maison.surligner(Vector2i(-1, -1))
		Sons.jouer("reveler")
		_remplir()
		_dire("Rangé à droite : %s." % MaMaison.nom(cle))


func _process(delta: float) -> void:
	if _ouvert:
		avancer(delta)


func _zone_entree(evenement: InputEvent) -> void:
	# Le toucher arrive aussi en souris imitée : on n'écoute que la souris (un seul doigt suffit).
	if evenement is InputEventMouseButton and evenement.button_index == MOUSE_BUTTON_LEFT:
		if evenement.pressed:
			appui(evenement.position)
		else:
			relacher(evenement.position)
	elif evenement is InputEventMouseMotion and (evenement.button_mask & MOUSE_BUTTON_MASK_LEFT):
		glisser(evenement.position)


func _echelle() -> float:
	return get_viewport().get_visible_rect().size.y / 820.0


# ---------------------------------------------------------------------------------------
# Le panneau
# ---------------------------------------------------------------------------------------

## Choisit un élément de l'inventaire (une vignette).
func choisir(cle: String) -> void:
	if maison.disponibles(cle) <= 0:
		return
	choix = "" if choix == cle else cle
	_remplir()
	_mettre_a_jour_consigne()


func _construire() -> void:
	_zone = Control.new()
	_zone.name = "Piece"
	_zone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zone.offset_right = -LARGEUR_PANNEAU - 12
	_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_zone.gui_input.connect(_zone_entree)
	add_child(_zone)
	var panneau := PanelContainer.new()
	panneau.name = "Panneau"
	var style := StyleJeu.encadre(Color(StyleJeu.FOND, 0.97), StyleJeu.ROSE)
	style.set_content_margin_all(16)
	panneau.add_theme_stylebox_override("panel", style)
	panneau.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panneau.offset_left = -LARGEUR_PANNEAU - 12
	panneau.offset_right = -12
	panneau.offset_top = 12
	# Assez haut pour ne pas cacher le rouage discret de l'espace parents, en bas à droite.
	panneau.offset_bottom = -92
	add_child(panneau)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	panneau.add_child(colonne)
	var titre := StyleJeu.titre("Décorer", 40)
	colonne.add_child(titre)
	_temps = StyleJeu.texte("", 26, StyleJeu.TEXTE_DOUX)
	_temps.name = "Temps"
	_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_temps)
	_consigne = StyleJeu.texte("", 28)
	_consigne.name = "Consigne"
	_consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consigne.custom_minimum_size = Vector2(0, 118)
	_consigne.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	colonne.add_child(_consigne)
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	_grille_vignettes = GridContainer.new()
	_grille_vignettes.name = "Vignettes"
	_grille_vignettes.columns = 2
	_grille_vignettes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grille_vignettes.add_theme_constant_override("h_separation", 10)
	_grille_vignettes.add_theme_constant_override("v_separation", 10)
	defilement.add_child(_grille_vignettes)
	bouton_fini = StyleJeu.bouton("J'ai fini", 32, true, "checkmark")
	bouton_fini.name = "Fini"
	bouton_fini.pressed.connect(fermer)
	colonne.add_child(bouton_fini)


func _remplir() -> void:
	for enfant in _grille_vignettes.get_children():
		_grille_vignettes.remove_child(enfant)
		enfant.queue_free()
	var inventaire := maison.inventaire()
	if inventaire.is_empty():
		var vide := StyleJeu.texte("Rien à poser pour l'instant.", 28, StyleJeu.TEXTE_DOUX)
		_grille_vignettes.add_child(vide)
		return
	# Ce qu'on peut encore poser d'abord ; ce qui est déjà tout posé ensuite (grisé).
	var a_poser := inventaire.filter(func(e: Dictionary) -> bool: return int(e["libres"]) > 0)
	var poses := inventaire.filter(func(e: Dictionary) -> bool: return int(e["libres"]) <= 0)
	for e: Dictionary in a_poser + poses:
		_grille_vignettes.add_child(_vignette(e))


func _vignette(e: Dictionary) -> Button:
	var cle: String = e["cle"]
	var b := StyleJeu.bouton(str(e["libres"]), 26, cle == choix)
	b.name = "Vignette_" + cle.replace(":", "_")
	b.set_meta("cle", cle)
	b.custom_minimum_size = Vector2(176, 160)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var image := MaMaison.vignette(cle)
	b.icon = image if image else StyleJeu.icone_png("star")
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 104)
	for etat in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color", "icon_disabled_color"]:
		b.add_theme_color_override(etat, Color.WHITE if image else StyleJeu.ROSE)
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := (b.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 8
		sb.content_margin_bottom = 4
		if cle == choix:
			sb.border_color = StyleJeu.ROSE_VIF
			sb.set_border_width_all(7)
		b.add_theme_stylebox_override(etat, sb)
	b.disabled = int(e["libres"]) <= 0
	b.pressed.connect(choisir.bind(cle))
	return b


func _mettre_a_jour_consigne() -> void:
	if choix != "":
		_consigne.text = "Touche une case pour poser %s." % MaMaison.nom(choix)
	elif maison and not maison.objets.is_empty():
		_consigne.text = "Choisis un objet. Glisse pour déplacer, garde le doigt pour ranger."
	else:
		_consigne.text = "Choisis un objet, puis touche une case."


func _dire(texte: String) -> void:
	_consigne.text = texte


func _mettre_a_jour_temps() -> void:
	if _temps:
		_temps.text = TempsJeu.texte()


## La vignette de l'élément `cle` dans le panneau (tests), ou null.
func vignette_de(cle: String) -> Button:
	for b in _grille_vignettes.get_children():
		if b is Button and b.get_meta("cle", "") == cle:
			return b
	return null
