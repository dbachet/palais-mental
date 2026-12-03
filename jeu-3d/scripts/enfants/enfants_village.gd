class_name EnfantsVillage
extends Node3D
## Les enfants qui jouent sur l'aire de jeux (lot 9 de la feuille de route 2, demande de l'enfant : « enfants
## (balançoire, toboggan) »). Trois ou quatre enfants de son âge (Enfant : le personnage du jeu avec
## d'autres habits, coiffures et couleurs, liste dans village.cfg [enfants]) se promènent sur l'aire
## (Promeneur, sur la CartePassage des animaux : jamais dans une maison, un arbre, une clôture, l'eau, ni
## là où les balançoires passent) et prennent à leur tour les balançoires et le toboggan (AireDeJeux),
## jamais celui qu'elle a pris ni celui où elle va. Quand elle approche, ils la regardent, font coucou et
## disent un petit mot (bulle ; la voix du jeu pour ce qui lui est adressé dans les jeux). Quand elle a
## glissé, ceux qui sont près applaudissent (deux petits bonds) et l'un dit « Bravo ! ».
##
## Près d'un enfant, le gros bouton propose son jeu (il les propose l'un après l'autre) :
## - « Jouer à chat » : il crie « Attrape-moi ! » et court doucement en restant près de l'aire ; il
##   ralentit de plus en plus (il se laisse attraper) ; près de lui, « Touché ! » (ou en le touchant
##   presque). Puis c'est lui le chat : il compte, puis la poursuit lentement ; il l'attrape si elle
##   marche, ou abandonne en riant si elle court (« Tu cours trop vite ! »). Fini dans les deux cas.
## - « Jouer à cache-cache » : la logique des petits monstres de la nuit (MonstresNuit) : il court se
##   cacher derrière un buisson, un arbre, un rocher ou un jeu de l'aire, du côté opposé à elle ; près
##   de lui, « Trouvé ! » ; pas trouvé en DUREE_CACHE_MAX s, il revient tout seul (« Je suis là ! »).
## Aucun échec, aucune poursuite qui dure, rien de fort : des jeux courts, toujours gentils.
## Elle s'assied sur le tape-cul : l'enfant libre le plus proche vient s'asseoir en face.
##
## La nuit (lot 7) : ils disent « Bonne nuit ! » et rentrent chez eux à pied par le chemin (jusqu'à la
## porte de leur maison, puis ils entrent) ; le matin, ils ressortent et reviennent sur l'aire.
##
## Budget (PLAN §7) : chaque enfant de près fait 5 ou 6 appels de dessin (sans ombre portée) ; une seule
## MultiMesh pour toutes les ombres douces ; plus animés au-delà de Enfant.DISTANCE_ANIMEE m de la caméra,
## plus dessinés au-delà de Enfant.DISTANCE_MAX ; aucune requête physique (la carte des passages).

const PORTEE := 1.6
const PORTEE_TOUCHE := 1.5
## Chat : elle l'attrape (sans bouton) à moins de ATTRAPE m ; il l'attrape à moins de ATTRAPE_ENFANT m.
const ATTRAPE := 0.85
const ATTRAPE_ENFANT := 0.8
const PORTEE_TROUVER := 2.2
const DUREE_CACHE_MAX := 60.0
## Chat : il court au plus loin de RAYON_JEU m du centre de l'aire ; sa poursuite dure au plus DUREE_POURSUITE s.
const RAYON_JEU := 7.5
const DUREE_POURSUITE := 12.0
const VITESSE_POURSUITE := 1.3
## Hors de cette distance (m) du centre de l'aire, un jeu en cours s'arrête tout seul.
const LOIN_DU_JEU := 18.0
const TEXTES := {"chat": "Jouer à chat", "cache": "Jouer à cache-cache", "touche": "Touché !", "trouve": "Trouvé !"}
const BONJOURS: PackedStringArray = ["Coucou !", "Salut !", "Tu viens jouer ?", "Bonjour !"]
const BRAVOS: PackedStringArray = ["Bravo !", "Trop bien !", "Youpi !", "Super glissade !"]

var village: Village
var aire: AireDeJeux
var carte: CartePassage
var enfants: Array[Enfant] = []
var joueuse: Node3D
var camera: Camera3D
## Vrai le jour (ils sont là, ou ils arrivent).
var presents := true
## Le jeu en cours (« », « chat », « cache »), l'enfant qui joue, sa phase et le temps passé dedans.
var jeu := ""
var joueur := -1
var phase := ""
var temps_phase := 0.0
## Parties finies, tours de jeux pris par les enfants, applaudissements (tests).
var parties_chat := 0
var parties_cache := 0
var tours := 0
var applaudissements := 0

var _ombres: MultiMeshInstance3D
var _hasard := RandomNumberGenerator.new()
## Postes de l'aire réservés par un enfant qui y va : indice du poste -> Enfant.
var _reserves := {}
var _attente_parole := 0.0
var _visee := 0.0
var _dernier_mot := ""


## Crée les enfants de `liste` (fiches de village.cfg) sur l'aire du village `v`.
func construire(v: Village, c: CartePassage, liste: Array) -> void:
	village = v
	aire = v.aire
	carte = c
	_hasard.seed = 909
	# Déplacés dans _process (comme les animaux) : pas d'interpolation de la physique pour eux.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var promeneurs: Array[Promeneur] = []
	for i in liste.size():
		var fiche: Dictionary = liste[i]
		var e := Enfant.creer(fiche)
		var p := Promeneur.new(carte, 9100 + i * 61)
		p.vitesse_marche = 0.65
		p.vitesse_suivre = 1.4
		p.rayon = 0.26
		p.distance_regard = 2.6
		p.espace_joueuse = 0.55
		p.distance_suivre = 0.9
		p.gestes = PackedStringArray(["", "", ""])
		p.domaine_centre = aire.centre
		p.domaine_rayon = minf(aire.zone.size.x, aire.zone.size.y) * 0.5
		p.placer(aire.centre + Vector2(_hasard.randf_range(-3.0, 3.0), _hasard.randf_range(-1.0, 2.5)))
		p.cap = p.hasard.randf() * TAU
		e.promeneur = p
		e.prochain_jeu = "chat" if i % 2 == 0 else "cache"
		e.envie = _hasard.randf_range(2.0, 12.0)
		e.set_meta("maison", int(fiche.get("maison", 5)))
		add_child(e)
		enfants.append(e)
		promeneurs.append(p)
	for p in promeneurs:
		p.voisins = promeneurs
	_construire_ombres()
	aire.tour_fini.connect(_tour_fini)
	aire.glissade_finie.connect(_glissade_finie)
	for e in enfants:
		e.sol = village.hauteur_sol(e.promeneur.position)
		e.suivre_promeneur()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_PREDELETE:
		for e in enfants:
			if e.promeneur:
				e.promeneur.voisins = []


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s pour tous les enfants (appelé par _process, ou par les tests).
func avancer(delta: float) -> void:
	_attente_parole = maxf(0.0, _attente_parole - delta)
	var pj := Vector2.INF
	var avant := Vector2(0, 1)
	if joueuse and is_instance_valid(joueuse) and joueuse.is_inside_tree():
		var g := joueuse.global_transform
		pj = Vector2(g.origin.x, g.origin.z)
		var z := Vector2(g.basis.z.x, g.basis.z.z)
		avant = z.normalized() if z.length() > 0.01 else avant
	var reference := Vector3.INF
	if camera and is_instance_valid(camera) and camera.is_inside_tree():
		reference = camera.global_position
	elif pj != Vector2.INF:
		reference = Vector3(pj.x, 1.0, pj.y)
	if jeu != "":
		_avancer_jeu(delta, pj)
	if presents and aire.poste_joueuse >= 0 and aire.postes[aire.poste_joueuse]["type"] == "tape_cul":
		_appeler_au_tape_cul(pj)
	for i in enfants.size():
		var e := enfants[i]
		e.avancer(delta)
		e.temps_mode += delta
		e.attente_coucou = maxf(0.0, e.attente_coucou - delta)
		match e.mode:
			"libre":
				_avancer_libre(i, delta, pj, avant)
			"poste":
				_avancer_poste(i, delta)
			"rentre", "sort":
				_avancer_chemin(i, delta, pj, avant)
			"cache":
				_avancer_cache(i, delta, pj)
		if reference != Vector3.INF:
			e.regler_detail(e.global_position.distance_to(reference))
	_poser_ombres()


func _avancer_libre(i: int, delta: float, pj: Vector2, avant: Vector2) -> void:
	var e := enfants[i]
	var p := e.promeneur
	if not (jeu != "" and i == joueur):
		p.avancer(delta, pj, avant)
	# Elle arrive près de lui : il la regarde, fait coucou et dit un petit mot (pas trop souvent).
	if p.etat == "regarde" and e.etat_avant != "regarde" and e.attente_coucou <= 0.0 and jeu == "":
		e.attente_coucou = 40.0
		e.saluer()
		_parler(e, BONJOURS[_hasard.randi() % BONJOURS.size()])
	e.etat_avant = p.etat
	# Un poste de l'aire : il y va, puis il monte (s'il est encore libre).
	if e.poste >= 0:
		var acces := aire.acces(e.poste, e.second)
		var d := p.position.distance_to(Vector2(acces.x, acces.z))
		if d < 0.45 or (p.etat != "va" and d < 1.2):
			_oublier_reserve(e)
			if aire.monter(e.poste, e, e.second):
				e.mode = "poste"
				e.temps_poste = 0.0
				e.duree_poste = _hasard.randf_range(7.0, 13.0)
				tours += 1
			else:
				_renoncer(e)
		elif p.etat != "va":
			_renoncer(e)
	elif presents and (jeu == "" or i != joueur):
		e.envie -= delta
		if e.envie <= 0.0:
			e.envie = _hasard.randf_range(6.0, 16.0)
			_choisir_poste(i, pj)
	e.sol = village.hauteur_sol(p.position)
	e.suivre_promeneur()


## L'enfant `i` choisit un poste libre de l'aire (balançoire ou toboggan), loin d'elle, et y va.
func _choisir_poste(i: int, pj: Vector2) -> void:
	var e := enfants[i]
	if not aire.sur_le_sol(e.promeneur.position, 2.0):
		return
	var choix: Array[int] = []
	for k in aire.postes.size():
		var poste: Dictionary = aire.postes[k]
		if poste["type"] == "tape_cul" or not aire.libre(k) or _reserves.has(k) or aire.poste_joueuse == k:
			continue
		var a: Vector3 = poste["acces"]
		if pj != Vector2.INF and pj.distance_to(Vector2(a.x, a.z)) < 1.8:
			continue  # elle est juste là : c'est peut-être son tour
		choix.append(k)
		if poste["type"] == "balancoire":
			choix.append(k)
	if choix.is_empty():
		return
	_aller_au_poste(e, choix[_hasard.randi() % choix.size()], false)


func _aller_au_poste(e: Enfant, k: int, second: bool) -> void:
	e.poste = k
	e.second = second
	_reserves[k if not second else -1 - k] = e
	var a := aire.acces(k, second)
	var p := e.promeneur
	p.aller_vers(Vector2(a.x, a.z))
	p.duree_etat = p.position.distance_to(Vector2(a.x, a.z)) / (p.vitesse_suivre * 0.8) + 4.0


func _oublier_reserve(e: Enfant) -> void:
	for cle in _reserves.keys():
		if _reserves[cle] == e:
			_reserves.erase(cle)


func _renoncer(e: Enfant) -> void:
	_oublier_reserve(e)
	e.poste = -1
	e.second = false


func _avancer_poste(i: int, delta: float) -> void:
	var e := enfants[i]
	e.temps_poste += delta
	if e.poste < 0:
		return
	var poste: Dictionary = aire.postes[e.poste]
	match poste["type"]:
		"balancoire":
			if e.temps_poste > e.duree_poste or not presents:
				aire.descendre(e.poste, e)
		"tape_cul":
			# Elle est descendue : il descend aussi, un peu après.
			if poste["occupant"] == null:
				if e.get_meta("seul", -1.0) < 0.0:
					e.set_meta("seul", e.temps_poste)
				elif e.temps_poste - float(e.get_meta("seul")) > 0.6:
					e.remove_meta("seul")
					aire.descendre(e.poste, e)
			elif e.has_meta("seul"):
				e.remove_meta("seul")
	# Son ombre suit le poste (elle est posée par l'aire).
	e.sol = village.hauteur_sol(Vector2(e.global_position.x, e.global_position.z))


## L'aire a fini avec cet enfant : il est debout à côté du poste, libre.
func _tour_fini(qui: Node3D, _k: int) -> void:
	var e := qui as Enfant
	if e == null or not enfants.has(e):
		return
	e.mode = "libre"
	e.poste = -1
	e.second = false
	e.temps_mode = 0.0
	e.envie = _hasard.randf_range(4.0, 14.0)
	var p := e.promeneur
	p.placer(Vector2(e.global_position.x, e.global_position.z))
	p.cap = e.rotation.y
	_pause(p, _hasard.randf_range(0.8, 2.0))
	if not presents:
		_rentrer(e)


## Elle a glissé : ceux qui sont près et libres se réjouissent, l'un dit « Bravo ! ».
func _glissade_finie(qui: Node3D) -> void:
	if qui != joueuse or not presents:
		return
	var p := Vector2(qui.global_position.x, qui.global_position.z)
	var parleur: Enfant = null
	for e in enfants:
		if e.mode != "libre" or e.promeneur.position.distance_to(p) > 9.0:
			continue
		e.rejouir()
		e.promeneur.cap = atan2(p.x - e.promeneur.position.x, p.y - e.promeneur.position.y)
		if parleur == null or e.promeneur.position.distance_to(p) < parleur.promeneur.position.distance_to(p):
			parleur = e
	if parleur:
		applaudissements += 1
		_attente_parole = 0.0
		_parler(parleur, BRAVOS[_hasard.randi() % BRAVOS.size()], true)


## Le tape-cul : elle s'y assied, l'enfant libre le plus proche vient en face.
func _appeler_au_tape_cul(pj: Vector2) -> void:
	var k := aire.indice("tape_cul")
	if k < 0 or aire.poste_joueuse != k or aire.postes[k]["occupant2"] != null or _reserves.has(-1 - k):
		return
	var meilleur: Enfant = null
	for i in enfants.size():
		var e := enfants[i]
		if e.mode != "libre" or (jeu != "" and i == joueur):
			continue
		if meilleur == null or e.promeneur.position.distance_to(pj) < meilleur.promeneur.position.distance_to(pj):
			meilleur = e
	if meilleur == null or meilleur.promeneur.position.distance_to(pj) > 16.0:
		return
	_renoncer(meilleur)
	_aller_au_poste(meilleur, k, true)
	_parler(meilleur, "J'arrive !", true)


func _parler(e: Enfant, phrase: String, voix := false) -> void:
	if _attente_parole > 0.0 and not voix:
		return
	_attente_parole = 2.5
	_dernier_mot = phrase
	e.dire(phrase, voix)


func _pause(p: Promeneur, duree: float) -> void:
	p.etat = "pause"
	p.temps_etat = 0.0
	p.duree_etat = duree
	p.geste = ""
	p.vitesse_suivre = 1.4


# ---------------------------------------------------------------------------------------
# Le bouton : jouer, toucher, trouver
# ---------------------------------------------------------------------------------------

## L'enfant qu'on peut approcher depuis `p` (monde) : { indice, distance, texte }, ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	if not presents:
		return {}
	var q := Vector2(p.x, p.z)
	if jeu != "":
		var e := enfants[joueur]
		var d := q.distance_to(e.promeneur.position)
		if jeu == "chat" and phase == "fuit" and d < PORTEE_TOUCHE:
			return {"indice": joueur, "distance": d, "texte": TEXTES["touche"]}
		if jeu == "cache" and phase in ["court", "cache"] and d < PORTEE_TROUVER:
			return {"indice": joueur, "distance": d, "texte": TEXTES["trouve"]}
		return {}
	var meilleur := {}
	for i in enfants.size():
		var e := enfants[i]
		if e.mode != "libre" or not e.visible:
			continue
		var d := q.distance_to(e.promeneur.position)
		if d < PORTEE and (meilleur.is_empty() or d < float(meilleur["distance"])):
			meilleur = {"indice": i, "distance": d, "texte": TEXTES[e.prochain_jeu]}
	return meilleur


## Les enfants qu'on peut toucher à l'écran : [{ type: « enfant », indice, position (monde) }].
func cibles() -> Array:
	var r: Array = []
	if not presents:
		return r
	for i in enfants.size():
		var e := enfants[i]
		if e.visible and (e.mode == "libre" or (e.mode == "cache" and i == joueur)):
			r.append({"type": "enfant", "indice": i, "position": e.point_tete()})
	return r


## Le bouton pour l'enfant `k` : son jeu, ou « Touché ! », ou « Trouvé ! ».
func interagir(k: int) -> bool:
	if not presents or k < 0 or k >= enfants.size():
		return false
	if jeu != "":
		if k != joueur:
			return false
		if jeu == "chat" and phase == "fuit":
			_attrape()
			return true
		if jeu == "cache" and phase in ["court", "cache"]:
			_trouve()
			return true
		return false
	var e := enfants[k]
	if e.mode != "libre":
		return false
	return jouer(k, e.prochain_jeu)


## Commence le jeu `quoi` (« chat » ou « cache ») avec l'enfant `k`.
func jouer(k: int, quoi: String) -> bool:
	var e := enfants[k]
	_renoncer(e)
	jeu = quoi
	joueur = k
	temps_phase = 0.0
	_visee = 0.0
	if quoi == "cache":
		var point := cachette_pour(e)
		if point == Vector2.INF:
			jeu = ""
			return jouer(k, "chat")
		phase = "court"
		e.mode = "cache"
		_parler(e, "Je me cache ! Compte jusqu'à dix !", true)
		_son("rire")
		var p := e.promeneur
		p.vitesse_suivre = 2.0
		p.aller_vers(point)
		p.duree_etat = p.position.distance_to(point) / (p.vitesse_suivre * 0.8) + 6.0
		return true
	phase = "fuit"
	_parler(e, "C'est toi le chat ! Attrape-moi !", true)
	_son("rire")
	return true


func _attrape() -> void:
	var e := enfants[joueur]
	phase = "compte"
	temps_phase = 0.0
	e.promeneur.aller_vers(e.promeneur.position)
	e.promeneur.vitesse = 0.0
	e.rejouir()
	_son("rire")
	_parler(e, "Touché ! À moi d'être le chat !", true)


func _trouve() -> void:
	var e := enfants[joueur]
	e.mode = "libre"
	phase = "fin"
	temps_phase = 0.0
	e.rejouir()
	_son("juste")
	_parler(e, "Tu m'as trouvé ! Bravo !", true)
	_pause(e.promeneur, 1.5)


## Arrête le jeu en cours sans rien dire (elle est partie loin, la nuit tombe).
func arreter_jeu() -> void:
	if jeu == "":
		return
	var e := enfants[joueur]
	if e.mode == "cache":
		e.mode = "libre"
	_pause(e.promeneur, 1.0)
	jeu = ""
	joueur = -1
	phase = ""


func _avancer_jeu(delta: float, pj: Vector2) -> void:
	var e := enfants[joueur]
	var p := e.promeneur
	temps_phase += delta
	_visee -= delta
	if pj == Vector2.INF or pj.distance_to(aire.centre) > LOIN_DU_JEU:
		arreter_jeu()
		return
	var d := p.position.distance_to(pj)
	match phase:
		"fuit":
			if d < ATTRAPE:
				_attrape()
				return
			# Il court, puis se fatigue : on l'attrape toujours.
			var vitesse := 1.6 if temps_phase < 5.0 else (1.25 if temps_phase < 10.0 else (0.9 if temps_phase < 16.0 else 0.0))
			if d > 6.0:
				vitesse = 0.0  # elle est loin : il l'attend
				if temps_phase > 3.0 and _attente_parole <= 0.0:
					_parler(e, "Je suis là !")
			if vitesse <= 0.0:
				p.aller_vers(p.position)
				p.vitesse = move_toward(p.vitesse, 0.0, delta * 4.0)
				p.cap = lerp_angle(p.cap, atan2(pj.x - p.position.x, pj.y - p.position.y), 1.0 - exp(-4.0 * delta))
				if temps_phase > 16.0 and not e.has_meta("fatigue"):
					e.set_meta("fatigue", true)
					_parler(e, "Pfiou, je suis fatigué !")
			elif _visee <= 0.0 or p.etat != "va":
				_visee = 0.4
				p.vitesse_suivre = vitesse / 0.8
				p.aller_vers(_point_de_fuite(p.position, pj))
				p.duree_etat = 2.0
			p.avancer(delta, pj, Vector2(0, 1))
		"compte":
			p.vitesse = 0.0
			p.cap = lerp_angle(p.cap, atan2(pj.x - p.position.x, pj.y - p.position.y), 1.0 - exp(-5.0 * delta))
			if temps_phase > 1.2 and not e.has_meta("compte"):
				e.set_meta("compte", true)
				_parler(e, "Un, deux, trois… j'arrive !")
			if temps_phase > 2.4:
				e.remove_meta("compte")
				phase = "poursuit"
				temps_phase = 0.0
		"poursuit":
			if d < ATTRAPE_ENFANT:
				_finir_chat(e, "Touché ! Bien joué !")
				return
			if temps_phase > DUREE_POURSUITE or d > 9.0:
				_finir_chat(e, "Tu cours trop vite ! Bravo !")
				return
			if _visee <= 0.0 or p.etat != "va":
				_visee = 0.3
				p.vitesse_suivre = VITESSE_POURSUITE / 0.8
				p.aller_vers(pj)
				p.duree_etat = 2.0
			p.avancer(delta, pj, Vector2(0, 1))
		"court":
			p.avancer(delta, pj, Vector2(0, 1))
			if p.etat != "va":
				phase = "cache"
				temps_phase = 0.0
		"cache":
			if temps_phase > DUREE_CACHE_MAX:
				var celui := e
				_parler(celui, "Je suis là ! Tu ne m'as pas trouvé !", true)
				celui.rejouir()
				celui.mode = "libre"
				phase = "fin"
				temps_phase = 0.0
				_pause(p, 1.5)
		"fin":
			p.avancer(delta, pj, Vector2(0, 1))
			if temps_phase > 1.5:
				if jeu == "chat":
					parties_chat += 1
				else:
					parties_cache += 1
				e.prochain_jeu = "cache" if jeu == "chat" else "chat"
				e.remove_meta("fatigue")
				jeu = ""
				joueur = -1
				phase = ""
				_pause(p, 2.0)
				e.attente_coucou = 20.0


func _finir_chat(e: Enfant, phrase: String) -> void:
	phase = "fin"
	temps_phase = 0.0
	e.rejouir()
	_son("juste")
	_parler(e, phrase, true)
	_pause(e.promeneur, 1.5)


## Où il court quand elle le poursuit : à l'opposé d'elle, en restant près de l'aire (il tourne autour).
func _point_de_fuite(depuis: Vector2, pj: Vector2) -> Vector2:
	var loin := (depuis - pj).normalized() if depuis.distance_to(pj) > 0.05 else Vector2(1, 0)
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.1, -2.1]:
		var q := depuis + loin.rotated(a) * 2.0
		if q.distance_to(aire.centre) > RAYON_JEU:
			continue
		if carte.libre(q) and carte.ligne_libre(depuis, q):
			return q
	return depuis


func _avancer_cache(i: int, delta: float, pj: Vector2) -> void:
	var e := enfants[i]
	var p := e.promeneur
	if phase == "cache" and i == joueur:
		# Caché : il ne bouge plus ; de temps en temps il se penche pour la regarder et rit tout bas.
		p.vitesse = 0.0
		var vers := atan2(pj.x - p.position.x, pj.y - p.position.y) if pj != Vector2.INF else p.cap
		p.cap = lerp_angle(p.cap, vers, 1.0 - exp(-1.5 * delta))
		if pj != Vector2.INF and p.position.distance_to(pj) < 8.0 and _hasard.randf() < delta * 0.2:
			_son("rire")
	e.sol = village.hauteur_sol(p.position)
	e.suivre_promeneur()


## Où l'enfant `e` va se cacher : derrière un abri du village ou de l'aire, de l'autre côté par rapport
## à elle, à 3,5 à 12 m de lui et près de l'aire ; Vector2.INF s'il n'y en a pas.
func cachette_pour(e: Enfant) -> Vector2:
	var pj := e.promeneur.position
	if joueuse and is_instance_valid(joueuse):
		pj = Vector2(joueuse.global_position.x, joueuse.global_position.z)
	var candidats: Array[Vector2] = []
	var tous: Array[Dictionary] = []
	tous.append_array(village.abris)
	tous.append_array(aire.abris)
	for a: Dictionary in tous:
		var c: Vector2 = a["centre"]
		if c.distance_to(aire.centre) > 12.0:
			continue
		var d := c.distance_to(e.promeneur.position)
		var loin := (c - pj).normalized() if c.distance_to(pj) > 0.1 else Vector2(0, 1)
		var point := c + loin * (float(a["rayon"]) + (0.2 if a["type"] == "buisson" else 0.45))
		point = carte.plus_proche_libre(point, "sol", 1.0)
		if point == Vector2.INF:
			continue
		if d > 3.5 and d < 12.0 and c.distance_to(pj) > 3.5:
			candidats.append(point)
	if candidats.is_empty():
		return Vector2.INF
	return candidats[_hasard.randi() % candidats.size()]


# ---------------------------------------------------------------------------------------
# La nuit : rentrer à la maison, revenir le matin
# ---------------------------------------------------------------------------------------

## La nuit (vrai) : ils rentrent chez eux ; le matin (faux) : ils ressortent. `immediat` : tout de suite.
func regler_nuit(nuit: bool, immediat := false) -> void:
	presents = not nuit
	if nuit:
		arreter_jeu()
	for e in enfants:
		if nuit:
			if e.mode == "poste" and e.poste >= 0:
				aire._liberer(e.poste, e)
			_renoncer(e)
			if immediat:
				e.mode = "maison"
				e.visible = false
			elif e.mode != "maison":
				_parler(e, "Bonne nuit !")
				_attente_parole = 0.0
				_rentrer(e)
		else:
			if immediat:
				e.mode = "libre"
				e.promeneur.placer(aire.centre + Vector2(_hasard.randf_range(-3.0, 3.0), _hasard.randf_range(-1.0, 2.5)))
				_pause(e.promeneur, 1.0)
				e.visible = true
			elif e.mode in ["maison", "rentre"]:
				_sortir(e)
	for e in enfants:
		if e.mode != "maison":
			e.suivre_promeneur()


## Le chemin de l'aire à sa porte : l'entrée de l'aire, le chemin, puis la porte de sa maison.
func chemin_maison(e: Enfant) -> Array[Vector2]:
	var r: Array[Vector2] = [Vector2(15.4, 16.4), Vector2(8.0, 11.0), Vector2(8.0, 4.6)]
	var m := village.maison(int(e.get_meta("maison", 5)))
	if m:
		var porte := m.point_porte()
		var q := carte.plus_proche_libre(Vector2(porte.x, porte.z), "sol", 1.5)
		r.append(q if q != Vector2.INF else Vector2(porte.x, porte.z))
	return r


func _rentrer(e: Enfant) -> void:
	e.mode = "rentre"
	e.temps_mode = 0.0
	e.chemin = chemin_maison(e)
	# On commence à l'étape la plus proche devant lui (il est peut-être déjà sur le chemin).
	e.etape = 0
	_vers_etape(e)


func _sortir(e: Enfant) -> void:
	var c := chemin_maison(e)
	c.reverse()
	if e.mode == "maison":
		e.promeneur.placer(c[0])
		e.etape = 1
	else:
		e.etape = 0
	c.append(aire.centre + Vector2(_hasard.randf_range(-2.5, 2.5), _hasard.randf_range(-1.0, 2.0)))
	e.chemin = c
	e.mode = "sort"
	e.temps_mode = 0.0
	e.visible = true
	_vers_etape(e)


func _vers_etape(e: Enfant) -> void:
	var p := e.promeneur
	var but := e.chemin[e.etape]
	p.vitesse_suivre = 1.3
	p.aller_vers(but)
	p.duree_etat = p.position.distance_to(but) / (p.vitesse_suivre * 0.8) + 5.0


func _avancer_chemin(i: int, delta: float, pj: Vector2, avant: Vector2) -> void:
	var e := enfants[i]
	var p := e.promeneur
	p.avancer(delta, pj, avant)
	var but := e.chemin[e.etape]
	if p.position.distance_to(but) < 0.6 or p.etat != "va":
		e.etape += 1
		if e.etape >= e.chemin.size():
			if e.mode == "rentre":
				e.mode = "maison"
				e.visible = false
			else:
				e.mode = "libre"
				_pause(p, 1.0)
		else:
			_vers_etape(e)
	elif e.temps_mode > 75.0:
		# Bloqué en route (ne devrait pas arriver) : il est chez lui (ou revenu sur l'aire).
		if e.mode == "rentre":
			e.mode = "maison"
			e.visible = false
		else:
			p.placer(e.chemin[e.chemin.size() - 1])
			e.mode = "libre"
			_pause(p, 1.0)
	e.sol = village.hauteur_sol(p.position)
	if e.mode != "maison":
		e.suivre_promeneur()


# ---------------------------------------------------------------------------------------
# Ombres douces, sons
# ---------------------------------------------------------------------------------------

func _construire_ombres() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.3, 0.22, 0.3, 0.42))
	g.set_color(1, Color(0.3, 0.22, 0.3, 0.0))
	g.add_point(0.55, Color(0.3, 0.22, 0.3, 0.24))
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
	mm.instance_count = enfants.size()
	var demi := village.cote * 0.5 + 2.0
	mm.custom_aabb = AABB(Vector3(-demi, -2.0, -demi), Vector3(demi * 2.0, 4.0, demi * 2.0))
	_ombres = MultiMeshInstance3D.new()
	_ombres.name = "Ombres"
	_ombres.multimesh = mm
	_ombres.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ombres)


func _poser_ombres() -> void:
	if _ombres == null:
		return
	var mm := _ombres.multimesh
	for i in enfants.size():
		var e := enfants[i]
		var taille := 0.0 if (not e.visible or e.mode == "maison") else 0.62
		var p := e.global_position
		var y := village.hauteur_sol(Vector2(p.x, p.z)) + 0.012
		if e.mode == "poste" and p.y > y + 0.5:
			taille *= 0.75  # en haut du toboggan : une ombre plus petite au sol
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(taille, 1.0, taille) if taille > 0.0 else Vector3.ONE * 0.001),
				Vector3(p.x, y, p.z)))


func _son(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)
