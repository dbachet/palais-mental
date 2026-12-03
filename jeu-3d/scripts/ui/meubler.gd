class_name Meubler
extends CanvasLayer
## Décorer Ma maison (jeu libre, étape 7 ; PLAN §3) : la pièce vue de haut, sa grille, et à droite
## ce qu'elle peut poser (vignettes à gros doigts, sans texte à lire sauf la consigne).
## - Choisir une vignette, puis **toucher une case** : l'objet y est posé (« taper pour poser »).
##   Un petit objet (gourmandise, livres, lampe…) touché sur une table, une étagère ou le lit se pose
##   sur le dessus (MaMaison.place_libre()).
## - **Glisser** un objet posé vers une autre case : il y va (« glisser pour déplacer »).
## - **Garder le doigt** sur un objet posé : la case se remplit d'orange, puis il retourne à droite
##   (« appui long pour ranger »).
## - Toucher un objet posé : il tourne d'un quart de tour.
## Le monde est figé pendant la décoration (joystick caché), mais c'est du jeu libre : le temps de
## jeu du jour tourne (TempsJeu, condition donnée par la scène principale).
## La pièce a sa propre caméra, de haut, décalée vers la gauche pour laisser la place au panneau.
## Deux pièces (demande de l'enfant) : la vue de haut et la grille sont celles de la pièce où elle
## est ; deux gros boutons « Pièce 1 » et « Pièce 2 », en haut à gauche, passent à l'autre pièce
## sans marcher (la caméra glisse doucement au-dessus du mur).
## Lot « Sac à dos, valise, cuisine et salle de bain » : les vignettes sont rangées par catégories
## (CatalogueDeco.CATEGORIES : salon, chambre, cuisine, salle de bain, petits objets, gourmandises),
## une rangée de six onglets à images sous le temps ; le nom de la catégorie est écrit dessous.

signal ferme

const LARGEUR_PANNEAU := 400
## Au-delà de ce déplacement du doigt (unités d'interface), c'est un glissé, pas un toucher.
const SEUIL_GLISSER := 14.0
## Durée de l'appui long pour ranger (s).
const DUREE_RANGER := 0.6

var maison: MaMaison
## La pièce décorée (indice dans Interieur.salles).
var piece := 0
## Les boutons « Pièce 1 », « Pièce 2 » (cachés s'il n'y a qu'une pièce).
var selecteur: HBoxContainer
var boutons_pieces: Array[Button] = []
## L'élément choisi dans le panneau (« offert:id »…), ou "".
var choix := ""
## La catégorie montrée (CatalogueDeco.CATEGORIES), et ses onglets : id -> Button.
var categorie := "salon"
var onglets := {}
var _nom_categorie: Label
var camera: Camera3D

var _ouvert := false
var _camera_avant: Camera3D
var _joueuse: Node3D
var _zone: Control
var _grille_vignettes: GridContainer
var _consigne: Label
var _temps: Label
var bouton_fini: Button
## Le défilement au doigt des vignettes.
var defilement_tactile: DefilementTactile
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
## `joueuse` est cachée pendant la décoration ; `piece_ouverte` : la pièce montrée d'abord (celle
## où elle est).
func ouvrir(m: MaMaison, monde: Node3D, joueuse: Node3D = null, piece_ouverte := 0) -> void:
	if _ouvert or m == null:
		return
	maison = m
	_ouvert = true
	visible = true
	choix = ""
	_doigt = {}
	piece = clampi(piece_ouverte, 0, maison.nombre_pieces() - 1)
	categorie = "chambre" if piece == 1 else "salon"
	maison.afficher_grille(true, piece)
	_camera_avant = get_viewport().get_camera_3d()
	camera = Camera3D.new()
	camera.name = "CameraDecorer"
	camera.fov = 46.0
	monde.add_child(camera)
	_placer_camera(false)
	# La pièce à gauche, le panneau à droite.
	camera.h_offset = 1.45
	camera.make_current()
	_mettre_a_jour_selecteur()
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
		if is_instance_valid(_tween_camera):
			_tween_camera.kill()
	if is_instance_valid(camera):
		camera.queue_free()
	if is_instance_valid(_joueuse):
		_joueuse.visible = true
	if is_instance_valid(_camera_avant):
		_camera_avant.make_current()
	ferme.emit()


# ---------------------------------------------------------------------------------------
# Les pièces
# ---------------------------------------------------------------------------------------

var _tween_camera: Tween


## La caméra de haut au-dessus de la pièce décorée (`doux` : elle y glisse en 0,45 s).
func _placer_camera(doux: bool) -> void:
	var centre := maison.interieur.to_global(maison.centre_piece(piece))
	var vers := Transform3D.IDENTITY.looking_at(Vector3(0, -10.6, -3.15), Vector3.UP)
	vers.origin = centre + Vector3(0, 10.6, 3.6)
	# Seule la face du mur commun de cette pièce est montrée (vue de haut, l'autre la cacherait).
	maison.interieur.montrer_murs(maison.centre_piece(piece))
	if is_instance_valid(_tween_camera):
		_tween_camera.kill()
	if not doux:
		camera.global_transform = vers
		return
	_tween_camera = create_tween()
	_tween_camera.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_camera.tween_property(camera, "global_transform", vers, 0.45)


## Passe à la pièce `k` (boutons « Pièce 1 », « Pièce 2 ») : sa grille, la caméra au-dessus d'elle.
func changer_piece(k: int) -> void:
	if not _ouvert or k < 0 or k >= maison.nombre_pieces() or k == piece:
		return
	piece = k
	_doigt = {}
	maison.apercu(-1, Vector2i.ZERO)
	maison.afficher_grille(true, piece)
	_placer_camera(true)
	_mettre_a_jour_selecteur()
	Sons.jouer("bouton")
	_mettre_a_jour_consigne()


func _mettre_a_jour_selecteur() -> void:
	selecteur.visible = maison != null and maison.nombre_pieces() > 1
	for k in boutons_pieces.size():
		var b := boutons_pieces[k]
		b.visible = maison != null and k < maison.nombre_pieces()
		var actif := k == piece
		for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb := (b.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.bg_color = StyleJeu.ROSE if actif else Color(StyleJeu.FOND, 0.95)
			sb.border_color = StyleJeu.ROSE_VIF if actif else StyleJeu.ROSE
			sb.set_border_width_all(6 if actif else 4)
			b.add_theme_stylebox_override(etat, sb)


# ---------------------------------------------------------------------------------------
# Le doigt sur la pièce
# ---------------------------------------------------------------------------------------

## La case sous le point d'écran `p`, ou Vector2i(-1, -1). Le dessus d'un meuble (posé, ou le lit)
## est visé à sa hauteur : le doigt sur le plateau d'une table vise la case de la table.
func case_a_l_ecran(p: Vector2) -> Vector2i:
	if not is_instance_valid(camera):
		return Vector2i(-1, -1)
	var origine := maison.interieur.to_local(camera.project_ray_origin(p))
	var direction := maison.interieur.global_transform.basis.inverse() * camera.project_ray_normal(p)
	if absf(direction.y) < 0.001:
		return Vector2i(-1, -1)
	var t := -origine.y / direction.y
	if t <= 0.0:
		return Vector2i(-1, -1)
	var sur_le_sol := maison.case_de(origine + direction * t)
	# Seulement les cases de la pièce décorée (celles de l'autre pièce ne se voient pas d'ici).
	if maison.piece_de_case(sur_le_sol) != piece:
		sur_le_sol = Vector2i(-1, -1)
	# Le plus proche de la caméra des dessus traversés par le rayon.
	var meilleur := INF
	var vise := sur_le_sol
	for c in maison.cases_avec_dessus(piece):
		var h := maison.hauteur_dessus(c)
		var th := (h - origine.y) / direction.y
		if th > 0.0 and th < meilleur and maison.case_de(origine + direction * th) == c:
			meilleur = th
			vise = c
	return vise


## Le point d'écran du centre de la case `c` (tests, captures), sur le dessus de son meuble s'il en a.
func ecran_de_case(c: Vector2i) -> Vector2:
	var h := maison.hauteur_dessus(c)
	var p := maison.centre_case(c) + Vector3(0, 0.0 if is_nan(h) else h, 0)
	return camera.unproject_position(maison.interieur.to_global(p))


func appui(p: Vector2) -> void:
	if not _ouvert:
		return
	var c := case_a_l_ecran(p)
	_doigt = {"position": p, "case": c, "objet": maison.objet_touche(c) if maison.dans_la_grille(c) else -1, "duree": 0.0, "glisse": false}
	var pour_poser := choix != "" and maison.place_libre(choix, c) != MaMaison.IMPOSSIBLE
	maison.surligner(c, maison.dans_la_grille(c) and (pour_poser or _doigt["objet"] >= 0))


func glisser(p: Vector2) -> void:
	if _doigt.is_empty():
		return
	if not _doigt["glisse"] and p.distance_to(_doigt["position"]) > SEUIL_GLISSER * _echelle():
		_doigt["glisse"] = true
	if _doigt["glisse"] and _doigt["objet"] >= 0:
		var c := case_a_l_ecran(p)
		var i: int = _doigt["objet"]
		var possible: bool = c == maison.objets[i]["case"] or maison.place_libre(maison.objets[i]["cle"], c, i) != MaMaison.IMPOSSIBLE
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
	# Un petit objet choisi, touché sur un meuble qui a une place dessus : il s'y pose.
	if d["objet"] >= 0 and not d["glisse"] and c == d["case"] and choix != "" \
			and maison.place_libre(choix, c) == MaMaison.DESSUS:
		_poser_choix(c)
		return
	if d["objet"] >= 0:
		if d["glisse"]:
			if maison.dans_la_grille(c) and maison.deplacer(d["objet"], c):
				Sons.jouer("bouton")
			else:
				_dire("Cette case est prise.")
		else:
			maison.tourner(d["objet"])
			Sons.jouer("bouton")
		_mettre_a_jour_consigne()
		return
	if d["glisse"] or not maison.dans_la_grille(c) or c != d["case"]:
		return
	if choix == "":
		var place := maison.case_libre(c) or not is_nan(maison.hauteur_dessus(c))
		_dire("Choisis d'abord un objet, à droite." if place else "On ne peut rien poser ici.")
		return
	if maison.place_libre(choix, c) == MaMaison.IMPOSSIBLE:
		_dire("On ne peut rien poser ici.")
		return
	_poser_choix(c)


func _poser_choix(c: Vector2i) -> void:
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
		var avec := maison.porte_par(_doigt["objet"]) >= 0
		var cle := maison.ranger(_doigt["objet"])
		_doigt = {}
		maison.surligner(Vector2i(-1, -1))
		Sons.jouer("reveler")
		_remplir()
		_dire(("Rangé à droite : %s, avec ce qu'il y avait dessus." if avec else "Rangé à droite : %s.") % MaMaison.nom(cle))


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

## Choisit un élément de l'inventaire (une vignette) ; son onglet s'ouvre s'il ne l'était pas.
func choisir(cle: String) -> void:
	if maison.disponibles(cle) <= 0:
		return
	choix = "" if choix == cle else cle
	categorie = CatalogueDeco.categorie(cle)
	_remplir()
	_mettre_a_jour_consigne()


## Montre la catégorie `id` (un onglet) ; le choix en cours est gardé.
func montrer_categorie(id: String) -> void:
	if not CatalogueDeco.CATEGORIES.has(id):
		return
	if id != categorie:
		Sons.jouer("bouton")
	categorie = id
	if defilement_tactile:
		(defilement_tactile.get_parent() as ScrollContainer).scroll_vertical = 0
	_remplir()


func _construire() -> void:
	_zone = Control.new()
	_zone.name = "Piece"
	_zone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zone.offset_right = -LARGEUR_PANNEAU - 12
	_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_zone.gui_input.connect(_zone_entree)
	add_child(_zone)
	# « Pièce 1 », « Pièce 2 » : en haut à gauche, par-dessus la vue (gros boutons, comme « Sortir »).
	selecteur = HBoxContainer.new()
	selecteur.name = "Pieces"
	selecteur.position = Vector2(24, 24)
	selecteur.add_theme_constant_override("separation", 16)
	add_child(selecteur)
	for k in 2:
		var b := StyleJeu.bouton("Pièce %d" % (k + 1), 32)
		b.name = "Piece%d" % (k + 1)
		b.custom_minimum_size = Vector2(190, 84)
		b.pressed.connect(changer_piece.bind(k))
		selecteur.add_child(b)
		boutons_pieces.append(b)
	selecteur.visible = false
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
	# Les onglets des catégories : une image chacun (rien à lire), l'actif bordé de rose vif.
	var rangee := HBoxContainer.new()
	rangee.name = "Onglets"
	rangee.add_theme_constant_override("separation", 6)
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	colonne.add_child(rangee)
	for id: String in CatalogueDeco.CATEGORIES:
		var o := StyleJeu.bouton("", 20)
		o.name = "Onglet_" + id
		o.custom_minimum_size = Vector2(56, 60)
		o.tooltip_text = CatalogueDeco.CATEGORIES[id]
		o.icon = MaMaison.vignette("x:" + str(CatalogueDeco.ICONES_CATEGORIES[id]))
		o.expand_icon = true
		o.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		o.add_theme_constant_override("icon_max_width", 46)
		for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb := (o.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.set_content_margin_all(4)
			o.add_theme_stylebox_override(etat, sb)
		o.pressed.connect(montrer_categorie.bind(id))
		rangee.add_child(o)
		onglets[id] = o
	_nom_categorie = StyleJeu.texte("", 24, StyleJeu.TEXTE_DOUX)
	_nom_categorie.name = "NomCategorie"
	_nom_categorie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_nom_categorie)
	_consigne = StyleJeu.texte("", 26)
	_consigne.name = "Consigne"
	_consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consigne.custom_minimum_size = Vector2(0, 76)
	_consigne.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	colonne.add_child(_consigne)
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	# Glisser n'importe où sur les vignettes les fait défiler ; un toucher court choisit.
	defilement_tactile = DefilementTactile.installer(defilement)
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
	_mettre_a_jour_onglets()
	var inventaire := maison.inventaire(categorie)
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
	b.custom_minimum_size = Vector2(160, 160)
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


func _mettre_a_jour_onglets() -> void:
	_nom_categorie.text = str(CatalogueDeco.CATEGORIES.get(categorie, ""))
	for id: String in onglets:
		var o: Button = onglets[id]
		var actif := id == categorie
		for etat in ["normal", "hover", "pressed", "focus"]:
			var sb := (o.get_theme_stylebox(etat) as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.bg_color = StyleJeu.ROSE.lightened(0.45) if actif else StyleJeu.FOND
			sb.border_color = StyleJeu.ROSE_VIF if actif else StyleJeu.ROSE
			sb.set_border_width_all(5 if actif else 3)
			o.add_theme_stylebox_override(etat, sb)


func _mettre_a_jour_consigne() -> void:
	if choix != "" and MaMaison.est_petit(choix):
		_consigne.text = "Touche une case ou un meuble pour poser %s." % MaMaison.nom(choix)
	elif choix != "":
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


## La vignette de l'élément `cle` dans le panneau (tests, captures), ou null ; l'onglet de sa catégorie
## s'ouvre d'abord.
func vignette_de(cle: String) -> Button:
	if _ouvert and CatalogueDeco.categorie(cle) != categorie:
		categorie = CatalogueDeco.categorie(cle)
		_remplir()
	for b in _grille_vignettes.get_children():
		if b is Button and b.get_meta("cle", "") == cle:
			return b
	return null
