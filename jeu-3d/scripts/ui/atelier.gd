class_name Atelier
extends CanvasLayer
## L'atelier (étape 6), dans « Ma maison », devant le miroir : on habille la fille.
##
## Ouvert par la scène principale (toucher le miroir, ou « Atelier » à 2 m ou moins) : le monde
## est figé (get_tree().paused), une caméra dédiée la montre de face, avec une lumière douce.
## Elle reste immobile, de face (avec l'animation de repos) ; glisser le doigt sur elle (toute la
## partie gauche de l'écran, hors du panneau) la fait tourner sur elle-même, avec un peu d'élan
## qui s'éteint doucement ; le petit bouton « De face » la remet de face (retour iPad après
## l'étape 8 : avant, elle tournait seule, un tour en 24 s).
## À droite : 5 onglets à gros boutons (Vêtements, Coiffure, Accessoires, Visage (forme de la tête et maquillage), Couleurs),
## des vignettes dessinées par code (Vignettes), l'essai immédiat de chaque pièce et « Garder cette
## tenue ». Tout est gratuit (décision de Damien, 2 déc. 2026) : ni prix ni achat ; le compteur
## d'étoiles reste en haut (elles serviront plus tard à débloquer des compagnons).
## Fermer sans garder remet la tenue gardée.
##
## Lot 4 : 6e onglet « Compagnons » : les compagnons fantaisie (CatalogueCompagnons), leur prix en
## étoiles écrit en clair sur chaque vignette ; celui qu'on touche tourne à côté de la fille (la
## vitrine) ; « Débloquer » demande confirmation (« Oui » / « Non », gros boutons) avant de dépenser
## les étoiles ; « Emmener avec moi » / « Laisser à la maison » (3 au plus), la couleur, et un nom à
## choisir dans une liste (rien à écrire). Tout est enregistré tout de suite.

signal ferme

const ONGLETS: PackedStringArray = ["vetements", "coiffure", "accessoires", "maquillage", "couleurs", "compagnons"]
const NOMS_ONGLETS := {"vetements": "Vêtements", "coiffure": "Coiffure", "accessoires": "Accessoires",
		"maquillage": "Visage", "couleurs": "Couleurs", "compagnons": "Compagnons"}
## La vitrine (onglet Compagnons) : le compagnon agrandi, à la place de la fille (cachée le temps de
## l'onglet), hauteur du corps (m), vitesse de rotation (rad/s).
const VITRINE_ECHELLE := 2.3
const VITRINE_HAUTEUR := 0.5
const VITRINE_TOUR := 0.6
## Tourner au doigt : radians par unité d'interface glissée (base 820 de haut) ; un glissé de
## 500 unités fait un demi-tour.
const RADIANS_PAR_UNITE := PI / 500.0
## Un toucher devient un glissé au-delà de SEUIL_ROTATION unités (un toucher court ne tourne pas).
const SEUIL_ROTATION := 8.0
## Élan au lâcher : ralentissement exponentiel (par seconde), vitesse minimale et maximale (rad/s).
const FROTTEMENT_ROTATION := 3.0
const ELAN_ROTATION_MIN := 0.05
const ELAN_ROTATION_MAX := 3.0 * TAU
## Doigt arrêté plus longtemps que ça avant le lâcher : pas d'élan (s).
const ARRET_ROTATION := 0.08
## « De face » : retour doux (par seconde, exponentiel).
const RETOUR_FACE := 9.0
## Largeur du panneau de droite (unités d'interface, base 1180 × 820).
const LARGEUR_PANNEAU := 640
## Police des onglets (6 onglets sur la largeur du panneau).
const TAILLE_ONGLET := 19

var modele: ModelePersonnage
## La tenue essayée (pas encore gardée).
var tenue := {}
var onglet := "vetements"
## La partie dont on choisit la couleur (onglet Couleurs) : haut, bas, chaussures, cheveux, peau,
## ou un accessoire porté.
var partie_couleur := "haut"
## Le dernier élément touché : [catégorie, id], ou [].
var selection: Array = []
## Vitesse de l'élan de rotation (rad/s ; positive : son devant part vers la droite de l'écran).
var elan_rotation := 0.0
## Vrai pendant le retour doux vers la face (« De face »).
var retour_face := false
var bouton_face: Button

var _camera: Camera3D
var _lumiere: OmniLight3D
var _scene3d: Node3D
var _camera_avant: Camera3D
var _rotation_avant := 0.0
var _process_avant := Node.PROCESS_MODE_INHERIT
var _ouvert := false
var _boutons_onglets := {}
var _contenu: VBoxContainer
var _defilement: ScrollContainer
var _etoiles: Label
var _info: Label
var _message: Label
var bouton_garder: Button
var bouton_fermer: Button
var _panneau: PanelContainer
## Le doigt qui fait tourner la fille (index du toucher), ou -1.
var _doigt := -1
var _glisse := false
var _depart := Vector2.ZERO
var _dernier := Vector2.ZERO
var _instant := 0
var _image_instant := 0
## Onglet Compagnons : l'espèce montrée, celle dont on demande la confirmation (« » : aucune), la vitrine.
var compagnon_vu := ""
var confirmation := ""
var vitrine: Compagnon


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_construire()


func est_ouvert() -> bool:
	return _ouvert


# ---------------------------------------------------------------------------------------
# Ouvrir, fermer
# ---------------------------------------------------------------------------------------

## Ouvre l'atelier sur le modèle `m` (la joueuse). `monde` : le nœud 3D où poser la caméra et la
## lumière de l'atelier (le monde doit déjà être figé par l'appelant).
func ouvrir(m: ModelePersonnage, monde: Node3D) -> void:
	if _ouvert or m == null:
		return
	modele = m
	_ouvert = true
	visible = true
	tenue = GardeRobe.tenue_portee()
	selection = []
	partie_couleur = "haut"
	_message.text = ""
	_rotation_avant = modele.rotation.y
	_process_avant = modele.process_mode
	# Le modèle (animation de repos, squelette) continue de vivre pendant la pause du monde.
	modele.process_mode = Node.PROCESS_MODE_ALWAYS
	_doigt = -1
	_glisse = false
	elan_rotation = 0.0
	retour_face = false
	_poser_camera(monde)
	_mettre_a_jour_face()
	compagnon_vu = ""
	confirmation = ""
	montrer_onglet("vetements")
	_mettre_a_jour_etoiles()


func fermer() -> void:
	if not _ouvert:
		return
	_ouvert = false
	visible = false
	_doigt = -1
	elan_rotation = 0.0
	retour_face = false
	if is_instance_valid(modele):
		modele.visible = true
		modele.rotation.y = _rotation_avant
		modele.process_mode = _process_avant
		modele.remettre_tenue_gardee()
	if is_instance_valid(_scene3d):
		_scene3d.queue_free()
	vitrine = null
	if is_instance_valid(_camera_avant):
		_camera_avant.make_current()
	ferme.emit()


func _poser_camera(monde: Node3D) -> void:
	_camera_avant = get_viewport().get_camera_3d()
	_scene3d = Node3D.new()
	_scene3d.name = "SceneAtelier"
	monde.add_child(_scene3d)
	var pied := modele.global_position
	# De face : la caméra regarde la fille dans l'axe de son regard (+Z de la joueuse).
	var devant: Vector3 = (modele.get_parent() as Node3D).global_basis.z if modele.get_parent() is Node3D else Vector3.BACK
	devant.y = 0.0
	devant = devant.normalized() if devant.length() > 0.01 else Vector3.BACK
	_camera = Camera3D.new()
	_camera.name = "CameraAtelier"
	_camera.fov = 34.0
	_scene3d.add_child(_camera)
	# Visée au milieu du corps chibi (environ 0,93 m) : de la tête aux pieds dans le miroir.
	var oeil: Vector3 = pied + devant * 2.5 + Vector3(0, 0.66, 0)
	_camera.look_at_from_position(oeil, pied + Vector3(0, 0.5, 0))
	# Décalée : la fille est à gauche de l'écran, le panneau à droite.
	_camera.h_offset = 0.5
	_camera.make_current()
	_lumiere = OmniLight3D.new()
	_lumiere.name = "LumiereDouce"
	_lumiere.light_energy = 0.7
	_lumiere.omni_range = 4.0
	_lumiere.shadow_enabled = false
	_lumiere.light_color = Color(1.0, 0.95, 0.92)
	_scene3d.add_child(_lumiere)
	_lumiere.global_position = pied + devant * 1.4 + Vector3(0.6, 1.4, 0)
	modele.rotation.y = 0.0


# ---------------------------------------------------------------------------------------
# Tourner la fille au doigt
# ---------------------------------------------------------------------------------------

## Angle de la fille (0 : de face), entre -PI et PI.
func angle() -> float:
	return modele.rotation.y if is_instance_valid(modele) else 0.0


## Tourne la fille de `radians` (positif : son devant part vers la droite de l'écran).
func tourner_de(radians: float) -> void:
	if is_instance_valid(modele):
		modele.rotation.y = wrapf(modele.rotation.y + radians, -PI, PI)
		_mettre_a_jour_face()


## « De face » : arrête l'élan et la ramène doucement de face.
func remettre_de_face() -> void:
	elan_rotation = 0.0
	retour_face = true


## Vrai si ce point (d'interface) est sur la zone où l'on tourne la fille : à gauche, hors du
## panneau et du bouton « De face ».
func sur_zone_rotation(p: Vector2) -> bool:
	if not _ouvert:
		return false
	if not get_viewport().get_visible_rect().has_point(p):
		return false
	if _panneau.get_global_rect().grow(8).has_point(p):
		return false
	if bouton_face.visible and bouton_face.get_global_rect().grow(8).has_point(p):
		return false
	return true


func _input(evenement: InputEvent) -> void:
	if not _ouvert:
		return
	if evenement is InputEventScreenTouch:
		var t := evenement as InputEventScreenTouch
		if t.pressed:
			if _doigt != -1 or not sur_zone_rotation(t.position):
				return
			# Un doigt posé arrête l'élan et le retour de face : elle reste où elle est.
			elan_rotation = 0.0
			retour_face = false
			_doigt = t.index
			_glisse = false
			_depart = t.position
			_dernier = t.position
			_instant = Time.get_ticks_usec()
		elif t.index == _doigt:
			_doigt = -1
			# Doigt arrêté avant le lâcher (assez longtemps, et pendant plusieurs images : une image
			# lente n'est pas un arrêt) : pas d'élan.
			var arrete := (Time.get_ticks_usec() - _instant) / 1000000.0 > ARRET_ROTATION \
					and Engine.get_process_frames() - _image_instant >= 3
			if _glisse and arrete:
				elan_rotation = 0.0
			if not _glisse:
				elan_rotation = 0.0
			_glisse = false
	elif evenement is InputEventScreenDrag:
		var g := evenement as InputEventScreenDrag
		if g.index != _doigt:
			return
		var echelle := get_viewport().get_visible_rect().size.y / 820.0
		if not _glisse and g.position.distance_to(_depart) > SEUIL_ROTATION * echelle:
			_glisse = true
			_dernier = _depart
		if _glisse:
			var radians := (g.position.x - _dernier.x) / echelle * RADIANS_PAR_UNITE
			tourner_de(radians)
			var maintenant := Time.get_ticks_usec()
			var dt := maxf((maintenant - _instant) / 1000000.0, 1.0 / 240.0)
			elan_rotation = clampf(lerpf(elan_rotation, radians / dt, 0.6), -ELAN_ROTATION_MAX, ELAN_ROTATION_MAX)
			_dernier = g.position
			_instant = maintenant
			_image_instant = Engine.get_process_frames()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _ouvert and is_instance_valid(vitrine):
		vitrine.rotation.y = wrapf(vitrine.rotation.y + VITRINE_TOUR * delta, -PI, PI)
	if not _ouvert or not is_instance_valid(modele) or _doigt != -1:
		return
	if retour_face:
		var a := modele.rotation.y
		var nouveau := a * exp(-RETOUR_FACE * delta)
		if absf(nouveau) < 0.002:
			nouveau = 0.0
			retour_face = false
		modele.rotation.y = nouveau
		_mettre_a_jour_face()
	elif absf(elan_rotation) > ELAN_ROTATION_MIN:
		tourner_de(elan_rotation * delta)
		elan_rotation *= exp(-FROTTEMENT_ROTATION * delta)
	else:
		elan_rotation = 0.0


## Le bouton « De face » ne se montre que quand elle n'est pas de face.
func _mettre_a_jour_face() -> void:
	if bouton_face and is_instance_valid(modele):
		bouton_face.visible = absf(modele.rotation.y) > deg_to_rad(4.0) and modele.visible


# ---------------------------------------------------------------------------------------
# Interface
# ---------------------------------------------------------------------------------------

func _construire() -> void:
	var panneau := PanelContainer.new()
	panneau.name = "Panneau"
	var style := StyleJeu.encadre(Color(StyleJeu.FOND, 0.97), StyleJeu.ROSE)
	style.set_content_margin_all(18)
	panneau.add_theme_stylebox_override("panel", style)
	panneau.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panneau.offset_left = -LARGEUR_PANNEAU - 12
	panneau.offset_right = -12
	panneau.offset_top = 12
	panneau.offset_bottom = -12
	add_child(panneau)
	_panneau = panneau
	# « De face » : petit bouton discret en bas à gauche, sous la fille (seulement quand elle est tournée).
	bouton_face = StyleJeu.bouton("De face", 22, false, "arrow_rotate")
	bouton_face.name = "DeFace"
	bouton_face.custom_minimum_size = Vector2(0, 60)
	bouton_face.modulate = Color(1, 1, 1, 0.92)
	bouton_face.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bouton_face.offset_left = 20
	bouton_face.offset_top = -80
	bouton_face.offset_bottom = -20
	bouton_face.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bouton_face.visible = false
	bouton_face.pressed.connect(remettre_de_face)
	add_child(bouton_face)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	panneau.add_child(colonne)
	# En haut : titre, étoiles, fermer.
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 12)
	colonne.add_child(haut)
	var titre := StyleJeu.texte("L'atelier", 40)
	titre.autowrap_mode = TextServer.AUTOWRAP_OFF
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	haut.add_child(titre)
	var etoile := StyleJeu.image_icone("star", 40, Color(0.95, 0.68, 0.2))
	etoile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	haut.add_child(etoile)
	_etoiles = StyleJeu.texte("0", 36)
	_etoiles.name = "Etoiles"
	_etoiles.autowrap_mode = TextServer.AUTOWRAP_OFF
	_etoiles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_etoiles.custom_minimum_size = Vector2(60, 0)
	haut.add_child(_etoiles)
	bouton_fermer = StyleJeu.bouton("Fermer", 28, false, "cross")
	bouton_fermer.name = "Fermer"
	bouton_fermer.custom_minimum_size = Vector2(0, 70)
	bouton_fermer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bouton_fermer.pressed.connect(fermer)
	haut.add_child(bouton_fermer)
	# Onglets : 5 gros boutons.
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 6)
	colonne.add_child(rangee)
	for o in ONGLETS:
		var b := StyleJeu.bouton(NOMS_ONGLETS[o], TAILLE_ONGLET)
		b.name = "Onglet_" + o
		b.custom_minimum_size = Vector2(0, 74)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = false
		for etat in ["normal", "hover", "pressed", "focus"]:
			var sb := b.get_theme_stylebox(etat).duplicate() as StyleBoxFlat
			sb.content_margin_left = 2
			sb.content_margin_right = 2
			b.add_theme_stylebox_override(etat, sb)
		b.pressed.connect(montrer_onglet.bind(o))
		rangee.add_child(b)
		_boutons_onglets[o] = b
	# Contenu qui défile.
	_defilement = ScrollContainer.new()
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(_defilement)
	# Glisser n'importe où sur la liste la fait défiler.
	DefilementTactile.installer(_defilement, func() -> bool: return true)
	_contenu = VBoxContainer.new()
	_contenu.name = "Contenu"
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenu.add_theme_constant_override("separation", 8)
	_defilement.add_child(_contenu)
	# En bas : l'élément choisi, un message, Garder.
	_info = StyleJeu.texte("", 26)
	_info.name = "Info"
	colonne.add_child(_info)
	_message = StyleJeu.texte("", 24, StyleJeu.ROSE_VIF.darkened(0.2))
	_message.name = "Message"
	colonne.add_child(_message)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 12)
	colonne.add_child(bas)
	bouton_garder = StyleJeu.bouton("Garder cette tenue", 26, true, "checkmark")
	bouton_garder.name = "Garder"
	bouton_garder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_garder.pressed.connect(garder)
	bas.add_child(bouton_garder)


func montrer_onglet(o: String) -> void:
	onglet = o
	for nom: String in _boutons_onglets:
		var b: Button = _boutons_onglets[nom]
		b.modulate = Color.WHITE if nom == o else Color(1, 1, 1, 0.75)
		b.add_theme_font_size_override("font_size", TAILLE_ONGLET)
	if o == "compagnons" and compagnon_vu == "":
		var choisis := CatalogueCompagnons.choisis()
		compagnon_vu = choisis[0] if not choisis.is_empty() else CatalogueCompagnons.especes()[0]
	confirmation = ""
	_message.text = ""
	_remplir()
	_defilement.scroll_vertical = 0


func _remplir() -> void:
	for enfant in _contenu.get_children():
		_contenu.remove_child(enfant)
		enfant.queue_free()
	match onglet:
		"vetements":
			# Lot 3 : les robes à part (une robe est un haut : le bas ne se voit pas).
			_section("Tenues complètes", "tenue")
			_section("Robes", "haut", false, func(e: Dictionary) -> bool: return GardeRobe.est_robe(str(e["id"])))
			_section("Hauts", "haut", false, func(e: Dictionary) -> bool: return not GardeRobe.est_robe(str(e["id"])))
			_section("Bas", "bas")
			_section("Chaussures", "chaussures")
		"coiffure":
			_section("Coiffures", "coiffure")
			_section("Couleur des cheveux", "cheveux")
		"accessoires":
			_section("Accessoires (%d au plus)" % Accessoires.MAXIMUM, "accessoire")
		"maquillage":
			# Onglet « Visage » : la forme de la tête (retour iPad), puis le maquillage.
			_section("Forme de la tête", "tete")
			_section("Fard à paupières", "fard", true)
			_section("Joues", "blush")
			_section("Rouge à lèvres", "levres", true)
			_section("Paillettes", "paillettes", true)
		"couleurs":
			_parties_couleur()
			if partie_couleur == "cheveux":
				_section("Couleur des cheveux", "cheveux")
			elif partie_couleur == "peau":
				_section("Couleur de peau", "peau")
			else:
				_section("Couleurs", "couleur")
				# Lot 3 : motif des pièces cousues (rayures, pois, étoiles, cœurs) et sa couleur.
				if partie_couleur in GardeRobe.PARTIES_MOTIF and GardeRobe.est_cousue(partie_couleur, tenue[partie_couleur]):
					_section("Motif", "motif", true)
					if tenue["motifs"][partie_couleur] != "":
						_section("Couleur du motif", "couleur_motif")
		"compagnons":
			_onglet_compagnons()
	_montrer_vitrine()
	_mettre_a_jour_bas()


## Une section : un titre et une grille de cartes (vignette et nom) ; `filtre` (facultatif) : les
## éléments montrés. « couleur_motif » : la palette, pour le motif de la partie choisie.
func _section(titre: String, categorie: String, avec_sans := false, filtre := Callable()) -> void:
	_contenu.add_child(StyleJeu.texte(titre, 26, StyleJeu.TEXTE_DOUX))
	var grille := GridContainer.new()
	grille.columns = 4
	grille.add_theme_constant_override("h_separation", 5)
	grille.add_theme_constant_override("v_separation", 8)
	_contenu.add_child(grille)
	if avec_sans:
		grille.add_child(_carte(categorie, "", "Sans", est_porte(categorie, "")))
	for e: Dictionary in GardeRobe.liste("couleur" if categorie == "couleur_motif" else categorie):
		if filtre.is_valid() and not filtre.call(e):
			continue
		var id := str(e["id"])
		grille.add_child(_carte(categorie, id, str(e["nom"]), est_porte(categorie, id)))


func _carte(categorie: String, id: String, nom: String, porte: bool) -> Button:
	var b := Button.new()
	b.name = "Carte_%s_%s" % [categorie, id if id != "" else "sans"]
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(140, 150)
	b.icon = _vignette(categorie, id)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.expand_icon = false
	b.text = nom
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 19)
	for etat in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1.0, 0.9, 0.94) if porte else Color(1, 1, 1, 0.9)
		s.set_corner_radius_all(18)
		s.set_border_width_all(5 if porte else 2)
		s.border_color = StyleJeu.ROSE_VIF if porte else Color(StyleJeu.ROSE, 0.7)
		s.set_content_margin_all(6)
		s.content_margin_left = 3
		s.content_margin_right = 3
		b.add_theme_stylebox_override(etat, s)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, StyleJeu.TEXTE)
	b.pressed.connect(choisir.bind(categorie, id))
	return b


func _vignette(categorie: String, id: String) -> Texture2D:
	if id == "":
		return Vignettes.texture("sans", "")
	match categorie:
		"couleur", "cheveux", "peau":
			return StyleJeu.rond(72, GardeRobe.couleur(categorie, id), Color(StyleJeu.TEXTE, 0.5))
		"couleur_motif":
			return StyleJeu.rond(72, GardeRobe.couleur("couleur", id), Color(StyleJeu.TEXTE, 0.5))
		"motif":
			return Vignettes.texture("motif", id, GardeRobe.couleur("couleur", tenue["couleurs"][partie_couleur]),
					GardeRobe.couleur("couleur", tenue["couleurs"]["motif_" + partie_couleur]))
		"tenue":
			var e := GardeRobe.element("tenue", id)
			var c: Dictionary = e.get("couleurs", {})
			return Vignettes.texture("tenue", id, GardeRobe.couleur("couleur", str(c.get("haut", ""))),
					GardeRobe.couleur("couleur", str(c.get("bas", ""))), GardeRobe.couleur("couleur", str(c.get("chaussures", ""))))
		"haut", "bas", "chaussures":
			return Vignettes.texture(categorie, id, GardeRobe.couleur("couleur", tenue["couleurs"][categorie]))
		"coiffure":
			return Vignettes.texture(categorie, id, GardeRobe.couleur("cheveux", tenue["couleurs"]["cheveux"]))
		"accessoire":
			var c := str(tenue["couleurs"].get(id, GardeRobe.element("accessoire", id).get("couleur", "rose")))
			return Vignettes.texture(categorie, id, GardeRobe.couleur("couleur", c))
		"tete":
			return Vignettes.texture("tete", id, GardeRobe.couleur("peau", tenue["peau"]))
		"blush":
			var force := float(GardeRobe.element("blush", id).get("force", 0.0))
			return Vignettes.texture("blush", id, Color(1, 1, 1, clampf(force * 1.2, 0.0, 1.0)))
		"paillettes":
			return Vignettes.texture("paillettes", id, Color(1.0, 0.85, 0.35))
		_:
			return Vignettes.texture(categorie, id, GardeRobe.couleur(categorie, id))


## Les parties à colorier (onglet Couleurs) : haut, bas, chaussures, cheveux, peau et chaque
## accessoire porté.
func parties_couleur() -> Array:
	var r: Array = [["haut", "Robe" if GardeRobe.est_robe(tenue["haut"]) else "Haut"], ["bas", "Bas"], ["chaussures", "Chaussures"], ["cheveux", "Cheveux"], ["peau", "Peau"]]
	for a: String in tenue["accessoires"]:
		r.append([a, str(GardeRobe.element("accessoire", a).get("nom", a))])
	return r


func _parties_couleur() -> void:
	var grille := GridContainer.new()
	grille.columns = 3
	grille.add_theme_constant_override("h_separation", 8)
	grille.add_theme_constant_override("v_separation", 8)
	_contenu.add_child(grille)
	for p: Array in parties_couleur():
		var b := StyleJeu.bouton(p[1], 22, p[0] == partie_couleur)
		b.name = "Partie_" + p[0]
		b.custom_minimum_size = Vector2(190, 64)
		b.pressed.connect(func() -> void:
			partie_couleur = p[0]
			_remplir())
		grille.add_child(b)


# ---------------------------------------------------------------------------------------
# Essayer, garder
# ---------------------------------------------------------------------------------------

## Vrai si l'élément est porté dans la tenue essayée.
func est_porte(categorie: String, id: String) -> bool:
	match categorie:
		"bas":
			# Sous une robe, le bas ne se voit pas : aucun n'est marqué porté.
			return tenue["bas"] == id and not GardeRobe.est_robe(tenue["haut"])
		"haut", "chaussures", "coiffure", "peau", "tete":
			return tenue[categorie] == id
		"motif":
			return tenue["motifs"].get(partie_couleur, "") == id
		"couleur_motif":
			return tenue["couleurs"].get("motif_" + partie_couleur, "") == id
		"tenue":
			var e := GardeRobe.element("tenue", id)
			for x in PersonnageQuaternius.EMPLACEMENTS:
				if tenue[x] != str(e[x]):
					return false
			return true
		"accessoire":
			return tenue["accessoires"].has(id)
		"cheveux":
			return tenue["couleurs"]["cheveux"] == id
		"couleur":
			return tenue["couleurs"].get(partie_couleur, "") == id
		"fard", "levres", "blush":
			return tenue["maquillage"][categorie] == id
		"paillettes":
			return tenue["maquillage"]["paillettes"] == (id != "")
	return false


## Touche un élément : il est essayé tout de suite.
func choisir(categorie: String, id: String) -> void:
	_message.text = ""
	selection = [categorie, id] if id != "" else []
	match categorie:
		"tenue":
			tenue = GardeRobe.avec_tenue_complete(tenue, id)
		"bas":
			tenue["bas"] = id
			# Un bas choisi sous une robe : la robe devient un T-shirt, pour qu'on le voie.
			if GardeRobe.est_robe(tenue["haut"]):
				tenue["haut"] = "tshirt"
		"haut", "chaussures", "coiffure", "peau", "tete":
			tenue[categorie] = id
		"motif":
			tenue["motifs"][partie_couleur] = id
		"couleur_motif":
			tenue["couleurs"]["motif_" + partie_couleur] = id
		"accessoire":
			var liste: Array = tenue["accessoires"]
			if liste.has(id):
				liste.erase(id)
				selection = []
			elif liste.size() >= Accessoires.MAXIMUM:
				_message.text = "%d accessoires au plus : enlève-en un d'abord." % Accessoires.MAXIMUM
				selection = []
			else:
				liste.append(id)
				if not tenue["couleurs"].has(id):
					tenue["couleurs"][id] = str(GardeRobe.element("accessoire", id).get("couleur", "rose"))
		"cheveux":
			tenue["couleurs"]["cheveux"] = id
		"couleur":
			tenue["couleurs"][partie_couleur] = id
		"fard", "levres", "blush":
			tenue["maquillage"][categorie] = id
		"paillettes":
			tenue["maquillage"]["paillettes"] = id != ""
	tenue = GardeRobe.tenue_propre(tenue)
	if is_instance_valid(modele):
		modele.essayer_tenue(tenue)
	_remplir()


func _mettre_a_jour_etoiles() -> void:
	var s := GardeRobe.sauvegarde()
	_etoiles.text = str(s.etoiles() if s else 0)


func _mettre_a_jour_bas() -> void:
	_mettre_a_jour_etoiles()
	bouton_garder.visible = onglet != "compagnons"
	if onglet == "compagnons":
		_info.text = ""
	elif selection.is_empty():
		_info.text = "Touche une vignette pour l'essayer."
	else:
		var categorie: String = "couleur" if selection[0] == "couleur_motif" else selection[0]
		_info.text = str(GardeRobe.element(categorie, selection[1]).get("nom", ""))


## « Garder cette tenue » : elle la portera partout (tout est à elle).
func garder() -> bool:
	var s := GardeRobe.sauvegarde()
	if s:
		s.garder_tenue(tenue)
	_message.text = "Tenue gardée !"
	_jouer("juste")
	return true


func _jouer(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons and sons.has_method("jouer"):
		sons.jouer(nom)


# ---------------------------------------------------------------------------------------
# Compagnons (lot 4)
# ---------------------------------------------------------------------------------------

func _onglet_compagnons() -> void:
	_contenu.add_child(StyleJeu.texte("Ils te suivent partout, %d au plus. Débloque-les avec les étoiles gagnées en révisant." % CatalogueCompagnons.MAXIMUM, 22, StyleJeu.TEXTE_DOUX))
	var grille := GridContainer.new()
	grille.name = "GrilleCompagnons"
	grille.columns = 4
	grille.add_theme_constant_override("h_separation", 5)
	grille.add_theme_constant_override("v_separation", 8)
	_contenu.add_child(grille)
	for e: String in CatalogueCompagnons.especes():
		grille.add_child(_carte_compagnon(e))
	_fiche_compagnon(compagnon_vu)


func _carte_compagnon(e: String) -> Button:
	var debloque := CatalogueCompagnons.est_debloque(e)
	var choisi := CatalogueCompagnons.est_choisi(e)
	var b := Button.new()
	b.name = "Compagnon_" + e
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(140, 196)
	b.icon = CatalogueCompagnons.vignette(e)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.expand_icon = false
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 19)
	if debloque:
		b.text = CatalogueCompagnons.nom(e) + ("\nAvec toi" if choisi else "")
	else:
		# Le prix, écrit en clair (pas de symbole : l'iPad n'affiche pas les emoji).
		b.text = "%s\n%d étoiles" % [CatalogueCompagnons.nom_espece(e), CatalogueCompagnons.prix(e)]
	var vu := e == compagnon_vu
	for etat in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		if choisi:
			st.bg_color = Color(1.0, 0.9, 0.94)
		elif debloque:
			st.bg_color = Color(1, 1, 1, 0.9)
		else:
			st.bg_color = Color(1.0, 0.96, 0.86)  # pas encore à elle : fond doré pâle
		st.set_corner_radius_all(18)
		st.set_border_width_all(5 if vu else 2)
		st.border_color = StyleJeu.ROSE_VIF if vu else (Color(StyleJeu.ROSE, 0.7) if debloque else Color(0.93, 0.72, 0.3, 0.8))
		st.set_content_margin_all(6)
		st.content_margin_left = 3
		st.content_margin_right = 3
		b.add_theme_stylebox_override(etat, st)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, StyleJeu.TEXTE)
	b.pressed.connect(voir_compagnon.bind(e))
	return b


## La fiche du compagnon `e` sous la grille : débloquer (avec confirmation), l'emmener, sa couleur, son nom.
func _fiche_compagnon(e: String) -> void:
	if e == "":
		return
	var debloque := CatalogueCompagnons.est_debloque(e)
	var titre := CatalogueCompagnons.nom_espece(e)
	if debloque:
		titre = "%s, %s" % [CatalogueCompagnons.nom(e), CatalogueCompagnons.nom_espece(e).to_lower()]
	var t := StyleJeu.texte(titre, 30)
	t.name = "TitreCompagnon"
	_contenu.add_child(t)
	var prix := CatalogueCompagnons.prix(e)
	if not debloque:
		if confirmation == e:
			var q := StyleJeu.texte("Débloquer %s pour %d étoiles ?" % [CatalogueCompagnons.nom_espece(e).to_lower(), prix], 26)
			q.name = "Question"
			_contenu.add_child(q)
			var rangee := HBoxContainer.new()
			rangee.add_theme_constant_override("separation", 14)
			_contenu.add_child(rangee)
			var oui := StyleJeu.bouton("Oui", 30, true, "checkmark")
			oui.name = "Oui"
			oui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			oui.custom_minimum_size = Vector2(0, 96)
			oui.pressed.connect(confirmer_deblocage)
			rangee.add_child(oui)
			var non := StyleJeu.bouton("Non", 30, false, "cross")
			non.name = "Non"
			non.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			non.custom_minimum_size = Vector2(0, 96)
			non.pressed.connect(annuler_deblocage)
			rangee.add_child(non)
			return
		var manque := CatalogueCompagnons.etoiles_manquantes(e)
		var b := StyleJeu.bouton("Débloquer : %d étoiles" % prix, 28, manque == 0, "star")
		b.name = "Debloquer"
		b.disabled = manque > 0
		b.pressed.connect(demander_deblocage)
		_contenu.add_child(b)
		if manque > 0:
			var m := StyleJeu.texte("Il te manque encore %d étoile%s : révise dans une maison pour en gagner." % [manque, "s" if manque > 1 else ""], 22, StyleJeu.TEXTE_DOUX)
			m.name = "Manque"
			_contenu.add_child(m)
		return
	var choisi := CatalogueCompagnons.est_choisi(e)
	var emmener := StyleJeu.bouton("Laisser à la maison" if choisi else "Emmener avec moi", 26, not choisi, "" if choisi else "checkmark")
	emmener.name = "Emmener"
	emmener.pressed.connect(basculer_compagnon)
	_contenu.add_child(emmener)
	_contenu.add_child(StyleJeu.texte("Sa couleur", 26, StyleJeu.TEXTE_DOUX))
	var couleurs := GridContainer.new()
	couleurs.columns = 4
	couleurs.add_theme_constant_override("h_separation", 5)
	_contenu.add_child(couleurs)
	for c: String in Compagnon.couleurs_de(e):
		var carte := _carte_simple("Couleur_" + c, Compagnon.nom_couleur(e, c), c == CatalogueCompagnons.couleur(e),
				StyleJeu.rond(72, Compagnon.teinte(e, c), Color(StyleJeu.TEXTE, 0.5)))
		carte.pressed.connect(colorer_compagnon.bind(c))
		couleurs.add_child(carte)
	_contenu.add_child(StyleJeu.texte("Son nom", 26, StyleJeu.TEXTE_DOUX))
	var noms := GridContainer.new()
	noms.columns = 4
	noms.add_theme_constant_override("h_separation", 5)
	noms.add_theme_constant_override("v_separation", 5)
	_contenu.add_child(noms)
	for n: String in CatalogueCompagnons.NOMS:
		var carte := _carte_simple("Nom_" + n, n, n == CatalogueCompagnons.nom(e))
		carte.custom_minimum_size = Vector2(140, 62)
		carte.pressed.connect(renommer_compagnon.bind(n))
		noms.add_child(carte)


func _carte_simple(nom_noeud: String, texte: String, choisie: bool, icone: Texture2D = null) -> Button:
	var b := Button.new()
	b.name = nom_noeud
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(140, 120 if icone else 62)
	b.icon = icone
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.text = texte
	b.add_theme_font_size_override("font_size", 20)
	for etat in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1.0, 0.9, 0.94) if choisie else Color(1, 1, 1, 0.9)
		st.set_corner_radius_all(18)
		st.set_border_width_all(5 if choisie else 2)
		st.border_color = StyleJeu.ROSE_VIF if choisie else Color(StyleJeu.ROSE, 0.7)
		st.set_content_margin_all(6)
		b.add_theme_stylebox_override(etat, st)
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, StyleJeu.TEXTE)
	b.pressed.connect(Sons.jouer_bouton)
	return b


## Touche la vignette d'un compagnon : il tourne dans la vitrine, sa fiche s'ouvre.
func voir_compagnon(e: String) -> void:
	compagnon_vu = e
	confirmation = ""
	_message.text = ""
	_remplir()


## « Débloquer » : la question, avec « Oui » et « Non » (rien n'est dépensé sans confirmer).
func demander_deblocage() -> void:
	if CatalogueCompagnons.est_debloque(compagnon_vu) or CatalogueCompagnons.etoiles_manquantes(compagnon_vu) > 0:
		return
	confirmation = compagnon_vu
	_remplir()


func annuler_deblocage() -> void:
	confirmation = ""
	_remplir()


## « Oui » : les étoiles sont dépensées, le compagnon est à elle (et la suit s'il reste une place).
func confirmer_deblocage() -> bool:
	var e := confirmation
	confirmation = ""
	if e == "" or not CatalogueCompagnons.debloquer(e):
		_message.text = "Pas assez d'étoiles pour l'instant."
		_remplir()
		return false
	_remplir()
	if CatalogueCompagnons.est_choisi(e):
		_message.text = "%s te suit maintenant !" % CatalogueCompagnons.nom(e)
	else:
		_message.text = "%s est à toi ! Laisse un compagnon à la maison pour l'emmener." % CatalogueCompagnons.nom(e)
	_jouer("niveau")
	if is_instance_valid(vitrine):
		vitrine.rejouir(0.3)
	return true


## « Emmener avec moi » / « Laisser à la maison ».
func basculer_compagnon() -> void:
	var e := compagnon_vu
	var oui := not CatalogueCompagnons.est_choisi(e)
	if not CatalogueCompagnons.emmener(e, oui):
		_message.text = "%d compagnons te suivent déjà : laisses-en un à la maison d'abord." % CatalogueCompagnons.MAXIMUM
		_remplir()
		return
	_remplir()
	_message.text = ("%s te suit !" if oui else "%s reste à la maison.") % CatalogueCompagnons.nom(e)
	if oui:
		_jouer("juste")
		if is_instance_valid(vitrine):
			vitrine.rejouir()


func colorer_compagnon(c: String) -> void:
	CatalogueCompagnons.colorer(compagnon_vu, c)
	_message.text = ""
	_remplir()


func renommer_compagnon(n: String) -> void:
	CatalogueCompagnons.renommer(compagnon_vu, n)
	_message.text = ""
	_remplir()


## La vitrine : le compagnon vu, agrandi, qui tourne à la place de la fille (onglet Compagnons seulement).
func _montrer_vitrine() -> void:
	var voulu := onglet == "compagnons" and compagnon_vu != "" and is_instance_valid(_scene3d) and is_instance_valid(modele)
	if is_instance_valid(modele):
		modele.visible = not voulu
		_mettre_a_jour_face()
	var couleur := CatalogueCompagnons.couleur(compagnon_vu) if voulu else ""
	if is_instance_valid(vitrine) and (not voulu or vitrine.espece != compagnon_vu or vitrine.couleur != couleur):
		var angle := vitrine.rotation.y
		vitrine.queue_free()
		vitrine = null
		if voulu:
			_creer_vitrine(couleur, angle)
		return
	if voulu and not is_instance_valid(vitrine):
		# Il arrive de face (tourné vers la caméra), puis tourne lentement.
		var vers := _camera.global_position - modele.global_position
		_creer_vitrine(couleur, atan2(vers.x, vers.z))


func _creer_vitrine(couleur: String, angle: float) -> void:
	vitrine = Compagnon.new()
	vitrine.name = "Vitrine"
	vitrine.espece = compagnon_vu
	vitrine.couleur = couleur
	vitrine.altitude = VITRINE_HAUTEUR / VITRINE_ECHELLE
	vitrine.process_mode = Node.PROCESS_MODE_ALWAYS
	_scene3d.add_child(vitrine)
	vitrine.global_position = modele.global_position
	vitrine.scale = Vector3.ONE * VITRINE_ECHELLE
	vitrine.rotation.y = angle
	vitrine.apparaitre()
