class_name VillageVide
extends Node3D
## Le village encore vide de l'étape 1, assemblé par code avec des formes simples :
## pré de 60 x 60 m, place centrale et fontaine, chemins, mare, rochers, fleurs,
## clôture et rangée d'arbres sur les bords, murs invisibles, soleil et ciel.
## Budget (PLAN §7) : peu de nœuds visibles ; les éléments répétés passent par MultiMesh.

const COTE := 60.0
const DEMI := COTE * 0.5

const HERBE := Color(0.56, 0.8, 0.5)
const HERBE_LOIN := Color(0.5, 0.74, 0.48)
const CHEMIN := Color(0.9, 0.78, 0.62)
const PIERRE := Color(0.8, 0.78, 0.86)
const EAU := Color(0.55, 0.8, 0.95)
const TRONC := Color(0.66, 0.5, 0.42)
const FEUILLAGES := [Color(0.5, 0.78, 0.55), Color(0.6, 0.84, 0.58), Color(0.55, 0.8, 0.68)]
const BOIS_CLOTURE := Color(0.98, 0.94, 0.86)
const FLEURS := [Color(1.0, 0.7, 0.8), Color(1.0, 0.95, 0.6), Color(0.8, 0.72, 1.0), Color(1.0, 1.0, 1.0)]

## Graine fixe : le village est le même à chaque lancement.
@export var graine := 7

var _alea := RandomNumberGenerator.new()


func _ready() -> void:
	_alea.seed = graine
	_construire_ciel_et_soleil()
	_construire_sol()
	_construire_place_et_chemins()
	_construire_mare()
	_construire_rochers()
	_construire_arbres()
	_construire_cloture()
	_construire_fleurs()
	_construire_murs_invisibles()


func _construire_ciel_et_soleil() -> void:
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Color(0.5, 0.72, 0.95)
	ciel.sky_horizon_color = Color(0.86, 0.9, 0.98)
	ciel.ground_horizon_color = Color(0.86, 0.9, 0.98)
	ciel.ground_bottom_color = Color(0.62, 0.78, 0.6)
	ciel.sun_angle_max = 20.0
	ciel.sky_energy_multiplier = 1.0
	var sky := Sky.new()
	sky.sky_material = ciel
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.95)
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# Tonalité linéaire : même rendu en Mobile (iPad) et en Compatibility (captures du cloud).
	# Soleil + ambiance restent sous 1, donc rien ne sature.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# Rien de coûteux (PLAN §7) : pas de SSAO, SSR, SSIL, SDFGI, brouillard volumétrique, lueur.
	env.glow_enabled = false
	var monde := WorldEnvironment.new()
	monde.name = "Environnement"
	monde.environment = env
	add_child(monde)

	var soleil := DirectionalLight3D.new()
	soleil.name = "Soleil"
	soleil.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	soleil.light_color = Color(1.0, 0.96, 0.9)
	soleil.light_energy = 0.7
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL  # une seule cascade
	soleil.directional_shadow_max_distance = 30.0
	soleil.shadow_blur = 1.5
	soleil.shadow_opacity = 0.75
	add_child(soleil)


func _construire_sol() -> void:
	var sol := StaticBody3D.new()
	sol.name = "Sol"
	add_child(sol)
	var plan := PlaneMesh.new()
	plan.size = Vector2(COTE, COTE)
	_maillage(sol, plan, _matiere(HERBE), Vector3.ZERO)
	var boite := BoxShape3D.new()
	boite.size = Vector3(COTE + 4.0, 1.0, COTE + 4.0)
	_collision(sol, boite, Vector3(0, -0.5, 0))
	# Pré lointain, au-delà de la clôture, pour que l'horizon ne soit pas vide.
	var loin := PlaneMesh.new()
	loin.size = Vector2(200.0, 200.0)
	var instance := _maillage(self, loin, _matiere(HERBE_LOIN), Vector3(0, -0.02, 0))
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _construire_place_et_chemins() -> void:
	var dalle := CylinderMesh.new()
	dalle.top_radius = 6.0
	dalle.bottom_radius = 6.0
	dalle.height = 0.04
	dalle.radial_segments = 40
	dalle.rings = 1
	var place := _maillage(self, dalle, _matiere(CHEMIN), Vector3(0, 0.02, 0))
	place.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Quatre chemins vers les futurs emplacements des maisons.
	for angle_deg in [0.0, 90.0, 180.0, 270.0]:
		var bande := BoxMesh.new()
		bande.size = Vector3(2.2, 0.03, 16.0)
		var chemin := _maillage(self, bande, _matiere(CHEMIN), Vector3.ZERO)
		chemin.rotation_degrees.y = angle_deg
		chemin.position = Basis(Vector3.UP, deg_to_rad(angle_deg)) * Vector3(0, 0.015, -13.0)
		chemin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fontaine au centre : un repère visible de partout.
	var fontaine := StaticBody3D.new()
	fontaine.name = "Fontaine"
	add_child(fontaine)
	var bassin := CylinderMesh.new()
	bassin.top_radius = 1.6
	bassin.bottom_radius = 1.7
	bassin.height = 0.5
	bassin.radial_segments = 28
	_maillage(fontaine, bassin, _matiere(PIERRE), Vector3(0, 0.25, 0))
	var eau := CylinderMesh.new()
	eau.top_radius = 1.4
	eau.bottom_radius = 1.4
	eau.height = 0.05
	eau.radial_segments = 28
	_maillage(fontaine, eau, _matiere(EAU, 0.2), Vector3(0, 0.48, 0))
	var colonne := CylinderMesh.new()
	colonne.top_radius = 0.22
	colonne.bottom_radius = 0.3
	colonne.height = 1.3
	_maillage(fontaine, colonne, _matiere(PIERRE), Vector3(0, 0.9, 0))
	var vasque := SphereMesh.new()
	vasque.radius = 0.6
	vasque.height = 0.5
	_maillage(fontaine, vasque, _matiere(Color(0.75, 0.88, 1.0), 0.3), Vector3(0, 1.6, 0))
	var cylindre := CylinderShape3D.new()
	cylindre.radius = 1.7
	cylindre.height = 1.0
	_collision(fontaine, cylindre, Vector3(0, 0.5, 0))


func _construire_mare() -> void:
	var mare := CylinderMesh.new()
	mare.top_radius = 3.0
	mare.bottom_radius = 3.0
	mare.height = 0.03
	mare.radial_segments = 32
	mare.rings = 1
	var instance := _maillage(self, mare, _matiere(EAU, 0.15), Vector3(14.0, 0.02, 15.0))
	instance.scale = Vector3(1.4, 1.0, 1.0)
	# Pas de collision : la mare est peu profonde, on peut marcher dedans.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _construire_rochers() -> void:
	var corps := StaticBody3D.new()
	corps.name = "Rochers"
	add_child(corps)
	var maillage := SphereMesh.new()
	maillage.radius = 0.5
	maillage.height = 0.7
	maillage.radial_segments = 8
	maillage.rings = 4
	var positions := [Vector3(-12, 0, 9), Vector3(-11, 0, 10.2), Vector3(9, 0, -12), Vector3(18, 0, 12.5),
			Vector3(-20, 0, -18), Vector3(21, 0, -20)]
	var transformations: Array[Transform3D] = []
	for p: Vector3 in positions:
		var taille := _alea.randf_range(0.7, 1.4)
		var base := Basis(Vector3.UP, _alea.randf() * TAU).scaled(Vector3(taille * 1.3, taille, taille))
		transformations.append(Transform3D(base, p + Vector3(0, 0.15 * taille, 0)))
		var sphere := SphereShape3D.new()
		sphere.radius = 0.5 * taille
		_collision(corps, sphere, p + Vector3(0, 0.15 * taille, 0))
	_multimesh(corps, maillage, _matiere(PIERRE), transformations)


func _construire_arbres() -> void:
	# Une rangée d'arbres ronds juste derrière la clôture, plus quelques arbres sur le pré.
	var tranformations_troncs: Array[Transform3D] = []
	var feuillages: Array[Array] = [[], [], []]
	var pas := 4.0
	var x := -DEMI - 2.0
	while x <= DEMI + 2.0:
		for z in [-DEMI - 2.5, DEMI + 2.5]:
			_ajouter_arbre(Vector3(x + _alea.randf_range(-1, 1), 0, z + _alea.randf_range(-0.8, 0.8)),
					tranformations_troncs, feuillages)
			_ajouter_arbre(Vector3(z + _alea.randf_range(-0.8, 0.8), 0, x + _alea.randf_range(-1, 1)),
					tranformations_troncs, feuillages)
		x += pas
	var corps := StaticBody3D.new()
	corps.name = "ArbresDuPre"
	add_child(corps)
	for p in [Vector3(-15, 0, -8), Vector3(16, 0, 4), Vector3(-6, 0, 19), Vector3(7, 0, -20), Vector3(-22, 0, 2)]:
		_ajouter_arbre(p, tranformations_troncs, feuillages, 1.25)
		var cylindre := CylinderShape3D.new()
		cylindre.radius = 0.35
		cylindre.height = 2.0
		_collision(corps, cylindre, p + Vector3(0, 1.0, 0))
	var tronc := CylinderMesh.new()
	tronc.top_radius = 0.18
	tronc.bottom_radius = 0.26
	tronc.height = 1.6
	tronc.radial_segments = 8
	tronc.rings = 1
	_multimesh(self, tronc, _matiere(TRONC), tranformations_troncs, "Troncs")
	var boule := SphereMesh.new()
	boule.radius = 1.0
	boule.height = 2.0
	boule.radial_segments = 12
	boule.rings = 6
	for i in feuillages.size():
		var liste: Array[Transform3D] = []
		liste.assign(feuillages[i])
		_multimesh(self, boule, _matiere(FEUILLAGES[i]), liste, "Feuillage%d" % i)


func _ajouter_arbre(pied: Vector3, troncs: Array[Transform3D], feuillages: Array[Array], taille := 1.0) -> void:
	taille *= _alea.randf_range(0.85, 1.2)
	troncs.append(Transform3D(Basis().scaled(Vector3.ONE * taille), pied + Vector3(0, 0.8 * taille, 0)))
	var rayon := 1.3 * taille
	var centre := pied + Vector3(0, 1.6 * taille + rayon * 0.6, 0)
	feuillages[_alea.randi() % feuillages.size()].append(
			Transform3D(Basis().scaled(Vector3(rayon, rayon * 0.9, rayon)), centre))
	# Une deuxième boule plus petite, pour une silhouette moins régulière.
	var decalage := Vector3(_alea.randf_range(-0.5, 0.5), rayon * 0.7, _alea.randf_range(-0.5, 0.5))
	feuillages[_alea.randi() % feuillages.size()].append(
			Transform3D(Basis().scaled(Vector3.ONE * rayon * 0.65), centre + decalage))


func _construire_cloture() -> void:
	var poteaux: Array[Transform3D] = []
	var lisses: Array[Transform3D] = []
	var bord := DEMI - 0.3
	var pas := 2.0
	var n := int(COTE / pas)
	for cote in 4:
		var rotation_cote := Basis(Vector3.UP, cote * PI * 0.5)
		for i in n:
			var t := -DEMI + i * pas
			poteaux.append(Transform3D(rotation_cote, rotation_cote * Vector3(t, 0.4, bord)))
			for hauteur in [0.35, 0.65]:
				lisses.append(Transform3D(rotation_cote, rotation_cote * Vector3(t + pas * 0.5, hauteur, bord)))
	var poteau := BoxMesh.new()
	poteau.size = Vector3(0.14, 0.8, 0.14)
	var lisse := BoxMesh.new()
	lisse.size = Vector3(pas, 0.09, 0.06)
	_multimesh(self, poteau, _matiere(BOIS_CLOTURE), poteaux, "Poteaux")
	_multimesh(self, lisse, _matiere(BOIS_CLOTURE), lisses, "Lisses")


func _construire_fleurs() -> void:
	# Toutes les fleurs en un seul MultiMesh coloré (une fleur = une petite boule).
	var fleur := SphereMesh.new()
	fleur.radius = 0.09
	fleur.height = 0.14
	fleur.radial_segments = 6
	fleur.rings = 3
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = fleur
	var points: Array[Vector3] = []
	# Massifs autour de la place et éparpillées sur le pré.
	for i in 140:
		var angle := _alea.randf() * TAU
		var distance := _alea.randf_range(6.4, 7.6)
		points.append(Vector3(cos(angle) * distance, 0.07, sin(angle) * distance))
	for i in 260:
		var p := Vector3(_alea.randf_range(-DEMI + 1.5, DEMI - 1.5), 0.07, _alea.randf_range(-DEMI + 1.5, DEMI - 1.5))
		if Vector2(p.x, p.z).length() < 8.0 or absf(p.x) < 1.5 or absf(p.z) < 1.5:
			continue  # pas sur la place ni sur les chemins
		points.append(p)
	multi.instance_count = points.size()
	for i in points.size():
		multi.set_instance_transform(i, Transform3D(Basis(), points[i]))
		multi.set_instance_color(i, FLEURS[_alea.randi() % FLEURS.size()])
	var matiere := _matiere(Color.WHITE)
	matiere.vertex_color_use_as_albedo = true
	var instance := MultiMeshInstance3D.new()
	instance.name = "Fleurs"
	instance.multimesh = multi
	instance.material_override = matiere
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = 45.0
	add_child(instance)


func _construire_murs_invisibles() -> void:
	var murs := StaticBody3D.new()
	murs.name = "MursInvisibles"
	add_child(murs)
	for cote in 4:
		var boite := BoxShape3D.new()
		boite.size = Vector3(COTE + 2.0, 6.0, 1.0)
		var forme := CollisionShape3D.new()
		forme.shape = boite
		forme.rotation.y = cote * PI * 0.5
		forme.position = Basis(Vector3.UP, cote * PI * 0.5) * Vector3(0, 3.0, DEMI + 0.2)
		murs.add_child(forme)


# --- Outils -------------------------------------------------------------------

func _matiere(couleur: Color, rugosite := 0.95) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = rugosite
	return matiere


func _maillage(parent: Node3D, maillage: Mesh, matiere: Material, position_locale: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = maillage
	instance.material_override = matiere
	instance.position = position_locale
	parent.add_child(instance)
	return instance


func _collision(corps: StaticBody3D, forme: Shape3D, position_locale: Vector3) -> void:
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = position_locale
	corps.add_child(noeud)


func _multimesh(parent: Node3D, maillage: Mesh, matiere: Material, transformations: Array[Transform3D],
		nom := "") -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = maillage
	multi.instance_count = transformations.size()
	for i in transformations.size():
		multi.set_instance_transform(i, transformations[i])
	var instance := MultiMeshInstance3D.new()
	if nom != "":
		instance.name = nom
	instance.multimesh = multi
	instance.material_override = matiere
	parent.add_child(instance)
	return instance
