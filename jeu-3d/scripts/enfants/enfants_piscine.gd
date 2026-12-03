class_name EnfantsPiscine
extends Node3D
## Les enfants de la piscine (lot 10 de la feuille de route 2, demande de l'enfant : « piscine » : des
## enfants qui jouent au ballon et qui plongent). Quatre enfants (Enfant, en mode « poste » : posés ici),
## liste dans donnees/piscine.cfg :
## - deux enfants debout dans le petit bain se lancent un ballon de plage (un arc doux, un petit
##   « boing ») ; près d'eux, le gros bouton propose « Jouer au ballon » : le ballon vient à elle, et
##   « Renvoyer le ballon » le lance à l'un d'eux, qui le lui relance ; après PASSES_JEU passes, ils la
##   félicitent et reprennent leur jeu. Toujours réussi : le ballon arrive toujours dans les mains ;
## - une enfant plonge à son tour : elle marche jusqu'au plongeoir, monte, rebondit au bout et plonge (le
##   même plongeon que la joueuse, Piscine), nage jusqu'à l'échelle, sort et recommence ; elle attend au
##   pied de l'escalier si la joueuse est sur le plongeoir ;
## - un enfant fait des longueurs dans le couloir (derrière la ligne d'eau) ; il s'arrête et fait du
##   sur-place si la joueuse nage devant lui.
## Rien ne les mène hors de leurs chemins : aucun Promeneur, aucune requête physique ; leurs places sont
## dans le repère de la piscine.
## Budget : comme au village (Enfant : 5 ou 6 appels de dessin chacun, sans ombre portée), une MultiMesh
## pour les ombres douces, un appel pour le ballon.

const FICHIER := "res://donnees/piscine.cfg"
## Le ballon : rayon (m), durée d'une passe (s), hauteur de l'arc (m), temps gardé dans les mains (s).
const RAYON_BALLON := 0.16
const DUREE_PASSE := 1.05
const HAUTEUR_PASSE := 0.9
const TENU := 0.75
## Près du jeu (m, à plat, depuis le milieu des deux enfants) : « Jouer au ballon » ; au-delà de LOIN_JEU,
## son jeu s'arrête tout seul.
const PORTEE_BALLON := 3.4
const LOIN_JEU := 7.5
## Passes qu'elle renvoie avant que la partie finisse (bien).
const PASSES_JEU := 4
## Vitesses (m/s) : marche sur la plage, montée du plongeoir, nage.
const VITESSE_MARCHE := 0.75
const VITESSE_NAGE := 0.8
const TEXTES := {"jouer": "Jouer au ballon", "renvoyer": "Renvoyer le ballon"}
const PHRASES_BALLON: PackedStringArray = ["À toi !", "Attrape !", "Hop !", "Encore !"]
const BRAVOS: PackedStringArray = ["Bravo ! Tu lances super bien !", "Trop bien ! On rejoue quand tu veux !"]
## Les gestes de cible_proche() / agir().
const JOUER := 0
const RENVOYER := 1

var piscine: Piscine
var enfants: Array[Enfant] = []
var camera: Camera3D
## Le ballon (MeshInstance3D) et son état : « passe » (en l'air), « tenu » (dans les mains d'un enfant),
## « elle » (dans ses mains à elle).
var ballon: MeshInstance3D
var etat_ballon := "tenu"
## Qui tient le ballon ou vers qui il vole : l'indice de l'enfant, ou -1 pour elle.
var porteur := 0
## Son jeu en cours, ses passes renvoyées, les parties finies (tests).
var jeu := false
var passes := 0
var parties := 0
## Plongeons des enfants, longueurs nagées, passes entre les enfants (tests).
var plongeons := 0
var longueurs := 0
var passes_enfants := 0

## Rôles : indices des enfants.
var _ballon_a := -1
var _ballon_b := -1
var _plongeur := -1
var _nageur := -1
var _places_ballon: Array[Vector2] = [Vector2(-4.2, -3.9), Vector2(-2.0, -1.8)]
var _de := Vector3.ZERO
var _vers := Vector3.ZERO
var _temps_ballon := 0.0
var _attente := 0.0
var _rotation_ballon := 0.0
## Le plongeur : son état, son temps, son chemin.
var _etat_plongeur := "marche"
var _temps_plongeur := 0.0
var _chemin: Array[Vector3] = []
var _depart := Vector3.ZERO
var _dit_regarde := false
## Le nageur : sa direction (+1 vers l'est), son état.
var _sens := 1.0
var _x_nageur := 0.2
var _tourne := 0.0
var _attente_parole := 0.0
var _bonjour_dit := false
var _ombres: MultiMeshInstance3D
var _hasard := RandomNumberGenerator.new()


## Crée les enfants de donnees/piscine.cfg dans la piscine `p`.
func construire(p: Piscine) -> void:
	piscine = p
	_hasard.seed = 1010
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER) != OK:
		push_error("Piscine : impossible de lire %s" % FICHIER)
		return
	var places: Array = cfg.get_value("enfants", "ballon", [])
	for i in mini(places.size(), 2):
		_places_ballon[i] = places[i]
	for fiche: Dictionary in cfg.get_value("enfants", "liste", []):
		var e := Enfant.creer(fiche)
		e.mode = "poste"
		e.set_meta("role", str(fiche.get("role", "")))
		add_child(e)
		enfants.append(e)
		var k := enfants.size() - 1
		match str(fiche.get("role", "")):
			"ballon":
				if _ballon_a < 0:
					_ballon_a = k
				else:
					_ballon_b = k
			"plongeon":
				_plongeur = k
			"longueurs":
				_nageur = k
	_construire_ballon()
	_construire_ombres()
	# Les places de départ.
	for i in [_ballon_a, _ballon_b]:
		if i >= 0:
			var q := _places_ballon[0 if i == _ballon_a else 1]
			_poser(enfants[i], Vector3(q.x, piscine.hauteur_sol(q), q.y), 0.0)
	if _plongeur >= 0:
		_depart = Vector3(6.6, 0.0, 1.45)
		_chemin = [Vector3(9.85, 0.0, 1.45), piscine.pied_plongeoir()]
		_poser(enfants[_plongeur], _depart, PI * 0.5)
	if _nageur >= 0:
		var e := enfants[_nageur]
		if e.personnage:
			e.personnage.nager(true)
		_x_nageur = 1.5
		_poser(e, Vector3(_x_nageur, Piscine.NIVEAU - Joueuse.IMMERSION_NAGE, Piscine.COULOIR["z"]), PI * 0.5)
	porteur = _ballon_a
	etat_ballon = "tenu"
	_attente = 0.4
	avancer(0.0)


func _construire_ballon() -> void:
	# Un ballon de plage : six quartiers de couleurs vives et douces, deux pastilles blanches aux pôles.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var couleurs := [Color(1.0, 0.5, 0.58), Color(1.0, 1.0, 1.0), Color(0.45, 0.72, 1.0), Color(1.0, 0.86, 0.35),
			Color(1.0, 1.0, 1.0), Color(0.55, 0.9, 0.62)]
	var anneaux := 10
	var segments := 24
	var point := func(a: int, s: int) -> Vector3:
		var theta := PI * a / anneaux
		var phi := TAU * s / segments
		return Vector3(sin(theta) * cos(phi), cos(theta), sin(theta) * sin(phi)) * RAYON_BALLON
	for a in anneaux:
		for s in segments:
			var c: Color = couleurs[(s * 6 / segments) % 6]
			if a == 0 or a == anneaux - 1:
				c = Color(1.0, 1.0, 1.0)
			var p00: Vector3 = point.call(a, s)
			var p01: Vector3 = point.call(a, s + 1)
			var p10: Vector3 = point.call(a + 1, s)
			var p11: Vector3 = point.call(a + 1, s + 1)
			for v: Vector3 in [p00, p01, p11, p00, p11, p10]:
				st.set_color(c)
				st.set_normal(v.normalized())
				st.add_vertex(v)
	ballon = MeshInstance3D.new()
	ballon.name = "Ballon"
	ballon.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.5
	ballon.material_override = m
	ballon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ballon)


func _construire_ombres() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.3, 0.22, 0.3, 0.36))
	g.set_color(1, Color(0.3, 0.22, 0.3, 0.0))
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
	mm.instance_count = enfants.size() + 1
	mm.custom_aabb = AABB(Vector3(-20, -3, -20), Vector3(40, 6, 40))
	_ombres = MultiMeshInstance3D.new()
	_ombres.name = "Ombres"
	_ombres.multimesh = mm
	_ombres.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ombres)


## Pose l'enfant `e` en `l` (repère de la piscine), tourné de `lacet`, et son corps tourné de `bascule`
## autour des hanches (plongeon).
func _poser(e: Enfant, l: Vector3, lacet: float, bascule := 0.0) -> void:
	var t := Transform3D(Basis(Vector3.UP, lacet), l)
	if bascule != 0.0:
		t = t * Piscine._rotation_hanches(bascule)
	e.transform = t


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s pour les enfants et le ballon (appelé par _process, ou par les tests).
func avancer(delta: float) -> void:
	_attente_parole = maxf(0.0, _attente_parole - delta)
	var elle := _elle()
	_avancer_ballon(delta, elle)
	if _plongeur >= 0:
		_avancer_plongeur(delta, elle)
	if _nageur >= 0:
		_avancer_nageur(delta, elle)
	var reference := camera.global_position if camera and camera.is_inside_tree() else Vector3(INF, INF, INF)
	for e in enfants:
		e.avancer(delta)
		if reference.x != INF:
			e.regler_detail(e.global_position.distance_to(reference))
	_poser_ombres()
	# Le premier bonjour, quand elle approche du petit bain.
	if not _bonjour_dit and elle.x != INF and _ballon_a >= 0 \
			and Vector2(elle.x, elle.z).distance_to(centre_jeu()) < 5.5:
		_bonjour_dit = true
		_parler(enfants[_ballon_a], "Coucou ! Tu viens te baigner ?", true)
		enfants[_ballon_a].saluer()


## Sa place (repère de la piscine), ou Vector3(INF…) sans joueuse.
func _elle() -> Vector3:
	if piscine == null or piscine.joueuse == null or not is_instance_valid(piscine.joueuse) or not piscine.joueuse.is_inside_tree():
		return Vector3(INF, INF, INF)
	return piscine.to_local(piscine.joueuse.global_position)


func _parler(e: Enfant, phrase: String, voix := false) -> void:
	if _attente_parole > 0.0 and not voix:
		return
	_attente_parole = 2.0
	e.dire(phrase, voix)


func _son(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)


# ---------------------------------------------------------------------------------------
# Le ballon
# ---------------------------------------------------------------------------------------

## Le milieu des deux enfants du ballon (x, z, repère de la piscine).
func centre_jeu() -> Vector2:
	return (_places_ballon[0] + _places_ballon[1]) * 0.5


## Les mains de l'enfant `i` (ou les siennes, -1), repère de la piscine.
func mains(i: int) -> Vector3:
	if i < 0:
		var j := piscine.joueuse
		var l := piscine.to_local(j.global_position)
		var devant := (piscine.global_basis.inverse() * j.global_basis.z).normalized()
		var haut := 0.2 if j.etat_eau == "nage" else 0.6
		return l + Vector3(devant.x, 0.0, devant.z).normalized() * 0.3 + Vector3(0, haut, 0)
	var e := enfants[i]
	return e.position + e.transform.basis.z * 0.24 + Vector3(0, 0.62, 0)


## Lance le ballon vers `i` (-1 : elle), depuis là où il est.
func _lancer(i: int) -> void:
	_de = ballon.position
	porteur = i
	_vers = mains(i)
	_temps_ballon = 0.0
	etat_ballon = "passe"
	if _elle().x != INF and Vector2(_elle().x, _elle().z).distance_to(centre_jeu()) < 12.0:
		_son("boing")


func _avancer_ballon(delta: float, elle: Vector3) -> void:
	if ballon == null or _ballon_a < 0 or _ballon_b < 0:
		return
	_rotation_ballon += delta * (6.0 if etat_ballon == "passe" else 0.6)
	# Son jeu s'arrête si elle s'en va (ou si elle n'est plus là).
	if jeu and (elle.x == INF or Vector2(elle.x, elle.z).distance_to(centre_jeu()) > LOIN_JEU):
		jeu = false
		if porteur == -1:
			_lancer(_ballon_a)
	# Les deux enfants regardent le ballon.
	for i in [_ballon_a, _ballon_b]:
		var e := enfants[i]
		var cible := ballon.position if etat_ballon != "tenu" or porteur != i else (mains(-1) if jeu and elle.x != INF else enfants[_autre(i)].position)
		var vers := cible - e.position
		if Vector2(vers.x, vers.z).length() > 0.1:
			e.rotation.y = lerp_angle(e.rotation.y, atan2(vers.x, vers.z), 1.0 - exp(-6.0 * delta))
	match etat_ballon:
		"passe":
			_temps_ballon += delta
			if porteur == -1 and elle.x != INF:
				_vers = mains(-1)  # elle bouge : le ballon la suit (il arrive toujours dans ses mains)
			var u := clampf(_temps_ballon / DUREE_PASSE, 0.0, 1.0)
			var p := _de.lerp(_vers, u)
			p.y += 4.0 * HAUTEUR_PASSE * u * (1.0 - u)
			ballon.position = p
			if u >= 1.0:
				_arrive()
		"tenu":
			ballon.position = mains(porteur)
			_attente -= delta
			if _attente <= 0.0:
				if jeu and elle.x != INF:
					_lancer(-1)
					if _hasard.randf() < 0.6:
						_parler(enfants[porteur if porteur >= 0 else _ballon_a], PHRASES_BALLON[_hasard.randi() % PHRASES_BALLON.size()])
				else:
					var autre := _autre(porteur)
					var e := enfants[porteur]
					if e.personnage and not e.personnage.en_action():
						e.personnage.jouer_action("interagir")
					_lancer(autre)
					passes_enfants += 1
		"elle":
			if elle.x == INF:
				_lancer(_ballon_a)
			else:
				ballon.position = mains(-1) + Vector3(0, sin(_rotation_ballon * 3.0) * 0.015, 0)
	ballon.rotation = Vector3(_rotation_ballon * 0.7, _rotation_ballon, 0.0)


func _autre(i: int) -> int:
	return _ballon_b if i == _ballon_a else _ballon_a


## Le ballon arrive dans les mains de `porteur`.
func _arrive() -> void:
	if porteur == -1:
		etat_ballon = "elle"
		return
	etat_ballon = "tenu"
	_attente = TENU + _hasard.randf_range(0.0, 0.4)
	var e := enfants[porteur]
	if e.personnage and not e.personnage.en_action():
		e.personnage.jouer_action("interagir")
	if jeu and passes >= PASSES_JEU:
		# La partie finit bien : bravo, et ils reprennent leur jeu.
		jeu = false
		parties += 1
		e.rejouir()
		enfants[_autre(porteur)].rejouir()
		_parler(e, BRAVOS[parties % BRAVOS.size()], true)
		_attente = 1.6


## Ce que le gros bouton propose depuis `p` (monde) : { indice, distance, texte } ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	if _ballon_a < 0 or _ballon_b < 0:
		return {}
	if etat_ballon == "elle":
		return {"indice": RENVOYER, "distance": 0.0, "texte": TEXTES["renvoyer"]}
	if jeu:
		return {}
	var l := piscine.to_local(p)
	var d := Vector2(l.x, l.z).distance_to(centre_jeu())
	if d < PORTEE_BALLON:
		return {"indice": JOUER, "distance": maxf(0.0, d - 1.5), "texte": TEXTES["jouer"]}
	return {}


## « Jouer au ballon » (le ballon vient à elle) ou « Renvoyer le ballon ».
func agir(k: int) -> bool:
	var elle := _elle()
	if elle.x == INF:
		return false
	if k == RENVOYER:
		return renvoyer()
	if jeu or Vector2(elle.x, elle.z).distance_to(centre_jeu()) > PORTEE_BALLON:
		return false
	jeu = true
	passes = 0
	var e := enfants[porteur] if porteur >= 0 else enfants[_ballon_a]
	_parler(e, "Oui ! Attrape !", true)
	if etat_ballon == "tenu":
		_attente = minf(_attente, 0.3)
	return true


## « Renvoyer le ballon » : elle le lance à l'enfant le plus loin d'elle (il le lui relance).
func renvoyer() -> bool:
	if etat_ballon != "elle":
		return false
	var elle := _elle()
	var a := enfants[_ballon_a].position.distance_to(elle)
	var b := enfants[_ballon_b].position.distance_to(elle)
	var vers := _ballon_a if (passes % 2 == 0) == (a >= b) else _ballon_b
	passes += 1
	var j := piscine.joueuse
	var modele := j.get_node_or_null("Modele") as ModelePersonnage
	if modele and modele.personnage and j.etat_eau != "nage" and not j.occupee:
		modele.personnage.jouer_action("interagir")
	_lancer(vers)
	return true


## Arrête son jeu (sortie, monde figé) : le ballon retourne aux enfants.
func arreter_jeu() -> void:
	jeu = false
	if etat_ballon == "elle" or porteur == -1:
		_lancer(_ballon_a)


# ---------------------------------------------------------------------------------------
# Le plongeur
# ---------------------------------------------------------------------------------------

## Vrai si l'enfant qui plonge est sur l'escalier ou la planche (la joueuse attend son tour).
func plongeoir_occupe_par_un_enfant() -> bool:
	return _plongeur >= 0 and _etat_plongeur in ["monte", "elan"]


func _avancer_plongeur(delta: float, elle: Vector3) -> void:
	var e := enfants[_plongeur]
	_temps_plongeur += delta
	var bout := Vector3(Piscine.PLONGEOIR["bout"] + 0.25, Piscine.PLONGEOIR["haut"], Piscine.PLONGEOIR["z"])
	var entree := Vector3(Piscine.PLONGEOIR["bout"] - Piscine.PLONGEON["portee"], Piscine.NIVEAU, Piscine.PLONGEOIR["z"])
	var occupee := piscine.geste == "plongeon" or (elle.x != INF and piscine.sur_le_plongeoir(elle))
	match _etat_plongeur:
		"marche", "monte":
			# Elle ne passe pas à travers la joueuse : elle l'attend.
			var r := _point_chemin(_temps_plongeur * VITESSE_MARCHE)
			var p: Vector3 = r[0]
			var bloquee := elle.x != INF and Vector2(elle.x, elle.z).distance_to(Vector2(p.x, p.z)) < 0.6 \
					and absf(elle.y - p.y) < 0.6
			if _etat_plongeur == "marche" and r[2] and occupee:
				bloquee = true  # au pied de l'escalier : elle attend que le plongeoir soit libre
			if bloquee:
				_temps_plongeur -= delta
				r = _point_chemin(_temps_plongeur * VITESSE_MARCHE)
			var dir: Vector3 = r[1]
			_poser(e, r[0], atan2(dir.x, dir.z))
			if e.personnage:
				e.personnage.definir_vitesse(0.0 if (bloquee or r[2]) else VITESSE_MARCHE)
			if r[2] and not bloquee:
				if _etat_plongeur == "marche":
					_etat_plongeur = "monte"
					_depart = r[0]
					_chemin = [Vector3(Piscine.PLONGEOIR["base"] + 0.2, Piscine.PLONGEOIR["haut"], Piscine.PLONGEOIR["z"]), bout]
					_temps_plongeur = 0.0
				else:
					_etat_plongeur = "elan"
					_temps_plongeur = 0.0
					_dit_regarde = false
		"elan":
			var u := clampf(_temps_plongeur / Piscine.PLONGEON["elan"], 0.0, 1.0)
			_poser(e, bout + Vector3(0, absf(sin(u * TAU)) * 0.06, 0), -PI * 0.5)
			if not _dit_regarde and elle.x != INF and elle.distance_to(bout) < 9.0:
				_dit_regarde = true
				_parler(e, "Regarde !")
			if _temps_plongeur >= Piscine.PLONGEON["elan"] + 0.6:
				_etat_plongeur = "vol"
				_temps_plongeur = 0.0
				if e.personnage:
					e.personnage.sauter()
		"vol":
			var u := clampf(_temps_plongeur / Piscine.PLONGEON["vol"], 0.0, 1.0)
			var p := bout.lerp(entree, u)
			p.y = lerpf(bout.y, entree.y, u) + 4.0 * Piscine.PLONGEON["saut"] * u * (1.0 - u)
			_poser(e, p, -PI * 0.5, lerpf(0.0, 2.7, smoothstep(0.05, 0.95, u)))
			if u >= 1.0:
				_etat_plongeur = "sous_eau"
				_temps_plongeur = 0.0
				plongeons += 1
				if piscine.effets:
					piscine.effets.eclabousser(0.9, piscine.to_global(entree))
				if e.personnage:
					e.personnage.nager(true)
		"sous_eau":
			var u := clampf(_temps_plongeur / 1.1, 0.0, 1.0)
			# Elle file sous l'eau puis remonte doucement à la surface.
			var profondeur: float = Piscine.PLONGEON["profondeur"] * sin(u * PI)
			var p := entree + Vector3(-0.8 * sin(u * PI * 0.5), -profondeur - Joueuse.IMMERSION_NAGE * u, 0)
			_poser(e, p, -PI * 0.5 + u * 0.6, lerpf(2.7, 0.0, smoothstep(0.0, 0.8, u)))
			if u >= 1.0:
				_etat_plongeur = "nage"
				_temps_plongeur = 0.0
				_depart = p
				_chemin = [Vector3(Piscine.ECHELLES[0][0], p.y, Piscine.ECHELLES[0][1] - 0.4)]
				if elle.x != INF and elle.distance_to(p) < 9.0:
					_parler(e, "Youpi !")
		"nage":
			var r := _point_chemin(_temps_plongeur * VITESSE_NAGE)
			var dir: Vector3 = r[1]
			_poser(e, r[0], atan2(dir.x, dir.z))
			if e.personnage:
				e.personnage.definir_vitesse(0.0 if r[2] else VITESSE_NAGE)
			if r[2]:
				_etat_plongeur = "echelle"
				_temps_plongeur = 0.0
				_depart = r[0]
		"echelle":
			# Elle monte à l'échelle et sort de l'eau.
			var u := clampf(_temps_plongeur / 1.2, 0.0, 1.0)
			var arrivee := Vector3(Piscine.ECHELLES[0][0], 0.0, Piscine.ECHELLES[0][1] + 0.45)
			var p := _depart.lerp(arrivee, smoothstep(0.0, 1.0, u))
			p.y += sin(u * PI) * 0.25
			_poser(e, p, 0.0)
			if u > 0.3 and e.personnage and e.personnage.en_train_de_nager():
				e.personnage.nager(false)
			if u >= 1.0:
				_etat_plongeur = "marche"
				_temps_plongeur = 0.0
				_depart = arrivee
				_chemin = [Vector3(9.85, 0.0, arrivee.z), piscine.pied_plongeoir()]


## Le point du chemin du plongeur à `s` m de son départ : [point, direction, arrivé].
func _point_chemin(s: float) -> Array:
	var a := _depart
	for b in _chemin:
		var longueur := a.distance_to(b)
		if s <= longueur and longueur > 0.001:
			return [a.lerp(b, s / longueur), (b - a).normalized(), false]
		s -= longueur
		a = b
	var dir := Vector3(-1, 0, 0)
	if _chemin.size() >= 1:
		var avant := _depart if _chemin.size() == 1 else _chemin[_chemin.size() - 2]
		if avant.distance_to(a) > 0.001:
			dir = (a - avant).normalized()
	return [a, dir, true]


# ---------------------------------------------------------------------------------------
# Le nageur
# ---------------------------------------------------------------------------------------

func _avancer_nageur(delta: float, elle: Vector3) -> void:
	var e := enfants[_nageur]
	var x0: float = Piscine.COULOIR["x0"]
	var x1: float = Piscine.COULOIR["x1"]
	var z: float = Piscine.COULOIR["z"]
	var y := Piscine.NIVEAU - Joueuse.IMMERSION_NAGE
	if _tourne > 0.0:
		# Demi-tour au bout du couloir (sur place).
		_tourne -= delta
		var u := 1.0 - clampf(_tourne / 0.9, 0.0, 1.0)
		var depart := PI * 0.5 if _sens < 0.0 else -PI * 0.5
		_poser(e, Vector3(_x_nageur, y, z), lerp_angle(depart, depart + PI, u))
		if e.personnage:
			e.personnage.definir_vitesse(0.0)
		return
	var devant := Vector3(_x_nageur + _sens * 0.9, y, z)
	var gene := elle.x != INF and Vector2(elle.x, elle.z).distance_to(Vector2(devant.x, devant.z)) < 0.9 and elle.y < 0.2
	var v := 0.0 if gene else VITESSE_NAGE
	_x_nageur += _sens * v * delta
	if (_sens > 0.0 and _x_nageur >= x1) or (_sens < 0.0 and _x_nageur <= x0):
		_x_nageur = clampf(_x_nageur, x0, x1)
		_sens = -_sens
		_tourne = 0.9
		longueurs += 1
	_poser(e, Vector3(_x_nageur, y, z), PI * 0.5 if _sens > 0.0 else -PI * 0.5)
	if e.personnage:
		if not e.personnage.en_train_de_nager():
			e.personnage.nager(true)
		e.personnage.definir_vitesse(v)


func _poser_ombres() -> void:
	if _ombres == null:
		return
	var mm := _ombres.multimesh
	for i in enfants.size():
		var e := enfants[i]
		var p := e.position
		var sol := piscine.hauteur_sol(Vector2(p.x, p.z))
		if piscine.sur_le_plongeoir(p):
			sol = Piscine.PLONGEOIR["haut"]
		var taille := 0.55 if e.visible and p.y - sol < 1.2 else 0.0
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(taille, 1.0, taille) if taille > 0.0 else Vector3.ONE * 0.001),
				Vector3(p.x, sol + 0.012, p.z)))
	# L'ombre du ballon, sur le fond (ou la plage).
	if ballon:
		var b := ballon.position
		var sol_b := piscine.hauteur_sol(Vector2(b.x, b.z))
		var t := clampf(1.0 - (b.y - sol_b) / 3.0, 0.2, 1.0) * 0.35
		mm.set_instance_transform(enfants.size(), Transform3D(Basis.from_scale(Vector3(t, 1.0, t)), Vector3(b.x, sol_b + 0.012, b.z)))
