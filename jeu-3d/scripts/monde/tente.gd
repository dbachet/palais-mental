class_name TenteMontagne
extends Node3D
## La tente du camp de la montagne (retours iPad : « possibilité d'aller sous la tente pour s'asseoir ou
## s'allonger »). On y entre à pied par l'entrée ouverte (côté feu), ou par « Entrer dans la tente » : elle
## y marche toute seule. Dedans : un coussin (« S'asseoir ») et un sac de couchage avec son oreiller
## (« S'allonger »), deux sièges d'ActionsMaison (Montagne.sieges) qu'on ne propose que dedans ;
## « Sortir de la tente » (le bouton au-dessus du gros bouton) la ramène dehors devant l'entrée.
##
## Les deux pans et le fond ont une collision « pour sauter seulement » (Joueuse.COUCHE_SAUT : la caméra
## passe au travers) ; quand elle est dedans, ou que la caméra y est, la toile devient transparente
## (on la voit à travers) et la caméra se rapproche un peu.
##
## Repère : celui de la montagne ; la tente a son propre repère (`base`, `origine`) : x en travers, z le
## long, l'entrée en +z (vers le feu).

## Largeur au sol, profondeur, hauteur du faîte (m).
const LARGEUR := 2.8
const PROFONDEUR := 3.0
const HAUTEUR := 1.9
## Opacité de la toile vue de dedans, et la vitesse du fondu (par seconde).
const OPACITE_DEDANS := 0.22
const VITESSE_FONDU := 3.0
## Distance de la caméra dedans (m).
const DISTANCE_CAMERA := 2.3
## Durée (s) de la marche pour entrer ou sortir.
const DUREE_MARCHE := 1.3
## Portée (m, à plat) du bouton « Entrer dans la tente », comptée depuis le devant de l'entrée.
const PORTEE_ENTREE := 1.6
const COULEURS := {"toile": Color(1.0, 0.66, 0.6), "toile_b": Color(1.0, 0.82, 0.72), "dedans": Color(0.76, 0.56, 0.64),
		"tapis": Color(0.68, 0.74, 1.0), "sac": Color(0.62, 0.84, 0.72), "sac_b": Color(0.78, 0.94, 0.84),
		"oreiller": Color(1.0, 0.98, 0.95), "bois": Color(0.78, 0.6, 0.47), "coussin": Color(1.0, 0.78, 0.5)}

var montagne: Montagne
## Le repère de la tente (dans celui de la montagne).
var base := Basis.IDENTITY
var origine := Vector3.ZERO
## Vrai quand elle est sous la tente ; ce qu'elle fait (« » : rien, « entrer », « sortir ») et depuis quand.
var dedans := false
var geste := ""
var temps := 0.0
## Combien de fois elle est entrée (tests).
var entrees := 0

var _toile: MeshInstance3D
var _matiere: StandardMaterial3D
var _opacite := 1.0
var _depart := Vector3.ZERO
var _arrivee := Vector3.ZERO
var _passage := Vector3.ZERO
var _camera: CameraSuivi
var _distance_avant := -1.0


## Construit la tente de `m` (centre, tournée vers `vers` à plat) : la toile, ses collisions, le dedans
## (dans le décor fusionné de la montagne) et ses deux sièges.
func construire(m: Montagne, centre: Vector2, vers: Vector2) -> void:
	montagne = m
	base = Basis(Vector3.UP, atan2(vers.x, vers.y))
	origine = Vector3(centre.x, 0.0, centre.y)
	_construire_toile()
	_construire_collisions()
	_construire_dedans()


## Un point du repère de la tente, dans celui de la montagne.
func point(x: float, y: float, z: float) -> Vector3:
	return origine + base * Vector3(x, y, z)


## `p` (repère de la montagne) dans celui de la tente.
func local(p: Vector3) -> Vector3:
	return base.inverse() * (p - origine)


## Vrai si `p` (repère de la montagne, à plat) est sous la toile, à `marge` m près des pans (marge > 0 :
## plus à l'intérieur).
func sous_la_toile(p: Vector3, marge := 0.0) -> bool:
	var l := local(p)
	return absf(l.x) < LARGEUR * 0.5 - marge and absf(l.z) < PROFONDEUR * 0.5 - marge * 0.5


## Vrai si `p` (repère de la montagne, en 3D) est dans le volume de la tente (la caméra).
func dans_le_volume(p: Vector3) -> bool:
	var l := local(p)
	return l.y > -0.1 and l.y < HAUTEUR and absf(l.z) < PROFONDEUR * 0.5 + 0.1 \
			and absf(l.x) < LARGEUR * 0.5 * (1.0 - l.y / HAUTEUR) + 0.1


## Le point devant l'entrée (dehors, au sol), et le milieu du dedans.
func devant_entree() -> Vector3:
	return point(0.0, 0.0, PROFONDEUR * 0.5 + 0.75)


func milieu() -> Vector3:
	return point(0.0, 0.0, -0.1)


# ---------------------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------------------

## La toile (deux pans, le fond, les rabats relevés, le faîte, les mâts) : un maillage à part, qui peut
## devenir transparent.
func _construire_toile() -> void:
	var a := Assembleur.new()
	var l := LARGEUR * 0.5
	var p := PROFONDEUR * 0.5
	var h := HAUTEUR
	var pt := func(x: float, y: float, z: float) -> Vector3: return point(x, y, z)
	# Les deux pans (dehors et, un peu plus sombre, dedans).
	_quad(a, pt.call(-l, 0.02, p), pt.call(-l, 0.02, -p), pt.call(0, h, -p), pt.call(0, h, p), COULEURS["toile"], base * Vector3(-1, 1, 0))
	_quad(a, pt.call(l, 0.02, p), pt.call(0, h, p), pt.call(0, h, -p), pt.call(l, 0.02, -p), COULEURS["toile"], base * Vector3(1, 1, 0))
	_quad(a, pt.call(-l + 0.02, 0.03, p), pt.call(0, h - 0.03, p), pt.call(0, h - 0.03, -p), pt.call(-l + 0.02, 0.03, -p),
			COULEURS["dedans"], base * Vector3(1, -1, 0))
	_quad(a, pt.call(l - 0.02, 0.03, p), pt.call(l - 0.02, 0.03, -p), pt.call(0, h - 0.03, -p), pt.call(0, h - 0.03, p),
			COULEURS["dedans"], base * Vector3(-1, -1, 0))
	# Le fond fermé (dehors et dedans).
	_quad(a, pt.call(-l, 0.02, -p), pt.call(l, 0.02, -p), pt.call(0, h, -p), pt.call(0, h, -p), COULEURS["toile_b"], base * Vector3(0, 0, -1))
	_quad(a, pt.call(-l, 0.02, -p + 0.02), pt.call(0, h, -p + 0.02), pt.call(l, 0.02, -p + 0.02), pt.call(l, 0.02, -p + 0.02),
			COULEURS["dedans"], base * Vector3(0, 0, 1))
	# Les rabats de l'entrée, relevés de chaque côté.
	for s: float in [-1.0, 1.0]:
		_quad(a, pt.call(0, h, p), pt.call(s * l, 0.02, p), pt.call(s * l * 1.15, 0.35, p + 0.35), pt.call(s * 0.25, h * 0.8, p + 0.3),
				COULEURS["toile_b"], base * Vector3(0, 0, 1))
		_quad(a, pt.call(0, h, p), pt.call(s * 0.25, h * 0.8, p + 0.3), pt.call(s * l * 1.15, 0.35, p + 0.35), pt.call(s * l, 0.02, p),
				(COULEURS["toile_b"] as Color).darkened(0.08), base * Vector3(0, 0, -1))
	AireDeJeux._tube(a, pt.call(0, h, -p - 0.05), pt.call(0, h, p + 0.05), 0.035, COULEURS["toile_b"])
	for z: float in [-p - 0.08, p + 0.08]:
		AireDeJeux._tube(a, pt.call(0, 0.0, z), pt.call(0, h + 0.15, z), 0.025, COULEURS["bois"])
	_toile = MeshInstance3D.new()
	_toile.name = "Toile"
	_toile.mesh = a.construire()
	_matiere = StandardMaterial3D.new()
	_matiere.vertex_color_use_as_albedo = true
	_matiere.vertex_color_is_srgb = true
	_matiere.roughness = 0.9
	_toile.material_override = _matiere
	add_child(_toile)


## Les pans et le fond : des boîtes minces « pour sauter seulement » (la caméra passe au travers) ; et
## l'empreinte de la tente pour les animaux et le décor (sans collision).
func _construire_collisions() -> void:
	var corps := StaticBody3D.new()
	corps.name = "CollisionsTente"
	corps.collision_layer = Joueuse.COUCHE_SAUT
	corps.collision_mask = 0
	add_child(corps)
	var l := LARGEUR * 0.5
	var p := PROFONDEUR * 0.5
	var pan := sqrt(l * l + HAUTEUR * HAUTEUR)
	var pente := atan2(HAUTEUR, l)
	for s: float in [-1.0, 1.0]:
		var b := BoxShape3D.new()
		b.size = Vector3(pan, 0.12, PROFONDEUR + 0.1)
		var forme := CollisionShape3D.new()
		forme.shape = b
		# Le milieu du pan, un peu dehors (son épaisseur), incliné vers le faîte.
		var milieu_pan := Vector3(s * l * 0.5, HAUTEUR * 0.5, 0.0) + Vector3(s * sin(pente), cos(pente), 0.0) * 0.06
		forme.transform = Transform3D(base * Basis(Vector3.BACK, -s * pente), point(milieu_pan.x, milieu_pan.y, milieu_pan.z))
		corps.add_child(forme)
	var fond := BoxShape3D.new()
	fond.size = Vector3(LARGEUR, HAUTEUR, 0.12)
	var forme_fond := CollisionShape3D.new()
	forme_fond.shape = fond
	forme_fond.transform = Transform3D(base, point(0.0, HAUTEUR * 0.5, -p - 0.06))
	corps.add_child(forme_fond)
	montagne.obstacles.append({"type": "boite", "centre": Vector2(origine.x, origine.z), "demi": Vector2(l, p),
			"angle": base.get_euler().y})


## Le dedans : le tapis de sol, le sac de couchage et son oreiller (à droite en entrant), le coussin (à
## gauche, au fond) ; et leurs deux sièges (Montagne.sieges), proposés seulement sous la toile.
func _construire_dedans() -> void:
	var d := montagne._decor
	var tapis := BoxMesh.new()
	tapis.size = Vector3(LARGEUR - 0.3, 0.02, PROFONDEUR - 0.1)
	d.ajouter_forme(tapis, Transform3D(base, point(0, 0.01, 0)), COULEURS["tapis"])
	# Le sac de couchage : le long de la tente, la tête au fond.
	var sac_c := Vector3(0.62, 0.0, -0.35)
	var taille_sac := Vector2(0.62, 1.5)
	var dessus := 0.1
	var ajouter := func(t: Vector3, p: Vector3, couleur: Color) -> void:
		var b := BoxMesh.new()
		b.size = t
		d.ajouter_forme(b, Transform3D(base, point(sac_c.x + p.x, p.y, sac_c.z + p.z)), couleur)
	ajouter.call(Vector3(taille_sac.x, dessus, taille_sac.y), Vector3(0, dessus * 0.5 + 0.02, 0), COULEURS["sac"])
	ajouter.call(Vector3(taille_sac.x * 0.96, 0.03, taille_sac.y * 0.55), Vector3(0, dessus + 0.03, taille_sac.y * 0.2), COULEURS["sac_b"])
	ajouter.call(Vector3(taille_sac.x * 0.75, 0.08, 0.28), Vector3(0, dessus + 0.055, -taille_sac.y * 0.5 + 0.2), COULEURS["oreiller"])
	var tete := base * Vector3(0, 0, -1)
	var profil := PackedFloat32Array()
	for k in int(floor(taille_sac.y / ActionsMaison.PAS_PROFIL)) + 1:
		var a := -taille_sac.y * 0.5 + k * ActionsMaison.PAS_PROFIL
		profil.append(dessus + 0.02 + (0.075 if a > taille_sac.y * 0.5 - 0.34 else 0.0))
	var centre := point(sac_c.x, 0.0, sac_c.z)
	var demi := maxf(taille_sac.x, taille_sac.y) * 0.5
	var dans_la_tente := func(q: Vector3) -> bool: return geste == "" and sous_la_toile(q, 0.2)
	montagne.sieges.append({"id": "tente:sac", "action": "s_allonger", "modele": "sac", "objet": -1, "sur_meuble": false,
			"boite": AABB(centre - Vector3(demi, 0.0, demi), Vector3(demi * 2.0, dessus + 0.02, demi * 2.0)), "devant": -tete, "tete": tete,
			"dessus": dessus + 0.02, "taille": taille_sac, "profil": profil, "dedans": dans_la_tente})
	# Le coussin de sol (l'oreiller du Furniture Kit, debout dans le kit : couché à plat, élargi), face à
	# l'entrée.
	var chemin := Interieur.DOSSIER_MEUBLES + "pillow.glb"
	var boite := Assembleur.boite_modele(chemin)
	var b_coussin := base * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(0.46 / boite.size.x, 0.44 / boite.size.y,
			0.15 / boite.size.z))
	var c_coussin := point(-0.58, 0.0, -0.5)
	var b0 := Transform3D(b_coussin, Vector3.ZERO) * boite
	var t := Transform3D(b_coussin, c_coussin - Vector3(b0.get_center().x, b0.position.y - 0.02, b0.get_center().z))
	d.ajouter_modele(chemin, t, COULEURS["coussin"])
	var devant := base * Vector3(0, 0, 1)
	montagne.sieges.append({"id": "tente:coussin", "action": "s_asseoir", "modele": "coussin", "objet": -1, "sur_meuble": false,
			"boite": t * boite, "chemin": chemin, "modele_transformation": t, "devant": devant, "tete": -devant,
			"dessus": (t * boite).end.y, "taille": Vector2(0.46, 0.44), "dedans": dans_la_tente})


func _quad(a: Assembleur, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, couleur: Color, normale: Vector3) -> void:
	if (p1 - p0).cross(p2 - p0).dot(normale) < 0.0:
		var t := p1
		p1 = p3
		p3 = t
	a.ajouter_quad(p0, p1, p2, p3, couleur)


# ---------------------------------------------------------------------------------------
# Entrer, sortir
# ---------------------------------------------------------------------------------------

## La caméra de suivi (pour la rapprocher dedans).
func regler_camera(camera: CameraSuivi) -> void:
	_camera = camera


## Vrai si « Entrer dans la tente » est proposé depuis `p` (repère de la montagne) : dehors, devant l'entrée.
func peut_entrer(p: Vector3) -> bool:
	if geste != "" or sous_la_toile(p):
		return false
	var devant := devant_entree()
	return Vector2(p.x - devant.x, p.z - devant.z).length() < PORTEE_ENTREE and local(p).z > PROFONDEUR * 0.5 - 0.2


## Distance (m, à plat) au devant de l'entrée.
func distance_entree(p: Vector3) -> float:
	var devant := devant_entree()
	return Vector2(p.x - devant.x, p.z - devant.z).length()


## « Entrer dans la tente » : elle marche jusqu'au milieu du dedans, en passant par l'entrée.
func entrer() -> bool:
	var j := montagne.joueuse
	if geste != "" or j == null or j.occupee:
		return false
	_commencer("entrer", montagne.to_local(j.global_position), point(0.0, 0.0, PROFONDEUR * 0.5 + 0.1), milieu())
	return true


## « Sortir de la tente » : elle marche jusque devant l'entrée.
func sortir() -> bool:
	var j := montagne.joueuse
	if geste != "" or j == null or j.occupee or not dedans:
		return false
	_commencer("sortir", montagne.to_local(j.global_position), point(0.0, 0.0, PROFONDEUR * 0.5 - 0.1), devant_entree())
	return true


func _commencer(nom: String, depart: Vector3, passage: Vector3, arrivee: Vector3) -> void:
	geste = nom
	temps = 0.0
	_depart = depart
	_passage = passage
	_arrivee = arrivee
	var j := montagne.joueuse
	j.occupee = true
	j.allure_menee = true
	j.velocity = Vector3.ZERO


## Arrête tout de suite (sortie du lieu, monde figé) : elle est à l'arrivée, libre.
func arreter() -> void:
	if geste != "":
		_finir_marche(true)
	_regler_camera_dedans(false)


## Un pas de `delta` s : la marche d'entrée ou de sortie, le fondu de la toile, la caméra.
func avancer(delta: float) -> void:
	var j := montagne.joueuse
	if j == null or not is_instance_valid(j) or not j.is_inside_tree():
		return
	if geste != "":
		temps += delta
		var u := clampf(temps / DUREE_MARCHE, 0.0, 1.0)
		# Deux morceaux de ligne droite : jusqu'au passage de l'entrée, puis jusqu'à l'arrivée.
		var l1 := Vector2(_passage.x - _depart.x, _passage.z - _depart.z).length()
		var l2 := Vector2(_arrivee.x - _passage.x, _arrivee.z - _passage.z).length()
		var s := u * (l1 + l2)
		var p := _depart.lerp(_passage, s / l1) if s < l1 and l1 > 0.001 else _passage.lerp(_arrivee, (s - l1) / maxf(l2, 0.001))
		var vers := (_passage - _depart) if s < l1 else (_arrivee - _passage)
		p.y = montagne.hauteur_sol(Vector2(p.x, p.z)) + 0.02
		j.global_position = montagne.to_global(p)
		if Vector2(vers.x, vers.z).length() > 0.01:
			j.rotation.y = lerp_angle(j.rotation.y, atan2(vers.x, vers.z), 1.0 - exp(-12.0 * delta))
		var modele := j.get_node_or_null("Modele")
		if modele and modele.has_method("definir_vitesse"):
			modele.definir_vitesse(0.0 if u >= 1.0 else (l1 + l2) / DUREE_MARCHE)
		if u >= 1.0:
			_finir_marche(false)
	var avant := dedans
	dedans = sous_la_toile(montagne.to_local(j.global_position))
	if dedans and not avant:
		entrees += 1
	_regler_camera_dedans(dedans)
	# La toile : transparente quand elle est dedans ou que la caméra y est.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var voir_dedans := dedans or (cam != null and dans_le_volume(montagne.to_local(cam.global_position)))
	var voulue := OPACITE_DEDANS if voir_dedans else 1.0
	_opacite = move_toward(_opacite, voulue, delta * VITESSE_FONDU)
	regler_opacite(_opacite)


## L'opacité de la toile (1 : opaque, sans transparence ni ombre perdue).
func regler_opacite(a: float) -> void:
	_opacite = a
	_matiere.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if a >= 0.999 else BaseMaterial3D.TRANSPARENCY_ALPHA
	_matiere.cull_mode = BaseMaterial3D.CULL_BACK if a >= 0.999 else BaseMaterial3D.CULL_DISABLED
	_matiere.albedo_color = Color(1, 1, 1, a)
	_toile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if a >= 0.999 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func opacite() -> float:
	return _opacite


func _finir_marche(tout_de_suite: bool) -> void:
	var j := montagne.joueuse
	geste = ""
	if j == null or not is_instance_valid(j):
		return
	if tout_de_suite and j.is_inside_tree():
		var p := _arrivee
		p.y = montagne.hauteur_sol(Vector2(p.x, p.z)) + 0.02
		j.global_position = montagne.to_global(p)
	j.occupee = false
	j.allure_menee = false
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	var modele := j.get_node_or_null("Modele")
	if modele and modele.has_method("definir_vitesse"):
		modele.definir_vitesse(0.0)


## Dedans, la caméra se rapproche (DISTANCE_CAMERA) ; dehors, elle reprend sa distance.
func _regler_camera_dedans(oui: bool) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	if oui and _distance_avant < 0.0:
		_distance_avant = _camera.distance
		_camera.distance = minf(_camera.distance, DISTANCE_CAMERA)
	elif not oui and _distance_avant >= 0.0:
		_camera.distance = _distance_avant
		_distance_avant = -1.0
