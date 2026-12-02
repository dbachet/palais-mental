class_name TeteChibi
extends RefCounted
## La tête de la « vraie chibi » (feuille de route 2, lot 2 ; prototype validé par Damien dans
## prototypes/chibi/, « tête remontée ») : une grosse tête ronde construite par code, avec un menton
## marqué (presque à angle droit de profil) et le visage kawaii dessiné dessus (VisageKawaii), les
## cheveux du pack regonflés autour, et les couettes.
##
## Tout est exprimé dans le repère du modèle adulte au repos (comme le corps du pack), skinné sur
## l'os Head (le petit cou caché : spine_03) avec le Skin commun ; l'os Head est ensuite agrandi par
## ModificateurChibi. Les ressources sont préparées une fois (outils/preparer_personnage.gd) :
## genere/tete.res, genere/tete_coeur.res et genere/cheveux/<coiffure>.res.
##
## Pourquoi une tête construite : la tête du pack, même lissée (VisageKawaii.preparer), gardait un
## profil de « tête de lézard » (devant du visage aplati, pas de menton) et une nuque d'adulte.

## Centre et rayons de la sphère (m, modèle adulte ; l'os Head est ensuite agrandi).
const C := Vector3(0.0, 1.595, -0.004)
const R := Vector3(0.097, 0.100, 0.097)
## Les cheveux du pack sont descendus de tant (la tête se pose sur le col, sans long cou).
const DECALAGE := Vector3(0.0, -0.06, 0.0)
## Le visage regarde un peu vers le haut (radians, autour de x) : sans cela, sur la pose Idle,
## la grosse tête semblait regarder ses pieds.
const BASCULE := -0.17
## Formes du bas du visage (atelier, onglet Visage) :
## « exposant » : du « carré arrondi » du bas avant (2 : rond ; plus grand : menton anguleux) ;
## « pince » : resserrement du bas du visage en largeur vers le menton (mâchoire en V) ;
## « dessous » : aplatissement du dessous de la tête ; « joues » : renflement des joues ;
## « pommettes » : élargissement du haut des joues (forme « cœur »).
const FORMES := {
	"ronde": {"exposant": 5.0, "pince": 0.3, "dessous": 0.9, "joues": 0.05, "pommettes": 0.0},
	"coeur": {"exposant": 3.2, "pince": 0.5, "dessous": 0.86, "joues": 0.03, "pommettes": 0.06},
}
## Visage : point du dessin (repère FENETRE de VisageKawaii) mis au point de la sphère (x, y),
## et agrandissement du dessin.
const DESSIN_CENTRE := Vector2(0.0, 1.625)
const SPHERE_CENTRE := Vector2(0.0, 1.568)
const DESSIN_ECHELLE := 1.2
## Seuls les sommets tournés vers l'avant (normale, z au-dessus de tant, comme
## VisageKawaii.preparer) portent le visage : l'arrière, les côtés et le dessus sont rejetés loin hors
## de la texture (jamais de visage de dos, retour iPad « le visage visible par l'arrière »).
const Z_VISAGE := 0.15
const LAT := 40
const LON := 56
## Cheveux regonflés (× autour du centre de la tête) ; marge gardée au-dessus de la peau (m).
const GONFLE := 1.12
const MARGE_CHEVEUX := 0.007
## Les couettes : coordonnée de texture unique (une zone blanche unie de T_Hair_2, 16 × 16 pixels), et leur
## teinte (couleur de sommet, multipliée par la teinte des cheveux).
const UV_COUETTES := Vector2(0.328, 0.18)
const TEINTE_COUETTES := 0.85


static func _sat(x: float) -> float:
	return clampf(x, 0.0, 1.0)


static func _lisse(a: float, b: float, x: float) -> float:
	var t := _sat((x - a) / (b - a))
	return t * t * (3.0 - 2.0 * t)


## Point de la surface de la tête (avant la bascule) pour la direction unitaire d (avant : +z).
static func forme(d: Vector3, nom := "ronde") -> Vector3:
	var f: Dictionary = FORMES.get(nom, FORMES["ronde"])
	var p := d
	var avant := _lisse(-0.2, 0.5, d.z)
	var bas := _lisse(0.05, -0.8, d.y)
	if d.y < 0.0:
		# Bas avant en « carré arrondi » dans le plan (y, z) : un menton marqué, presque à angle droit.
		var n := lerpf(2.0, f["exposant"], avant)
		var a := Vector2(p.y, p.z)
		var l := a.length()
		if l > 1e-5:
			var u := a / l
			var g := 1.0 / pow(pow(absf(u.x), n) + pow(absf(u.y), n), 1.0 / n)
			p.y *= g
			p.z *= g
		p.y *= lerpf(1.0, f["dessous"], bas * (1.0 - avant))
		# Mâchoire en V vue de face : le bas avant se resserre vers le menton.
		p.x *= 1.0 - f["pince"] * _lisse(-0.3, -0.95, d.y) * avant
	# Pommettes (cœur) : le haut des joues s'élargit un peu.
	p.x *= 1.0 + f["pommettes"] * exp(-pow((d.y + 0.1) / 0.2, 2.0)) * avant
	# Joues rondes : renflement doux sur les côtés avant, entre les yeux et la mâchoire.
	var joue := exp(-pow((d.y + 0.35) / 0.25, 2.0)) * _lisse(0.2, 0.7, absf(d.x)) * _lisse(0.0, 0.6, d.z)
	p += Vector3(signf(d.x) * 0.6, -0.1, 0.4).normalized() * f["joues"] * joue
	return C + p * R


## Point de la surface (après la bascule) pour la direction d.
static func surface(d: Vector3, nom := "ronde") -> Vector3:
	return C + (forme(d, nom) - C).rotated(Vector3.RIGHT, BASCULE)


## Rayon de la tête dans la direction d (repère du modèle, bascule comprise ; pour les cheveux).
static func rayon_vers(d: Vector3, nom := "ronde") -> float:
	return (forme(d.rotated(Vector3.RIGHT, -BASCULE), nom) - C).length()


## Coordonnées dans la texture du visage du point de la sphère (x, y) avant la bascule.
static func _uv_dessin(p: Vector3) -> Vector2:
	var q := DESSIN_CENTRE + (Vector2(p.x, p.y) - SPHERE_CENTRE) / DESSIN_ECHELLE
	return VisageKawaii.uv_visage(Vector3(q.x, q.y, 0.0))


## Le point de la tête (repère du modèle adulte au repos, bascule comprise) où est dessiné le point
## `q` de la fenêtre du visage (VisageKawaii.FENETRE : x, y) : la bouche, les yeux…
static func point_visage(q: Vector2, nom := "ronde") -> Vector3:
	var cible := SPHERE_CENTRE + (q - DESSIN_CENTRE) * DESSIN_ECHELLE
	var d := Vector3((cible.x - C.x) / R.x, (cible.y - C.y) / R.y, 0.0)
	d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	d = d.normalized()
	for i in 40:
		var p := forme(d, nom)
		d += Vector3((cible.x - p.x) / R.x, (cible.y - p.y) / R.y, 0.0) * 0.8
		d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.02))
		d = d.normalized()
	return surface(d, nom)


static func _bind(skin: Skin, nom: String) -> int:
	for b in skin.get_bind_count():
		if skin.get_bind_name(b) == nom:
			return b
	return -1


## La tête : sphère déformée (forme `nom`) + petit cou caché (skinné sur spine_03) ; UV : la peau
## unie (`uv_peau`) ; UV2 : le visage projeté de face, rejeté loin hors de la texture ailleurs.
static func construire(skin: Skin, uv_peau: Vector2, nom := "ronde") -> ArrayMesh:
	var b_tete := _bind(skin, "Head")
	var b_cou := _bind(skin, "spine_03")
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sommets := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var os := PackedInt32Array()
	# Grille latitude (0 : haut) / longitude, refermée à l'arrière ; un seul sommet à chaque pôle
	# (une tête fermée, sans fente).
	for i in LAT + 1:
		var theta := PI * float(i) / LAT
		for j in (1 if i == 0 or i == LAT else LON):
			var phi := TAU * float(j) / LON
			var d := Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi))
			var p := forme(d, nom)
			sommets.append(C + (p - C).rotated(Vector3.RIGHT, BASCULE))
			os.append(b_tete)
			uv2.append(_uv_dessin(p))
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
	var indice := func(i: int, j: int) -> int:
		if i == 0:
			return 0
		if i == LAT:
			return 1 + (LAT - 1) * LON
		return 1 + (i - 1) * LON + j % LON
	for i in LAT:
		for j in LON:
			var a: int = indice.call(i, j)
			var b: int = indice.call(i, j + 1)
			var c: int = indice.call(i + 1, j)
			var e: int = indice.call(i + 1, j + 1)
			if i > 0:
				st.add_index(a); st.add_index(b); st.add_index(c)
			if i < LAT - 1:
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
	var tableaux := st.commit_to_arrays()
	var normales: PackedVector3Array = tableaux[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = tableaux[Mesh.ARRAY_TEX_UV2]
	for v in debut_cou:
		if normales[v].z < Z_VISAGE:
			# Rejeté loin, vers l'extérieur : une interpolation vers un sommet de face ne traverse
			# jamais le milieu de la texture (seul dessiné).
			var e := uvs[v] - Vector2(0.5, 0.5)
			uvs[v] = Vector2(0.5, 0.5) + e.normalized() * (e.length() + 4.0) if e.length() > 0.001 else Vector2(-4.0, -4.0)
	tableaux[Mesh.ARRAY_TEX_UV2] = uvs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	m.surface_set_name(0, "tete")
	return m


## Un point des cheveux (ou d'un accessoire posé dessus) du pack, repère du modèle adulte, mis autour
## de la grosse tête : descendu de DECALAGE, éloigné du centre (× GONFLE, sauf la frange, qui reste
## près du front), et repoussé juste au-dessus de la tête s'il passait dessous.
static func vers_tete(p: Vector3, gonfle := GONFLE, marge := MARGE_CHEVEUX) -> Vector3:
	var r := p + DECALAGE - C
	var l := r.length()
	if l < 1e-5:
		return p
	var d := r / l
	var dd := d.rotated(Vector3.RIGHT, BASCULE)
	# La frange (devant, au-dessus des yeux) reste près du front ; le reste gonfle.
	var l2 := l * lerpf(gonfle, 1.0, _lisse(0.3, 0.8, dd.z) * _lisse(-0.3, 0.2, dd.y))
	var mini := rayon_vers(d) + marge
	if l2 < mini:
		l2 = mini + (l2 - mini) * 0.12
	return C + d * l2


## Cheveux du pack regonflés autour de la grosse tête (vers_tete() pour chaque sommet) ; `couettes` :
## les deux couettes ajoutées dans la même surface (un seul appel de dessin). Elles sont skinnées sur
## une liaison de plus, la n° skin.get_bind_count() (BIND_COUETTES : l'os Head encore, ajoutée au
## Skin des cheveux par PersonnageQuaternius) : sa pose de liaison les ramène devant les épaules
## quand elle s'assied entre des accoudoirs serrés (pose_couettes()), sans os de plus.
## Le maillage n'a pas de matériau (PersonnageQuaternius le donne).
static func cheveux(maillage: Mesh, skin: Skin, couettes := false) -> ArrayMesh:
	var tableaux := maillage.surface_get_arrays(0)
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	for v in sommets.size():
		sommets[v] = vers_tete(sommets[v])
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	var drapeaux: int = maillage.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	if couettes:
		var c := _couettes(skin.get_bind_count())
		var nb := sommets.size()
		var couleurs := PackedColorArray()
		couleurs.resize(nb)
		couleurs.fill(Color.WHITE)
		var largeur := (tableaux[Mesh.ARRAY_BONES] as PackedInt32Array).size() / nb
		for type in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			var t: Variant = tableaux[type]
			var ajout: Variant = c[type]
			if type in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS] and largeur != 4:
				var large: Variant = PackedInt32Array() if type == Mesh.ARRAY_BONES else PackedFloat32Array()
				for v in (c[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
					for k in largeur:
						large.append(ajout[v * 4 + k] if k < 4 else 0)
				ajout = large
			t.append_array(ajout)
			tableaux[type] = t
		couleurs.append_array(c[Mesh.ARRAY_COLOR])
		tableaux[Mesh.ARRAY_COLOR] = couleurs
		tableaux[Mesh.ARRAY_TANGENT] = null
		var index: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
		for i in c[Mesh.ARRAY_INDEX]:
			index.append(i + nb)
		tableaux[Mesh.ARRAY_INDEX] = index
	var sortie := ArrayMesh.new()
	sortie.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {}, drapeaux)
	sortie.surface_set_name(0, "cheveux")
	return sortie


## La liaison des couettes dans le Skin des cheveux du pack (65 liaisons, une par os).
const BIND_COUETTES := 65
## Couettes ramenées devant (pose_couettes(1)) : tournées vers l'avant autour de leur attache
## (radians) et resserrées en largeur.
const COUETTES_DEVANT := {"angle": 0.5, "largeur": 0.55}
## Où les couettes partent de la tête (x : de chaque côté).
const ATTACHE_COUETTES := Vector3(0.085, 0.045, -0.035)


## Transformation des couettes (repère du modèle adulte au repos) : `devant` de 0 (elles pendent) à 1
## (ramenées devant les épaules, resserrées). À composer avec la pose de liaison de l'os Head.
static func pose_couettes(devant: float) -> Transform3D:
	if devant <= 0.0:
		return Transform3D.IDENTITY
	var a := C + Vector3(0.0, ATTACHE_COUETTES.y, ATTACHE_COUETTES.z)
	var base := Basis(Vector3.RIGHT, -COUETTES_DEVANT["angle"] * devant) \
			* Basis.from_scale(Vector3(lerpf(1.0, COUETTES_DEVANT["largeur"], devant), 1.0, 1.0))
	return Transform3D(Basis.IDENTITY, a) * Transform3D(base, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -a)


## Deux couettes : tubes effilés et un peu courbés, partant des côtés hauts de la tête (sans la
## texture du pack : ses mèches, mal plaquées sur un tube, faisaient des plumes ; une seule
## coordonnée UV_COUETTES et une couleur de sommet un peu plus sombre). Tableaux d'une surface.
static func _couettes(b_tete: int) -> Array:
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tours := 14
	var pas := 22
	var premier := 0
	var teinte := Color(TEINTE_COUETTES, TEINTE_COUETTES, TEINTE_COUETTES)
	for cote in [-1.0, 1.0]:
		var depart := C + Vector3(cote * ATTACHE_COUETTES.x, ATTACHE_COUETTES.y, ATTACHE_COUETTES.z)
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
				st.set_color(teinte)
				st.set_uv(UV_COUETTES)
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
	return st.commit_to_arrays()
