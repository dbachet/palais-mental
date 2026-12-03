class_name SuiteCompagnons
extends Node3D
## Les compagnons qui suivent la joueuse (lot 4 de la feuille de route 2) : jusqu'à 3, choisis à
## l'atelier (CatalogueCompagnons), chacun à sa place dans une petite formation derrière elle
## (PLACES : derrière à droite, derrière à gauche, plus haut derrière).
##
## - Mouvement doux : chaque compagnon est tiré vers sa place par un ressort amorti (pas d'à-coups),
##   avec une vitesse plafonnée ; la formation tourne avec un cap lissé, pas d'un coup quand elle
##   pivote. Arrêtée, ils flottent doucement autour de leur place et se tournent vers la caméra.
## - Murs et meubles : une place n'est prise que si une petite sphère y tient sans rien toucher
##   (couche 1 : sol, murs, meubles à collision, maisons, arbres) et si on la voit depuis sa poitrine ;
##   sinon une autre place autour d'elle, sinon au-dessus de sa tête. Les meubles posés dans Ma maison
##   n'ont pas de collision (elle y passe) : `ma_maison` donne leur hauteur case par case. Chaque pas
##   est lancé comme une sphère (cast_motion) et glisse le long de ce qu'il touche.
## - Ils n'ont aucun corps physique : ils ne la gênent jamais (et ne bloquent ni la caméra ni les
##   touchers) ; ils s'écartent seulement d'elle pour ne pas la traverser.
## - Trop loin (DISTANCE_MAX), coincés (BLOQUE_MAX) ou hors de sa vue trop longtemps (CACHE_MAX) : ils
##   rapetissent, reviennent à leur place et regrandissent (téléportation douce). replacer() fait de
##   même quand elle change de lieu (entrer, sortir).
## - Une bonne réponse (sons « juste », « etoiles », « niveau », « ninja » de l'autoload Sons) : un petit
##   bond de joie, l'un après l'autre (rejouir()).
## - Dans l'eau (lot 5, la mare) : la formation se règle sur la surface de l'eau, pas sur ses pieds sous
##   l'eau (Joueuse.niveau_eau()) : tous volent au-dessus ; au-dessus de l'eau, le lapin et le mouton
##   flottent comme une bouée au lieu de sautiller (Compagnon.sur_l_eau).
## - En montagne (lot 11) : la formation se règle sur ses pieds, mais chaque place reste au moins à sa
##   hauteur au-dessus du sol du lieu (`sol`) : dans une montée, celui qui la suit de côté ou derrière ne
##   rentre pas dans la pente.
## Tout tourne dans _process avec la position affichée de la joueuse (physique interpolée) : aucun
## tremblement entre deux pas de physique. Monde figé : ils s'arrêtent aussi.

## Places dans le repère de la joueuse (+Z devant elle ; x de côté, y hauteur du corps, z derrière).
const PLACES: Array[Vector3] = [Vector3(-0.66, 0.66, -0.28), Vector3(0.66, 0.6, -0.36), Vector3(-0.42, 1.1, -0.74)]
## Ressort : pulsation (1/s) ; vitesse plafonnée (m/s, elle court à 3,7).
const PULSATION := 3.4
const VITESSE_MAX := 6.0
## Rayon de la sphère de place libre et de la sphère des déplacements (m).
const RAYON_LIBRE := 0.16
const RAYON_PAS := 0.12
## Hauteur de sa poitrine (m) d'où l'on vérifie qu'un compagnon est en vue.
const POITRINE := 0.55
## Ils ne la traversent pas : rien à moins de ESPACE_JOUEUSE m d'elle (de côté), sous HAUT_JOUEUSE m.
const ESPACE_JOUEUSE := 0.42
const HAUT_JOUEUSE := 1.12
## Écart entre deux compagnons (m).
const ESPACE_ENTRE := 0.4
## Téléportation douce : trop loin (m), coincé ou hors de vue depuis trop longtemps (s).
const DISTANCE_MAX := 4.5
const BLOQUE_MAX := 0.8
const CACHE_MAX := 1.2
## Au-dessus de sa tête (m) : la place de repli, toujours libre en pratique.
const REPLI := Vector3(0.0, 1.28, -0.12)
## Sons qui annoncent une bonne réponse.
const SONS_JOIE: PackedStringArray = ["juste", "etoiles", "niveau", "ninja"]

var joueuse: Node3D
## La caméra (facultative) : arrêtés, ils se tournent vers elle.
var camera: Camera3D
## Ma maison meublée (facultatif) : ses meubles posés n'ont pas de collision.
var ma_maison: MaMaison
## Lot 11 (facultatif) : la hauteur du sol (monde) sous un point (x, z) du monde, Callable(Vector2) -> float.
var sol := Callable()
## Faux (tests) : la position de la joueuse au dernier pas de physique, sans interpolation.
var interpolation := true
var compagnons: Array[Compagnon] = []
## État de chaque compagnon : { pos (centre du corps), vel, cible, repli (décalage de repli, ou
## null), bloque (s), cache (s), revenir (bool) }.
var etats: Array[Dictionary] = []

var _cap := 0.0
var _base_avant := Vector3.INF
var _immobile := 0.0
var _temps := 0.0
var _signature := ""
var _sphere_libre := SphereShape3D.new()
var _sphere_pas := SphereShape3D.new()
var _sphere_controle := SphereShape3D.new()


func _ready() -> void:
	name = "Compagnons" if name == "" else name
	# Déplacés dans _process avec la position affichée : pas d'interpolation de la physique ici.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sphere_libre.radius = RAYON_LIBRE
	_sphere_pas.radius = RAYON_PAS
	_sphere_controle.radius = RAYON_PAS - 0.01
	var sauvegarde := get_node_or_null("/root/Sauvegarde")
	if sauvegarde and not sauvegarde.compagnons_changes.is_connected(mettre_a_jour):
		sauvegarde.compagnons_changes.connect(mettre_a_jour)
	var sons := get_node_or_null("/root/Sons")
	if sons and sons.has_signal("son_joue") and not sons.son_joue.is_connected(_son_joue):
		sons.son_joue.connect(_son_joue)


## Branche la suite sur la joueuse (et la caméra), puis crée les compagnons choisis.
func suivre(j: Node3D, cam: Camera3D = null) -> void:
	joueuse = j
	camera = cam
	mettre_a_jour()


## Refait les compagnons si les choisis (ou leur couleur) ont changé ; ceux qui restent gardent leur place.
func mettre_a_jour() -> void:
	var voulus: Array = []
	for e in CatalogueCompagnons.choisis():
		voulus.append([e, CatalogueCompagnons.couleur(e)])
	var signature := str(voulus)
	if signature == _signature:
		return
	_signature = signature
	var anciens := {}
	for i in compagnons.size():
		anciens["%s:%s" % [compagnons[i].espece, compagnons[i].couleur]] = [compagnons[i], etats[i]]
	var nouveaux: Array[Compagnon] = []
	var nouveaux_etats: Array[Dictionary] = []
	for i in voulus.size():
		var cle := "%s:%s" % voulus[i]
		var c: Compagnon
		var etat: Dictionary
		if anciens.has(cle):
			c = anciens[cle][0]
			etat = anciens[cle][1]
			anciens.erase(cle)
		else:
			c = Compagnon.new()
			c.espece = voulus[i][0]
			c.couleur = voulus[i][1]
			c.phase = i * 0.53
			c.anime = false
			c.name = "Compagnon_" + c.espece
			add_child(c)
			etat = {"pos": Vector3.INF, "vel": Vector3.ZERO, "cible": Vector3.ZERO, "repli": null, "bloque": 0.0,
					"cache": 0.0, "revenir": false}
		c.altitude = PLACES[i].y
		nouveaux.append(c)
		nouveaux_etats.append(etat)
	for reste: Array in anciens.values():
		(reste[0] as Node).queue_free()
	compagnons = nouveaux
	etats = nouveaux_etats
	for i in etats.size():
		if etats[i]["pos"] == Vector3.INF:
			_poser_a_sa_place(i)


func nombre() -> int:
	return compagnons.size()


## Elle vient de changer de lieu (ou d'être déplacée) : chacun revient à sa place, en grandissant.
func replacer() -> void:
	if joueuse == null:
		return
	_cap = _cap_joueuse(_transform_joueuse())
	_base_avant = Vector3.INF
	for i in etats.size():
		_poser_a_sa_place(i)


func _poser_a_sa_place(i: int) -> void:
	if joueuse == null or not joueuse.is_inside_tree():
		return
	var t := _transform_joueuse()
	var base := _base(t)
	if _base_avant == Vector3.INF:
		_cap = _cap_joueuse(t)
	var e := etats[i]
	e["repli"] = null
	e["pos"] = _place_libre(base, _sur_le_sol(base + Basis(Vector3.UP, _cap) * PLACES[i], PLACES[i].y), e)
	e["vel"] = Vector3.ZERO
	e["bloque"] = 0.0
	e["cache"] = 0.0
	e["revenir"] = false
	var c := compagnons[i]
	c.global_position = Vector3(e["pos"].x, e["pos"].y - c.altitude, e["pos"].z)
	c.rotation.y = _cap
	c.apparaitre()


## Cache (atelier, décoration) ou remontre la suite (chacun revient alors à sa place).
func cacher(oui: bool) -> void:
	visible = not oui
	process_mode = Node.PROCESS_MODE_DISABLED if oui else Node.PROCESS_MODE_INHERIT
	if not oui:
		replacer()


## Une bonne réponse : un petit bond de joie, l'un après l'autre.
func rejouir() -> void:
	for i in compagnons.size():
		compagnons[i].rejouir(0.12 * i)


func _son_joue(nom: String) -> void:
	if nom in SONS_JOIE and visible:
		rejouir()


func _process(delta: float) -> void:
	avancer(delta)


# ---------------------------------------------------------------------------------------
# Suivre
# ---------------------------------------------------------------------------------------

func _transform_joueuse() -> Transform3D:
	if interpolation and joueuse.is_inside_tree() and get_tree().physics_interpolation:
		return joueuse.get_global_transform_interpolated()
	return joueuse.global_transform


## Le point d'où se règle la formation : ses pieds, ou la surface de l'eau si elle est dans l'eau.
func _base(t: Transform3D) -> Vector3:
	var base := t.origin
	if joueuse.has_method("niveau_eau"):
		var niveau: float = joueuse.niveau_eau()
		if not is_nan(niveau):
			base.y = maxf(base.y, niveau)
	return base


static func _cap_joueuse(t: Transform3D) -> float:
	var avant := t.basis.z
	return atan2(avant.x, avant.z)


## Un pas de `delta` secondes (appelé par _process, ou directement par les tests).
func avancer(delta: float) -> void:
	if joueuse == null or not is_instance_valid(joueuse) or not joueuse.is_inside_tree() or compagnons.is_empty() or delta <= 0.0:
		return
	_temps += delta
	var t := _transform_joueuse()
	var base := _base(t)
	if _base_avant == Vector3.INF:
		_base_avant = base
		_cap = _cap_joueuse(t)
	var deplacement := base - _base_avant
	_base_avant = base
	var vitesse_joueuse := Vector2(deplacement.x, deplacement.z).length() / delta
	_immobile = 0.0 if vitesse_joueuse > 0.15 else _immobile + delta
	# La formation tourne doucement vers où elle regarde.
	_cap = lerp_angle(_cap, _cap_joueuse(t), 1.0 - exp(-3.0 * delta))
	var rotation_formation := Basis(Vector3.UP, _cap)
	var poitrine := base + Vector3.UP * POITRINE
	for i in compagnons.size():
		var c := compagnons[i]
		var e := etats[i]
		if e["pos"] == Vector3.INF:
			_poser_a_sa_place(i)
			continue
		var place := PLACES[i]
		if _immobile > 1.5:
			# Arrêtée : ils flânent doucement autour de leur place.
			var k := float(i) * 2.1
			place += Vector3(sin(_temps * 0.5 + k) * 0.12, sin(_temps * 0.8 + k) * 0.04, cos(_temps * 0.4 + k) * 0.1)
		var cible := _place_libre(base, _sur_le_sol(base + rotation_formation * place, place.y), e)
		e["cible"] = cible
		var pos: Vector3 = e["pos"]
		var vel: Vector3 = e["vel"]
		var acc := (cible - pos) * PULSATION * PULSATION - vel * 2.0 * PULSATION
		vel = (vel + acc * delta).limit_length(VITESSE_MAX)
		e["vel"] = vel
		var pas := _bouger(e, vel * delta, delta)
		pos += pas
		pos = _ecarter(pos, base, i)
		e["pos"] = pos
		# Téléportation douce : trop loin, coincé, ou hors de sa vue.
		var horizontale := Vector2(pos.x - base.x, pos.z - base.z).length()
		e["cache"] = 0.0 if _vue_libre(poitrine, pos) else float(e["cache"]) + delta
		if not e["revenir"] and (horizontale > DISTANCE_MAX or float(e["bloque"]) > BLOQUE_MAX or float(e["cache"]) > CACHE_MAX):
			e["revenir"] = true
			c.disparaitre()
		if e["revenir"] and c.apparition <= 0.0:
			e["revenir"] = false
			e["pos"] = cible
			e["vel"] = Vector3.ZERO
			e["bloque"] = 0.0
			e["cache"] = 0.0
			c.apparaitre()
		pos = e["pos"]
		c.global_position = Vector3(pos.x, pos.y - c.altitude, pos.z)
		# En route : face à son chemin ; arrêté : vers la caméra (on voit leurs visages).
		var hv := Vector2(e["vel"].x, e["vel"].z)
		var voulu := c.rotation.y
		if hv.length() > 0.3:
			voulu = atan2(hv.x, hv.y)
		elif camera and is_instance_valid(camera) and camera.is_inside_tree():
			var vers := camera.global_position - c.global_position
			voulu = atan2(vers.x, vers.z)
		c.rotation.y = lerp_angle(c.rotation.y, voulu, 1.0 - exp(-5.0 * delta))
		c.vitesse = hv.length()
		c.sur_l_eau = ZoneEau.zone_en(get_tree(), c.global_position) != null
		c.avancer(delta)


## La place libre la plus proche de `voulu` : elle-même si une sphère y tient et qu'on la voit depuis
## sa poitrine ; sinon la place de repli d'avant si elle l'est encore ; sinon une place autour d'elle
## (même hauteur, d'abord à côté de la place voulue) ; sinon au-dessus de sa tête, ou contre elle.
func _place_libre(base: Vector3, voulu: Vector3, e: Dictionary) -> Vector3:
	var poitrine := base + Vector3.UP * POITRINE
	if _libre(voulu) and _vue_libre(poitrine, voulu):
		e["repli"] = null
		return voulu
	if e["repli"] != null:
		var p: Vector3 = base + (e["repli"] as Vector3)
		if _libre(p) and _vue_libre(poitrine, p):
			return p
	var rel := voulu - base
	var hauteur := rel.y
	rel.y = 0.0
	var r := maxf(rel.length(), 0.5)
	var a0 := atan2(rel.x, rel.z)
	for k in [1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]:
		for rr in [r, r * 0.75, 0.5]:
			var a: float = a0 + float(k) * 0.5
			var p := _sur_le_sol(base + Vector3(sin(a) * rr, hauteur, cos(a) * rr), hauteur)
			if _libre(p) and _vue_libre(poitrine, p):
				e["repli"] = p - base
				return p
	var dessus := base + Basis(Vector3.UP, _cap) * REPLI
	if not _libre(dessus):
		# Même au-dessus de sa tête ça touche (sous un toit bas) : contre elle, à hauteur d'épaule
		# (sa place à elle est toujours libre).
		dessus = base + Vector3.UP * 0.75
	e["repli"] = dessus - base
	return dessus


## `p` remonté s'il le faut pour rester à `hauteur` m au moins au-dessus du sol du lieu (lot 11).
func _sur_le_sol(p: Vector3, hauteur: float) -> Vector3:
	if sol.is_valid():
		p.y = maxf(p.y, float(sol.call(Vector2(p.x, p.z))) + hauteur)
	return p


func _espace() -> PhysicsDirectSpaceState3D:
	return get_world_3d().direct_space_state if is_inside_tree() else null


func _exclus() -> Array[RID]:
	var r: Array[RID] = []
	if joueuse is CollisionObject3D:
		r.append((joueuse as CollisionObject3D).get_rid())
	return r


## Vrai si une sphère de RAYON_LIBRE tient en `p` sans toucher le décor (couche 1) ni un meuble posé.
func _libre(p: Vector3) -> bool:
	var espace := _espace()
	if espace == null:
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _sphere_libre
	q.transform = Transform3D(Basis(), p)
	q.collision_mask = 1
	q.exclude = _exclus()
	if not espace.intersect_shape(q, 1).is_empty():
		return false
	return not dans_un_meuble(p)


## Vrai si la sphère des déplacements (un peu réduite) tient en `p` sans toucher le décor.
func _libre_pas(p: Vector3) -> bool:
	var espace := _espace()
	if espace == null:
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _sphere_controle
	q.transform = Transform3D(Basis(), p)
	q.collision_mask = 1
	q.exclude = _exclus()
	return espace.intersect_shape(q, 1).is_empty()


## Vrai si rien du décor ne coupe le segment de `a` à `b`.
func _vue_libre(a: Vector3, b: Vector3) -> bool:
	var espace := _espace()
	if espace == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(a, b, 1, _exclus())
	return espace.intersect_ray(q).is_empty()


## Vrai si le point `p` (monde) est dans un meuble posé de Ma maison (sous son sommet, avec la marge
## du corps), qui n'a pas de collision.
func dans_un_meuble(p: Vector3, marge := RAYON_LIBRE) -> bool:
	if ma_maison == null or not is_instance_valid(ma_maison) or not ma_maison.is_inside_tree():
		return false
	var local := ma_maison.to_local(p)
	return ma_maison.haut_objets(local, marge) > local.y - marge


## Le pas `pas` (m) depuis la position de `e`, lancé comme une sphère : s'arrête avant le décor et
## glisse le long ; refusé dans un meuble posé. Compte le temps passé coincé.
func _bouger(e: Dictionary, pas: Vector3, delta: float) -> Vector3:
	var pos: Vector3 = e["pos"]
	if pas.length_squared() < 1e-10:
		e["bloque"] = maxf(0.0, float(e["bloque"]) - delta)
		return pas
	var espace := _espace()
	var fait := pas
	if espace:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _sphere_pas
		q.transform = Transform3D(Basis(), pos)
		q.motion = pas
		q.collision_mask = 1
		q.exclude = _exclus()
		var r := espace.cast_motion(q)
		if r.size() == 2 and r[0] < 1.0:
			fait = pas * r[0]
			# Glisser le long de ce qu'on touche.
			q.transform = Transform3D(Basis(), pos + pas * r[1])
			q.motion = Vector3.ZERO
			var info := espace.get_rest_info(q)
			if not info.is_empty():
				var n: Vector3 = info["normal"]
				var reste := (pas * (1.0 - r[0])).slide(n)
				q.transform = Transform3D(Basis(), pos + fait)
				q.motion = reste
				var r2 := espace.cast_motion(q)
				if r2.size() == 2:
					fait += reste * r2[0]
				e["vel"] = (e["vel"] as Vector3).slide(n)
		# cast_motion ne voit pas ce qu'on touche déjà au départ (frôlé à la marge près) : le point
		# d'arrivée doit être libre lui aussi, sinon on reste où l'on est (s'il était libre).
		if not _libre_pas(pos + fait) and _libre_pas(pos):
			fait = Vector3.ZERO
	if dans_un_meuble(pos + fait, RAYON_PAS) and not dans_un_meuble(pos, RAYON_PAS):
		# Par-dessus le meuble plutôt qu'au travers : on garde seulement la montée.
		fait = Vector3(0.0, maxf(fait.y, 0.0) + 0.6 * pas.length(), 0.0)
	if fait.length() < pas.length() * 0.3:
		e["bloque"] = float(e["bloque"]) + delta
	else:
		e["bloque"] = maxf(0.0, float(e["bloque"]) - delta)
	return fait


## Écarte le compagnon `i` d'elle (il ne la traverse pas) et des autres compagnons.
func _ecarter(pos: Vector3, base: Vector3, i: int) -> Vector3:
	var d := Vector2(pos.x - base.x, pos.z - base.z)
	if d.length() < ESPACE_JOUEUSE and pos.y < base.y + HAUT_JOUEUSE:
		var dir := d.normalized() if d.length() > 0.01 else Vector2(sin(_cap + PI), cos(_cap + PI))
		var p := Vector3(base.x + dir.x * ESPACE_JOUEUSE, pos.y, base.z + dir.y * ESPACE_JOUEUSE)
		if _libre(p):
			pos = p
		else:
			var haut := Vector3(pos.x, lerpf(pos.y, base.y + HAUT_JOUEUSE + 0.1, 0.2), pos.z)
			if _libre_pas(haut):
				pos = haut
	for k in compagnons.size():
		if k == i or etats[k]["pos"] == Vector3.INF:
			continue
		var ecart: Vector3 = pos - (etats[k]["pos"] as Vector3)
		if ecart.length() < ESPACE_ENTRE and ecart.length() > 0.001:
			var pousse := ecart.normalized() * (ESPACE_ENTRE - ecart.length()) * 0.5
			if _libre(pos + pousse):
				pos += pousse
	return pos
