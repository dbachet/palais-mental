class_name PersonnageQuaternius
extends Node3D
## La fille chibi, assemblée par code à partir des packs Quaternius (CC0, voir ASSETS.md).
##
## Arbre construit par `assembler()` :
##   PersonnageQuaternius (échelle globale : environ 0,95 m de haut, 2,7 têtes)
##   └── Corps (scène importée Superhero_Female_FullBody, descendue pour les jambes courtes)
##       ├── Armature/Skeleton3D  (le seul squelette : 65 os, nommage UE5)
##       │   ├── Tete                        (grosse tête ronde construite, visage dessiné : TeteChibi)
##       │   ├── Tenue_Haut, Tenue_Bras, Tenue_Bas, Tenue_Pieds   (pièces de tenue, étape 6 ; ou cousues
##       │   │                                 par code, lot 3 : Couture, sans Tenue_Bras)
##       │   ├── Peau                        (bras, jambes, mains, pieds que rien ne couvre : Couture.peau)
##       │   ├── Cheveux                     (une coiffure du pack, regonflée autour de la tête)
##       │   ├── Accessoires                 (tous les accessoires portés, fusionnés : Accessoires)
##       │   └── ModificateurChibi           (tête × 1,9, cou × 1,35, buste × 0,62, cuisses × 0,5…)
##       └── AnimationPlayer (bibliothèque assets/quaternius/genere/animations.res)
##
## Tous les maillages des packs sont skinnés sur le même squelette de 65 os, avec les mêmes poses
## de liaison (vérifié) : les pièces de tenue sont préparées une fois en .res
## (outils/preparer_personnage.gd -> genere/pieces/) et partagent le Skin du corps (skin.res).
## Changer une pièce à l'atelier ne recharge donc aucun glTF.
##
## Interface : definir_vitesse(), etat(), animation_jouee() (ModelePersonnage, Joueuse) ;
## atelier (via GardeRobe.appliquer) : definir_piece(emplacement, source), definir_coiffure(nom),
## definir_couleur(partie, couleur), definir_motif(partie, motif, couleur),
## definir_accessoires([[nom, couleur], …]), definir_maquillage({…}).
##
## Lot 3 (nouveaux vêtements) : une « source » est soit une tenue du pack (SOURCES), soit une pièce
## cousue par code (Couture.PIECES : robe, jupe, T-shirt…), préparée dans genere/couture/ et dessinée
## avec le shader de tissu (couleur, motif). La peau des bras et des jambes que rien ne couvre est un
## maillage à part (« Peau », teinte des mains), refait à chaque changement de pièce.

const CORPS := "res://assets/quaternius/base/Superhero_Female_FullBody.gltf"
## Les coiffures du pack (« Rigged to Head Bone »), et leur texture éclaircie. « couettes » : les
## chignons avec deux couettes (TeteChibi), comme le prototype validé.
const COIFFURES := {
	"couettes": "res://assets/quaternius/base/Hair_Buns.gltf",
	"chignons": "res://assets/quaternius/base/Hair_Buns.gltf",
	"longs": "res://assets/quaternius/base/Hair_Long.gltf",
	"raie": "res://assets/quaternius/base/Hair_SimpleParted.gltf",
	"courts": "res://assets/quaternius/base/Hair_BuzzedFemale.gltf",
}
const TEXTURES_CHEVEUX := {
	"T_Hair_1": "res://assets/quaternius/genere/T_Hair_1_BaseColor_Clair.png",
	"T_Hair_2": "res://assets/quaternius/genere/T_Hair_2_BaseColor_Clair.png",
}
## Les deux tenues du pack : fichier, textures, et maillages de chaque emplacement. Le haut porte
## ses bras (manches et mains), l'emplacement « bras » suit donc le haut.
const SOURCES := {
	"paysanne": {
		"gltf": "res://assets/quaternius/tenues/Female_Peasant.gltf",
		"texture": "res://assets/quaternius/tenues/T_Peasant_BaseColor.png",
		"claire": "res://assets/quaternius/genere/T_Peasant_BaseColor_Clair.png",
		"normale": "res://assets/quaternius/tenues/T_Peasant_Normal.png",
		"haut": ["Female_Peasant_Body"], "bras": ["Female_Peasant_Arms"],
		"bas": ["Female_Peasant_Legs"], "chaussures": ["Female_Peasant_Feet"],
	},
	"exploratrice": {
		"gltf": "res://assets/quaternius/tenues/Female_Ranger.gltf",
		"texture": "res://assets/quaternius/tenues/T_Ranger_BaseColor.png",
		"claire": "res://assets/quaternius/genere/T_Ranger_BaseColor_Clair.png",
		"normale": "res://assets/quaternius/tenues/T_Ranger_Normal.png",
		"haut": ["Female_Ranger_Body", "Female_Ranger_Body_Belt_1", "Female_Ranger_Body_Belt_2"],
		"bras": ["Female_Ranger_Arms", "Female_Ranger_Arms_Bracer"],
		"bas": ["Female_Ranger_Legs"], "chaussures": ["Female_Ranger_Feet"],
	},
}
const EMPLACEMENTS: PackedStringArray = ["haut", "bas", "chaussures"]
## Ce que couvrent les pièces du pack (Couture.zones_visibles) : le haut a ses manches et ses mains ;
## le pantalon descend à 0,435 m (dans les chaussures) ; les bottines montent à 0,459 m, les grandes
## bottes à 0,556 m (repère de liaison, mesurés sur les maillages).
const COUVERTURE_PACK := {
	"haut": {"bras": INF},
	"bas": {"jambes": Vector2(0.435, 2.0)},
	"chaussures": {"paysanne": {"jambes": Vector2(-1.0, 0.4587)}, "exploratrice": {"jambes": Vector2(-1.0, 0.556)}},
}
## Nom du nœud de chaque emplacement sous le squelette.
const NOEUDS := {"haut": "Tenue_Haut", "bras": "Tenue_Bras", "bas": "Tenue_Bas", "chaussures": "Tenue_Pieds"}
## Source des animations (utilisée seulement par outils/preparer_personnage.gd).
const ANIMATIONS_GLB := "res://assets/quaternius/animations/UAL1_Standard.glb"
## Ressources préparées par outils/preparer_personnage.gd.
const GENERE := "res://assets/quaternius/genere/"
const TETE_RES := GENERE + "tete.res"
## La tête en forme de cœur (pommettes larges, menton pointu : TeteChibi.FORMES), préparée à côté.
const TETE_COEUR_RES := GENERE + "tete_coeur.res"
## Les coiffures regonflées autour de la grosse tête (TeteChibi.cheveux), préparées une fois.
const CHEVEUX := GENERE + "cheveux/"
## Formes de tête de l'atelier (identifiants de la section [visage] de garde_robe.cfg) : le maillage
## de la tête, et une échelle de plus de l'os Head par axe du modèle (x largeur, y hauteur,
## z profondeur ; cheveux et accessoires suivent). Ronde : la tête chibi du prototype validé.
const FORMES_TETE := {
	"ronde": {"maillage": TETE_RES, "echelle": Vector3.ONE},
	"ovale": {"maillage": TETE_RES, "echelle": Vector3(0.92, 1.08, 0.97)},
	"coeur": {"maillage": TETE_COEUR_RES, "echelle": Vector3.ONE},
	"petite": {"maillage": TETE_RES, "echelle": Vector3(0.9, 0.9, 0.9)},
}
const PIECES := GENERE + "pieces/"
const SKIN_RES := GENERE + "pieces/skin.res"
const ANIMATIONS_RES := GENERE + "animations.res"

## État -> animation de UAL1 (Godot retire le suffixe « _Loop » à l'import et met la boucle).
const ANIMATIONS := {
	"repos": "Idle", "marche": "Walk", "course": "Jog_Fwd",
	"interagir": "Interact", "ramasser": "PickUp_Table", "danser": "Dance",
	"saut": "Jump_Start", "en_l_air": "Jump", "atterrissage": "Jump_Land",
	"assise": "Sitting_Idle", "manger": AnimationManger.NOM,
	"nage": "Swim_Fwd", "nage_repos": "Swim_Idle",
}
## Actions du jeu libre (Ma maison : manger, s'asseoir, s'allonger, toucher un objet), jouées par
## jouer_action() : action -> animation. « allongee » : Idle (la fille est couchée par ActionsMaison),
## avec PoseAllongee par-dessus (bassin, dos et jambes droits) ; « assise » : Sitting_Idle, avec
## PoseAssise par-dessus (mollets avancés selon le siège, ActionsMaison.pose_assise()).
## Les actions d'un coup (manger, interagir) reviennent seules au repos ; les autres attendent
## finir_action().
const ACTIONS := {"manger": "Manger", "interagir": "Interact", "assise": "Sitting_Idle", "allongee": "Idle"}
const ACTIONS_TENUES: PackedStringArray = ["assise", "allongee"]
## Nage (lot 5) : Swim_Fwd en avançant, Swim_Idle sur place, avec PoseNage par-dessus : en avançant, le
## corps est redressé de NAGE_REDRESSE et la tête relevée de NAGE_TETE (radians), pour que le visage reste
## au-dessus de l'eau ; sur place, Swim_Idle est déjà debout. Rythme de Swim_Fwd : 1 à VITESSE_NAGE m/s.
## Elle se balance doucement sur l'eau (BALANCEMENT_NAGE m, période PERIODE_BALANCEMENT s).
const NAGE_REDRESSE := 0.9
const NAGE_TETE := -0.3
const VITESSE_NAGE := 0.85
const SEUIL_NAGE := 0.12
const BALANCEMENT_NAGE := 0.014
const PERIODE_BALANCEMENT := 2.6
## Rythme de lecture de Interact (un geste vif : la main touche l'objet vers 0,5 s).
const RYTHME_INTERAGIR := 1.4
## Saut (retour de l'enfant) : Jump_Start est joué à partir de DEBUT_SAUT (la flexion d'avant
## l'élan est déjà passée quand la joueuse décolle), plus vite, puis Jump (en boucle) jusqu'au sol ;
## Jump_Land seulement si elle atterrit sans avancer, raccourci, puis retour à Idle/Walk/Jog.
const DEBUT_SAUT := 0.8
const RYTHME_SAUT := 1.6
const RYTHME_ATTERRISSAGE := 1.8
## Part de Jump_Land jouée avant de revenir au repos (la fin est un long relevé).
const PART_ATTERRISSAGE := 0.55
## Vitesse au sol (m/s) de chaque animation pour le rig adulte, mesurée sur la version
## « root motion » du pack (UAL1_Standard_RM.glb : déplacement de l'os root sur un cycle) :
## Walk 1,3 m en 1,333 s ; Jog_Fwd 5,0 m en 0,933 s.
const VITESSE_ANIMATION := {"Walk": 1.3 / 1.3333, "Jog_Fwd": 5.0 / 0.9333}
## Hauteur des hanches (os des cuisses) du rig adulte au repos, en mètres.
const HAUTEUR_HANCHES := 0.944
## Les animations UAL placent le bassin un peu plus bas que le repos de ce corps : sans rien
## faire, les semelles s'enfoncent d'environ 5 cm (adulte) au repos. On remonte d'autant.
const SOULEVEMENT := 0.05

## Os des mains (et des doigts) : sert à séparer mains et manches dans la tenue paysanne.
const PREFIXES_MAINS: PackedStringArray = ["hand_", "index_", "middle_", "pinky_", "ring_", "thumb_"]

## Parties qu'on peut teindre, avec leur couleur par défaut (GardeRobe en donne d'autres).
const COULEURS_DEFAUT := {
	"cheveux": Color(0.72, 0.47, 0.34),     # châtain chaud
	"haut": Color(1.0, 0.74, 0.84),         # rose
	"bas": Color(0.8, 0.72, 1.0),           # lavande
	"chaussures": Color(0.72, 0.62, 0.92),  # lavande soutenue
	"peau": Color(1.0, 0.88, 0.8),          # peau claire (teinte de la texture éclaircie)
}

## Échelles de la « vraie chibi » (prototype validé, ModificateurChibi) : absolues, par rapport au
## modèle adulte d'origine ; puis tout le personnage × echelle_globale.
@export var echelle_globale := 0.72
@export var echelle_tete := 1.9
@export var echelle_cou := 1.35
@export var echelle_buste := 0.62
@export var echelle_bras := 0.66
@export var echelle_bassin := 0.85
@export var echelle_jambes := 0.5
@export var coiffure := "couettes"
## Forme de la tête (FORMES_TETE).
var forme_tete := "ronde"
## Durée du fondu entre deux animations (s).
@export var fondu := 0.25
## Vitesses (m/s) qui séparent repos, marche et course, avec une petite hystérésis.
@export var seuil_marche := 0.15
@export var seuil_course := 1.9
@export var hysteresis := 0.15
## Limites du rythme de lecture (pour que les pieds ne glissent pas, il suit la vitesse ; les
## jambes courtes de la vraie chibi font des pas plus rapides).
@export var rythme_min := 0.6
@export var rythme_max := 3.0

var corps: Node3D
var squelette: Skeleton3D
var lecteur: AnimationPlayer
var modificateur: ModificateurChibi
## Pose couchée (dos et jambes droits), active seulement pendant l'action « allongee ».
var pose_allongee: PoseAllongee
## Pose assise accordée au siège (mollets avancés), active seulement pendant l'action « assise ».
var pose_assise: PoseAssise
## Pose de nage (corps redressé, tête relevée), active seulement dans l'eau profonde (lot 5).
var pose_nage: PoseNage
var _fondu_pose: Tween
var _fondu_assise: Tween
var _fondu_nage: Tween
## La source (« paysanne », « exploratrice ») de chaque emplacement.
var pieces := {"haut": "paysanne", "bas": "paysanne", "chaussures": "paysanne"}
## Les accessoires portés : [[nom, couleur], …].
var accessoires: Array = []
var _etat := "repos"
var _vitesse := 0.0
## Vrai dans l'eau profonde (nager()).
var _nage := false
var _temps_nage := 0.0
## partie -> Material (haut, manches, bas, chaussures, mains, cheveux : StandardMaterial3D ;
## peau : le ShaderMaterial du visage)
var _materiaux := {}
## emplacement -> ShaderMaterial du tissu des pièces cousues (Couture, tissu.gdshader)
var _tissus := {}
var _couleurs := {}
var _cheveux: MeshInstance3D
var _skin: Skin
## Pose de liaison de l'os Head dans le Skin des cheveux (base de celle des couettes).
var _liaison_tete := Transform3D.IDENTITY
## Couettes ramenées devant les épaules, de 0 (elles pendent) à 1 (TeteChibi.pose_couettes) : assise
## entre des accoudoirs serrés (ActionsMaison.pose_assise()).
var couettes_devant := 0.0:
	set(v):
		couettes_devant = clampf(v, 0.0, 1.0)
		_poser_couettes()
var _fondu_couettes: Tween


# ---------------------------------------------------------------------------
# Assemblage
# ---------------------------------------------------------------------------

## Construit le personnage. Renvoie faux (avec un avertissement, sans erreur) s'il manque
## une ressource ; rien n'est alors ajouté à l'arbre.
func assembler() -> bool:
	if not COIFFURES.has(coiffure):
		push_warning("Personnage Quaternius : coiffure inconnue « %s »." % coiffure)
		return false
	var necessaires := [CORPS, COIFFURES[coiffure], chemin_cheveux(coiffure), TETE_RES, TETE_COEUR_RES, SKIN_RES, ANIMATIONS_RES, VisageKawaii.SHADER,
			VisageKawaii.TEXTURE_PEAU]
	for source in SOURCES:
		necessaires.append(SOURCES[source]["claire"])
		for emplacement in ["haut", "bras", "bas", "chaussures"]:
			necessaires.append(chemin_piece(emplacement, source))
	necessaires.append_array([Couture.PEAU_RES, Couture.SHADER])
	for chemin in necessaires:
		if not ResourceLoader.exists(chemin):
			push_warning("Personnage Quaternius : ressource manquante « %s »." % chemin)
			return false
	corps = (load(CORPS) as PackedScene).instantiate() as Node3D
	squelette = corps.get_node_or_null("Armature/Skeleton3D") as Skeleton3D
	if squelette == null or squelette.find_bone("Head") == -1:
		push_warning("Personnage Quaternius : squelette ou os « Head » introuvable.")
		corps.free()
		return false
	corps.name = "Corps"
	scale = Vector3.ONE * echelle_globale
	# Les cuisses réduites remontent les pieds : on descend tout le corps d'autant (le bassin des
	# animations est descendu de SOULEVEMENT, réduit comme les jambes par ModificateurChibi).
	corps.position.y = SOULEVEMENT * echelle_jambes - (1.0 - echelle_jambes) * HAUTEUR_HANCHES
	add_child(corps)
	_skin = load(SKIN_RES) as Skin
	_creer_materiaux()
	_preparer_tete()
	for emplacement in EMPLACEMENTS:
		definir_piece(emplacement, pieces[emplacement])
	definir_coiffure(coiffure)
	modificateur = ModificateurChibi.new()
	modificateur.name = "ModificateurChibi"
	modificateur.echelle_tete = echelle_tete
	modificateur.echelle_cou = echelle_cou
	modificateur.echelle_buste = echelle_buste
	modificateur.echelle_bras = echelle_bras
	modificateur.echelle_bassin = echelle_bassin
	modificateur.echelle_jambes = echelle_jambes
	squelette.add_child(modificateur)
	pose_allongee = PoseAllongee.new()
	pose_allongee.name = "PoseAllongee"
	pose_allongee.influence = 0.0
	pose_allongee.active = false
	squelette.add_child(pose_allongee)
	pose_assise = PoseAssise.new()
	pose_assise.name = "PoseAssise"
	pose_assise.influence = 0.0
	pose_assise.active = false
	squelette.add_child(pose_assise)
	pose_nage = PoseNage.new()
	pose_nage.name = "PoseNage"
	pose_nage.influence = 0.0
	pose_nage.active = false
	squelette.add_child(pose_nage)
	definir_forme_tete(forme_tete)
	_preparer_animations()
	for partie in COULEURS_DEFAUT:
		definir_couleur(partie, COULEURS_DEFAUT[partie])
	return true


static func chemin_piece(emplacement: String, source: String) -> String:
	return PIECES + "%s_%s.res" % [emplacement, source]


## Une source de pièce connue : une tenue du pack ou une pièce cousue (Couture).
static func source_connue(source: String) -> bool:
	return SOURCES.has(source) or Couture.existe(source)


static func chemin_cheveux(nom: String) -> String:
	return CHEVEUX + "%s.res" % nom


func _creer_materiaux() -> void:
	for partie in ["haut", "manches", "bas", "chaussures", "mains", "cheveux"]:
		var m := StandardMaterial3D.new()
		m.roughness = 0.85
		m.metallic = 0.0
		if partie == "cheveux":
			m.roughness = 0.6
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			# Les couettes sont un peu plus sombres (couleur de sommet, TeteChibi).
			m.vertex_color_use_as_albedo = true
		_materiaux[partie] = m
	_materiaux["peau"] = VisageKawaii.materiau()
	var shader := load(Couture.SHADER) as Shader
	for emplacement in EMPLACEMENTS:
		var t := ShaderMaterial.new()
		t.shader = shader
		t.set_shader_parameter("densite", Couture.DENSITE)
		_tissus[emplacement] = t


## Remplace le corps entier par la grosse tête chibi précalculée (TeteChibi) ; yeux, sourcils et
## cils d'origine (réalistes) sont retirés : le visage est dessiné par le shader.
func _preparer_tete() -> void:
	var original := squelette.get_node("Superhero_Female") as MeshInstance3D
	original.name = "Tete"
	original.mesh = load(TETE_RES) as Mesh
	original.set_surface_override_material(0, _materiaux["peau"])
	for nom in ["Eyes", "Eyebrows"]:
		var n := squelette.get_node_or_null(nom)
		if n:
			squelette.remove_child(n)
			n.free()


## Met la pièce `source` (« paysanne », « exploratrice », ou une pièce cousue de Couture.PIECES) à
## l'emplacement « haut », « bas » ou « chaussures ». Le haut du pack amène ses bras (manches,
## mains) ; une pièce cousue est d'un seul tenant (la peau autour : « Peau »).
func definir_piece(emplacement: String, source: String) -> bool:
	if not emplacement in EMPLACEMENTS or not source_connue(source) or squelette == null:
		push_warning("Pièce inconnue : %s / %s" % [emplacement, source])
		return false
	if Couture.existe(source):
		return _definir_piece_cousue(emplacement, source)
	pieces[emplacement] = source
	var a_poser := [emplacement]
	if emplacement == "haut":
		a_poser.append("bras")
	for e: String in a_poser:
		var instance := _instance_piece(e)
		instance.mesh = load(chemin_piece(e, source)) as Mesh
		var parties: Array = ["manches", "mains"] if e == "bras" else [e]
		for s in parties.size():
			instance.set_surface_override_material(s, _materiaux[parties[s]])
	var texture: Texture2D = load(SOURCES[source]["claire"])
	var normale: Texture2D = load(SOURCES[source]["normale"]) if ResourceLoader.exists(SOURCES[source]["normale"]) else null
	for partie in (["haut", "manches"] if emplacement == "haut" else [emplacement]):
		var m := _materiaux[partie] as StandardMaterial3D
		m.albedo_texture = texture
		# Pas de relief sur le haut : la carte de normales du pack dessine une poitrine d'adulte.
		m.normal_enabled = normale != null and partie != "haut"
		m.normal_texture = normale if m.normal_enabled else null
	if emplacement == "haut":
		(squelette.get_node(NOEUDS["bras"]) as MeshInstance3D).visible = true
	_mettre_a_jour_peau()
	return true


func _definir_piece_cousue(emplacement: String, id: String) -> bool:
	if str(Couture.PIECES[id]["emplacement"]) != emplacement or not ResourceLoader.exists(Couture.chemin(id)):
		push_warning("Pièce cousue introuvable : %s / %s" % [emplacement, id])
		return false
	pieces[emplacement] = id
	var instance := _instance_piece(emplacement)
	instance.mesh = load(Couture.chemin(id)) as Mesh
	instance.set_surface_override_material(0, _tissus[emplacement])
	if emplacement == "haut":
		var bras := squelette.get_node_or_null(NOEUDS["bras"]) as MeshInstance3D
		if bras:
			bras.visible = false
	_mettre_a_jour_peau()
	return true


func _instance_piece(e: String) -> MeshInstance3D:
	var instance := squelette.get_node_or_null(NOEUDS[e]) as MeshInstance3D
	if instance == null:
		instance = MeshInstance3D.new()
		instance.name = NOEUDS[e]
		squelette.add_child(instance)
		instance.skeleton = NodePath("..")
		instance.skin = _skin
	return instance


## Vrai si le haut porté est une robe (le bas n'est alors pas montré).
func porte_une_robe() -> bool:
	var h := str(pieces.get("haut", ""))
	return Couture.existe(h) and bool(Couture.PIECES[h].get("robe", false))


## Épaisseur (m, personnage fini) du tissu sous elle, assise ou allongée : une jupe ou une robe
## passe sous les cuisses et les fesses (Couture.PIECES, « dessous ») ; ActionsMaison la pose d'autant
## plus haut.
func epaisseur_dessous() -> float:
	var r := 0.0
	for e in EMPLACEMENTS:
		if e == "bas" and porte_une_robe():
			continue
		r = maxf(r, float(couverture(e).get("dessous", 0.0)))
	return r


## Ce que couvre la pièce de l'emplacement `e` (Couture.zones_visibles).
func couverture(e: String) -> Dictionary:
	var source := str(pieces.get(e, ""))
	if Couture.existe(source):
		return Couture.PIECES[source]
	if e == "chaussures":
		return COUVERTURE_PACK["chaussures"].get(source, {})
	return COUVERTURE_PACK.get(e, {})


## La peau visible : les zones des bras et des jambes qu'aucune pièce portée ne couvre ; le bas est
## caché sous une robe.
func _mettre_a_jour_peau() -> void:
	if squelette == null or pieces.size() < EMPLACEMENTS.size():
		return
	var robe := porte_une_robe()
	var bas := squelette.get_node_or_null(NOEUDS["bas"]) as MeshInstance3D
	if bas:
		bas.visible = not robe
	var couverts: Array = []
	for e in EMPLACEMENTS:
		if e == "bas" and robe:
			continue
		couverts.append(couverture(e))
	var maillage := Couture.peau(Couture.zones_visibles(couverts))
	var peau := squelette.get_node_or_null("Peau") as MeshInstance3D
	if peau == null:
		peau = MeshInstance3D.new()
		peau.name = "Peau"
		squelette.add_child(peau)
		peau.skeleton = NodePath("..")
		peau.skin = _skin
	peau.mesh = maillage
	peau.visible = maillage != null
	if maillage:
		peau.set_surface_override_material(0, _materiaux["mains"])


## Forme de la tête (« ronde », « ovale », « coeur », « petite ») : maillage et échelle de la tête.
func definir_forme_tete(forme: String) -> bool:
	if not FORMES_TETE.has(forme) or squelette == null:
		push_warning("Forme de tête inconnue : %s" % forme)
		return false
	var tete := squelette.get_node_or_null("Tete") as MeshInstance3D
	var maillage := load(FORMES_TETE[forme]["maillage"]) as Mesh
	if tete and tete.mesh != maillage:
		tete.mesh = maillage
	if modificateur:
		modificateur.forme_tete = FORMES_TETE[forme]["echelle"]
	forme_tete = forme
	return true


## Change de coiffure (« couettes », « chignons », « longs », « raie », « courts ») en gardant la
## couleur : le maillage regonflé autour de la grosse tête (genere/cheveux/), skinné par le Skin
## de la coiffure du pack.
func definir_coiffure(nom: String) -> bool:
	if not COIFFURES.has(nom) or squelette == null or not ResourceLoader.exists(chemin_cheveux(nom)):
		push_warning("Coiffure inconnue : %s" % nom)
		return false
	var scene := (load(COIFFURES[nom]) as PackedScene).instantiate()
	var squelette_coiffure := scene.get_node("Armature/Skeleton3D")
	var nouveaux := squelette_coiffure.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)
	if nouveaux.is_empty():
		scene.free()
		return false
	if _cheveux:
		squelette.remove_child(_cheveux)  # tout de suite : le nom « Cheveux » se libère
		_cheveux.queue_free()
	_cheveux = nouveaux[0]
	var origine := _cheveux.mesh.surface_get_material(0) as BaseMaterial3D
	_cheveux.mesh = load(chemin_cheveux(nom)) as Mesh
	if _cheveux.skin and _cheveux.skin.get_bind_count() == TeteChibi.BIND_COUETTES:
		# La liaison des couettes (TeteChibi.cheveux) : l'os Head encore, pose réglée par couettes_devant.
		_cheveux.skin = _cheveux.skin.duplicate() as Skin
		var tete := -1
		for b in _cheveux.skin.get_bind_count():
			if _cheveux.skin.get_bind_name(b) == "Head":
				tete = b
		_cheveux.skin.add_named_bind("Head", _cheveux.skin.get_bind_pose(tete))
		_liaison_tete = _cheveux.skin.get_bind_pose(tete)
	_rattacher(_cheveux, "Cheveux")
	_poser_couettes()
	scene.free()
	# Texture du pack éclaircie en gris (les cheveux peuvent devenir blonds ou pastel).
	var m := _materiaux["cheveux"] as StandardMaterial3D
	var nom_texture := "T_Hair_2"
	if origine and origine.albedo_texture and "Hair_1" in origine.albedo_texture.resource_path:
		nom_texture = "T_Hair_1"
	m.albedo_texture = load(TEXTURES_CHEVEUX[nom_texture])
	_cheveux.set_surface_override_material(0, m)
	coiffure = nom
	return true


func _poser_couettes() -> void:
	if _cheveux and _cheveux.skin and _cheveux.skin.get_bind_count() > TeteChibi.BIND_COUETTES:
		_cheveux.skin.set_bind_pose(TeteChibi.BIND_COUETTES, _liaison_tete * TeteChibi.pose_couettes(couettes_devant))


## Couettes devant (ou non), en fondu de 0,2 s comme les poses.
func ramener_couettes(devant: float) -> void:
	if _fondu_couettes and _fondu_couettes.is_valid():
		_fondu_couettes.kill()
	if not is_inside_tree() or is_equal_approx(devant, couettes_devant):
		couettes_devant = devant
		return
	_fondu_couettes = create_tween()
	_fondu_couettes.tween_property(self, "couettes_devant", devant, 0.2)


func _rattacher(instance: MeshInstance3D, nom: String) -> void:
	instance.get_parent().remove_child(instance)
	instance.owner = null
	instance.name = nom
	squelette.add_child(instance)
	instance.skeleton = NodePath("..")


## Teinte d'une partie : « cheveux », « haut », « manches », « bas », « chaussures », « mains »,
## « peau ». Les manches suivent le haut (un peu plus claires), les mains et les sourcils suivent
## la peau et les cheveux.
func definir_couleur(partie: String, couleur: Color) -> bool:
	if not _materiaux.has(partie):
		push_warning("Partie à teindre inconnue : %s" % partie)
		return false
	_couleurs[partie] = couleur
	match partie:
		"peau":
			(_materiaux["peau"] as ShaderMaterial).set_shader_parameter("teinte_peau", couleur)
			var mains := couleur * VisageKawaii.PEAU_UNIE
			_couleurs["mains"] = Color(mains, 1.0)
			(_materiaux["mains"] as StandardMaterial3D).albedo_color = _couleurs["mains"]
		"cheveux":
			(_materiaux["cheveux"] as StandardMaterial3D).albedo_color = couleur
			(_materiaux["peau"] as ShaderMaterial).set_shader_parameter("couleur_sourcils", couleur.darkened(0.25))
		"haut":
			(_materiaux["haut"] as StandardMaterial3D).albedo_color = couleur
			_couleurs["manches"] = couleur.lerp(Color.WHITE, 0.3)
			(_materiaux["manches"] as StandardMaterial3D).albedo_color = _couleurs["manches"]
			(_tissus["haut"] as ShaderMaterial).set_shader_parameter("couleur", couleur)
		_:
			(_materiaux[partie] as StandardMaterial3D).albedo_color = couleur
			if _tissus.has(partie):
				(_tissus[partie] as ShaderMaterial).set_shader_parameter("couleur", couleur)
	return true


## Motif du tissu des pièces cousues de l'emplacement `partie` (« haut », « bas », « chaussures ») :
## « » (uni), « rayures », « pois », « etoiles », « coeurs » (Couture.MOTIFS), de couleur `couleur`.
## Sans effet sur les pièces du pack (leur texture).
func definir_motif(partie: String, motif: String, couleur := Color(0.93, 0.93, 0.97)) -> bool:
	if not _tissus.has(partie) or not Couture.MOTIFS.has(motif):
		push_warning("Motif inconnu : %s / %s" % [partie, motif])
		return false
	var t := _tissus[partie] as ShaderMaterial
	t.set_shader_parameter("motif", int(Couture.MOTIFS[motif]))
	t.set_shader_parameter("couleur_motif", couleur)
	return true


## Le matériau de tissu (pièces cousues) d'un emplacement (tests, atelier).
func tissu(emplacement: String) -> ShaderMaterial:
	return _tissus.get(emplacement)


func couleur_de(partie: String) -> Color:
	return _couleurs.get(partie, Color.BLACK)


func parties() -> Array:
	return _materiaux.keys()


## Le matériau d'une partie (tests, atelier).
func materiau(partie: String) -> Material:
	return _materiaux.get(partie)


## Porte les accessoires `liste` ([[nom, couleur], …], 8 au plus), fusionnés en un seul maillage.
func definir_accessoires(liste: Array) -> void:
	accessoires = liste.slice(0, Accessoires.MAXIMUM)
	var ancien := squelette.get_node_or_null("Accessoires")
	if ancien:
		squelette.remove_child(ancien)
		ancien.queue_free()
	var fusion := Accessoires.fusionner(accessoires, squelette)
	if fusion.is_empty():
		return
	var instance := MeshInstance3D.new()
	instance.name = "Accessoires"
	instance.mesh = fusion[0]
	instance.skin = fusion[1]
	instance.material_override = Accessoires.materiau()
	# Petits objets : pas d'ombre (un appel de dessin de moins).
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	squelette.add_child(instance)
	instance.skeleton = NodePath("..")


## Maquillage : { fard: Color (ou null), blush: 0 à 1, levres: Color (ou null), paillettes: bool }.
func definir_maquillage(maquillage: Dictionary) -> void:
	var m := _materiaux["peau"] as ShaderMaterial
	var fard = maquillage.get("fard")
	m.set_shader_parameter("force_fard", 0.55 if fard is Color else 0.0)
	if fard is Color:
		m.set_shader_parameter("couleur_fard", fard)
	m.set_shader_parameter("force_blush", float(maquillage.get("blush", 0.35)))
	var levres = maquillage.get("levres")
	m.set_shader_parameter("force_levres", 0.85 if levres is Color else 0.0)
	if levres is Color:
		m.set_shader_parameter("couleur_levres", levres)
	m.set_shader_parameter("force_paillettes", 1.0 if maquillage.get("paillettes", false) else 0.0)


## Nombre de surfaces dessinées et de triangles du personnage (budget : PLAN §7).
func mesures() -> Dictionary:
	var surfaces := 0
	var ombres := 0
	var triangles := 0
	for enfant in squelette.get_children():
		if enfant is MeshInstance3D and enfant.visible and enfant.mesh:
			var n: int = enfant.mesh.get_surface_count()
			surfaces += n
			if enfant.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				ombres += n
			triangles += MasqueCorps.nombre_triangles(enfant.mesh)
	return {"surfaces": surfaces, "ombres": ombres, "triangles": triangles}


# ---------------------------------------------------------------------------
# Animations
# ---------------------------------------------------------------------------

func _preparer_animations() -> void:
	lecteur = AnimationPlayer.new()
	lecteur.name = "AnimationPlayer"
	corps.add_child(lecteur)  # root_node « .. » : les pistes « Armature/Skeleton3D:os » visent le corps
	lecteur.add_animation_library("", load(ANIMATIONS_RES) as AnimationLibrary)
	lecteur.play(ANIMATIONS["repos"])


## Reçoit la vitesse horizontale (m/s) : choisit repos, marche ou course, avec un fondu,
## et règle le rythme de lecture pour que les pieds suivent le sol.
func definir_vitesse(vitesse: float) -> void:
	_vitesse = vitesse
	if _nage:
		_suivre_nage(vitesse)
		return
	if _etat == "saut" or _etat == "en_l_air":
		_suivre_saut()
		return
	if ACTIONS.has(_etat):
		if _etat in ACTIONS_TENUES or not _action_finie():
			return
		_etat = "repos"  # action d'un coup finie : repos, marche ou course ci-dessous
	if _etat == "atterrissage":
		if _atterrissage_fini() or vitesse >= seuil_marche:
			_etat = "repos"  # puis marche ou course ci-dessous, selon la vitesse
		else:
			return
	var etat_voulu := _etat
	match _etat:
		"repos":
			if vitesse >= seuil_course + hysteresis:
				etat_voulu = "course"
			elif vitesse >= seuil_marche:
				etat_voulu = "marche"
		"marche":
			if vitesse >= seuil_course + hysteresis:
				etat_voulu = "course"
			elif vitesse < seuil_marche * 0.5:
				etat_voulu = "repos"
		"course":
			if vitesse < seuil_marche * 0.5:
				etat_voulu = "repos"
			elif vitesse < seuil_course - hysteresis:
				etat_voulu = "marche"
		_:
			etat_voulu = "repos"
	_etat = etat_voulu
	if lecteur == null:
		return
	var nom: String = ANIMATIONS[_etat]
	if lecteur.current_animation != nom:
		lecteur.play(nom, fondu)
	lecteur.speed_scale = rythme_pour(nom, vitesse)


## Entre dans l'eau profonde (ou en sort) : nage, ou retour au repos, à la marche ou à la course.
func nager(oui: bool) -> void:
	if oui == _nage:
		return
	_nage = oui
	_fondu_nage = _fondre(pose_nage, oui, _fondu_nage)
	if oui:
		_poser_allongee(false)
		_poser_assise(false)
		_etat = ""
		_suivre_nage(_vitesse)
		return
	position.y = 0.0
	_etat = "repos"
	if lecteur:
		lecteur.play(ANIMATIONS["repos"], fondu)
		lecteur.speed_scale = 1.0
	definir_vitesse(_vitesse)


func en_train_de_nager() -> bool:
	return _nage


## Nage : Swim_Fwd ou Swim_Idle selon la vitesse ; la pose se redresse en avançant, en douceur.
func _suivre_nage(vitesse: float) -> void:
	var avance := vitesse >= (SEUIL_NAGE * 0.5 if _etat == "nage" else SEUIL_NAGE)
	_etat = "nage" if avance else "nage_repos"
	if pose_nage:
		var k := 1.0 - exp(-4.0 * get_physics_process_delta_time())
		pose_nage.redresse = lerpf(pose_nage.redresse, NAGE_REDRESSE if avance else 0.0, k)
		pose_nage.tete = lerpf(pose_nage.tete, NAGE_TETE if avance else 0.0, k)
	if lecteur == null:
		return
	var nom: String = ANIMATIONS[_etat]
	if lecteur.current_animation != nom:
		lecteur.play(nom, 0.35)
	lecteur.speed_scale = clampf(vitesse / VITESSE_NAGE, 0.7, 1.4) if avance else 1.0


func _process(delta: float) -> void:
	if not _nage:
		return
	# Le petit balancement sur l'eau (le corps seul : la joueuse, la caméra et les compagnons ne bougent pas).
	_temps_nage += delta
	position.y = sin(_temps_nage * TAU / PERIODE_BALANCEMENT) * BALANCEMENT_NAGE


## Joue une action du jeu libre (ACTIONS : « manger », « interagir », « assise », « allongee »).
func jouer_action(action: String) -> bool:
	if not ACTIONS.has(action):
		return false
	_etat = action
	_poser_allongee(action == "allongee")
	_poser_assise(action == "assise")
	if lecteur == null:
		return true
	lecteur.play(ACTIONS[action], 0.2)
	lecteur.speed_scale = RYTHME_INTERAGIR if action == "interagir" else (0.6 if action == "allongee" else 1.0)
	return true


## Fin d'une action (se lever, s'arrêter de manger) : retour au repos, en fondu.
func finir_action() -> void:
	if not ACTIONS.has(_etat):
		return
	_etat = "repos"
	_poser_allongee(false)
	_poser_assise(false)
	ramener_couettes(0.0)
	if lecteur:
		lecteur.play(ANIMATIONS["repos"], fondu)
		lecteur.speed_scale = 1.0


## Pose couchée (PoseAllongee) : en fondu de 0,2 s, comme l'animation.
func _poser_allongee(oui: bool) -> void:
	_fondu_pose = _fondre(pose_allongee, oui, _fondu_pose)


## Pose assise (PoseAssise) : en fondu de 0,2 s, comme l'animation.
func _poser_assise(oui: bool) -> void:
	_fondu_assise = _fondre(pose_assise, oui, _fondu_assise)


## Active (ou retire) le modificateur de pose `pose` en fondu de 0,2 s ; renvoie le nouveau fondu.
func _fondre(pose: SkeletonModifier3D, oui: bool, fondu: Tween) -> Tween:
	if pose == null:
		return fondu
	if fondu and fondu.is_valid():
		fondu.kill()
	if oui:
		pose.active = true
	elif not pose.active:
		return null
	if not is_inside_tree():
		pose.influence = 1.0 if oui else 0.0
		pose.active = oui
		return null
	var nouveau := create_tween()
	nouveau.tween_property(pose, "influence", 1.0 if oui else 0.0, 0.2)
	if not oui:
		nouveau.tween_callback(func() -> void: pose.active = false)
	return nouveau


func en_action() -> bool:
	return ACTIONS.has(_etat)


func _action_finie() -> bool:
	if lecteur == null or lecteur.current_animation != ACTIONS[_etat]:
		return true
	return lecteur.current_animation_position >= lecteur.current_animation_length - 0.05


## Décollage : Jump_Start (sans sa flexion), puis Jump en boucle (_suivre_saut()).
func sauter() -> void:
	_etat = "saut"
	if lecteur == null:
		return
	lecteur.play(ANIMATIONS["saut"], 0.08)
	lecteur.seek(DEBUT_SAUT, true)
	lecteur.speed_scale = RYTHME_SAUT


## Atterrissage : en avançant, retour direct à la marche ou à la course ; sinon Jump_Land raccourci.
func atterrir(vitesse: float) -> void:
	_vitesse = vitesse
	if vitesse >= seuil_marche:
		_etat = "repos"
		definir_vitesse(vitesse)
		return
	_etat = "atterrissage"
	if lecteur == null:
		return
	lecteur.play(ANIMATIONS["atterrissage"], 0.06)
	lecteur.speed_scale = RYTHME_ATTERRISSAGE


func _suivre_saut() -> void:
	if lecteur == null:
		return
	if _etat == "saut" and (lecteur.current_animation != ANIMATIONS["saut"]
			or lecteur.current_animation_position >= lecteur.current_animation_length - 0.05):
		_etat = "en_l_air"
		lecteur.play(ANIMATIONS["en_l_air"], 0.15)
		lecteur.speed_scale = 1.0


func _atterrissage_fini() -> bool:
	if lecteur == null or lecteur.current_animation != ANIMATIONS["atterrissage"]:
		return true
	return lecteur.current_animation_position >= lecteur.current_animation_length * PART_ATTERRISSAGE


## Rythme de lecture qui fait avancer les pieds à `vitesse` (1 pour les animations sur place).
func rythme_pour(nom_animation: String, vitesse: float) -> float:
	if not VITESSE_ANIMATION.has(nom_animation):
		return 1.0
	return clampf(vitesse / vitesse_nominale(nom_animation), rythme_min, rythme_max)


## Vitesse au sol de l'animation à notre taille : la foulée suit la longueur des jambes.
func vitesse_nominale(nom_animation: String) -> float:
	return VITESSE_ANIMATION.get(nom_animation, 0.0) * echelle_globale * echelle_jambes


func etat() -> String:
	return _etat


func animation_jouee() -> String:
	return lecteur.current_animation if lecteur else ""


## Poses globales finales des os (après l'animation ET l'effet chibi), dans le repère du
## squelette. Les modificateurs ne gardent pas leur résultat dans la pose : on la lit pendant
## le signal skeleton_updated de l'image suivante. À appeler avec await.
func poses_finales() -> Array[Transform3D]:
	await squelette.skeleton_updated
	var poses: Array[Transform3D] = []
	for i in squelette.get_bone_count():
		poses.append(squelette.get_bone_global_pose(i))
	# On sort de l'émission du signal avant de rendre la main (l'appelant peut libérer le nœud).
	await get_tree().process_frame
	return poses


## Le visage dans le monde, avec les poses `poses` (voir poses_finales) : { « bas » : hauteur (m) du
## point le plus bas du devant de la tête (menton et joues), « bouche » : Vector3, « yeux » : hauteur
## du milieu des yeux }. Sert à la nage (lot 5) : le visage reste toujours au-dessus de l'eau.
func visage_monde(poses: Array[Transform3D]) -> Dictionary:
	var os := squelette.find_bone("Head")
	var t := squelette.global_transform * poses[os] * _liaison_tete
	var bas := INF
	# Le devant de la tête (là où le visage est dessiné : normale z > 0,15), par pas de 0,1 rad.
	for i in 16:
		for j in 12:
			var lat := lerpf(-1.45, 0.4, i / 15.0)
			var lon := lerpf(-1.2, 1.2, j / 11.0)
			var d := Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon))
			if d.z <= 0.15:
				continue
			bas = minf(bas, (t * TeteChibi.surface(d, "coeur" if forme_tete == "coeur" else "ronde")).y)
	var yeux := 0.0
	for cote in [-1, 1]:
		yeux += (t * TeteChibi.point_visage(VisageKawaii.centre_oeil(cote))).y * 0.5
	return {"bas": bas, "bouche": t * AnimationManger.bouche(), "yeux": yeux}


## Étendue verticale (m, repère du monde) d'un maillage skinné tel qu'il est affiché avec les
## poses `poses` (voir poses_finales) : Vector2(y minimum, y maximum) de ses sommets, par un
## skinning fait sur le processeur. La boîte englobante de Godot ne convient pas : c'est celle
## du repos, sans l'effet chibi. Sert aux tests (pieds au sol, taille totale) et aux réglages.
func etendue_verticale(nom_noeud: String, poses: Array[Transform3D]) -> Vector2:
	var instance := squelette.get_node_or_null(nom_noeud) as MeshInstance3D
	if instance == null:
		return Vector2.ZERO
	var monde := squelette.global_transform
	# Matrice de skinning de chaque liaison du Skin : pose globale de l'os × pose de liaison.
	var matrices: Array[Transform3D] = []
	for i in instance.skin.get_bind_count():
		var os := squelette.find_bone(instance.skin.get_bind_name(i))
		matrices.append(monde * poses[os] * instance.skin.get_bind_pose(i))
	var mini := INF
	var maxi := -INF
	for s in instance.mesh.get_surface_count():
		var tableaux := instance.mesh.surface_get_arrays(s)
		var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
		var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
		var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
		var par_sommet := os.size() / sommets.size()
		for v in sommets.size():
			var p := Vector3.ZERO
			for k in par_sommet:
				var w := poids[v * par_sommet + k]
				if w > 0.0:
					p += matrices[os[v * par_sommet + k]] * sommets[v] * w
			mini = minf(mini, p.y)
			maxi = maxf(maxi, p.y)
	return Vector2(mini, maxi)


# ---------------------------------------------------------------------------
# Calculs des ressources préparées (appelés par outils/preparer_personnage.gd et les tests)
# ---------------------------------------------------------------------------

## La grosse tête chibi (TeteChibi.construire, forme « ronde » ou « coeur ») ; sa peau unie prend la
## coordonnée de texture de la joue de la tête du pack (une zone unie de T_Peau_Claire).
static func calculer_tete(coeur := false) -> ArrayMesh:
	var instance := (load(CORPS) as PackedScene).instantiate()
	var original := instance.get_node("Armature/Skeleton3D/Superhero_Female") as MeshInstance3D
	var tableaux := original.mesh.surface_get_arrays(0)
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = tableaux[Mesh.ARRAY_TEX_UV]
	var joue := Vector3(0.07, 1.60, 0.03)
	var meilleur := 0
	for v in sommets.size():
		if sommets[v].distance_squared_to(joue) < sommets[meilleur].distance_squared_to(joue):
			meilleur = v
	var resultat := TeteChibi.construire(original.skin, uvs[meilleur], "coeur" if coeur else "ronde")
	instance.free()
	return MasqueCorps.avec_lods(resultat)


## Une coiffure regonflée autour de la grosse tête (« couettes » : les chignons et deux couettes).
static func calculer_cheveux(nom: String) -> ArrayMesh:
	var scene := (load(COIFFURES[nom]) as PackedScene).instantiate()
	var mi: MeshInstance3D = null
	for n in scene.get_node("Armature/Skeleton3D").get_children():
		if n is MeshInstance3D:
			mi = n
			break
	var resultat := TeteChibi.cheveux(mi.mesh, mi.skin, nom == "couettes")
	scene.free()
	return MasqueCorps.avec_lods(resultat)


## Le Skin commun (celui du corps de base ; les tenues ont les mêmes liaisons).
static func calculer_skin() -> Skin:
	var instance := (load(CORPS) as PackedScene).instantiate()
	var skin := (instance.get_node("Armature/Skeleton3D/Superhero_Female") as MeshInstance3D).skin.duplicate() as Skin
	instance.free()
	return skin


## Une pièce de tenue : les maillages de l'emplacement fusionnés en une surface de tissu ; pour
## « bras », deux surfaces : 0 = manches (tissu), 1 = mains (peau). Paysanne : les gants du pack
## sont séparés des manches par les poids des os des mains ; exploratrice : la peau des bras est
## la 2e surface du pack (matériau MI_Regular_Female).
static func calculer_piece(emplacement: String, source: String) -> ArrayMesh:
	var instance := (load(SOURCES[source]["gltf"]) as PackedScene).instantiate()
	var sq := instance.get_node("Armature/Skeleton3D")
	var tissu: Array = []
	var peau: Array = []
	for nom: String in SOURCES[source][emplacement]:
		var mi := sq.get_node(nom) as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			var est_peau := mat != null and "Regular" in mat.resource_name
			if emplacement == "bras" and source == "paysanne":
				var os_mains := PackedStringArray()
				for i in mi.skin.get_bind_count():
					var nom_os := String(mi.skin.get_bind_name(i))
					for prefixe in PREFIXES_MAINS:
						if nom_os.begins_with(prefixe):
							os_mains.append(nom_os)
				var seule := ArrayMesh.new()
				seule.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s), [], {},
						mi.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				tissu.append(MasqueCorps.garder_os(seule, mi.skin, os_mains, 0.5, true).surface_get_arrays(0))
				peau.append(MasqueCorps.garder_os(seule, mi.skin, os_mains, 0.5, false).surface_get_arrays(0))
			elif est_peau:
				peau.append(mi.mesh.surface_get_arrays(s))
			else:
				tissu.append(mi.mesh.surface_get_arrays(s))
	instance.free()
	var tableaux_tissu := MasqueCorps.fusionner_tableaux(tissu)
	if emplacement == "haut":
		aplatir_poitrine(tableaux_tissu)
	var resultat := ArrayMesh.new()
	resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux_tissu)
	resultat.surface_set_name(0, "manches" if emplacement == "bras" else emplacement)
	if emplacement == "bras":
		resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, MasqueCorps.fusionner_tableaux(peau))
		resultat.surface_set_name(1, "mains")
	return MasqueCorps.avec_lods(resultat)


## Les hauts du pack sont taillés pour une femme adulte : la poitrine est aplatie (silhouette
## d'enfant de 11 ans). Devant le buste, ce qui dépasse d'un plan à POITRINE["plan"] m est
## ramené à POITRINE["reste"] de sa saillie, en fondu en hauteur et en largeur.
const POITRINE := {"plan": 0.062, "reste": 0.12, "y": 1.30, "demi_hauteur": 0.11, "demi_largeur": 0.16}


static func aplatir_poitrine(tableaux: Array) -> void:
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
	for v in sommets.size():
		var p := sommets[v]
		if p.z <= POITRINE["plan"]:
			continue
		var w := (1.0 - smoothstep(0.6, 1.0, absf(p.y - POITRINE["y"]) / POITRINE["demi_hauteur"])) \
				* (1.0 - smoothstep(0.7, 1.0, absf(p.x) / POITRINE["demi_largeur"]))
		if w <= 0.0:
			continue
		var z := POITRINE["plan"] + (p.z - POITRINE["plan"]) * POITRINE["reste"]
		sommets[v] = Vector3(p.x, p.y, lerpf(p.z, z, w))
		normales[v] = normales[v].lerp(Vector3(normales[v].x * 0.5, normales[v].y * 0.3, 1.0).normalized(), w * 0.7).normalized()
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales


## Bibliothèque avec les seules animations utilisées, copiées de UAL1_Standard.glb.
static func calculer_animations() -> AnimationLibrary:
	var instance := (load(ANIMATIONS_GLB) as PackedScene).instantiate()
	var source := instance.get_node("AnimationPlayer") as AnimationPlayer
	var bibliotheque := AnimationLibrary.new()
	for etat_anim: String in ANIMATIONS:
		var nom: String = ANIMATIONS[etat_anim]
		if source.has_animation(nom):
			bibliotheque.add_animation(nom, source.get_animation(nom).duplicate(true))
	instance.free()
	# Manger : composée à partir de Idle (le pack n'en a pas), voir AnimationManger.
	var corps := (load(CORPS) as PackedScene).instantiate()
	var sq := corps.get_node("Armature/Skeleton3D") as Skeleton3D
	var skin := (sq.get_node("Superhero_Female") as MeshInstance3D).skin
	bibliotheque.add_animation(AnimationManger.NOM, AnimationManger.composer(bibliotheque.get_animation("Idle"), sq, skin))
	corps.free()
	return bibliotheque
