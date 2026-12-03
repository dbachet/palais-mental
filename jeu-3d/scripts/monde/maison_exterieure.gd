class_name MaisonExterieure
extends Node3D
## Une maison du village vue de dehors, composée par code avec les pièces du Fantasy Town Kit
## (murs, porte, fenêtres à volets, toit, cheminée), teintée en pastel par
## scripts/monde/maison_pastel.gdshader (la colormap du pack est gardée).
##
## Repère local : la porte est au milieu de la façade +Z ; le sol est à y = 0.
## Une seule surface pour la maison (colormap teintée) et une pour les petits ajouts
## (plaque du numéro, volets fermés, panneau « bientôt ») : peu d'appels de dessin.
## Collision : une seule boîte pour toute la maison (PLAN §7 : pas de collision trimesh).
##
## Magasins (lot 8 de la feuille de route 2) : une maison avec `magasin` (« habits » ou « meubles ») a
## des auvents rayés au-dessus des fenêtres de la façade, un dessin (robe ou fauteuil, Icones) sur sa
## plaque ronde à la place du numéro, et un petit panneau « Ouvert » sur la porte ; elle n'est jamais
## « bientôt ». Auvents et panneau sont dans le maillage de la maison (aucun appel de dessin de plus).
##
## École (lot 12 de la feuille de route 2) : une maison avec `ecole` a un petit clocheton sur le faîte
## du toit (une cloche dorée sous un toit pointu), une cloche dessinée (Icones) sur sa plaque ronde à la
## place du numéro ; elle n'est jamais « bientôt ». Le clocheton est dans le maillage de la maison.

const DOSSIER := "res://assets/kenney/fantasy-town-kit/"
const SHADER := preload("res://scripts/monde/maison_pastel.gdshader")
## Les pièces du kit font 1 m ; on les agrandit pour une joueuse de 1,10 m.
const ECHELLE := 2.2
## Tuiles de 1 unité : 3 × 3, soit 6,6 m de côté.
const LARGEUR := 3
const PROFONDEUR := 3
## Couche de collision des objets qu'on peut toucher (portes) : valeur 8 (4e couche).
const COUCHE_INTERACTIFS := 8
## Hauteur du centre des fenêtres et taille de leur ouverture (mesurées sur wall-window-shutters).
const FENETRE_Y := 0.56
const FENETRE_TAILLE := Vector2(0.32, 0.42)
## Pictogramme du type de liste (comme dans « Mes listes » de l'app web) : une icône dessinée
## (Icones.PAR_TYPE : livre, crayon, globe) sur un Sprite3D, jamais un emoji (l'iPad ne les
## affiche pas avec la police du jeu).
const COULEUR_TEXTE := Color(0.36, 0.22, 0.36)
## Taille de l'étiquette (pixel_size des Label3D) et largeur de l'icône, en « pixels » d'étiquette
## pour une police de taille 1.
const PIXEL_ETIQUETTE := 0.008
const LARGEUR_PICTO := 0.9
const ECART_PICTO := 18.0
## Liste Ninja (étape 5) : la maison devient dorée et scintille doucement.
const TEXTURE_ETOILE := preload("res://assets/kenney/particle-pack/star_06.png")
const SHADER_SCINTILLEMENT := preload("res://scripts/jeu/scintillement.gdshader")
const ETINCELLES := 12
## Nom au-dessus de la maison : taille de police, et largeur maximale (pixels de l'étiquette).
const TAILLE_NOM := 80
const TAILLE_NOM_MIN := 44
const LARGEUR_NOM_MAX := 860.0

var numero := 0
var nom := ""
var couleur_murs := Color.WHITE
var couleur_toit := Color(0.95, 0.55, 0.65)
var couleur_bois := Color(1.0, 0.96, 0.9)
var couleur_porte := Color(0.75, 0.5, 0.42)
var toit_modele := "pignon"
## Vrai quand une liste est rangée dans la maison (étape 3). Faux : volets fermés et « bientôt ».
var a_une_liste := false
## Vrai pour « Ma maison » : jamais « bientôt ».
var perso := false
## Lot 8 : « habits » ou « meubles » pour un magasin, "" pour une maison ; et la couleur des rayures
## de ses auvents.
var magasin := ""
var couleur_auvent := Color(0.98, 0.6, 0.76)
## Le dessin du magasin sur la plaque ronde (Icones : « robe », « fauteuil »).
const ICONES_MAGASINS := {"habits": "robe", "meubles": "fauteuil"}
## Lot 12 : l'école (clocheton, cloche sur la plaque, jamais « bientôt »).
var ecole := false

## Nom de la liste rangée dans la maison (étape 3) et son type ("revision", "mots", "langue").
## Vide : la maison affiche son propre nom.
var nom_liste := ""
var type_liste := ""

var etiquette_nom: Label3D
## Petit pictogramme du type de liste (livre, crayon, globe), à gauche du nom.
var picto: Sprite3D
## Vrai quand la liste de la maison est Ninja : maison dorée, étincelles.
var doree := false
var etincelles: MultiMeshInstance3D
var _matiere: ShaderMaterial
var etiquette_numero: Label3D
var porte: Area3D
var _fermeture: Node3D
var _construite := false


## Lit une section [maison_N] de village.cfg.
static func depuis_config(cfg: ConfigFile, section: String) -> MaisonExterieure:
	var maison := MaisonExterieure.new()
	maison.numero = cfg.get_value(section, "numero", 0)
	maison.name = "Maison%d" % maison.numero
	maison.nom = cfg.get_value(section, "nom", "Maison %d" % maison.numero)
	maison.couleur_murs = cfg.get_value(section, "murs", maison.couleur_murs)
	maison.couleur_toit = cfg.get_value(section, "toit", maison.couleur_toit)
	maison.couleur_bois = cfg.get_value(section, "bois", maison.couleur_bois)
	maison.couleur_porte = cfg.get_value(section, "porte", maison.couleur_porte)
	maison.toit_modele = cfg.get_value(section, "toit_modele", "pignon")
	maison.a_une_liste = cfg.get_value(section, "liste", false)
	maison.perso = cfg.get_value(section, "perso", false)
	maison.magasin = str(cfg.get_value(section, "magasin", ""))
	maison.couleur_auvent = cfg.get_value(section, "auvent", maison.couleur_auvent)
	maison.ecole = bool(cfg.get_value(section, "ecole", false))
	var centre: Vector2 = cfg.get_value(section, "position", Vector2.ZERO)
	maison.position = Vector3(centre.x, 0.0, centre.y)
	if cfg.has_section_key(section, "orientation"):
		maison.rotation.y = deg_to_rad(cfg.get_value(section, "orientation"))
	elif centre.length() > 0.01:
		# La porte (+Z local) regarde le centre de la place.
		var vers_place := -centre.normalized()
		maison.rotation.y = atan2(vers_place.x, vers_place.y)
	return maison


func _ready() -> void:
	if not _construite:
		construire()


## Demi-taille de l'emprise au sol (mètres, repère local).
static func demi_emprise() -> Vector2:
	return Vector2(LARGEUR, PROFONDEUR) * ECHELLE * 0.5


## Point au pied de la porte, dans le repère du village (parent).
func point_porte() -> Vector3:
	return transform * Vector3(0.0, 0.0, demi_emprise().y)


## Point devant la porte, où la joueuse revient en sortant.
func point_devant(distance := 1.3) -> Vector3:
	return transform * Vector3(0.0, 0.0, demi_emprise().y + distance)


## Direction de la façade (vers l'extérieur), dans le repère du village.
func direction_facade() -> Vector3:
	return transform.basis * Vector3.BACK


## Une maison est « bientôt » quand elle attend sa liste.
func est_bientot() -> bool:
	return not perso and not a_une_liste and magasin == "" and not ecole


## Change l'état (une liste vient d'arriver ou de partir) : volets et panneau suivent.
func definir_liste(valeur: bool) -> void:
	a_une_liste = valeur
	if _fermeture:
		_fermeture.visible = est_bientot()


## Affiche la liste rangée dans la maison : son nom en grand, avec le pictogramme de son type.
## Un nom vide remet le nom de la maison, avec les volets fermés et « Bientôt ».
func afficher_liste(nom_affiche: String, type: String) -> void:
	nom_liste = nom_affiche
	type_liste = type if nom_affiche != "" else ""
	definir_liste(nom_affiche != "")
	if etiquette_nom:
		_mettre_a_jour_nom()


## Texte affiché au-dessus de la maison.
func texte_affiche() -> String:
	return nom_liste if nom_liste != "" else nom


func construire() -> void:
	_construite = true
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER
	matiere.set_shader_parameter("colormap", load(DOSSIER + "Textures/colormap.png"))
	matiere.set_shader_parameter("couleur_murs", couleur_murs)
	matiere.set_shader_parameter("couleur_toit", couleur_toit)
	matiere.set_shader_parameter("couleur_bois", couleur_bois)
	matiere.set_shader_parameter("couleur_porte", couleur_porte)
	matiere.set_shader_parameter("doree", 1.0 if doree else 0.0)
	_matiere = matiere
	var assembleur := Assembleur.new()
	assembleur.garder_matiere("colormap", matiere)
	_ajouter_murs(assembleur)
	_ajouter_toit(assembleur)
	_ajouter_plaque(assembleur)
	if magasin != "":
		_ajouter_auvents(assembleur)
		_ajouter_panneau_ouvert(assembleur)
	if ecole:
		_ajouter_clocheton(assembleur)
	var corps := assembleur.instance("Murs")
	add_child(corps)
	_ajouter_fermeture()
	_ajouter_etiquettes()
	_ajouter_etincelles()
	_ajouter_collisions()


# --- Construction ------------------------------------------------------------

func _piece(assembleur: Assembleur, modele: String, tuile: Vector3, angle_deg: float, echelle := Vector3.ONE) -> void:
	var t := Transform3D(Basis.from_scale(Vector3.ONE * ECHELLE), Vector3.ZERO) \
			* Transform3D(Basis(Vector3.UP, deg_to_rad(angle_deg)).scaled(echelle), tuile)
	assembleur.ajouter_modele(DOSSIER + modele + ".glb", t)


## Les murs : une pièce par tuile du bord. Les murs du kit sont sur le bord +X de leur tuile.
func _ajouter_murs(assembleur: Assembleur) -> void:
	var dx := (LARGEUR - 1) * 0.5
	var dz := (PROFONDEUR - 1) * 0.5
	for i in LARGEUR:
		var x := i - dx
		var milieu := i == LARGEUR / 2
		# Façade (+Z) : la porte au milieu, des fenêtres de chaque côté.
		_piece(assembleur, "wall-door" if milieu else "wall-window-shutters", Vector3(x, 0, dz), -90.0)
		# Arrière (-Z) : une fenêtre au milieu.
		_piece(assembleur, "wall-window-shutters" if milieu else "wall", Vector3(x, 0, -dz), 90.0)
	for j in PROFONDEUR:
		var z := j - dz
		var milieu := j == PROFONDEUR / 2
		_piece(assembleur, "wall-window-shutters" if milieu else "wall", Vector3(dx, 0, z), 0.0)
		_piece(assembleur, "wall-window-shutters" if milieu else "wall", Vector3(-dx, 0, z), 180.0)


## Hauteur des murs du kit, en tuiles (wall, wall-door et wall-window-shutters vont de 0 à 1).
const HAUT_MURS := 1.0
## Le toit descend un peu dans les murs (en tuiles) : jamais de jour entre les deux, même arrondi.
const ENFONCEMENT_TOIT := 0.01
## Base « porteuse » de chaque toit du kit, dans le repère du modèle (mesurée sur les .glb) :
## le rectangle de sa face du dessous à y = 0, qui doit se poser sur le haut des murs.
## Le reste (débords, rebord qui pend sous y = 0) dépasse autour.
## - roof-high-gable-detail : pentes le long de x ; pignons (triangles pleins) en x = -0,475 et
##   x = 0,375, entourés d'un cadre un peu en avant (x = -0,5 et 0,4) ;
##   avant-toits en z = ±0,5 qui pendent jusqu'à y = -0,09 en z = ±0,63. Les pignons sont posés
##   dans le plan extérieur des murs (le mur continue dans le pignon, sans retrait ni rebord).
## - roof-high-point : pyramide posée sur un carré de ±0,55, sans rebord sous y = 0.
const BASES_TOITS := {
	"roof-high-gable-detail": Rect2(-0.475, -0.5, 0.85, 1.0),
	"roof-high-point": Rect2(-0.55, -0.55, 1.1, 1.1),
}
## Hauteur du toit au-dessus de sa base (tuiles) : silhouette « maison dessinée ».
const HAUTEURS_TOITS := {"roof-high-gable-detail": 1.58, "roof-high-point": 1.45}
## Le toit pointu déborde un peu autour des murs (tuiles, de chaque côté).
const DEBORD_POINTU := 0.175
## Cheminée : position de son origine (tuiles) et échelle.
const PIED_CHEMINEE := Vector3(0.75, 1.15, -0.75)
const ECHELLE_CHEMINEE := 1.3


static func modele_toit(toit: String) -> String:
	return "roof-high-gable-detail" if toit == "pignon" else "roof-high-point"


## Transformation du modèle de toit dans le repère de la maison (mètres).
## Cause du « vide entre les murs et le toit » (retour iPad) : on posait autrefois le bas de la
## boîte englobante du toit sur les murs, mais ce bas est le rebord des avant-toits, qui pend
## 0,09 sous la vraie base du toit : toute la base (et les pignons) flottait 19 cm au-dessus des
## murs, et les pignons, mis à l'échelle de la boîte (débords compris), étaient rentrés de 40 cm
## dans la maison. Maintenant la base porteuse se pose exactement sur le haut des murs.
static func transformation_toit(toit: String) -> Transform3D:
	var modele := modele_toit(toit)
	var base: Rect2 = BASES_TOITS[modele]
	var boite := Assembleur.boite_modele(DOSSIER + modele + ".glb")
	var hauteur_modele := boite.end.y
	# Le carré des murs (bords extérieurs) en tuiles : ±LARGEUR/2, ±PROFONDEUR/2.
	var murs := Vector2(LARGEUR, PROFONDEUR)
	if modele == "roof-high-point":
		murs += Vector2.ONE * DEBORD_POINTU * 2.0
	var echelle := Vector3(murs.x / base.size.x, HAUTEURS_TOITS[modele] / hauteur_modele, murs.y / base.size.y)
	var centre := Vector3(base.get_center().x, 0.0, base.get_center().y)
	var origine := Vector3(0.0, HAUT_MURS - ENFONCEMENT_TOIT, 0.0) - Basis.from_scale(echelle) * centre
	return Transform3D(Basis.from_scale(Vector3.ONE * ECHELLE), Vector3.ZERO) \
			* Transform3D(Basis.from_scale(echelle), origine)


## Les triangles d'un modèle du kit, transformés (pour les mesures et les tests).
static func triangles_modele(chemin: String, t: Transform3D) -> PackedVector3Array:
	var sortie := PackedVector3Array()
	for m: Assembleur.Morceau in Assembleur.morceaux(chemin):
		var arrays := m.maillage.surface_get_arrays(m.surface)
		var sommets: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var tm := t * m.transformation
		if indices == null or indices.is_empty():
			for v in sommets:
				sortie.append(tm * v)
		else:
			for i in indices:
				sortie.append(tm * sommets[i])
	return sortie


## Hauteurs (min, max) où une verticale en (x, z) traverse ces triangles ; Vector2(INF, -INF) si aucune.
static func traversees_verticale(triangles: PackedVector3Array, x: float, z: float) -> Vector2:
	var bas := INF
	var haut := -INF
	var origine := Vector3(x, -100.0, z)
	for i in range(0, triangles.size(), 3):
		var p = Geometry3D.ray_intersects_triangle(origine, Vector3.UP, triangles[i], triangles[i + 1], triangles[i + 2])
		if p != null:
			bas = minf(bas, p.y)
			haut = maxf(haut, p.y)
	return Vector2(bas, haut)


func _ajouter_toit(assembleur: Assembleur) -> void:
	var modele := modele_toit(toit_modele)
	var t := transformation_toit(toit_modele)
	assembleur.ajouter_modele(DOSSIER + modele + ".glb", t)
	# Cheminée sur l'arrière du toit : son pied est caché dans le toit (vérifié par test_maisons).
	_piece(assembleur, "chimney", PIED_CHEMINEE, 0.0, Vector3.ONE * ECHELLE_CHEMINEE)


## Plaque ronde du numéro, au-dessus de la porte : sous l'avant-toit (le toit posé sur les murs
## descend à 2,2 m ; la plaque monte à 2,05 m).
const Y_PLAQUE := 1.74


func _ajouter_plaque(assembleur: Assembleur) -> void:
	var disque := CylinderMesh.new()
	disque.top_radius = 0.27
	disque.bottom_radius = 0.27
	disque.height = 0.06
	disque.radial_segments = 20
	disque.rings = 1
	var t := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, Y_PLAQUE, demi_emprise().y + 0.06))
	assembleur.ajouter_forme(disque, t, Color(1.0, 0.99, 0.96))
	var bord := CylinderMesh.new()
	bord.top_radius = 0.31
	bord.bottom_radius = 0.31
	bord.height = 0.04
	bord.radial_segments = 20
	bord.rings = 1
	assembleur.ajouter_forme(bord, t.translated_local(Vector3(0, -0.02, 0)), couleur_porte)
	# Le battant du kit a de grandes vitres de la couleur des murs : on le recouvre d'un battant
	# plein de la couleur de la porte, avec un hublot et une poignée, pour qu'on la voie bien.
	var z_battant := (PROFONDEUR * 0.5 - 0.5 + 0.475) * ECHELLE + 0.012
	var battant := BoxMesh.new()
	battant.size = Vector3(0.3 * ECHELLE, 1.12, 0.02)
	assembleur.ajouter_forme(battant, Transform3D(Basis(), Vector3(0, 0.11 + 0.56, z_battant)), couleur_porte)
	var hublot := CylinderMesh.new()
	hublot.top_radius = 0.15
	hublot.bottom_radius = 0.15
	hublot.height = 0.02
	hublot.radial_segments = 16
	hublot.rings = 1
	var t_hublot := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.22, z_battant + 0.005))
	assembleur.ajouter_forme(hublot, t_hublot, Color(0.78, 0.9, 1.0))
	var poignee := SphereMesh.new()
	poignee.radius = 0.05
	poignee.height = 0.1
	poignee.radial_segments = 8
	poignee.rings = 4
	assembleur.ajouter_forme(poignee, Transform3D(Basis(), Vector3(0.2, 0.75, z_battant + 0.03)), Color(1.0, 0.85, 0.4))


## Lot 8 : hauteur du centre du panneau « Ouvert » sur la porte d'un magasin (sous le hublot).
const Y_OUVERT := 0.98
## Lot 8 : un auvent au-dessus de chaque fenêtre de la façade : largeur, avancée, hauteur du haut (contre
## le mur) et du bord avant, nombre de rayures, et rayon des festons qui pendent sous le bord.
const AUVENT := {"largeur": 1.6, "avancee": 0.62, "haut": 2.06, "bas": 1.8, "rayures": 7, "feston": 0.115}


func _z_battant() -> float:
	return (PROFONDEUR * 0.5 - 0.5 + 0.475) * ECHELLE + 0.012


## Lot 8 : les auvents rayés (couleur du magasin et blanc) au-dessus des deux fenêtres de la façade,
## avec un lambrequin à festons ronds sur le bord avant.
func _ajouter_auvents(assembleur: Assembleur) -> void:
	var demi := demi_emprise()
	var largeur: float = AUVENT["largeur"]
	var avancee: float = AUVENT["avancee"]
	var pente := atan2(float(AUVENT["haut"]) - float(AUVENT["bas"]), avancee)
	var longueur := Vector2(avancee, float(AUVENT["haut"]) - float(AUVENT["bas"])).length()
	var n: int = AUVENT["rayures"]
	var blanc := Color(1.0, 0.99, 0.97)
	var feston := CylinderMesh.new()
	feston.top_radius = AUVENT["feston"]
	feston.bottom_radius = AUVENT["feston"]
	feston.height = 0.02
	feston.radial_segments = 12
	feston.rings = 1
	for x in [-ECHELLE, ECHELLE]:
		var milieu := Vector3(x, (float(AUVENT["haut"]) + float(AUVENT["bas"])) * 0.5, demi.y + avancee * 0.5)
		for k in n:
			var couleur := couleur_auvent if k % 2 == 0 else blanc
			var rayure := BoxMesh.new()
			rayure.size = Vector3(largeur / n, 0.03, longueur)
			var cx: float = x - largeur * 0.5 + (k + 0.5) * largeur / n
			assembleur.ajouter_forme(rayure, Transform3D(Basis(Vector3.RIGHT, pente), Vector3(cx, milieu.y, milieu.z)), couleur)
			# Le lambrequin (bande verticale du bord avant) et son feston arrondi.
			var bande := BoxMesh.new()
			bande.size = Vector3(largeur / n, 0.13, 0.025)
			var bord := Vector3(cx, float(AUVENT["bas"]) - 0.06, demi.y + avancee + 0.005)
			assembleur.ajouter_forme(bande, Transform3D(Basis(), bord), couleur)
			assembleur.ajouter_forme(feston, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), bord + Vector3(0, -0.065, 0)), couleur)
		# Deux petites équerres sous l'auvent, de la couleur du bois.
		for cote in [-1.0, 1.0]:
			var equerre := BoxMesh.new()
			equerre.size = Vector3(0.04, 0.04, avancee * 0.9)
			var p := Vector3(x + cote * (largeur * 0.5 - 0.08), float(AUVENT["bas"]) + 0.05, demi.y + avancee * 0.45)
			assembleur.ajouter_forme(equerre, Transform3D(Basis(Vector3.RIGHT, pente * 0.5), p), couleur_bois.darkened(0.15))


## Lot 8 : la petite planche blanche du panneau « Ouvert », accrochée à la porte (le texte est une étiquette).
func _ajouter_panneau_ouvert(assembleur: Assembleur) -> void:
	var planche := BoxMesh.new()
	planche.size = Vector3(0.58, 0.17, 0.02)
	assembleur.ajouter_forme(planche, Transform3D(Basis(), Vector3(0.0, Y_OUVERT, _z_battant() + 0.025)), Color(1.0, 0.99, 0.95))
	var bord := BoxMesh.new()
	bord.size = Vector3(0.62, 0.21, 0.015)
	assembleur.ajouter_forme(bord, Transform3D(Basis(), Vector3(0.0, Y_OUVERT, _z_battant() + 0.017)), Color(0.55, 0.78, 0.6))


## Lot 12 : le clocheton de l'école, à cheval sur le faîte du toit, côté façade : quatre poteaux blancs,
## une cloche dorée au milieu, un petit toit pointu de la couleur du toit. Hauteur du faîte : celle des
## murs plus celle du toit à pignon (HAUTEURS_TOITS).
const CLOCHETON := {"z": 0.0, "cote": 0.62, "haut": 0.75, "toit": 0.6}


func _ajouter_clocheton(assembleur: Assembleur) -> void:
	var faite := (HAUT_MURS + float(HAUTEURS_TOITS[modele_toit(toit_modele)])) * ECHELLE
	var y0 := faite - 0.35
	var c: float = CLOCHETON["cote"]
	var haut: float = CLOCHETON["haut"]
	var z: float = CLOCHETON["z"]
	var blanc := Color(1.0, 0.99, 0.96)
	# Le socle, enfoncé dans le toit.
	var socle := BoxMesh.new()
	socle.size = Vector3(c + 0.1, 0.5, c + 0.1)
	assembleur.ajouter_forme(socle, Transform3D(Basis(), Vector3(0, y0, z)), blanc)
	var poteau := BoxMesh.new()
	poteau.size = Vector3(0.09, haut, 0.09)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			assembleur.ajouter_forme(poteau, Transform3D(Basis(), Vector3(sx * c * 0.5, y0 + 0.25 + haut * 0.5, z + sz * c * 0.5)), blanc)
	var cloche := CylinderMesh.new()
	cloche.top_radius = 0.09
	cloche.bottom_radius = 0.2
	cloche.height = 0.3
	cloche.radial_segments = 12
	cloche.rings = 1
	var y_cloche := y0 + 0.25 + haut * 0.55
	assembleur.ajouter_forme(cloche, Transform3D(Basis(), Vector3(0, y_cloche, z)), Color(1.0, 0.8, 0.3))
	var battant := SphereMesh.new()
	battant.radius = 0.05
	battant.height = 0.1
	battant.radial_segments = 8
	battant.rings = 4
	assembleur.ajouter_forme(battant, Transform3D(Basis(), Vector3(0, y_cloche - 0.17, z)), Color(0.85, 0.6, 0.2))
	var chapeau := CylinderMesh.new()
	chapeau.top_radius = 0.0
	chapeau.bottom_radius = c * 0.78
	chapeau.height = float(CLOCHETON["toit"])
	chapeau.radial_segments = 4
	chapeau.rings = 1
	var y_toit := y0 + 0.25 + haut + chapeau.height * 0.5
	assembleur.ajouter_forme(chapeau, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, y_toit, z)), couleur_toit.darkened(0.08))
	var boule := SphereMesh.new()
	boule.radius = 0.06
	boule.height = 0.12
	boule.radial_segments = 8
	boule.rings = 4
	assembleur.ajouter_forme(boule, Transform3D(Basis(), Vector3(0, y_toit + chapeau.height * 0.5 + 0.03, z)), Color(1.0, 0.8, 0.3))


## Les fenêtres (lot 7 : allumées la nuit) : une transformation par fenêtre, dans le repère de la maison,
## juste derrière le mur (le cadre cache le bord), +Z vers dehors, mise à l'échelle d'un carreau un peu
## plus grand que l'ouverture.
static func fenetres_locales() -> Array[Transform3D]:
	var r: Array[Transform3D] = []
	var demi := demi_emprise()
	var y := FENETRE_Y * ECHELLE
	var taille := Vector3(FENETRE_TAILLE.x * ECHELLE + 0.22, FENETRE_TAILLE.y * ECHELLE + 0.24, 1.0)
	for f in [[Vector3(-ECHELLE, y, demi.y), Vector3.BACK], [Vector3(ECHELLE, y, demi.y), Vector3.BACK],
			[Vector3(0, y, -demi.y), Vector3.FORWARD], [Vector3(demi.x, y, 0), Vector3.RIGHT], [Vector3(-demi.x, y, 0), Vector3.LEFT]]:
		var dehors: Vector3 = f[1]
		var base := Basis(Vector3.UP, atan2(dehors.x, dehors.z)) * Basis.from_scale(taille)
		r.append(Transform3D(base, (f[0] as Vector3) - dehors * 0.3))
	return r


## Volets fermés sur toutes les fenêtres et panneau « bientôt » : visibles tant qu'il n'y a pas de liste.
func _ajouter_fermeture() -> void:
	_fermeture = Node3D.new()
	_fermeture.name = "Fermeture"
	add_child(_fermeture)
	var assembleur := Assembleur.new()
	var volet := BoxMesh.new()
	volet.size = Vector3(FENETRE_TAILLE.x * ECHELLE * 0.5 + 0.06, FENETRE_TAILLE.y * ECHELLE + 0.12, 0.05)
	var latte := BoxMesh.new()
	latte.size = Vector3(volet.size.x * 0.8, 0.05, 0.02)
	var couleur := couleur_porte.lerp(Color.WHITE, 0.25)
	var demi := demi_emprise()
	var y := FENETRE_Y * ECHELLE
	# Fenêtres : (centre sur le mur, direction vers l'extérieur).
	var fenetres := [
		[Vector3(-ECHELLE, y, demi.y), Vector3.BACK], [Vector3(ECHELLE, y, demi.y), Vector3.BACK],
		[Vector3(0, y, -demi.y), Vector3.FORWARD],
		[Vector3(demi.x, y, 0), Vector3.RIGHT], [Vector3(-demi.x, y, 0), Vector3.LEFT],
	]
	for f in fenetres:
		var centre: Vector3 = f[0]
		var dehors: Vector3 = f[1]
		var base := Basis(Vector3.UP, atan2(dehors.x, dehors.z))
		for cote in [-1.0, 1.0]:
			var p: Vector3 = centre + dehors * 0.2 + base * Vector3(cote * (volet.size.x * 0.5 + 0.005), 0, 0)
			assembleur.ajouter_forme(volet, Transform3D(base, p), couleur)
			for h in [-0.3, 0.0, 0.3]:
				assembleur.ajouter_forme(latte, Transform3D(base, p + base * Vector3(0, h, 0.035)), couleur.darkened(0.12))
	# Panneau « bientôt » planté à droite de la porte.
	var poteau := BoxMesh.new()
	poteau.size = Vector3(0.1, 1.1, 0.1)
	var pied := Vector3(1.75, 0.0, demi.y + 0.9)
	assembleur.ajouter_forme(poteau, Transform3D(Basis(), pied + Vector3(0, 0.55, 0)), Color(0.85, 0.66, 0.5))
	var planche := BoxMesh.new()
	planche.size = Vector3(1.25, 0.5, 0.07)
	assembleur.ajouter_forme(planche, Transform3D(Basis(), pied + Vector3(0, 1.05, 0.06)), Color(1.0, 0.97, 0.9))
	var cadre := BoxMesh.new()
	cadre.size = Vector3(1.35, 0.6, 0.05)
	assembleur.ajouter_forme(cadre, Transform3D(Basis(), pied + Vector3(0, 1.05, 0.03)), couleur_toit)
	var mi := assembleur.instance("VoletsEtPanneau")
	_fermeture.add_child(mi)
	var texte := _etiquette("Bientôt", 64, false)
	texte.name = "Bientot"
	texte.position = pied + Vector3(0, 1.05, 0.11)
	texte.pixel_size = 0.0055
	texte.outline_size = 0
	_fermeture.add_child(texte)
	_fermeture.visible = est_bientot()


func _ajouter_etiquettes() -> void:
	etiquette_numero = _etiquette(str(numero), 96, false)
	etiquette_numero.name = "Numero"
	etiquette_numero.pixel_size = 0.004
	etiquette_numero.outline_size = 0
	etiquette_numero.position = Vector3(0.0, Y_PLAQUE, demi_emprise().y + 0.1)
	add_child(etiquette_numero)
	if ecole:
		# L'école n'a pas de numéro : une cloche sur la plaque.
		etiquette_numero.visible = false
		add_child(_dessin_plaque("cloche"))
	if magasin != "":
		# Un magasin n'a pas de numéro : son dessin (robe, fauteuil) sur la plaque, et « Ouvert ».
		etiquette_numero.visible = false
		var dessin := Sprite3D.new()
		dessin.name = "Enseigne"
		dessin.texture = Icones.texture(ICONES_MAGASINS.get(magasin, "robe"))
		dessin.modulate = COULEUR_TEXTE
		dessin.shaded = false
		dessin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dessin.pixel_size = 0.4 / float(Icones.COTE)
		dessin.position = Vector3(0.0, Y_PLAQUE, demi_emprise().y + 0.1)
		add_child(dessin)
		var ouvert := _etiquette("Ouvert", 48, false)
		ouvert.name = "Ouvert"
		ouvert.pixel_size = 0.0034
		ouvert.outline_size = 0
		ouvert.modulate = Color(0.3, 0.55, 0.38)
		ouvert.position = Vector3(0.0, Y_OUVERT, _z_battant() + 0.04)
		add_child(ouvert)
	# Le nom, toujours face à la caméra, devant le haut de la façade.
	etiquette_nom = _etiquette(nom, TAILLE_NOM, true)
	etiquette_nom.name = "Nom"
	etiquette_nom.position = Vector3(0.0, 3.0, demi_emprise().y + 1.5)
	add_child(etiquette_nom)
	picto = Sprite3D.new()
	picto.name = "Pictogramme"
	picto.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	picto.shaded = false
	picto.modulate = COULEUR_TEXTE
	picto.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picto.position = etiquette_nom.position
	picto.visible = false
	add_child(picto)
	_mettre_a_jour_nom()


## Nom (de la liste ou de la maison) et pictogramme, centrés ensemble ; un nom long rapetisse
## pour tenir sur la largeur de la maison.
func _mettre_a_jour_nom() -> void:
	var police := ThemeDB.fallback_font
	var icone: String = Icones.PAR_TYPE.get(type_liste, "")
	var texte := texte_affiche()
	var taille := TAILLE_NOM
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var largeur_picto := taille * LARGEUR_PICTO + ECART_PICTO if icone != "" else 0.0
	if largeur + largeur_picto > LARGEUR_NOM_MAX:
		var facteur := LARGEUR_NOM_MAX / (largeur + largeur_picto)
		taille = maxi(TAILLE_NOM_MIN, int(taille * facteur))
		largeur *= float(taille) / TAILLE_NOM
		largeur_picto = taille * LARGEUR_PICTO + ECART_PICTO if icone != "" else 0.0
	# Le nom et l'icône forment un groupe centré : l'icône à gauche, puis le nom.
	var total := largeur + largeur_picto
	etiquette_nom.text = texte
	etiquette_nom.font_size = taille
	etiquette_nom.offset = Vector2(total * 0.5 - largeur * 0.5, 0.0)
	picto.visible = icone != ""
	if icone != "":
		var t := Icones.texture(icone)
		picto.texture = t
		var cote_monde := taille * LARGEUR_PICTO * PIXEL_ETIQUETTE
		picto.pixel_size = cote_monde / float(t.get_width())
		var centre_x := (-total * 0.5 + taille * LARGEUR_PICTO * 0.5) * PIXEL_ETIQUETTE
		picto.offset = Vector2(centre_x / picto.pixel_size, 0.0)


## Liste Ninja : la maison devient dorée (teinte et reflets du shader) et des étincelles dorées
## scintillent doucement autour du toit. Faux : la maison reprend ses couleurs pastel.
func definir_ninja(valeur: bool) -> void:
	doree = valeur
	if _matiere:
		_matiere.set_shader_parameter("doree", 1.0 if valeur else 0.0)
	if etincelles:
		etincelles.visible = valeur


func _ajouter_etincelles() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER_SCINTILLEMENT
	matiere.set_shader_parameter("etoile", TEXTURE_ETOILE)
	matiere.set_shader_parameter("teinte", Color(1.0, 0.85, 0.4))
	quad.material = matiere
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = ETINCELLES
	var alea := RandomNumberGenerator.new()
	alea.seed = 777 + numero
	var demi := demi_emprise()
	for e in ETINCELLES:
		var angle := TAU * e / ETINCELLES + alea.randf() * 0.3
		var p := Vector3(cos(angle) * (demi.x + 0.3), 2.2 + alea.randf() * 3.2, sin(angle) * (demi.y + 0.3))
		mm.set_instance_transform(e, Transform3D(Basis(), p))
		mm.set_instance_custom_data(e, Color(alea.randf(), 0.6 + alea.randf() * 0.35, 0.6 + alea.randf() * 0.5, 0.0))
	etincelles = MultiMeshInstance3D.new()
	etincelles.name = "Etincelles"
	etincelles.multimesh = mm
	etincelles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	etincelles.visible = doree
	add_child(etincelles)


## Un dessin (Icones) posé sur la plaque ronde, à la place du numéro.
func _dessin_plaque(icone: String) -> Sprite3D:
	var dessin := Sprite3D.new()
	dessin.name = "Enseigne"
	dessin.texture = Icones.texture(icone)
	dessin.modulate = COULEUR_TEXTE
	dessin.shaded = false
	dessin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dessin.pixel_size = 0.4 / float(Icones.COTE)
	dessin.position = Vector3(0.0, Y_PLAQUE, demi_emprise().y + 0.1)
	return dessin


func _etiquette(texte: String, taille: int, face_camera: bool) -> Label3D:
	var etiquette := Label3D.new()
	etiquette.text = texte
	etiquette.font_size = taille
	etiquette.pixel_size = 0.008
	etiquette.modulate = Color(0.36, 0.22, 0.36)
	etiquette.outline_modulate = Color(1.0, 0.98, 0.95)
	etiquette.outline_size = 22
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED if face_camera else BaseMaterial3D.BILLBOARD_DISABLED
	etiquette.double_sided = false
	etiquette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return etiquette


func _ajouter_collisions() -> void:
	var corps := StaticBody3D.new()
	corps.name = "Collision"
	add_child(corps)
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	var demi := demi_emprise()
	boite.size = Vector3(demi.x * 2.0 + 0.2, 4.0, demi.y * 2.0 + 0.2)
	forme.shape = boite
	forme.position.y = 2.0
	corps.add_child(forme)
	# La porte : une zone qu'on peut toucher (rayon depuis la caméra).
	porte = Area3D.new()
	porte.name = "Porte"
	porte.collision_layer = COUCHE_INTERACTIFS
	porte.collision_mask = 0
	porte.monitoring = false
	porte.monitorable = false
	porte.set_meta("maison", numero)
	var zone := CollisionShape3D.new()
	var boite_porte := BoxShape3D.new()
	boite_porte.size = Vector3(1.5, 2.2, 0.6)
	zone.shape = boite_porte
	zone.position = Vector3(0.0, 1.1, demi.y + 0.2)
	porte.add_child(zone)
	add_child(porte)
