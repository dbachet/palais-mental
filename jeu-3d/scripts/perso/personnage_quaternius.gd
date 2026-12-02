class_name PersonnageQuaternius
extends Node3D
## La fille chibi, assemblée par code à partir des packs Quaternius (CC0, voir ASSETS.md).
##
## Arbre construit par `assembler()` :
##   PersonnageQuaternius (échelle globale : environ 1,1 m de haut)
##   └── Corps (scène importée Superhero_Female_FullBody, descendue pour les jambes courtes)
##       ├── Armature/Skeleton3D  (le seul squelette : 65 os, nommage UE5)
##       │   ├── Tete, Eyes, Eyebrows       (corps de base, réduit à la tête et au cou)
##       │   ├── Tenue_Body, Tenue_Legs, Tenue_Feet, Tenue_Arms (tenue Peasant)
##       │   ├── Cheveux                     (Hair_Buns ou Hair_Long)
##       │   └── ModificateurChibi           (tête × 1,35, cuisses × 0,72, buste × 0,9)
##       └── AnimationPlayer (bibliothèque assets/quaternius/genere/animations.res)
##
## Tous les maillages des packs sont skinnés sur le même squelette de 65 os : on déplace les
## MeshInstance3D de la tenue et des cheveux sous le Skeleton3D du corps (chemin « .. ») en
## gardant leur Skin, dont les liaisons sont nommées : elles se rattachent par nom d'os.
##
## Interface utilisée par ModelePersonnage : definir_vitesse(), etat(), animation_jouee(),
## definir_couleur(partie, couleur), definir_coiffure(nom).

const CORPS := "res://assets/quaternius/base/Superhero_Female_FullBody.gltf"
const TENUE := "res://assets/quaternius/tenues/Female_Peasant.gltf"
const COIFFURES := {
	"chignons": "res://assets/quaternius/base/Hair_Buns.gltf",
	"longs": "res://assets/quaternius/base/Hair_Long.gltf",
}
## Source des animations (utilisée seulement par outils/preparer_personnage.gd).
const ANIMATIONS_GLB := "res://assets/quaternius/animations/UAL1_Standard.glb"
const TEXTURE_TENUE := "res://assets/quaternius/tenues/T_Peasant_BaseColor.png"
## Ressources préparées par outils/preparer_personnage.gd.
const TETE_RES := "res://assets/quaternius/genere/tete.res"
const BRAS_RES := "res://assets/quaternius/genere/bras_peasant.res"
const ANIMATIONS_RES := "res://assets/quaternius/genere/animations.res"
const TEXTURE_TENUE_CLAIRE := "res://assets/quaternius/genere/T_Peasant_BaseColor_Clair.png"

## État -> animation de UAL1 (Godot retire le suffixe « _Loop » à l'import et met la boucle).
const ANIMATIONS := {
	"repos": "Idle", "marche": "Walk", "course": "Jog_Fwd",
	"interagir": "Interact", "ramasser": "PickUp_Table", "danser": "Dance",
}
## Vitesse au sol (m/s) de chaque animation pour le rig adulte, mesurée sur la version
## « root motion » du pack (UAL1_Standard_RM.glb : déplacement de l'os root sur un cycle) :
## Walk 1,3 m en 1,333 s ; Jog_Fwd 5,0 m en 0,933 s.
const VITESSE_ANIMATION := {"Walk": 1.3 / 1.3333, "Jog_Fwd": 5.0 / 0.9333}
## Hauteur des hanches (os des cuisses) du rig adulte au repos, en mètres.
const HAUTEUR_HANCHES := 0.944
## Les animations UAL placent le bassin un peu plus bas que le repos de ce corps : sans rien
## faire, les semelles s'enfoncent d'environ 5 cm (adulte) au repos. On remonte d'autant
## (mesuré avec etendue_verticale sur Idle ; en course l'enfoncement passe à ~9 cm par
## moments, à peine visible en mouvement).
const SOULEVEMENT := 0.05

## Os des mains (et des doigts) : sert à séparer mains et manches dans la tenue.
const PREFIXES_MAINS: PackedStringArray = ["hand_", "index_", "middle_", "pinky_", "ring_", "thumb_"]

## Parties qu'on peut teindre, avec leur couleur pastel par défaut.
const COULEURS_DEFAUT := {
	"cheveux": Color(0.72, 0.47, 0.34),     # châtain chaud
	"haut": Color(1.0, 0.74, 0.84),         # rose
	"manches": Color(1.0, 0.82, 0.89),      # rose plus clair
	"bas": Color(0.8, 0.72, 1.0),           # lavande
	"chaussures": Color(0.72, 0.62, 0.92),  # lavande soutenue
	"mains": Color(0.72, 0.55, 0.4),        # la peau du visage (texture du pack) : mains nues
	"peau": Color(1.0, 1.0, 1.0),           # teinte multipliée à la texture de peau du visage
}

@export var echelle_globale := 0.71
@export var echelle_tete := 1.35
@export var echelle_jambes := 0.72
@export var echelle_buste := 0.9
@export var coiffure := "chignons"
## Durée du fondu entre deux animations (s).
@export var fondu := 0.25
## Vitesses (m/s) qui séparent repos, marche et course, avec une petite hystérésis.
@export var seuil_marche := 0.15
@export var seuil_course := 1.9
@export var hysteresis := 0.15
## Limites du rythme de lecture (pour que les pieds ne glissent pas, il suit la vitesse).
@export var rythme_min := 0.6
@export var rythme_max := 2.0

var corps: Node3D
var squelette: Skeleton3D
var lecteur: AnimationPlayer
var modificateur: ModificateurChibi
var _etat := "repos"
var _vitesse := 0.0
## partie -> Array de [GeometryInstance3D, index de surface]
var _surfaces := {}
## partie -> StandardMaterial3D (un matériau propre au personnage, teintable)
var _materiaux := {}
var _cheveux: MeshInstance3D


# ---------------------------------------------------------------------------
# Assemblage
# ---------------------------------------------------------------------------

## Construit le personnage. Renvoie faux (avec un avertissement, sans erreur) s'il manque
## une ressource ; rien n'est alors ajouté à l'arbre.
func assembler() -> bool:
	if not COIFFURES.has(coiffure):
		push_warning("Personnage Quaternius : coiffure inconnue « %s »." % coiffure)
		return false
	for chemin in [CORPS, TENUE, COIFFURES[coiffure], TETE_RES, BRAS_RES, ANIMATIONS_RES,
			TEXTURE_TENUE_CLAIRE]:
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
	# Les cuisses réduites remontent les pieds : on descend tout le corps d'autant.
	corps.position.y = SOULEVEMENT - (1.0 - echelle_jambes) * HAUTEUR_HANCHES
	add_child(corps)
	_preparer_tete()
	_ajouter_tenue()
	definir_coiffure(coiffure)
	modificateur = ModificateurChibi.new()
	modificateur.name = "ModificateurChibi"
	modificateur.echelle_tete = echelle_tete
	modificateur.echelle_jambes = echelle_jambes
	modificateur.echelle_buste = echelle_buste
	squelette.add_child(modificateur)
	_preparer_animations()
	for partie in COULEURS_DEFAUT:
		definir_couleur(partie, COULEURS_DEFAUT[partie])
	return true


## Remplace le corps entier par la tête et le cou précalculés ; yeux et sourcils restent.
func _preparer_tete() -> void:
	var original := squelette.get_node("Superhero_Female") as MeshInstance3D
	var matiere_peau := original.mesh.surface_get_material(0)
	original.name = "Tete"
	original.mesh = load(TETE_RES) as Mesh
	_enregistrer_surface("peau", original, 0, matiere_peau)
	var sourcils := squelette.get_node("Eyebrows") as MeshInstance3D
	var yeux := squelette.get_node("Eyes") as MeshInstance3D
	for petit in [sourcils, yeux]:
		petit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Les sourcils (même matériau que les cheveux du pack) prennent la couleur des cheveux.
	_enregistrer_surface("cheveux", sourcils, 0, sourcils.mesh.surface_get_material(0))


## Déplace les maillages de la tenue sous notre squelette ; les bras ont deux surfaces
## précalculées (manches, puis mains).
func _ajouter_tenue() -> void:
	var tenue := (load(TENUE) as PackedScene).instantiate()
	var squelette_tenue := tenue.get_node("Armature/Skeleton3D")
	var matiere := (squelette_tenue.get_node("Female_Peasant_Body") as MeshInstance3D).mesh.surface_get_material(0)
	var parties := {"Body": "haut", "Legs": "bas", "Feet": "chaussures", "Arms": "manches"}
	for morceau: String in parties:
		var instance := squelette_tenue.get_node("Female_Peasant_" + morceau) as MeshInstance3D
		_rattacher(instance, "Tenue_" + morceau)
		if morceau == "Arms":
			instance.mesh = load(BRAS_RES) as Mesh
			_enregistrer_surface("manches", instance, 0, matiere)
			_enregistrer_surface("mains", instance, 1, matiere)
		else:
			_enregistrer_surface(parties[morceau], instance, 0, matiere)
	tenue.free()


## Change de coiffure (« chignons » ou « longs ») en gardant la couleur des cheveux.
func definir_coiffure(nom: String) -> bool:
	if not COIFFURES.has(nom) or squelette == null:
		push_warning("Coiffure inconnue : %s" % nom)
		return false
	var scene := (load(COIFFURES[nom]) as PackedScene).instantiate()
	var squelette_coiffure := scene.get_node("Armature/Skeleton3D")
	var nouveaux := squelette_coiffure.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)
	if nouveaux.is_empty():
		scene.free()
		return false
	if _cheveux:
		_surfaces["cheveux"] = _surfaces["cheveux"].filter(func(e: Array) -> bool: return e[0] != _cheveux)
		squelette.remove_child(_cheveux)  # tout de suite : le nom « Cheveux » se libère
		_cheveux.queue_free()
	_cheveux = nouveaux[0]
	_rattacher(_cheveux, "Cheveux")
	scene.free()
	_enregistrer_surface("cheveux", _cheveux, 0, _cheveux.mesh.surface_get_material(0))
	coiffure = nom
	return true


func _rattacher(instance: MeshInstance3D, nom: String) -> void:
	instance.get_parent().remove_child(instance)
	instance.owner = null
	instance.name = nom
	squelette.add_child(instance)
	instance.skeleton = NodePath("..")


## Associe une surface à une partie teintable, avec une copie du matériau du pack
## (une copie par partie : teindre le haut ne teint pas le bas).
func _enregistrer_surface(partie: String, instance: GeometryInstance3D, surface: int,
		matiere_source: Material) -> void:
	if not _materiaux.has(partie):
		var copie := (matiere_source.duplicate() as StandardMaterial3D) if matiere_source is StandardMaterial3D \
				else StandardMaterial3D.new()
		if partie in ["haut", "manches", "bas", "chaussures"]:
			# Texture de la tenue éclaircie en gris : la teinte du matériau donne la couleur.
			copie.albedo_texture = load(TEXTURE_TENUE_CLAIRE)
		elif partie == "mains":
			# Les gants du pack deviennent des mains nues : couleur unie de la peau, sans relief.
			copie.albedo_texture = null
			copie.normal_enabled = false
		if partie in ["haut", "manches", "bas", "chaussures", "mains"]:
			# Pas de métal (boucles du pack) : tout reste doux et mat.
			copie.metallic = 0.0
		_materiaux[partie] = copie
	if not _surfaces.has(partie):
		_surfaces[partie] = []
	_surfaces[partie].append([instance, surface])
	(instance as MeshInstance3D).set_surface_override_material(surface, _materiaux[partie])


## Point d'entrée pour l'atelier (étape 6) : teinte d'une partie
## (« cheveux », « haut », « manches », « bas », « chaussures », « mains », « peau »).
func definir_couleur(partie: String, couleur: Color) -> bool:
	if not _materiaux.has(partie):
		push_warning("Partie à teindre inconnue : %s" % partie)
		return false
	(_materiaux[partie] as StandardMaterial3D).albedo_color = couleur
	return true


func couleur_de(partie: String) -> Color:
	return (_materiaux[partie] as StandardMaterial3D).albedo_color if _materiaux.has(partie) else Color.BLACK


func parties() -> Array:
	return _materiaux.keys()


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

## Tête et cou du corps de base (le reste est retiré par les poids d'os).
static func calculer_tete() -> ArrayMesh:
	var instance := (load(CORPS) as PackedScene).instantiate()
	var original := instance.get_node("Armature/Skeleton3D/Superhero_Female") as MeshInstance3D
	var resultat := MasqueCorps.garder_os(original.mesh, original.skin, MasqueCorps.OS_TETE)
	instance.free()
	return MasqueCorps.avec_lods(resultat)


## Bras de la tenue en deux surfaces : 0 = manches (tout sauf les mains), 1 = mains.
static func calculer_bras_tenue() -> ArrayMesh:
	var instance := (load(TENUE) as PackedScene).instantiate()
	var bras := instance.get_node("Armature/Skeleton3D/Female_Peasant_Arms") as MeshInstance3D
	var os_mains := PackedStringArray()
	for i in bras.skin.get_bind_count():
		var nom := String(bras.skin.get_bind_name(i))
		for prefixe in PREFIXES_MAINS:
			if nom.begins_with(prefixe):
				os_mains.append(nom)
	var manches := MasqueCorps.garder_os(bras.mesh, bras.skin, os_mains, 0.5, true)
	var mains := MasqueCorps.garder_os(bras.mesh, bras.skin, os_mains, 0.5, false)
	instance.free()
	var resultat := ArrayMesh.new()
	for morceau in [manches, mains]:
		resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, morceau.surface_get_arrays(0), [], {},
				morceau.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	resultat.surface_set_name(0, "manches")
	resultat.surface_set_name(1, "mains")
	return MasqueCorps.avec_lods(resultat)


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
	return bibliotheque
