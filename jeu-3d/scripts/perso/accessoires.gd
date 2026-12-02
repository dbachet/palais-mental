class_name Accessoires
extends RefCounted
## Les accessoires de l'atelier (étape 6), absents des packs : maillages simples construits par
## code (SurfaceTool), enregistrés une fois en .tres texte dans assets/genere/accessoires/ par
## outils/preparer_personnage.gd (le test test_garde_robe vérifie qu'ils sont à jour).
##
## Chaque accessoire est construit dans le repère du modèle adulte au repos (m, regard vers +Z,
## os Head en (0 ; 1,55 ; -0,01), haut des cheveux vers 1,78 m) : une surface par os porteur,
## nommée d'après l'os (« Head », « spine_03 », « pelvis »). Les sommets dont la couleur a un
## alpha nul prennent la couleur choisie à l'atelier ; les autres gardent la leur.
##
## Sur la joueuse, tous les accessoires portés sont fusionnés en UN maillage skinné (une surface,
## couleurs par sommet), avec un Skin qui lie chaque os porteur : un seul appel de dessin, et la
## grosse tête chibi (os Head × 1,9) les agrandit avec elle, comme les cheveux.
##
## Les accessoires de la tête sont dessinés autour des cheveux du pack, puis mis autour de la
## grosse tête chibi comme les cheveux (sur_la_tete() : descendus et agrandis autour du centre de
## TeteChibi, sans déformation) ; les lunettes et les barrettes sont posées directement sur la grosse tête.

const DOSSIER := "res://assets/genere/accessoires/"
const NOMS: PackedStringArray = ["noeud", "serre_tete", "lunettes", "couronne", "sac", "barrettes",
		"fleur", "oreilles_chat"]
## Au plus 8 accessoires portés en même temps (budget du personnage, PLAN §7).
const MAXIMUM := 8
## Couleur des parties teintables (alpha 0 : « à teindre »).
const TEINTABLE := Color(1, 1, 1, 0)

const OR := Color(1.0, 0.84, 0.42, 1.0)
const ROSE_VIF := Color(1.0, 0.45, 0.62, 1.0)
const BLANC := Color(1.0, 0.98, 0.95, 1.0)
const BRUN := Color(0.55, 0.36, 0.3, 1.0)


static func chemin(nom: String) -> String:
	return DOSSIER + nom + ".tres"


## L'accessoire enregistré (ou construit s'il manque, avec un avertissement).
static func charger(nom: String) -> ArrayMesh:
	if ResourceLoader.exists(chemin(nom)):
		return load(chemin(nom)) as ArrayMesh
	push_warning("Accessoire non préparé : %s (outils/preparer_personnage.gd)" % nom)
	return construire(nom)


# ---------------------------------------------------------------------------------------
# Fusion sur le squelette
# ---------------------------------------------------------------------------------------

## Fusionne les accessoires `liste` ([[nom, couleur], …], 8 au plus) en un maillage skinné sur
## `squelette`. Renvoie [ArrayMesh, Skin], ou [] si la liste est vide.
static func fusionner(liste: Array, squelette: Skeleton3D) -> Array:
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var os := PackedInt32Array()
	var poids := PackedFloat32Array()
	var index := PackedInt32Array()
	var liaisons := {}  # nom d'os -> index de liaison
	var skin := Skin.new()
	for entree in liste.slice(0, MAXIMUM):
		var maillage := charger(str(entree[0]))
		var teinte: Color = entree[1]
		for s in maillage.get_surface_count():
			var nom_os := maillage.surface_get_name(s)
			var i_os := squelette.find_bone(nom_os)
			if i_os == -1:
				push_warning("Accessoire %s : os inconnu « %s »" % [entree[0], nom_os])
				continue
			if not liaisons.has(nom_os):
				liaisons[nom_os] = skin.get_bind_count()
				skin.add_named_bind(nom_os, squelette.get_bone_global_rest(i_os).affine_inverse())
			var t := maillage.surface_get_arrays(s)
			var depart := sommets.size()
			var cs: PackedColorArray = t[Mesh.ARRAY_COLOR]
			sommets.append_array(t[Mesh.ARRAY_VERTEX])
			normales.append_array(t[Mesh.ARRAY_NORMAL])
			for c in cs:
				couleurs.append(Color(teinte, 1.0) if c.a < 0.5 else c)
			for v in (t[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				os.append_array([liaisons[nom_os], 0, 0, 0])
				poids.append_array([1.0, 0.0, 0.0, 0.0])
			for i in t[Mesh.ARRAY_INDEX]:
				index.append(i + depart)
	if sommets.is_empty():
		return []
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales
	tableaux[Mesh.ARRAY_COLOR] = couleurs
	tableaux[Mesh.ARRAY_BONES] = os
	tableaux[Mesh.ARRAY_WEIGHTS] = poids
	tableaux[Mesh.ARRAY_INDEX] = index
	var resultat := ArrayMesh.new()
	resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	return [resultat, skin]


static func materiau() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.55
	m.metallic_specular = 0.6
	return m


# ---------------------------------------------------------------------------------------
# Construction (SurfaceTool)
# ---------------------------------------------------------------------------------------

## Construit l'accessoire `nom` : un ArrayMesh, une surface par os porteur.
static func construire(nom: String) -> ArrayMesh:
	var f := _Formes.new()
	match nom:
		"noeud":
			_noeud(f)
		"serre_tete":
			_serre_tete(f)
		"lunettes":
			_lunettes(f)
		"couronne":
			_couronne(f)
		"sac":
			_sac(f)
		"barrettes":
			_barrettes(f)
		"fleur":
			_fleur(f)
		"oreilles_chat":
			_oreilles_chat(f)
		_:
			push_warning("Accessoire inconnu : %s" % nom)
	var m := f.maillage()
	return m if nom in ["lunettes", "barrettes"] else sur_la_tete(m)


## Les surfaces de l'os Head de `m` mises autour de la grosse tête chibi, comme les cheveux
## (TeteChibi.vers_tete, sans la frange ni la poussée hors de la tête : une similitude, les
## formes et les normales sont gardées).
static func sur_la_tete(m: ArrayMesh) -> ArrayMesh:
	var r := ArrayMesh.new()
	for s in m.get_surface_count():
		var t := m.surface_get_arrays(s)
		if m.surface_get_name(s) == "Head":
			var sommets: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			for v in sommets.size():
				sommets[v] = TeteChibi.C + (sommets[v] + TeteChibi.DECALAGE - TeteChibi.C) * TeteChibi.GONFLE
			t[Mesh.ARRAY_VERTEX] = sommets
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		r.surface_set_name(s, m.surface_get_name(s))
	return r


## Gros nœud sur le haut de la tête, un peu en arrière (bien visible de dos, comme on la voit
## en jouant).
static func _noeud(f: _Formes) -> void:
	f.os = "Head"
	var base := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-35), 0, deg_to_rad(8))), Vector3(0.02, 1.772, -0.05))
	for cote in [-1.0, 1.0]:
		# Boucle : ellipsoïde aplati, penché vers l'extérieur.
		var t := base * Transform3D(Basis.from_euler(Vector3(0, 0, cote * deg_to_rad(18))) * Basis.from_scale(Vector3(0.05, 0.032, 0.016)),
				Vector3(cote * 0.045, 0.004, 0))
		f.sphere(t, TEINTABLE, 12, 8)
		# Pan qui pend.
		var p := base * Transform3D(Basis.from_euler(Vector3(0, 0, cote * deg_to_rad(-25))) * Basis.from_scale(Vector3(0.012, 0.03, 0.007)),
				Vector3(cote * 0.022, -0.03, -0.004))
		f.sphere(p, TEINTABLE, 8, 6)
	f.sphere(base * Transform3D(Basis.from_scale(Vector3(0.016, 0.016, 0.014)), Vector3.ZERO), TEINTABLE, 10, 8)


## Serre-tête : un arc d'oreille à oreille, un peu en avant du sommet.
static func _serre_tete(f: _Formes) -> void:
	f.os = "Head"
	var centre := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-18), 0, 0)), Vector3(0, 1.652, 0.0))
	f.arc(centre, Vector2(0.122, 0.128), 0.0075, deg_to_rad(8), deg_to_rad(172), TEINTABLE, 28, 8)


## Lunettes rondes autour des grands yeux dessinés sur la grosse tête (TeteChibi.point_visage),
## un peu devant le visage et tournées comme lui, branches jusqu'aux côtés de la tête.
static func _lunettes(f: _Formes) -> void:
	f.os = "Head"
	var rayon := VisageKawaii.rayon_oeil()
	var r := maxf(rayon.x, rayon.y) * 1.22 * TeteChibi.DESSIN_ECHELLE
	var devant := Vector3.BACK.rotated(Vector3.RIGHT, TeteChibi.BASCULE)
	var base := Basis(Vector3.RIGHT, TeteChibi.BASCULE)
	var centres := {}
	for cote in [-1, 1]:
		var p := TeteChibi.point_visage(VisageKawaii.centre_oeil(cote))
		centres[cote] = p + devant * 0.012
	for cote in [-1, 1]:
		var t := Transform3D(base, centres[cote])
		f.arc(t, Vector2(r, r), 0.0032, 0.0, TAU, TEINTABLE, 32, 6)
		# Branche : du bord extérieur vers le côté de la tête, au-dessus de l'oreille.
		var debut := t * Vector3(cote * r, 0.002, -0.003)
		var cote_tete := TeteChibi.surface(Vector3(cote, 0.1, -0.15).normalized())
		var fin := cote_tete + Vector3(cote * 0.006, 0.0, 0.0)
		var milieu := TeteChibi.surface(Vector3(cote, 0.05, 0.5).normalized())
		milieu += (milieu - TeteChibi.C).normalized() * 0.008
		f.tube([debut, debut.lerp(milieu, 0.5) + Vector3(cote * 0.004, 0, 0), milieu, fin], 0.0026, TEINTABLE, 6)
	# Pont du nez.
	var g: Vector3 = Transform3D(base, centres[-1]) * Vector3(r, 0.004, 0)
	var d: Vector3 = Transform3D(base, centres[1]) * Vector3(-r, 0.004, 0)
	f.tube([g, (g + d) * 0.5 + base * Vector3(0, 0.006, 0.004), d], 0.0026, TEINTABLE, 6)


## Petite couronne posée sur le dessus de la tête, avec des pierres roses.
static func _couronne(f: _Formes) -> void:
	f.os = "Head"
	var centre := Vector3(0.0, 1.772, 0.0)
	var rayon := 0.052
	var pointes := 5
	var segments := pointes * 2
	var bas := PackedVector3Array()
	var haut := PackedVector3Array()
	for i in segments + 1:
		var a := TAU * i / segments
		var dir := Vector3(sin(a), 0, cos(a))
		bas.append(centre + dir * rayon)
		haut.append(centre + dir * rayon + Vector3(0, 0.034 if i % 2 == 0 else 0.016, 0))
	f.bande(bas, haut, TEINTABLE, true)
	for i in pointes:
		var a := TAU * (i * 2) / segments
		var dir := Vector3(sin(a), 0, cos(a))
		f.sphere(Transform3D(Basis.from_scale(Vector3.ONE * 0.0075), centre + dir * (rayon + 0.002) + Vector3(0, 0.036, 0)), OR, 8, 6)
	f.sphere(Transform3D(Basis.from_scale(Vector3(0.011, 0.011, 0.006)), centre + Vector3(0, 0.012, rayon + 0.002)), ROSE_VIF, 10, 8)


## Petit sac en bandoulière : la courroie (os spine_03) de l'épaule droite à la hanche gauche,
## le sac (os pelvis) sur la hanche.
static func _sac(f: _Formes) -> void:
	f.os = "spine_03"
	var epaule := Vector3(-0.095, 1.47, -0.01)
	var hanche := Vector3(0.165, 1.0, 0.02)
	var c := (epaule + hanche) * 0.5
	var a := (epaule - hanche) * 0.5
	var points := PackedVector3Array()
	for i in 41:
		var t := TAU * i / 40.0
		var profondeur := 0.175 if sin(t) > 0.0 else 0.165
		points.append(c + a * cos(t) + Vector3(0, 0, profondeur * sin(t)) + Vector3(0.03 * absf(sin(t)), 0, 0))
	f.tube(points, 0.007, TEINTABLE, 6)
	f.os = "pelvis"
	var sac := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(70), 0)), Vector3(0.205, 0.96, 0.03))
	f.boite_ronde(sac, Vector3(0.095, 0.075, 0.04), TEINTABLE)
	# Rabat et bouton.
	f.boite_ronde(sac * Transform3D(Basis(), Vector3(0, 0.022, 0.022)), Vector3(0.09, 0.034, 0.006), BLANC)
	f.sphere(sac * Transform3D(Basis.from_scale(Vector3.ONE * 0.008), Vector3(0, 0.008, 0.027)), ROSE_VIF, 8, 6)


## Deux barrettes en étoile sur le côté gauche des cheveux, posées directement sur la grosse tête
## (direction depuis son centre, à l'épaisseur des cheveux), tournées vers l'extérieur.
static func _barrettes(f: _Formes) -> void:
	f.os = "Head"
	for e in [[Vector3(0.75, 0.5, 0.45), 0.02, 10.0], [Vector3(0.88, 0.3, 0.3), 0.016, -15.0]]:
		var d := (e[0] as Vector3).normalized()
		var p := TeteChibi.C + d * (TeteChibi.rayon_vers(d) + 0.022)
		var z := d
		var x := Vector3.UP.cross(z).normalized()
		var base := Basis(x, z.cross(x), z) * Basis(Vector3.BACK, deg_to_rad(e[2]))
		f.etoile(Transform3D(base, p), e[1], 0.007, TEINTABLE)


## Une fleur sur le côté droit des cheveux : cinq pétales et un cœur doré.
static func _fleur(f: _Formes) -> void:
	f.os = "Head"
	var t := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(-60), deg_to_rad(10))), Vector3(-0.108, 1.72, 0.04))
	for i in 5:
		var a := TAU * i / 5.0
		var p := Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3(0.011, 0.02, 0.006)), Vector3(-sin(a), cos(a), 0) * 0.017)
		f.sphere(t * p, TEINTABLE, 8, 6)
	f.sphere(t * Transform3D(Basis.from_scale(Vector3(0.01, 0.01, 0.007)), Vector3(0, 0, 0.004)), OR, 8, 6)


## Oreilles de chat sur un serre-tête : deux pyramides arrondies, l'intérieur rose.
static func _oreilles_chat(f: _Formes) -> void:
	_serre_tete(f)
	f.os = "Head"
	for cote in [-1.0, 1.0]:
		var base := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-12), 0, cote * deg_to_rad(-28))), Vector3(cote * 0.072, 1.762, 0.012))
		f.oreille(base, 0.034, 0.05, TEINTABLE, ROSE_VIF)


# ---------------------------------------------------------------------------------------
# Formes simples, ajoutées par os porteur (un SurfaceTool par os)
# ---------------------------------------------------------------------------------------

class _Formes:
	var os := "Head"
	var _outils := {}  # os -> SurfaceTool

	func _st() -> SurfaceTool:
		if not _outils.has(os):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_outils[os] = st
		return _outils[os]

	func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, couleur: Color) -> void:
		# Ordre de Godot : les faces avant tournent dans le sens des aiguilles d'une montre.
		var st := _st()
		for e in [[a, na], [c, nc], [b, nb]]:
			st.set_color(couleur)
			st.set_normal(e[1])
			st.add_vertex(e[0])

	func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, couleur: Color) -> void:
		_tri(a, b, c, na, nb, nc, couleur)
		_tri(a, c, d, na, nc, nd, couleur)

	## Ellipsoïde : sphère unité transformée par `t` (la base porte les demi-axes).
	func sphere(t: Transform3D, couleur: Color, segments := 12, anneaux := 8) -> void:
		var normale_t := t.basis.inverse().transposed()
		var points := []
		for j in anneaux + 1:
			var phi := PI * j / anneaux
			var ligne := []
			for i in segments + 1:
				var theta := TAU * i / segments
				ligne.append(Vector3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta)))
			points.append(ligne)
		for j in anneaux:
			for i in segments:
				var u: Array = [points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i]]
				var p: Array = u.map(func(v: Vector3) -> Vector3: return t * v)
				var n: Array = u.map(func(v: Vector3) -> Vector3: return (normale_t * v).normalized())
				# Vu de l'extérieur, (j,i) -> (j,i+1) -> (j+1,i+1) tourne dans le sens direct.
				_quad(p[0], p[3], p[2], p[1], n[0], n[3], n[2], n[1], couleur)

	## Tube le long d'une suite de points.
	func tube(points: PackedVector3Array, rayon: float, couleur: Color, cotes := 8) -> void:
		var anneaux := []
		for k in points.size():
			var avant := points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]
			var dir := avant.normalized()
			var ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
			var x := dir.cross(ref).normalized()
			var y := dir.cross(x).normalized()
			var anneau := []
			for i in cotes + 1:
				var a := TAU * i / cotes
				var n := x * cos(a) + y * sin(a)
				anneau.append([points[k] + n * rayon, n])
			anneaux.append(anneau)
		for k in points.size() - 1:
			for i in cotes:
				var a: Array = anneaux[k][i]
				var b: Array = anneaux[k][i + 1]
				var c: Array = anneaux[k + 1][i + 1]
				var d: Array = anneaux[k + 1][i]
				_quad(a[0], b[0], c[0], d[0], a[1], b[1], c[1], d[1], couleur)
		# Bouts arrondis.
		for k in [0, points.size() - 1]:
			sphere(Transform3D(Basis.from_scale(Vector3.ONE * rayon), points[k]), couleur, cotes, 4)

	## Arc d'ellipse (demi-axes `rayons` en x et y du repère `t`), de l'angle a0 à a1 (0 = +x).
	func arc(t: Transform3D, rayons: Vector2, epaisseur: float, a0: float, a1: float, couleur: Color, pas := 24, cotes := 8) -> void:
		var points := PackedVector3Array()
		for i in pas + 1:
			var a := lerpf(a0, a1, float(i) / pas)
			points.append(t * Vector3(cos(a) * rayons.x, sin(a) * rayons.y, 0))
		tube(points, epaisseur, couleur, cotes)

	## Bande entre deux suites de points (face extérieure, et intérieure si `deux_faces`).
	func bande(bas: PackedVector3Array, haut: PackedVector3Array, couleur: Color, deux_faces := false) -> void:
		var centre := Vector3.ZERO
		for p in bas:
			centre += p
		centre /= bas.size()
		for i in bas.size() - 1:
			var n0 := Vector3(bas[i].x - centre.x, 0, bas[i].z - centre.z).normalized()
			var n1 := Vector3(bas[i + 1].x - centre.x, 0, bas[i + 1].z - centre.z).normalized()
			_quad(bas[i], bas[i + 1], haut[i + 1], haut[i], n0, n1, n1, n0, couleur)
			if deux_faces:
				_quad(bas[i], haut[i], haut[i + 1], bas[i + 1], -n0, -n0, -n1, -n1, couleur)

	## Boîte aux coins doux (ellipsoïde très aplati sur les bords) : un pavé de taille `taille`.
	func boite_ronde(t: Transform3D, taille: Vector3, couleur: Color) -> void:
		var h := taille * 0.5
		var faces := [
			[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP], [Vector3.BACK, Vector3.LEFT, Vector3.UP],
			[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
			[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD]]
		for e in faces:
			var n: Vector3 = e[0]
			var u: Vector3 = e[1]
			var v: Vector3 = e[2]
			var c := n * h
			var du := u * h
			var dv := v * h
			var pts := [c - du - dv, c + du - dv, c + du + dv, c - du + dv]
			var nn := (t.basis * n).normalized()
			_quad(t * pts[0], t * pts[3], t * pts[2], t * pts[1], nn, nn, nn, nn, couleur)

	## Étoile à 5 branches extrudée (face avant vers +Z du repère `t`).
	func etoile(t: Transform3D, rayon: float, epaisseur: float, couleur: Color) -> void:
		var contour := []
		for i in 10:
			var a := TAU * i / 10.0
			var r := rayon if i % 2 == 0 else rayon * 0.45
			contour.append(Vector3(sin(a) * r, cos(a) * r, 0))
		var avant := Vector3(0, 0, epaisseur * 0.5)
		var nz := (t.basis * Vector3.BACK).normalized()
		for i in 10:
			var a: Vector3 = contour[i]
			var b: Vector3 = contour[(i + 1) % 10]
			_tri(t * (avant * 1.6), t * (b + avant), t * (a + avant), nz, nz, nz, couleur)
			_tri(t * (-avant * 1.6), t * (a - avant), t * (b - avant), -nz, -nz, -nz, couleur)
			var nc := (t.basis * ((a + b) * 0.5).normalized()).normalized()
			_quad(t * (a - avant), t * (a + avant), t * (b + avant), t * (b - avant), nc, nc, nc, nc, couleur)

	## Oreille de chat : pyramide à base triangulaire, face avant rose.
	func oreille(t: Transform3D, largeur: float, hauteur: float, couleur: Color, interieur: Color) -> void:
		var g := t * Vector3(-largeur * 0.5, 0, 0.006)
		var d := t * Vector3(largeur * 0.5, 0, 0.006)
		var arriere := t * Vector3(0, 0, -0.018)
		var pointe := t * Vector3(0, hauteur, -0.004)
		var nf := (t.basis * Vector3(0, 0.2, 1)).normalized()
		_tri(g, d, pointe, nf, nf, nf, couleur)
		var gi := t * Vector3(-largeur * 0.3, 0.006, 0.0075)
		var di := t * Vector3(largeur * 0.3, 0.006, 0.0075)
		var pi := t * Vector3(0, hauteur * 0.72, 0.0)
		_tri(gi, di, pi, nf, nf, nf, interieur)
		for e in [[d, arriere], [arriere, g]]:
			var a: Vector3 = e[0]
			var b: Vector3 = e[1]
			var n := (b - a).cross(pointe - a).normalized()
			_tri(a, b, pointe, n, n, n, couleur)

	func maillage() -> ArrayMesh:
		var resultat := ArrayMesh.new()
		var noms := _outils.keys()
		noms.sort()
		for nom: String in noms:
			var st: SurfaceTool = _outils[nom]
			st.index()
			st.commit(resultat)
			resultat.surface_set_name(resultat.get_surface_count() - 1, nom)
		return resultat
