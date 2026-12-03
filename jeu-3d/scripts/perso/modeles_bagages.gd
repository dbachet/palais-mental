class_name ModelesBagages
extends RefCounted
## Le sac à dos et la valise (lot « Sac à dos, valise, cuisine et salle de bain ») : absents des packs
## CC0, faits par code (formes douces, couleurs dans les sommets : un appel de dessin chacun), dans le
## style des accessoires de l'atelier (Accessoires._Formes).
##
## Repères (m, taille réelle dans le monde) :
## - sac à dos : l'origine est le point de contact avec son dos (milieu du dos du sac) ; +Z va vers
##   elle (son devant), donc le sac s'étend vers -Z ; Y vers le haut. Les bretelles passent par-dessus
##   les épaules (`profondeur_torse` : jusqu'où elles descendent devant) ;
## - valise : l'origine est au sol, sous le milieu des roulettes ; +Z est le devant (vers elle quand
##   elle la tire) ; la poignée sortie monte à POIGNEE m ; les roulettes sont à l'arrière (-Z), l'axe
##   autour duquel la valise penche quand elle roule (ROULETTES).

const ROSE := Color(1.0, 0.62, 0.74)
const ROSE_FONCE := Color(0.9, 0.42, 0.58)
const LILAS := Color(0.78, 0.68, 1.0)
const MENTHE := Color(0.62, 0.9, 0.82)
const BLANC := Color(1.0, 0.98, 0.95)
const OR := Color(1.0, 0.84, 0.42)
const GRIS := Color(0.55, 0.52, 0.6)
const GRIS_FONCE := Color(0.3, 0.28, 0.34)

## Le sac à dos : largeur, hauteur, épaisseur (m).
const SAC := Vector3(0.17, 0.2, 0.09)
## La valise : largeur, hauteur, épaisseur (m), hauteur du dessous de la caisse, rayon des roulettes.
const VALISE := Vector3(0.24, 0.29, 0.13)
const DESSOUS_VALISE := 0.035
const RAYON_ROUE := 0.022
## Haut de la poignée sortie (m au-dessus du sol), et la position (y, z) de l'axe des roulettes.
const POIGNEE := 0.47
const ROULETTES := Vector2(0.022, -0.05)

static var _cache := {}


## Le sac à dos (repère ci-dessus), un ArrayMesh à une surface.
static func sac_a_dos(profondeur_torse := 0.16) -> ArrayMesh:
	var cle := "sac:%.3f" % profondeur_torse
	if _cache.has(cle):
		return _cache[cle]
	var f := Accessoires._Formes.new()
	f.os = "sac"
	var demi := SAC * 0.5
	var centre := Vector3(0, 0, -demi.z)
	# Le corps, une poche devant, le rabat du haut, une fermeture blanche, une étoile.
	boite_douce(f, Transform3D(Basis(), centre), SAC, ROSE)
	var poche := Vector3(SAC.x * 0.74, SAC.y * 0.48, SAC.z * 0.42)
	var centre_poche := centre + Vector3(0, -SAC.y * 0.15, -demi.z - poche.z * 0.25)
	boite_douce(f, Transform3D(Basis(), centre_poche), poche, LILAS)
	f.tube(PackedVector3Array([centre_poche + Vector3(-poche.x * 0.4, poche.y * 0.36, -poche.z * 0.5 + 0.002),
			centre_poche + Vector3(poche.x * 0.4, poche.y * 0.36, -poche.z * 0.5 + 0.002)]), 0.004, BLANC, 6)
	boite_douce(f, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8)), centre + Vector3(0, demi.y - SAC.y * 0.13, -0.008)),
			Vector3(SAC.x * 0.98, SAC.y * 0.28, SAC.z * 0.96), ROSE_FONCE)
	f.etoile(Transform3D(Basis(Vector3.UP, PI), centre_poche + Vector3(0, -poche.y * 0.08, -poche.z * 0.5 - 0.003)), SAC.x * 0.11, 0.006, OR)
	# Une petite poignée sur le dessus.
	f.arc(Transform3D(Basis(), centre + Vector3(0, demi.y + 0.002, 0)), Vector2(SAC.x * 0.15, SAC.y * 0.1), 0.005, 0.0, PI, ROSE_FONCE, 12, 6)
	# Les bretelles : du haut du sac, par-dessus les épaules, puis devant, jusqu'au milieu de la poitrine.
	for sx in [-1.0, 1.0]:
		var x: float = sx * SAC.x * 0.3
		if profondeur_torse <= 0.0:
			# Posé (accroché à la patère) : les bretelles pendent dans son dos.
			f.tube(PackedVector3Array([Vector3(x, demi.y - 0.03, -0.004), Vector3(x * 1.1, 0.0, 0.006), Vector3(x * 1.1, -demi.y + 0.02, -0.004)]), 0.008, ROSE_FONCE, 6)
			continue
		var points := PackedVector3Array([
			Vector3(x, demi.y - 0.04, -0.015), Vector3(x * 1.05, demi.y + 0.012, 0.0),
			Vector3(x * 1.15, demi.y + 0.03, profondeur_torse * 0.35), Vector3(x * 1.2, demi.y + 0.022, profondeur_torse * 0.75),
			Vector3(x * 1.2, demi.y - 0.015, profondeur_torse + 0.01), Vector3(x * 1.15, demi.y - 0.1, profondeur_torse + 0.008)])
		f.tube(points, 0.008, ROSE_FONCE, 6)
		# Le bas des bretelles, du bas du sac vers les côtés.
		f.tube(PackedVector3Array([Vector3(sx * SAC.x * 0.42, -demi.y + 0.025, -0.012), Vector3(sx * SAC.x * 0.5, -demi.y + 0.04, 0.025)]), 0.007, ROSE_FONCE, 6)
	var m := f.maillage()
	_cache[cle] = m
	return m


## La valise (repère ci-dessus), un ArrayMesh à une surface ; `poignee_sortie` : la poignée tirée
## (en roulant) ou rentrée (posée).
static func valise(poignee_sortie := true) -> ArrayMesh:
	var cle := "valise:%s" % poignee_sortie
	if _cache.has(cle):
		return _cache[cle]
	var f := Accessoires._Formes.new()
	f.os = "valise"
	var demi := VALISE * 0.5
	var centre := Vector3(0, DESSOUS_VALISE + demi.y, ROULETTES.y + demi.z - 0.01)
	boite_douce(f, Transform3D(Basis(), centre), VALISE, MENTHE)
	# Deux bandes blanches tout autour, des coins roses, un autocollant étoile et un cœur.
	for sx in [-1.0, 1.0]:
		boite_douce(f, Transform3D(Basis(), centre + Vector3(sx * VALISE.x * 0.22, 0, 0)), Vector3(VALISE.x * 0.1, VALISE.y + 0.006, VALISE.z + 0.006), BLANC)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			f.sphere(Transform3D(Basis.from_scale(Vector3(0.022, 0.022, demi.z + 0.004)), centre + Vector3(sx * (demi.x - 0.009), sy * (demi.y - 0.009), 0)), ROSE, 10, 6)
	for sz in [-1.0, 1.0]:
		var face := centre + Vector3(0, 0, sz * (demi.z + 0.004))
		var tourne := Basis() if sz > 0 else Basis(Vector3.UP, PI)
		f.etoile(Transform3D(tourne, face + Vector3(-VALISE.x * 0.36 * sz, VALISE.y * 0.24, 0)), VALISE.x * 0.1, 0.006, OR)
		_coeur(f, Transform3D(tourne, face + Vector3(VALISE.x * 0.36 * sz, -VALISE.y * 0.22, 0)), VALISE.x * 0.09, ROSE_FONCE)
	# La petite poignée du dessus.
	f.arc(Transform3D(Basis(), centre + Vector3(0, demi.y + 0.003, 0)), Vector2(VALISE.x * 0.13, 0.018), 0.005, 0.0, PI, GRIS_FONCE, 12, 6)
	# Les roulettes, à l'arrière en bas.
	for sx in [-1.0, 1.0]:
		f.sphere(Transform3D(Basis.from_scale(Vector3(0.011, RAYON_ROUE, RAYON_ROUE)), Vector3(sx * (demi.x - 0.03), ROULETTES.x, ROULETTES.y)), GRIS_FONCE, 10, 6)
		f.sphere(Transform3D(Basis.from_scale(Vector3(0.013, 0.009, 0.009)), Vector3(sx * (demi.x - 0.03), ROULETTES.x, ROULETTES.y)), GRIS, 8, 4)
	# La poignée télescopique, à l'arrière : deux tiges et la barre qu'elle tient.
	var haut := POIGNEE if poignee_sortie else DESSOUS_VALISE + VALISE.y + 0.03
	var z_tige := centre.z - demi.z + 0.015
	for sx in [-1.0, 1.0]:
		f.tube(PackedVector3Array([Vector3(sx * VALISE.x * 0.26, DESSOUS_VALISE + VALISE.y - 0.02, z_tige), Vector3(sx * VALISE.x * 0.26, haut, z_tige)]), 0.006, GRIS, 6)
	f.tube(PackedVector3Array([Vector3(-VALISE.x * 0.29, haut, z_tige), Vector3(VALISE.x * 0.29, haut, z_tige)]), 0.012, ROSE_FONCE, 8)
	var m := f.maillage()
	_cache[cle] = m
	return m


## Le matériau des bagages : la couleur vient des sommets.
static func materiau() -> StandardMaterial3D:
	return Accessoires.materiau()


## Une instance prête à montrer (MeshInstance3D sans ombre portée coûteuse : une ombre douce suffit).
static func instance(maillage: Mesh, nom: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = maillage
	mi.material_override = materiau()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Boîte toute douce (superellipsoïde) de taille `taille` dans le repère `t`.
static func boite_douce(f: Accessoires._Formes, t: Transform3D, taille: Vector3, couleur: Color, segments := 14, anneaux := 10) -> void:
	var exposant := 5.0
	var points := []
	var normales := []
	for j in anneaux + 1:
		var phi := PI * j / anneaux
		var ligne := []
		var ligne_n := []
		for i in segments + 1:
			var theta := TAU * i / segments
			var u := Vector3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta))
			var v := Vector3(_puissance(u.x, 2.0 / exposant), _puissance(u.y, 2.0 / exposant), _puissance(u.z, 2.0 / exposant))
			var n := Vector3(_puissance(v.x, exposant - 1.0), _puissance(v.y, exposant - 1.0), _puissance(v.z, exposant - 1.0))
			ligne.append(t * (v * taille * 0.5))
			ligne_n.append((t.basis.inverse().transposed() * (n / (taille * 0.5))).normalized())
		points.append(ligne)
		normales.append(ligne_n)
	for j in anneaux:
		for i in segments:
			f._quad(points[j][i], points[j + 1][i], points[j + 1][i + 1], points[j][i + 1],
					normales[j][i], normales[j + 1][i], normales[j + 1][i + 1], normales[j][i + 1], couleur)


static func _puissance(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e)


## Un petit cœur plat (face vers +Z du repère `t`), de largeur `taille`.
static func _coeur(f: Accessoires._Formes, t: Transform3D, taille: float, couleur: Color) -> void:
	var r := taille * 0.28
	f.sphere(t * Transform3D(Basis.from_scale(Vector3(r, r, 0.006)), Vector3(-r * 0.8, r * 0.4, 0)), couleur, 10, 6)
	f.sphere(t * Transform3D(Basis.from_scale(Vector3(r, r, 0.006)), Vector3(r * 0.8, r * 0.4, 0)), couleur, 10, 6)
	var bas := t * Vector3(0, -taille * 0.55, 0)
	var g := t * Vector3(-r * 1.7, r * 0.2, 0.004)
	var d := t * Vector3(r * 1.7, r * 0.2, 0.004)
	var c := t * Vector3(0, r * 0.4, 0.004)
	var n := (t.basis * Vector3.BACK).normalized()
	f._tri(g, d, bas, n, n, n, couleur)
	f._tri(g, c, d, n, n, n, couleur)
