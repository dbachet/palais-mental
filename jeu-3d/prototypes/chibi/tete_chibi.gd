extends RefCounted
## Prototype « vraie chibi » : tête sphérique construite par code, visage kawaii projeté dessus,
## cheveux du pack regonflés autour, couettes. Tout est exprimé dans le repère du modèle adulte au
## repos (comme tete.res), skinné sur l'os Head (cou : neck_01) avec le Skin commun.

## Centre et rayons de la sphère (m, modèle adulte ; l'os Head est ensuite agrandi).
const C := Vector3(0.0, 1.595, -0.004)
## La tête est descendue de tant par rapport au crâne d'origine (cou caché : elle se pose sur le
## col) ; les cheveux du pack suivent ce décalage.
const DECALAGE := Vector3(0.0, -0.06, 0.0)
## Le visage regarde un peu vers le haut (radians, autour de x) : sans cela, sur la pose Idle,
## la grosse tête semblait regarder ses pieds.
const BASCULE := -0.17
const R := Vector3(0.097, 0.100, 0.097)
## Menton : exposant du « carré arrondi » du bas avant (2 : rond ; plus grand : anguleux),
## pincement du bas du visage en largeur, aplatissement du dessous.
const MENTON_EXPOSANT := 5.0
const MENTON_PINCE := 0.3
const DESSOUS := 0.9
## Joues : renflement sur les côtés avant, sous les yeux.
const JOUES := 0.05
## Visage : point du dessin (repère FENETRE de VisageKawaii) mis au point de la sphère (x, y),
## et agrandissement du dessin.
const DESSIN_CENTRE := Vector2(0.0, 1.625)
const SPHERE_CENTRE := Vector2(0.0, 1.568)
const DESSIN_ECHELLE := 1.2
const LAT := 48
const LON := 64


static func _sat(x: float) -> float:
	return clampf(x, 0.0, 1.0)


static func _lisse(a: float, b: float, x: float) -> float:
	var t := _sat((x - a) / (b - a))
	return t * t * (3.0 - 2.0 * t)


## Point de la surface de la tête pour la direction unitaire d (avant : +z).
static func forme(d: Vector3) -> Vector3:
	var p := d
	var avant := _lisse(-0.2, 0.5, d.z)
	var bas := _lisse(0.05, -0.8, d.y)
	if d.y < 0.0:
		# Bas avant en « carré arrondi » dans le plan (y, z) : un menton marqué, presque à angle droit.
		var n := lerpf(2.0, MENTON_EXPOSANT, avant)
		var a := Vector2(p.y, p.z)
		var l := a.length()
		if l > 1e-5:
			var u := a / l
			var g := 1.0 / pow(pow(absf(u.x), n) + pow(absf(u.y), n), 1.0 / n)
			p.y *= g
			p.z *= g
		p.y *= lerpf(1.0, DESSOUS, bas * (1.0 - avant))
		# Mâchoire en V vue de face : le bas avant se resserre vers le menton.
		p.x *= 1.0 - MENTON_PINCE * _lisse(-0.3, -0.95, d.y) * avant
	# Joues rondes : renflement doux sur les côtés avant, entre les yeux et la mâchoire.
	var joue := exp(-pow((d.y + 0.35) / 0.25, 2.0)) * _lisse(0.2, 0.7, absf(d.x)) * _lisse(0.0, 0.6, d.z)
	p += Vector3(signf(d.x) * 0.6, -0.1, 0.4).normalized() * JOUES * joue
	return C + p * R


## Rayon de la tête (surface) dans la direction d (approché par l'ellipsoïde, pour les cheveux).
static func rayon_vers(d: Vector3) -> float:
	return (forme(d.rotated(Vector3.RIGHT, -BASCULE)) - C).length()


static func _bind(skin: Skin, nom: String) -> int:
	for b in skin.get_bind_count():
		if skin.get_bind_name(b) == nom:
			return b
	return -1


## La tête : sphère déformée + petit cou caché (skinné sur neck_01) ; UV2 : visage projeté de face.
static func construire(skin: Skin, uv_peau: Vector2) -> ArrayMesh:
	var b_tete := _bind(skin, "Head")
	var b_cou := _bind(skin, "spine_03")
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sommets := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var os := PackedInt32Array()
	# Grille latitude (0 : haut) / longitude, la couture à l'arrière ; pôles inclus.
	for i in LAT + 1:
		var theta := PI * float(i) / LAT
		for j in LON:
			var phi := TAU * float(j) / LON
			var d := Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi))
			var p := forme(d)
			sommets.append(C + (p - C).rotated(Vector3.RIGHT, BASCULE))
			os.append(b_tete)
			var f := Vector2.ZERO
			if d.z > -0.15:
				var q := DESSIN_CENTRE + (Vector2(p.x, p.y) - SPHERE_CENTRE) / DESSIN_ECHELLE
				f = VisageKawaii.uv_visage(Vector3(q.x, q.y, 0.0))
			else:
				f = Vector2(-5.0, -5.0)
			uv2.append(f)
	# Cou : petit cylindre caché sous la tête et dans le col (pas de trou entre tête et col).
	var debut_cou := sommets.size()
	var anneaux := 4
	for k in anneaux:
		var y := lerpf(1.40, 1.56, float(k) / (anneaux - 1))
		for j in LON:
			var phi := TAU * float(j) / LON
			sommets.append(Vector3(sin(phi) * 0.05, y, cos(phi) * 0.05 - 0.025))
			os.append(b_cou)
			uv2.append(Vector2(-5.0, -5.0))
	for v in sommets.size():
		st.set_uv(uv_peau)
		st.set_uv2(uv2[v])
		st.set_bones(PackedInt32Array([os[v], 0, 0, 0]))
		st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
		st.add_vertex(sommets[v])
	for i in LAT:
		for j in LON:
			var a := i * LON + j
			var b := i * LON + (j + 1) % LON
			var c := (i + 1) * LON + j
			var e := (i + 1) * LON + (j + 1) % LON
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(e); st.add_index(c)
	for k in anneaux - 1:
		for j in LON:
			var a := debut_cou + k * LON + j
			var b := debut_cou + k * LON + (j + 1) % LON
			var c := debut_cou + (k + 1) * LON + j
			var e := debut_cou + (k + 1) * LON + (j + 1) % LON
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(b); st.add_index(c); st.add_index(e)
	st.generate_normals()
	var m := st.commit()
	return m


## Cheveux du pack regonflés : chaque sommet s'éloigne du centre de la tête (× gonfle), et ceux qui
## passeraient sous la nouvelle tête sont repoussés juste au-dessus (en gardant leur ordre).
static func regonfler(maillage: ArrayMesh, gonfle: float, marge := 0.007) -> ArrayMesh:
	var sortie := ArrayMesh.new()
	for s in maillage.get_surface_count():
		var tableaux := maillage.surface_get_arrays(s)
		var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
		for v in sommets.size():
			var r := (sommets[v] + DECALAGE - C).rotated(Vector3.RIGHT, BASCULE)
			var l := r.length()
			if l < 1e-5:
				continue
			var d := r / l
			# La frange (devant, au-dessus des yeux) reste près du front ; le reste gonfle.
			var l2 := l * lerpf(gonfle, 1.0, _lisse(0.3, 0.8, d.z) * _lisse(-0.3, 0.2, d.y))
			var mini := rayon_vers(d) + marge
			if l2 < mini:
				l2 = mini + (l2 - mini) * 0.12
			sommets[v] = C + d * l2
		tableaux[Mesh.ARRAY_VERTEX] = sommets
		var drapeaux := maillage.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		sortie.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {}, drapeaux)
		sortie.surface_set_material(s, maillage.surface_get_material(s))
	return sortie


## Deux couettes : tubes effilés et un peu courbés, partant des côtés hauts de la tête, avec un
## petit élastique ; skinnés sur Head (elles suivent la tête, sans physique).
static func couettes(skin: Skin) -> ArrayMesh:
	var b_tete := _bind(skin, "Head")
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tours := 14
	var pas := 22
	var premier := 0
	for cote in [-1.0, 1.0]:
		var depart := C + Vector3(cote * 0.085, 0.045, -0.035)
		var points: Array[Vector3] = []
		var rayons: Array[float] = []
		for k in pas + 1:
			var t := float(k) / pas
			# Courbe : sort sur le côté, puis tombe en s'écartant un peu, pointe vers l'arrière.
			var p := depart + Vector3(cote * (0.035 * sin(t * PI * 0.9) + 0.03 * t), -0.30 * t * t - 0.04 * t, -0.03 * t)
			points.append(p)
			var r := 0.028 * (0.55 + 0.9 * sin(clampf(t * 1.25, 0.0, 1.0) * PI * 0.62)) * (1.0 - 0.85 * pow(t, 2.2))
			rayons.append(maxf(r, 0.002))
		for k in pas + 1:
			var tangente := (points[mini(k + 1, pas)] - points[maxi(k - 1, 0)]).normalized()
			var cote_v := tangente.cross(Vector3.FORWARD).normalized()
			if cote_v.length() < 0.1:
				cote_v = Vector3.RIGHT
			var haut_v := cote_v.cross(tangente).normalized()
			for j in tours:
				var a := TAU * float(j) / tours
				var n := (cote_v * cos(a) + haut_v * sin(a)).normalized()
				# Mèches : quelques creux le long de la couette.
				var rr: float = rayons[k] * (1.0 + 0.08 * sin(a * 5.0))
				st.set_uv(Vector2(float(j) / tours, float(k) / pas))
				st.set_bones(PackedInt32Array([b_tete, 0, 0, 0]))
				st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
				st.add_vertex(points[k] + n * rr)
		for k in pas:
			for j in tours:
				var a := premier + k * tours + j
				var b := premier + k * tours + (j + 1) % tours
				var c := premier + (k + 1) * tours + j
				var e := premier + (k + 1) * tours + (j + 1) % tours
				st.add_index(a); st.add_index(b); st.add_index(c)
				st.add_index(b); st.add_index(e); st.add_index(c)
		premier += (pas + 1) * tours
	st.generate_normals()
	return st.commit()

