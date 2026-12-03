class_name Ecole
extends Node3D
## La classe de l'école (lot 12 de la feuille de route 2, demande de l'enfant : « école avec une prof et une
## enquête »), posée dans l'intérieur de la maison 11 (donnees/maisons/maison_11.cfg, section [ecole]) :
## - le tableau noir du mur nord, écrit à la craie (« Bonjour la classe ! » ; « Où est Noisette ? »
##   pendant l'enquête), avec un petit hamster dessiné ; la frise de l'alphabet au-dessus ;
## - la carte du monde du mur ouest (une image faite par code : des continents doux sur la mer) ;
## - le panier de Noisette, la mascotte de la classe (vide : elle se cache ; Noisette y dort à la fin de
##   l'enquête) ;
## - la maîtresse : une Vendeuse (le personnage du jeu, une autre tenue), un peu plus grande, debout à
##   côté de son bureau ; elle dit bonjour (bulle à l'écran et voix) quand on approche, et « Parler à la
##   maîtresse » lance l'enquête (Enquete, CarteEnquete) ;
## - trois élèves assis à leur table (Enfant en mode « poste », assis comme elle : ActionsMaison.pose_assise())
##   qui disent bonjour et « Bravo ! ».
## Budget : le décor en un maillage, trois étiquettes (craie, frise, nom du panier), la carte, le dessin
## à la craie ; la maîtresse et les élèves comme la vendeuse et les enfants du village.

const DISTANCE_MAITRESSE := 2.2
const COULEUR_CRAIE := Color(0.98, 0.98, 0.95)
const COULEUR_TABLEAU := Color(0.22, 0.38, 0.33)
const BOIS := Color(0.86, 0.68, 0.5)
const TEXTE_TABLEAU := "Bonjour la classe !"
const TEXTE_TABLEAU_ENQUETE := "Où est Noisette ?"

var interieur: Interieur
var maitresse: Vendeuse
var eleves: Array[Enfant] = []
## Noisette dans son panier (montrée à la fin de l'enquête).
var noisette: Animal
var craie: Label3D
var panier := Vector2.ZERO
var phrases := {}
var _cfg := ConfigFile.new()
var _decor := Assembleur.new()
var _temps := 0.0
var _bonjour_eleves := false


## L'école de cet intérieur (null si ce n'est pas l'école).
static func creer(i: Interieur) -> Ecole:
	var cfg := ConfigFile.new()
	if i == null or cfg.load(Interieur.chemin_config(i.numero)) != OK or not cfg.has_section("ecole"):
		return null
	var e := Ecole.new()
	e.name = "Ecole"
	e.interieur = i
	e._cfg = cfg
	e._construire()
	return e


func _construire() -> void:
	panier = _cfg.get_value("ecole", "panier", Vector2.ZERO)
	_construire_tableau()
	_construire_frise()
	_construire_carte()
	_construire_panier()
	var mi := _decor.instance("DecorEcole")
	if mi:
		add_child(mi)
	_construire_maitresse()
	_construire_eleves()


# --- Le décor -----------------------------------------------------------------------------------

func _demi() -> Vector2:
	return Vector2(interieur.taille.x, interieur.taille.z) * 0.5


func _boite(taille: Vector3, centre: Vector3, couleur: Color) -> void:
	var b := BoxMesh.new()
	b.size = taille
	_decor.ajouter_forme(b, Transform3D(Basis(), centre), couleur)


## Le tableau noir : un cadre de bois, l'ardoise verte, le rebord et ses craies ; le texte à la craie.
func _construire_tableau() -> void:
	var t: Dictionary = _cfg.get_value("ecole", "tableau", {})
	var cx := float(t.get("centre", 0.0))
	var largeur := float(t.get("largeur", 2.6))
	var bas := float(t.get("bas", 0.85))
	var haut := float(t.get("haut", 1.95))
	var z := -_demi().y
	var cy := (bas + haut) * 0.5
	_boite(Vector3(largeur + 0.14, haut - bas + 0.14, 0.04), Vector3(cx, cy, z + 0.02), BOIS)
	_boite(Vector3(largeur, haut - bas, 0.02), Vector3(cx, cy, z + 0.045), COULEUR_TABLEAU)
	_boite(Vector3(largeur, 0.035, 0.1), Vector3(cx, bas - 0.05, z + 0.07), BOIS.darkened(0.1))
	for k in 3:
		_boite(Vector3(0.09, 0.025, 0.025), Vector3(cx - largeur * 0.3 + k * 0.16, bas - 0.02, z + 0.08),
				[COULEUR_CRAIE, Color(1.0, 0.7, 0.8), Color(0.7, 0.85, 1.0)][k])
	craie = Label3D.new()
	craie.name = "Craie"
	craie.text = TEXTE_TABLEAU
	craie.font_size = 72
	craie.pixel_size = 0.0042
	craie.modulate = COULEUR_CRAIE
	craie.outline_size = 0
	craie.double_sided = false
	craie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	craie.position = Vector3(cx - largeur * 0.08, cy + 0.12, z + 0.06)
	add_child(craie)
	# Un petit hamster dessiné à la craie, en bas à droite.
	var dessin := Sprite3D.new()
	dessin.name = "DessinCraie"
	dessin.texture = Icones.texture("hamster")
	dessin.modulate = Color(COULEUR_CRAIE, 0.85)
	dessin.shaded = false
	dessin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dessin.pixel_size = 0.42 / float(Icones.COTE)
	dessin.position = Vector3(cx + largeur * 0.36, bas + 0.3, z + 0.06)
	add_child(dessin)


## Écrit sur le tableau : « Où est Noisette ? » pendant l'enquête, sinon « Bonjour la classe ! ».
func ecrire_tableau(pendant_enquete: bool) -> void:
	if craie:
		craie.text = TEXTE_TABLEAU_ENQUETE if pendant_enquete else TEXTE_TABLEAU


## La frise de l'alphabet au-dessus du tableau : une bande de cartes pastel et les lettres.
func _construire_frise() -> void:
	var f: Dictionary = _cfg.get_value("ecole", "frise", {})
	var debut := float(f.get("debut", -3.0))
	var fin := float(f.get("fin", 3.0))
	var y := float(f.get("hauteur", 2.38))
	var z := -_demi().y
	var lettres := "ABCDEFGHIJKLM"
	var n := lettres.length()
	var pas := (fin - debut) / n
	var couleurs := [Color(1.0, 0.78, 0.86), Color(0.8, 0.9, 1.0), Color(0.82, 0.95, 0.82), Color(1.0, 0.92, 0.7), Color(0.9, 0.82, 1.0)]
	for k in n:
		_boite(Vector3(pas * 0.86, 0.32, 0.015), Vector3(debut + (k + 0.5) * pas, y, z + 0.012), couleurs[k % couleurs.size()])
	# Les lettres, espacées comme les cartes (une seule étiquette).
	var police := FontVariation.new()
	police.base_font = ThemeDB.fallback_font
	var frise := Label3D.new()
	frise.name = "Frise"
	frise.font_size = 64
	frise.pixel_size = 0.0034
	frise.modulate = Color(0.42, 0.28, 0.46)
	frise.outline_size = 0
	frise.double_sided = false
	frise.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Chaque lettre au milieu de sa carte : l'espace entre deux lettres complète la largeur d'une carte.
	var largeur_lettres := 0.0
	for c in lettres:
		largeur_lettres += police.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, frise.font_size).x
	var moyenne := largeur_lettres / n
	police.spacing_glyph = int(round(pas / frise.pixel_size - moyenne))
	frise.font = police
	frise.text = lettres
	frise.position = Vector3((debut + fin) * 0.5, y, z + 0.025)
	add_child(frise)


## La carte du monde (une image faite ici) dans un cadre de bois, sur le mur ouest.
func _construire_carte() -> void:
	var c: Dictionary = _cfg.get_value("ecole", "carte", {})
	var cz := float(c.get("centre", 0.0))
	var largeur := float(c.get("largeur", 1.6))
	var bas := float(c.get("bas", 1.1))
	var haut := float(c.get("haut", 2.0))
	var x := -_demi().x
	var cy := (bas + haut) * 0.5
	_boite(Vector3(0.04, haut - bas + 0.1, largeur + 0.1), Vector3(x + 0.02, cy, cz), BOIS)
	var quad := QuadMesh.new()
	quad.size = Vector2(largeur, haut - bas)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = texture_carte()
	matiere.roughness = 0.9
	quad.material = matiere
	var mi := MeshInstance3D.new()
	mi.name = "CarteDuMonde"
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + 0.045, cy, cz))
	add_child(mi)


static var _carte: ImageTexture


## La carte du monde, dessinée une fois : la mer bleu pâle, des continents verts aux bords doux.
static func texture_carte() -> ImageTexture:
	if _carte:
		return _carte
	var l := 192
	var h := 104
	var im := Image.create(l, h, false, Image.FORMAT_RGBA8)
	# Les continents : des ellipses (centre x, y, demi-axes) en fraction de l'image.
	var terres := [[0.17, 0.3, 0.1, 0.14], [0.24, 0.22, 0.08, 0.08], [0.27, 0.66, 0.06, 0.17], [0.3, 0.5, 0.03, 0.06],
			[0.5, 0.26, 0.06, 0.09], [0.53, 0.58, 0.08, 0.17], [0.68, 0.3, 0.16, 0.14], [0.76, 0.5, 0.05, 0.06],
			[0.85, 0.74, 0.07, 0.07], [0.4, 0.12, 0.04, 0.04]]
	for y in h:
		for x in l:
			var u := (x + 0.5) / l
			var v := (y + 0.5) / h
			var d := INF
			for t: Array in terres:
				var q := Vector2((u - t[0]) / t[2], (v - t[1]) / t[3])
				d = minf(d, q.length() - 1.0)
			var mer := Color(0.66, 0.84, 0.97).lerp(Color(0.56, 0.76, 0.94), v * 0.6)
			var terre := Color(0.62, 0.84, 0.56) if v > 0.18 else Color(0.97, 0.98, 1.0)
			var bord := clampf(-d * 6.0, 0.0, 1.0)
			var c := mer.lerp(terre, bord)
			if d > -0.06 and d < 0.0:
				c = c.lerp(Color(0.96, 0.9, 0.7), 0.6)  # une plage
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	_carte = ImageTexture.create_from_image(im)
	return _carte


## Le panier de Noisette : une corbeille ronde en osier, son bord roulé, un coussin rose ; et son nom.
func _construire_panier() -> void:
	var corbeille := CylinderMesh.new()
	corbeille.top_radius = 0.34
	corbeille.bottom_radius = 0.28
	corbeille.height = 0.16
	corbeille.radial_segments = 16
	corbeille.rings = 1
	_decor.ajouter_forme(corbeille, Transform3D(Basis(), Vector3(panier.x, 0.08, panier.y)), Color(0.88, 0.7, 0.45))
	var bord := TorusMesh.new()
	bord.inner_radius = 0.29
	bord.outer_radius = 0.37
	bord.rings = 16
	bord.ring_segments = 6
	_decor.ajouter_forme(bord, Transform3D(Basis(), Vector3(panier.x, 0.165, panier.y)), Color(0.82, 0.62, 0.4))
	var coussin := CylinderMesh.new()
	coussin.top_radius = 0.27
	coussin.bottom_radius = 0.27
	coussin.height = 0.04
	coussin.radial_segments = 16
	coussin.rings = 1
	_decor.ajouter_forme(coussin, Transform3D(Basis(), Vector3(panier.x, 0.17, panier.y)), Color(1.0, 0.76, 0.84))
	# Une petite écuelle de graines à côté.
	var ecuelle := CylinderMesh.new()
	ecuelle.top_radius = 0.1
	ecuelle.bottom_radius = 0.08
	ecuelle.height = 0.05
	ecuelle.radial_segments = 12
	ecuelle.rings = 1
	_decor.ajouter_forme(ecuelle, Transform3D(Basis(), Vector3(panier.x + 0.6, 0.025, panier.y + 0.15)), Color(0.7, 0.84, 1.0))
	var nom := Label3D.new()
	nom.name = "NomPanier"
	nom.text = "Noisette"
	nom.font_size = 48
	nom.pixel_size = 0.004
	nom.modulate = Color(0.45, 0.3, 0.45)
	nom.outline_modulate = Color(1.0, 0.98, 0.95)
	nom.outline_size = 12
	nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nom.position = Vector3(panier.x, 0.56, panier.y + 0.1)
	add_child(nom)
	interieur.obstacles.append({"type": "cercle", "centre": panier, "rayon": 0.36})


## Noisette dans son panier (fin de l'enquête) ; faux : le panier est vide.
func montrer_noisette(oui: bool) -> void:
	if oui and noisette == null:
		noisette = Animal.new()
		noisette.name = "Noisette"
		noisette.espece = "hamster"
		noisette.promeneur = Promeneur.new()
		noisette.promeneur.geste = "grignote"
		add_child(noisette)
		noisette.position = Vector3(panier.x, 0.19, panier.y)
		noisette.scale *= Enquete.ECHELLE_NOISETTE
		noisette.rejouir()
	if noisette:
		noisette.visible = oui


# --- La maîtresse et les élèves -----------------------------------------------------------------

func _construire_maitresse() -> void:
	phrases = {"bonjour": "Bonjour ! Bienvenue dans ma classe."}
	var d: Dictionary = _cfg.get_value("ecole", "maitresse", {})
	maitresse = Vendeuse.creer(d.get("tenue", {}), phrases["bonjour"])
	maitresse.name = "Maitresse"
	var p: Vector2 = d.get("position", Vector2.ZERO)
	var echelle := float(d.get("echelle", 1.2))
	maitresse.position = Vector3(p.x, 0.0, p.y)
	maitresse.rotation.y = deg_to_rad(float(d.get("rotation", 0.0)))
	maitresse.scale = Vector3.ONE * echelle
	add_child(maitresse)
	# La bulle se pose au-dessus de sa tête (la bulle compte en mètres du monde).
	maitresse.bulle.hauteur = Vendeuse.HAUTEUR_BULLE * echelle + 0.05
	interieur.obstacles.append({"type": "cercle", "centre": p, "rayon": Vendeuse.RAYON * echelle})


func point_maitresse() -> Vector3:
	return maitresse.global_position if maitresse else Vector3.INF


func _construire_eleves() -> void:
	for fiche: Dictionary in _cfg.get_value("ecole", "eleves", []):
		var m := interieur.meuble(str(fiche.get("chaise", "")))
		if m.is_empty():
			push_error("École : la chaise « %s » n'existe pas." % fiche.get("chaise", ""))
			continue
		var e := Enfant.creer(fiche)
		e.mode = "poste"
		add_child(e)
		eleves.append(e)
		_asseoir(e, m)


## Assis sur la chaise `m` (un meuble de l'intérieur), face au tableau (comme EnfantsCamp._asseoir()).
func _asseoir(e: Enfant, m: Dictionary) -> void:
	var t: Transform3D = m["transformation"]
	var devant := ActionsMaison._horizontal(t.basis.z)
	var boite: AABB = m["boite"]
	var siege := {"id": "fixe:" + str(m["id"]), "action": "s_asseoir", "modele": str(m["modele"]), "objet": -1,
			"sur_meuble": false, "boite": boite, "devant": devant, "tete": -devant,
			"dessus": boite.position.y + boite.size.y * 0.5,
			"chemin": Interieur.DOSSIER_MEUBLES + str(m["modele"]) + ".glb", "modele_transformation": m["modele_transformation"]}
	var pose := ActionsMaison.pose_assise(siege)
	var place: Vector3 = pose["place"]
	e.transform = Transform3D(Basis(Vector3.UP, atan2(devant.x, devant.z)), Vector3(place.x, 0.0, place.z))
	var p := e.personnage
	if p == null:
		return
	p.position.y = float(pose["hauteur"]) + p.epaisseur_dessous()
	p.jouer_action("assise")
	if p.pose_assise:
		p.pose_assise.mollets = pose["mollets"]
		p.pose_assise.bras = pose["bras"]
	p.ramener_couettes(pose["couettes"])


## « Parler à la maîtresse » quand elle est tout près (`p` : sa place, monde) : { indice, texte, distance }.
func cible_proche(p: Vector3) -> Dictionary:
	if maitresse == null:
		return {}
	var d := Vector2(p.x - maitresse.global_position.x, p.z - maitresse.global_position.z).length()
	if d > DISTANCE_MAITRESSE:
		return {}
	return {"indice": 0, "texte": "Parler à la maîtresse", "distance": d}


## Les élèves disent quelque chose, chacun à leur tour (`phrases_eleves` : une par élève, en boucle).
func faire_dire_eleves(phrases_eleves: Array) -> void:
	if phrases_eleves.is_empty():
		return
	for k in eleves.size():
		eleves[k].dire(str(phrases_eleves[k % phrases_eleves.size()]))


func _process(delta: float) -> void:
	_temps += delta
	for e in eleves:
		e.avancer(delta)
	if noisette and noisette.visible:
		noisette.poser(delta)
	# Les élèves disent bonjour peu après qu'elle est entrée.
	if not _bonjour_eleves and _temps > 1.2 and not eleves.is_empty():
		_bonjour_eleves = true
		eleves[0].dire("Bonjour !")
