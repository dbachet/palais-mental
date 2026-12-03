class_name AnimauxVillage
extends Node3D
## Les animaux du village (lot 6 de la feuille de route 2, demande de l'enfant) : une douzaine
## d'animaux faits par code (Animal, ModelesAnimaux) qui se promènent chacun dans son coin du village
## (Promeneur, sur une CartePassage : jamais dans une maison, un arbre, un banc, une clôture ni dans
## l'eau ; les canards, eux, seulement sur la mare), la regardent quand elle approche et ne la gênent
## jamais (aucun corps physique : ils s'écartent).
##
## Près d'un animal, le gros bouton d'action propose « Caresser le chat » (« Nourrir les canards »
## au bord de la mare) : principal.gd demande cible_proche() puis appelle caresser(). L'animal fait un
## petit bond de joie, des cœurs s'envolent, un son doux (ronron, petit « ouaf » feutré, « coin »,
## « piou »), puis il la suit quelques secondes. Les canards : elle jette des miettes sur l'eau, les
## canards (et les canetons derrière leur mère) viennent les picorer.
##
## La nuit (lot 7) : regler_nuit(vrai) les envoie se coucher à leur coin (Promeneur.coucher()) ; couchés,
## ils dorment (geste « dort ») et de petits « z » montent au-dessus d'eux (un MultiMesh pour tous, caché
## de jour). On peut encore caresser un animal endormi (cœurs, son doux) : il ne se réveille pas. Les
## canards dorment sur l'eau : pas de miettes la nuit. Le matin, ils se réveillent et repartent.
##
## Budget (PLAN §7) : chaque animal fait 2 à 5 appels de dessin de près (1 plus loin, rien au-delà de
## Animal.DISTANCE_MAX) ; toutes les ombres douces sont un seul MultiMesh, les cœurs un seul système de
## particules, les miettes un seul MultiMesh. Les animaux loin de la caméra ne sont pas animés (seule
## leur position avance) ; la carte des passages évite toute requête physique.

## Distance (m, à plat) en dessous de laquelle on peut caresser (nourrir, pour les canards sur l'eau).
const PORTEE_CARESSER := 1.5
const PORTEE_NOURRIR := 2.4
## Combien de temps il la suit après une caresse (s).
const DUREE_SUIVRE := 6.0
const MIETTES := 7
## Le texte du gros bouton pour chaque espèce.
const TEXTES := {"chat": "Caresser le chat", "chien": "Caresser le chien", "lapin": "Caresser le lapin",
		"canard": "Nourrir les canards", "caneton": "Nourrir les canards", "poule": "Caresser la poule",
		"poussin": "Caresser le poussin", "herisson": "Caresser le hérisson", "ecureuil": "Caresser l'écureuil",
		"marmotte": "Caresser la marmotte", "chamois": "Caresser le chamois", "mesange": "Dire bonjour à la mésange"}

var village: Village
var carte: CartePassage
## La hauteur du sol (repère du nœud) en (x, z) : Callable(Vector2) -> float (le village, ou la montagne du
## lot 11), et l'eau des canards (null sans eau).
var sol_de := Callable()
var eau: ZoneEau
var animaux: Array[Animal] = []
## La joueuse (ils la regardent, s'en écartent, la suivent) et la caméra (détail selon la distance).
var joueuse: Node3D
var camera: Camera3D
## Nombre de caresses données (tests).
var caresses := 0

var _ombres: MultiMeshInstance3D
var _coeurs: CPUParticles3D
var _miettes: Array[Vector3] = []
var _maillage_miettes: MultiMeshInstance3D
var _temps := 0.0
var _animal_coeurs: Animal
## La nuit (lot 7) : vrai quand ils doivent dormir.
var nuit := false
var _zzz: MultiMeshInstance3D

static var _texture_coeur: ImageTexture
static var _texture_z: ImageTexture


## Crée les animaux de `liste` ([espèce, robe, x, z, rayon du domaine, meneur], meneur : indice dans la
## liste de celui qu'il suit, -1 : aucun) dans le village `v`.
func construire(v: Village, liste: Array) -> void:
	village = v
	eau = v.mare
	construire_lieu(CartePassage.depuis_village(v), v.hauteur_sol, liste)


## Crée les animaux de `liste` (même format) sur la carte `c`, posés sur le sol `sol` (Callable(Vector2) ->
## hauteur) : le village, ou un autre lieu (la montagne du lot 11 : marmottes, chamois, mésanges).
func construire_lieu(c: CartePassage, sol: Callable, liste: Array) -> void:
	carte = c
	sol_de = sol
	var promeneurs: Array[Promeneur] = []
	for i in liste.size():
		var e: Array = liste[i]
		var a := Animal.new()
		a.espece = str(e[0])
		a.robe = str(e[1])
		a.name = "%s_%d" % [a.espece.capitalize(), i]
		var fiche := a.fiche()
		var p := Promeneur.new(carte, 1000 + i * 37)
		p.milieu = fiche.get("milieu", "sol")
		p.vitesse_marche = fiche["vitesse"]
		p.vitesse_suivre = maxf(1.2, fiche["vitesse"] * 2.6)
		p.rayon = fiche["rayon"]
		p.gestes = PackedStringArray(fiche["gestes"])
		p.domaine_centre = Vector2(float(e[2]), float(e[3]))
		p.domaine_rayon = float(e[4])
		if p.milieu == "eau":
			p.curieux = true
			p.distance_regard = 4.5
			p.distance_curiosite = 1.0
		p.placer(p.domaine_centre + Vector2(p.hasard.randf_range(-1.0, 1.0), p.hasard.randf_range(-1.0, 1.0)))
		p.cap = p.hasard.randf() * TAU
		a.promeneur = p
		add_child(a)
		animaux.append(a)
		promeneurs.append(p)
	for i in liste.size():
		var e: Array = liste[i]
		var m := int(e[5]) if e.size() > 5 else -1
		if m >= 0 and m < promeneurs.size() and m != i:
			promeneurs[i].meneur = promeneurs[m]
			promeneurs[i].ecart_meneur = promeneurs[m].rayon + promeneurs[i].rayon + 0.1
			promeneurs[i].placer(promeneurs[m].position + Vector2(0.15, 0.3))
		promeneurs[i].voisins = promeneurs
	_construire_ombres()
	_construire_coeurs()
	_construire_miettes()
	_construire_zzz()
	for a in animaux:
		a.sol = _sol(a)
		a.suivre_promeneur(0.0)


func _notification(quoi: int) -> void:
	# Les promeneurs se connaissent les uns les autres (voisins, meneur) : on défait ces liens, sinon
	# ils se gardent en vie entre eux et ne sont jamais libérés.
	if quoi == NOTIFICATION_PREDELETE:
		for a in animaux:
			if a.promeneur:
				a.promeneur.voisins = []
				a.promeneur.meneur = null


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s pour tous les animaux (appelé par _process, ou par les tests).
func avancer(delta: float) -> void:
	_temps += delta
	var pj := Vector2.INF
	var avant := Vector2(0, 1)
	var reference := Vector3.INF
	if joueuse and is_instance_valid(joueuse) and joueuse.is_inside_tree():
		var g := joueuse.global_transform
		pj = Vector2(g.origin.x, g.origin.z)
		var z := Vector2(g.basis.z.x, g.basis.z.z)
		avant = z.normalized() if z.length() > 0.01 else avant
		reference = g.origin
	if camera and is_instance_valid(camera) and camera.is_inside_tree():
		reference = camera.global_position
	_manger_miettes()
	if _coeurs.emitting and is_instance_valid(_animal_coeurs):
		_coeurs.global_position = _animal_coeurs.point_tete() + Vector3(0, 0.05, 0)
	for i in animaux.size():
		var a := animaux[i]
		a.promeneur.avancer(delta, pj, avant)
		a.sol = _sol(a)
		var d := a.global_position.distance_to(reference) if reference != Vector3.INF else 0.0
		# Animé seulement de près (au-delà, la copie immobile, ou rien, est montrée).
		a.de_pres = d < Animal.DISTANCE_DETAIL + 1.0
		a.suivre_promeneur(delta)
		var o := a.ombre if d < Animal.DISTANCE_MAX else 0.0
		_ombres.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(o, 1.0, o) * 2.0 + Vector3(0.001, 0, 0.001)),
				Vector3(a.position.x, a.sol + 0.014, a.position.z)))
	if _zzz.visible:
		_placer_zzz(reference)


## La nuit (lot 7) : vrai, ils rentrent se coucher à leur coin et s'endorment ; faux, ils se réveillent.
func regler_nuit(oui: bool) -> void:
	nuit = oui
	_miettes.clear()
	_afficher_miettes()
	for a in animaux:
		var p := a.promeneur
		if oui:
			# Les canards dorment là où ils sont ; les autres rentrent au milieu de leur coin.
			var lieu := p.position if p.milieu == "eau" or p.meneur else p.domaine_centre
			p.coucher(lieu)
		else:
			p.reveiller()
	_zzz.visible = oui
	if oui:
		_placer_zzz(Vector3.INF)


## Nombre d'animaux endormis (tests).
func endormis() -> int:
	return animaux.filter(func(a: Animal) -> bool: return a.promeneur.dort).size()


## La hauteur où l'animal se pose : le sol (la place est un peu plus haute), ou l'eau (canards).
func _sol(a: Animal) -> float:
	if a.promeneur.milieu == "eau" and eau:
		return eau.niveau()
	return float(sol_de.call(a.promeneur.position)) if sol_de.is_valid() else 0.0


## L'animal le plus proche qu'on peut caresser depuis `p` (monde) : { indice, distance, texte }, ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	var meilleur := {}
	var q := Vector2(p.x, p.z)
	for i in animaux.size():
		var a := animaux[i]
		if a.promeneur.milieu == "eau" and nuit:
			continue  # les canards dorment sur l'eau : pas de miettes la nuit
		var portee := PORTEE_NOURRIR if a.promeneur.milieu == "eau" else PORTEE_CARESSER
		var d := q.distance_to(a.promeneur.position)
		if d < portee and (meilleur.is_empty() or d < float(meilleur["distance"])):
			meilleur = {"indice": i, "distance": d, "texte": TEXTES.get(a.espece, "Caresser")}
	return meilleur


## Les animaux qu'on peut toucher à l'écran : [{ type: « animal », indice, position (monde) }].
func cibles() -> Array:
	var r: Array = []
	for i in animaux.size():
		r.append({"type": "animal", "indice": i, "position": animaux[i].global_transform * Vector3(0, animaux[i].haut * 0.6, 0)})
	return r


## Caresse (ou nourrit) l'animal `k` : joie, cœurs, son doux ; il la suit un moment (les canards
## viennent picorer les miettes). Faux s'il est déjà en train de se réjouir.
func caresser(k: int) -> bool:
	if k < 0 or k >= animaux.size():
		return false
	var a := animaux[k]
	if a.est_joyeux() or (a.promeneur.dort and _coeurs.emitting and _animal_coeurs == a):
		return false
	if nuit:
		if a.promeneur.milieu == "eau":
			return false
		# La nuit (endormi, ou qui rentre se coucher) : une caresse tout doux, il ne se réveille pas.
		caresses += 1
		_lancer_coeurs(a)
		var s := get_node_or_null("/root/Sons")
		if s:
			s.jouer(a.fiche()["son"])
		return true
	caresses += 1
	a.rejouir()
	_lancer_coeurs(a)
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(a.fiche()["son"])
	if a.promeneur.milieu == "eau":
		_jeter_miettes(a)
	else:
		a.promeneur.suivre(DUREE_SUIVRE, Animal.DUREE_JOIE)
	return true


## La boîte de tout le lieu (la carte des passages, du fond de la mare au haut de la montagne) : celle des
## MultiMesh partagés (ombres, « z », miettes).
func _boite_lieu() -> AABB:
	var r := Rect2(carte.origine, Vector2(carte.nx, carte.nz) * carte.pas).grow(2.0)
	return AABB(Vector3(r.position.x, -8.0, r.position.y), Vector3(r.size.x, 24.0, r.size.y))


# --- Ombres, cœurs, miettes, « z » ----------------------------------------------------------------

## Deux « z » par animal, qui montent au-dessus des endormis (zzz.gdshader : ils montent seuls).
func _construire_zzz() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/nuit/zzz.gdshader")
	m.set_shader_parameter("forme", texture_z())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = animaux.size() * 2
	for i in mm.instance_count:
		mm.set_instance_custom_data(i, Color(0.5 * (i % 2) + 0.13 * (i / 2), 0, 0, 0))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	mm.custom_aabb = _boite_lieu()
	_zzz = MultiMeshInstance3D.new()
	_zzz.name = "Zzz"
	_zzz.multimesh = mm
	_zzz.material_override = m
	_zzz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_zzz.visible = false
	add_child(_zzz)


## Les « z » au-dessus de la tête des animaux endormis (et rien pour les autres ni au loin).
func _placer_zzz(reference: Vector3) -> void:
	var mm := _zzz.multimesh
	for i in animaux.size():
		var a := animaux[i]
		var loin := reference != Vector3.INF and a.global_position.distance_to(reference) > Animal.DISTANCE_DETAIL + 4.0
		var taille := 0.0 if not a.promeneur.dort or loin else 0.2
		var p := Vector3(a.promeneur.position.x, a.sol + a.haut * 0.85 + 0.12, a.promeneur.position.y)
		for k in 2:
			mm.set_instance_transform(i * 2 + k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(taille * (1.0 - 0.25 * k), 0.001)), p))


## Un « z » blanc, rond et épais, sur fond transparent (dessiné une fois).
static func texture_z() -> ImageTexture:
	if _texture_z == null:
		var n := 64
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var traits := [[Vector2(16, 16), Vector2(48, 16)], [Vector2(48, 16), Vector2(16, 48)], [Vector2(16, 48), Vector2(48, 48)]]
		for y in n:
			for x in n:
				var p := Vector2(x + 0.5, y + 0.5)
				var d := INF
				for t: Array in traits:
					d = minf(d, Geometry2D.get_closest_point_to_segment(p, t[0], t[1]).distance_to(p))
				# Le trait blanc (5 px de demi-épaisseur), un liseré lilas autour pour se lire sur le ciel clair.
				var blanc := clampf(5.5 - d, 0.0, 1.0)
				var bord := clampf(8.5 - d, 0.0, 1.0)
				var c := Color(0.62, 0.55, 0.9).lerp(Color.WHITE, blanc)
				im.set_pixel(x, y, Color(c, bord))
		im.generate_mipmaps()
		_texture_z = ImageTexture.create_from_image(im)
	return _texture_z


func _construire_ombres() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.3, 0.22, 0.3, 0.45))
	g.set_color(1, Color(0.3, 0.22, 0.3, 0.0))
	g.add_point(0.55, Color(0.3, 0.22, 0.3, 0.25))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var plan := PlaneMesh.new()
	plan.size = Vector2(1, 1)
	plan.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = plan
	mm.instance_count = animaux.size()
	mm.custom_aabb = _boite_lieu()
	_ombres = MultiMeshInstance3D.new()
	_ombres.name = "Ombres"
	_ombres.multimesh = mm
	_ombres.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ombres)


func _construire_coeurs() -> void:
	var p := CPUParticles3D.new()
	p.name = "Coeurs"
	p.emitting = false
	p.one_shot = true
	p.amount = 9
	p.lifetime = 1.5
	p.explosiveness = 0.55
	# Les cœurs suivent l'animal (l'émetteur est replacé sur sa tête à chaque image).
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.direction = Vector3(0, 1, 0)
	p.spread = 55.0
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, 0.15, 0)
	p.damping_min = 0.3
	p.damping_max = 0.6
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.2))
	courbe.add_point(Vector2(0.2, 1.0))
	courbe.add_point(Vector2(0.75, 0.9))
	courbe.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = courbe
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.38, 0.58, 1.0))
	g.set_color(1, Color(1.0, 0.5, 0.7, 0.0))
	g.add_point(0.75, Color(1.0, 0.45, 0.64, 1.0))
	p.color_ramp = g
	var quad := QuadMesh.new()
	quad.size = Vector2(0.2, 0.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = texture_coeur()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.no_depth_test = true  # toujours devant (même derrière la tête de l'animal ou d'elle)
	m.render_priority = 1
	quad.material = m
	p.mesh = quad
	add_child(p)
	_coeurs = p


func _lancer_coeurs(a: Animal) -> void:
	_animal_coeurs = a
	_coeurs.global_position = a.point_tete() + Vector3(0, 0.05, 0)
	_coeurs.restart()
	_coeurs.emitting = true


## Vrai pendant que des cœurs s'envolent (tests).
func coeurs_visibles() -> bool:
	return _coeurs.emitting


## Un cœur blanc sur fond transparent (bord net, adouci par 4 × 4 échantillons par pixel), dessiné une fois.
static func texture_coeur() -> ImageTexture:
	if _texture_coeur == null:
		var n := 64
		var unite := n * 0.38
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var coeur := func(u: float, v: float) -> bool:
			# Cœur implicite : (u² + v² - 1)³ - u² v³ ≤ 0 (u de -1,14 à 1,14 ; v de -1 à 1,24).
			return pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v <= 0.0
		for y in n:
			for x in n:
				var dedans := 0
				var coeur_clair := 0
				for sy in 4:
					for sx in 4:
						var u := (x + (sx + 0.5) / 4.0 - n * 0.5) / unite
						var v := (n * 0.5 - (y + (sy + 0.5) / 4.0)) / unite + 0.12
						if coeur.call(u, v):
							dedans += 1
							# Le milieu clair, un liseré un peu plus soutenu autour (le cœur se lit sur tous les fonds).
							if coeur.call(u / 0.8, (v - 0.1) / 0.8 + 0.1):
								coeur_clair += 1
				var c := lerpf(0.72, 1.0, coeur_clair / maxf(dedans, 1.0))
				im.set_pixel(x, y, Color(c, c, c, dedans / 16.0))
		im.generate_mipmaps()
		_texture_coeur = ImageTexture.create_from_image(im)
	return _texture_coeur


func _construire_miettes() -> void:
	var s := SphereMesh.new()
	s.radius = 0.028
	s.height = 0.03
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.84, 0.62)
	m.roughness = 0.9
	s.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = MIETTES
	mm.visible_instance_count = 0
	mm.custom_aabb = _boite_lieu()
	_maillage_miettes = MultiMeshInstance3D.new()
	_maillage_miettes.name = "Miettes"
	_maillage_miettes.multimesh = mm
	_maillage_miettes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_maillage_miettes.visible = false
	add_child(_maillage_miettes)


## Des miettes sur l'eau, entre elle et le canard `a` ; tous les canards de la mare viennent picorer.
func _jeter_miettes(a: Animal) -> void:
	var centre := a.promeneur.position
	if joueuse and is_instance_valid(joueuse):
		var pj := Vector2(joueuse.global_position.x, joueuse.global_position.z)
		centre = centre.lerp(pj, 0.25)
	_miettes.clear()
	var hasard := a.promeneur.hasard
	for i in MIETTES:
		var p := centre + Vector2(hasard.randf_range(-0.35, 0.35), hasard.randf_range(-0.35, 0.35))
		p = carte.plus_proche_libre(p, "eau", 1.5)
		if p != Vector2.INF:
			_miettes.append(Vector3(p.x, a.sol + 0.008, p.y))
	_afficher_miettes()
	for b in animaux:
		if b.promeneur.milieu == "eau":
			_vers_miette(b)


func _vers_miette(b: Animal) -> void:
	var proche := Vector2.INF
	for m in _miettes:
		var q := Vector2(m.x, m.z)
		if proche == Vector2.INF or b.promeneur.position.distance_to(q) < b.promeneur.position.distance_to(proche):
			proche = q
	if proche != Vector2.INF:
		b.promeneur.aller_vers(proche, "picore")


## Un canard arrivé sur une miette la mange ; puis il va vers la suivante.
func _manger_miettes() -> void:
	if _miettes.is_empty():
		return
	var change := false
	for b in animaux:
		if b.promeneur.milieu != "eau":
			continue
		for k in range(_miettes.size() - 1, -1, -1):
			var m := _miettes[k]
			if b.promeneur.position.distance_to(Vector2(m.x, m.z)) < b.promeneur.rayon * 0.9 + 0.05:
				_miettes.remove_at(k)
				change = true
				b.promeneur.aller_vers(b.promeneur.position, "picore")
		if b.promeneur.etat == "pause" and not _miettes.is_empty() and b.promeneur.temps_etat > 0.6:
			_vers_miette(b)
	if change:
		_afficher_miettes()


func _afficher_miettes() -> void:
	var mm := _maillage_miettes.multimesh
	for i in _miettes.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7), _miettes[i]))
	mm.visible_instance_count = _miettes.size()
	_maillage_miettes.visible = not _miettes.is_empty()


## Les miettes encore sur l'eau (tests).
func miettes() -> int:
	return _miettes.size()
