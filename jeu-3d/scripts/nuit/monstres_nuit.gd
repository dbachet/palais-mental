class_name MonstresNuit
extends Node3D
## Les petits monstres gentils qui sortent la nuit (lot 7 de la feuille de route 2, demande de l'enfant :
## « nuit avec monstres » ; elle a 11 ans, rien ne doit faire peur). Ils n'existent que la nuit : au
## crépuscule ils apparaissent l'un après l'autre dans une pluie d'étincelles, au matin ils font un
## dernier coucou et rapetissent jusqu'à disparaître. Le jour, rien n'est dessiné ni calculé.
##
## Chacun se promène dans son coin (Promeneur sur la CartePassage des animaux : jamais dans une maison,
## un arbre, un banc, une clôture ni dans l'eau), et quand elle approche il la regarde, lui fait coucou
## et rit tout doucement (un petit rire synthétisé, jamais plus d'un toutes les quelques secondes).
## Aucun ne la poursuit : ils s'écartent d'elle comme les animaux ; aucun échec, aucune surprise.
##
## Près d'un monstre, le gros bouton propose :
## - « Dire bonjour » : il danse (trois bonds, une pirouette), des étincelles, un « coucou » doux,
##   puis il la suit un petit moment ;
## - ensuite « Jouer à cache-cache » : il rit et court se cacher derrière un buisson, un arbre ou un
##   rocher (Village.abris), une vraie cachette (Cachettes : on ne l'y voit ni d'où elle est ni de la caméra),
##   par les passages ; de là, il sort la tête de temps en temps ; près de lui, « Trouvé ! » le
##   fait sortir en dansant. S'il n'est pas trouvé après DUREE_CACHE_MAX s, il revient tout seul.
##
## Budget (PLAN §7) : 3 appels de dessin par monstre de près (rien au-delà de Monstre.DISTANCE_MAX), une
## flaque de lumière pastel sous chacun (un seul MultiMesh), un seul système d'étincelles ; aucune lumière
## du moteur, aucune requête physique.

const PORTEE := 1.6
## Caché : on le trouve à moins de cette distance.
const PORTEE_TROUVER := 2.2
const DUREE_CACHE_MAX := 60.0
const DUREE_SUIVRE := 5.0
## Un petit rire au plus toutes les … s.
const ECART_RIRES := 5.0
const TEXTES := {"bonjour": "Dire bonjour", "jouer": "Jouer à cache-cache", "trouve": "Trouvé !"}

var village: Village
var carte: CartePassage
var monstres: Array[Monstre] = []
var joueuse: Node3D
var camera: Camera3D
## Vrai la nuit (ils sont là, ou ils arrivent).
var presents := false
## Nombre de bonjours, de parties commencées et de monstres trouvés (tests).
var bonjours := 0
var parties := 0
var trouves := 0
var rires := 0

var _lueurs: MultiMeshInstance3D
var _etincelles: CPUParticles3D
var _attente_rire := 0.0
var _hasard := RandomNumberGenerator.new()
var _etats_avant: Array[String] = []
var _cachettes: Cachettes


## Crée les monstres de `liste` ([espèce, couleur, x, z, rayon du domaine]) dans le village `v`.
func construire(v: Village, c: CartePassage, liste: Array) -> void:
	village = v
	carte = c
	_hasard.seed = 4242
	var promeneurs: Array[Promeneur] = []
	for i in liste.size():
		var e: Array = liste[i]
		var m := Monstre.new()
		m.espece = str(e[0])
		m.couleur = str(e[1])
		m.name = "%s_%d" % [m.espece.capitalize(), i]
		var p := Promeneur.new(carte, 7000 + i * 53)
		p.vitesse_marche = 0.5
		p.vitesse_suivre = 2.6
		p.rayon = 0.32
		p.distance_regard = 3.2
		p.espace_joueuse = 0.75
		p.distance_suivre = 0.95
		p.gestes = PackedStringArray(["sautille", "tourne", "regarde_ciel", "balance", "", "sautille"])
		p.domaine_centre = Vector2(float(e[2]), float(e[3]))
		p.domaine_rayon = float(e[4])
		p.placer(p.domaine_centre)
		p.cap = p.hasard.randf() * TAU
		m.promeneur = p
		add_child(m)
		monstres.append(m)
		promeneurs.append(p)
		_etats_avant.append("")
	for p in promeneurs:
		p.voisins = promeneurs
	_construire_lueurs()
	_construire_etincelles()
	visible = false
	set_process(false)


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_PREDELETE:
		for m in monstres:
			if m.promeneur:
				m.promeneur.voisins = []


## La nuit arrive (vrai) : ils apparaissent l'un après l'autre ; le matin (faux) : ils s'en vont.
## `immediat` : tout de suite (au lancement, captures).
func regler_nuit(oui: bool, immediat := false) -> void:
	presents = oui
	if oui:
		visible = true
		set_process(true)
	for i in monstres.size():
		var m := monstres[i]
		if oui:
			m.salue = false
			m.cache = false
			m.promeneur.placer(m.promeneur.domaine_centre + Vector2(_hasard.randf_range(-1.5, 1.5), _hasard.randf_range(-1.5, 1.5)))
			m.promeneur.etat = "pause"
			m.promeneur.geste = ""
			m.promeneur.temps_etat = 0.0
			m.promeneur.vitesse = 0.0
			if immediat:
				m.apparition = 1.0
				m.apparaitre(0.0)
			else:
				m.apparition = 0.0
				m.apparaitre(0.6 + i * 0.35)
		else:
			if immediat:
				m.apparition = 0.0
				m.disparaitre(0.0)
			else:
				m.disparaitre(i * 0.15)
	if not oui and immediat:
		visible = false
		set_process(false)
	_suivre_promeneurs(0.0)


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s pour tous les monstres (appelé par _process, ou par les tests).
func avancer(delta: float) -> void:
	_attente_rire = maxf(0.0, _attente_rire - delta)
	var pj := Vector2.INF
	var avant := Vector2(0, 1)
	if joueuse and is_instance_valid(joueuse) and joueuse.is_inside_tree():
		var g := joueuse.global_transform
		pj = Vector2(g.origin.x, g.origin.z)
		var z := Vector2(g.basis.z.x, g.basis.z.z)
		avant = z.normalized() if z.length() > 0.01 else avant
	for i in monstres.size():
		var m := monstres[i]
		var p := m.promeneur
		var avant_apparition := m.apparition
		# Caché et arrivé : il ne bouge plus (il sort seulement la tête) ; trop longtemps : il revient.
		# Retours iPad : il va à sa cachette par les passages, d'un point du chemin à l'autre.
		if m.cache and p.etat != "va" and m.has_meta("chemin"):
			var reste: PackedVector2Array = m.get_meta("chemin")
			if reste.is_empty():
				m.remove_meta("chemin")
			else:
				p.aller_vers(reste[0], "")
				p.duree_etat = p.position.distance_to(reste[0]) / (p.vitesse_suivre * 0.8) + 4.0
				reste.remove_at(0)
				m.set_meta("chemin", reste)
		if m.dans_sa_cachette() and not m.has_meta("chemin"):
			# Arrivé : pile à sa cachette (le Promeneur s'arrête à quelques centimètres, ou un peu avant s'il
			# a été poussé) ; sinon il fait encore quelques pas.
			var ici: Vector2 = m.get_meta("cachette", Vector2.INF)
			var ecart := p.position.distance_to(ici) if ici != Vector2.INF else 0.0
			var pas := p.position.move_toward(ici, delta * 0.5)
			if ecart > 0.005 and ecart < 0.3 and carte.libre(pas):
				p.position = pas
			elif ecart >= 0.3 and ecart < 3.0 and int(m.get_meta("essais", 0)) < 3:
				m.set_meta("essais", int(m.get_meta("essais", 0)) + 1)
				var reste := carte.chemin(p.position, ici)
				if not reste.is_empty():
					p.aller_vers(reste[0], "")
					p.duree_etat = p.position.distance_to(reste[0]) / (p.vitesse_suivre * 0.8) + 2.0
					reste.remove_at(0)
					if not reste.is_empty():
						m.set_meta("chemin", reste)
		if m.dans_sa_cachette():
			if m.temps_cache > DUREE_CACHE_MAX:
				m.cache = false
				p.suivre(DUREE_SUIVRE, 0.0)
			elif pj != Vector2.INF and p.position.distance_to(pj) < 7.0 and _hasard.randf() < delta * 0.25:
				rire(m)  # « hi hi », tout bas : il est par là
		elif m.est_la() or m.apparition > 0.0:
			p.avancer(delta, pj, avant)
		m.sol = village.hauteur_sol(p.position)
		m.avancer(delta)
		# Elle arrive près de lui : il la regarde et fait coucou (et rit, de temps en temps).
		if p.etat == "regarde" and _etats_avant[i] != "regarde" and m.est_la():
			rire(m)
		_etats_avant[i] = p.etat
		if avant_apparition <= 0.0 and m.apparition > 0.0:
			_lancer_etincelles(m, 10)
	_suivre_promeneurs(delta)
	if not presents and monstres.all(func(m: Monstre) -> bool: return m.apparition <= 0.0):
		visible = false
		set_process(false)


## Un petit rire doux (au plus un toutes les ECART_RIRES s, pour tous les monstres).
func rire(_m: Monstre) -> void:
	if _attente_rire > 0.0:
		return
	_attente_rire = ECART_RIRES
	rires += 1
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer("rire")


## Les flaques de lumière pastel sous les monstres.
func _suivre_promeneurs(_delta: float) -> void:
	if _lueurs == null:
		return
	var mm := _lueurs.multimesh
	for i in monstres.size():
		var m := monstres[i]
		var s := m.apparition * 1.5
		var p := m.promeneur.position
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * maxf(s, 0.001)),
				Vector3(p.x, m.sol + 0.03, p.y)))


## Le monstre qu'on peut approcher depuis `p` (monde) : { indice, distance, texte }, ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	if not presents:
		return {}
	var meilleur := {}
	var q := Vector2(p.x, p.z)
	for i in monstres.size():
		var m := monstres[i]
		if not m.est_la():
			continue
		var d := q.distance_to(m.promeneur.position)
		var texte := ""
		if m.cache:
			if d < PORTEE_TROUVER:
				texte = TEXTES["trouve"]
		elif d < PORTEE:
			texte = TEXTES["jouer"] if m.salue else TEXTES["bonjour"]
		if texte != "" and (meilleur.is_empty() or d < float(meilleur["distance"])):
			meilleur = {"indice": i, "distance": d, "texte": texte}
	return meilleur


## Les monstres qu'on peut toucher à l'écran : [{ type: « monstre », indice, position (monde) }].
func cibles() -> Array:
	var r: Array = []
	if not presents:
		return r
	for i in monstres.size():
		if monstres[i].est_la():
			r.append({"type": "monstre", "indice": i, "position": monstres[i].global_transform * Vector3(0, monstres[i].haut * 0.55, 0)})
	return r


## Ce que propose le bouton pour le monstre `k` : bonjour, puis cache-cache, puis « Trouvé ! ».
func interagir(k: int) -> bool:
	if k < 0 or k >= monstres.size() or not monstres[k].est_la() or monstres[k].est_joyeux():
		return false
	var m := monstres[k]
	if m.cache:
		return trouver(k)
	if not m.salue:
		return dire_bonjour(k)
	return jouer(k)


## « Dire bonjour » : une danse, des étincelles, un « coucou » ; il la suit un moment.
func dire_bonjour(k: int) -> bool:
	var m := monstres[k]
	m.salue = true
	bonjours += 1
	_feter(m)
	return true


## « Jouer à cache-cache » : il rit et court se cacher (buisson, arbre ou rocher).
func jouer(k: int) -> bool:
	var m := monstres[k]
	var point := cachette_pour(m)
	if point == Vector2.INF:
		return false
	parties += 1
	m.cache = true
	m.temps_cache = 0.0
	_attente_rire = 0.0
	rire(m)
	var p := m.promeneur
	m.remove_meta("chemin")
	m.set_meta("essais", 0)
	m.set_meta("cachette", point)
	var chemin := carte.chemin(p.position, point)
	if chemin.size() > 1:
		var premier := chemin[0]
		chemin.remove_at(0)
		m.set_meta("chemin", chemin)
		point = premier
	p.aller_vers(point, "")
	p.duree_etat = p.position.distance_to(point) / (p.vitesse_suivre * 0.8) + 6.0
	return true


## « Trouvé ! » : il sort de sa cachette en dansant.
func trouver(k: int) -> bool:
	var m := monstres[k]
	m.cache = false
	trouves += 1
	_feter(m)
	return true


func _feter(m: Monstre) -> void:
	m.danser()
	_lancer_etincelles(m, 22)
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer("coucou")
	m.promeneur.suivre(DUREE_SUIVRE, Monstre.DUREE_DANSE)


## Où le monstre `m` va se cacher : derrière un abri du village (de l'autre côté par rapport à elle),
## à 4 à 14 m de lui ; Vector2.INF s'il n'y en a pas. Retours iPad (« elle ne se cache pas vraiment ») :
## d'abord une vraie cachette (Cachettes), où on ne le voit ni de ses yeux ni de la caméra quand il est tassé.
func cachette_pour(m: Monstre) -> Vector2:
	var pj := m.promeneur.position
	if joueuse and is_instance_valid(joueuse):
		pj = Vector2(joueuse.global_position.x, joueuse.global_position.z)
	if _cachettes == null:
		_cachettes = Cachettes.du_village(village)
	var yeux: Array[Vector3] = []
	if joueuse and is_instance_valid(joueuse) and joueuse.is_inside_tree():
		yeux.append(joueuse.global_position + Vector3(0, EnfantsVillage.HAUTEUR_YEUX, 0))
		if camera and is_instance_valid(camera) and camera.is_inside_tree():
			yeux.append(camera.global_position)
	if not yeux.is_empty():
		var taille := _taille(m)
		var vraie := _cachettes.choisir(carte, m.promeneur.position, yeux, taille.x, taille.y, 4.0, 22.0,
				m.promeneur.position, 20.0, _hasard)
		if not vraie.is_empty():
			return vraie["point"]
	var candidats: Array[Vector2] = []
	var secours := Vector2.INF
	for a: Dictionary in village.abris:
		var c: Vector2 = a["centre"]
		var d := c.distance_to(m.promeneur.position)
		var loin := (c - pj).normalized() if c.distance_to(pj) > 0.1 else Vector2(0, -1)
		var point := c + loin * (float(a["rayon"]) + (0.15 if a["type"] == "buisson" else 0.45))
		point = carte.plus_proche_libre(point, "sol", 1.0)
		if point == Vector2.INF:
			continue
		if d > 4.0 and d < 14.0 and c.distance_to(pj) > 4.0:
			candidats.append(point)
		elif secours == Vector2.INF or d < secours.distance_to(m.promeneur.position):
			secours = point
	if not candidats.is_empty():
		return candidats[_hasard.randi() % candidats.size()]
	return secours


## La taille du monstre `m` tassé dans sa cachette : (haut, demi-largeur) en m, de la boîte de ses parties
## (avec sa hauteur de vol et ses bras), un peu agrandie.
func _taille(m: Monstre) -> Vector2:
	var boite := AABB()
	var premier := true
	for gi in m.instances():
		var b := (m.global_transform.affine_inverse() * gi.global_transform) * gi.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	if premier or m.apparition < 0.99:
		return Vector2(m.haut + 0.4, m.rayon + 0.2)  # (pas encore tout à fait là : une taille large)
	# (Une marge : ses bras et sa tête bougent un peu, même tassé.)
	return Vector2(boite.end.y + 0.1, maxf(boite.size.x, boite.size.z) * 0.5 + 0.08)


## Le nombre de monstres visibles (tests).
func visibles() -> int:
	return monstres.filter(func(m: Monstre) -> bool: return m.visible and m.apparition > 0.0).size() if visible else 0


# --- Lueurs et étincelles ----------------------------------------------------------------------

func _construire_lueurs() -> void:
	var m := ShaderMaterial.new()
	m.shader = DecorNuit.SHADER
	m.set_shader_parameter("couleur", Color.WHITE)
	m.set_shader_parameter("intensite", 0.3)
	m.set_shader_parameter("nuit", 1.0)
	m.set_shader_parameter("forme", DecorNuit._disque())
	m.set_shader_parameter("couleurs_instances", true)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = monstres.size()
	for i in monstres.size():
		mm.set_instance_color(i, monstres[i].teinte)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var demi := village.cote * 0.5 + 2.0
	mm.custom_aabb = AABB(Vector3(-demi, -2.0, -demi), Vector3(demi * 2.0, 4.0, demi * 2.0))
	_lueurs = MultiMeshInstance3D.new()
	_lueurs.name = "Lueurs"
	_lueurs.multimesh = mm
	_lueurs.material_override = m
	_lueurs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lueurs)


func _construire_etincelles() -> void:
	var p := CPUParticles3D.new()
	p.name = "Etincelles"
	p.emitting = false
	p.one_shot = true
	p.amount = 22
	p.lifetime = 1.3
	p.explosiveness = 0.8
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 0.6
	p.damping_max = 1.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.3))
	courbe.add_point(Vector2(0.2, 1.0))
	courbe.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = courbe
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.97, 0.75, 1.0))
	g.set_color(1, Color(0.8, 0.75, 1.0, 0.0))
	g.add_point(0.5, Color(1.0, 0.8, 0.95, 1.0))
	p.color_ramp = g
	p.hue_variation_min = -0.08
	p.hue_variation_max = 0.08
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Compagnon._texture_etoile()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = m
	p.mesh = quad
	add_child(p)
	_etincelles = p


func _lancer_etincelles(m: Monstre, nombre: int) -> void:
	_etincelles.amount = nombre
	_etincelles.global_position = m.global_position + Vector3(0, m.haut * 0.6, 0)
	_etincelles.restart()
	_etincelles.emitting = true


## Vrai pendant que des étincelles volent (tests).
func etincelles_visibles() -> bool:
	return _etincelles.emitting
