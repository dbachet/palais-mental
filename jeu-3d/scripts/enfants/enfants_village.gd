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
##   ralentit de plus en plus (il se laisse attraper) ; près de lui, « Touché ! ». Il recule un peu ; le
##   bouton propose « Je reste le chat ! » quelques secondes. Sinon c'est lui le chat : il compte, puis
##   marche vers elle sans courir et la touche à distance amicale en riant, ou abandonne en riant au bout
##   de DUREE_POURSUITE s ou si elle court loin (« Tu cours trop vite ! »).
## - « Jouer à cache-cache » (retours iPad) : un voile « les yeux fermés » compte jusqu'à 10 pendant
##   qu'il marche vers une vraie cachette (Cachettes : derrière une maison, un tronc, un rocher, un
##   buisson ; aucun point de son corps vu d'elle ni de la caméra) et s'y accroupit ; il passe la tête de
##   temps en temps en riant ; près de lui, « Trouvé ! » ; pas trouvé en DUREE_CACHE_MAX s, il revient.
## - « Je me cache ! » : c'est lui qui compte, dos tourné ; puis il fouille deux cachettes près d'elle
##   (« Pas là… ») et, au bout de DUREE_FOUILLE s ou s'il la voit, vient la trouver par le chemin
##   (« Trouvée ! »). Elle part trop loin (LOIN_DU_JEU, LOIN_CACHE m) ou le jeu dure trop : il arrête
##   gentiment (« On rejoue plus tard ? ») et revient sur l'aire. Chaque étape a sa durée maximale.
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
## Chat : elle l'attrape (sans bouton) à moins de ATTRAPE m. Quand c'est lui le chat (retours iPad : « jouer
## à chat fait peur »), il marche vers elle à VITESSE_POURSUITE m/s en riant, s'arrête à DISTANCE_AMICALE m
## et la touche de la main ; au bout de DUREE_POURSUITE s, il abandonne en riant. Après « Touché ! », elle a
## DUREE_CHOIX s pour dire « Je reste le chat ! ».
const ATTRAPE := 0.85
const DISTANCE_AMICALE := 1.1
const DUREE_POURSUITE := 8.0
const VITESSE_POURSUITE := 1.0
const DUREE_CHOIX := 3.0
const RECUL_CHAT := 2.6
const PORTEE_TROUVER := 2.2
const DUREE_CACHE_MAX := 60.0
## Chat : il court au plus loin de RAYON_JEU m du centre de l'aire.
const RAYON_JEU := 7.5
## Elle est à plus de LOIN_DU_JEU m de lui à chat, ou de LOIN_CACHE m de sa cachette : il le dit gentiment
## (« On rejoue plus tard ? ») et le jeu s'arrête ; aucun jeu ne dure plus de DUREE_JEU_MAX s.
const LOIN_DU_JEU := 18.0
const LOIN_CACHE := 28.0
const DUREE_JEU_MAX := 150.0
## Cache-cache (il se cache) : sa vitesse (m/s) jusqu'à sa cachette, la hauteur de sa tête assis par terre
## (m, avec une marge), et la durée d'un coucou hors de sa cachette.
const VITESSE_CACHER := 1.7
const HAUT_CACHE := 0.72
const PERIODE_COUCOU := 5.0
## Cache-cache (elle se cache) : il compte (un nombre toutes les RYTHME_COMPTE_ENFANT s), fouille deux
## cachettes à VITESSE_CHERCHE m/s (au plus DUREE_FOUILLE s), puis vient la trouver où qu'elle soit (au plus
## DUREE_CHERCHE_MAX s) ; « Trouvée ! » à moins de PORTEE_TROUVEE m.
const RYTHME_COMPTE_ENFANT := 1.0
const VITESSE_CHERCHE := 1.3
const DUREE_FOUILLE := 10.0
## Loin d'elle, il accourt (m/s).
const VITESSE_ACCOURIR := 2.0
const DUREE_CHERCHE_MAX := 90.0
const PORTEE_TROUVEE := 1.6
## Hauteur des yeux (m) au-dessus des pieds (la joueuse et les enfants).
const HAUTEUR_YEUX := 0.8
const TEXTES := {"chat": "Jouer à chat", "cache": "Jouer à cache-cache", "cherche": "Je me cache !", "touche": "Touché !",
		"trouve": "Trouvé !", "reste": "Je reste le chat !"}
const BONJOURS: PackedStringArray = ["Coucou !", "Salut !", "Tu viens jouer ?", "Bonjour !"]
const BRAVOS: PackedStringArray = ["Bravo !", "Trop bien !", "Youpi !", "Super glissade !"]

## Cache-cache (il se cache) : elle compte les yeux fermés ; `nombre` de 1 à 10 (Principal montre un voile
## et le nombre), 0 : elle ouvre les yeux.
signal compte_joueuse(nombre: int)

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
## Retours iPad : parties où elle s'est cachée, fois où il l'a trouvée, cachettes fouillées, parties
## arrêtées gentiment, « Touché ! » d'elle, coucous hors de la cachette ; temps du jeu en cours (s).
var parties_cherche := 0
var trouvees := 0
var fouilles := 0
var parties_arretees := 0
var touches := 0
var coucous := 0
var temps_jeu := 0.0
var tours := 0
var applaudissements := 0

var _ombres: MultiMeshInstance3D
var _hasard := RandomNumberGenerator.new()
## Postes de l'aire réservés par un enfant qui y va : indice du poste -> Enfant.
var _reserves := {}
var _attente_parole := 0.0
var _visee := 0.0
var _dernier_mot := ""
## Cache-cache : les vraies cachettes du village, celle qu'il a prise et le centre de ce qui le cache, les
## cachettes qu'il fouille, son temps loin d'elle, et le compte (elle compte les yeux fermés).
var _cachettes: Cachettes
var _cachette := Vector2.INF
var _ecran := Vector2.INF
var _lieux: Array[Vector2] = []
var _loin := 0.0
var _compte := 0
var _temps_compte := 0.0
var _rythme_compte := 0.8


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
			"rentre", "sort", "revient":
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
	e.suivre_promeneur(delta)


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
		if jeu == "chat" and phase == "choix" and d < 8.0:
			return {"indice": joueur, "distance": d, "texte": TEXTES["reste"]}
		# (Pas de « Trouvé ! » pendant qu'elle compte les yeux fermés.)
		if jeu == "cache" and phase in ["court", "cache"] and _compte == 0 and d < PORTEE_TROUVER:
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
		if e.visible and (e.mode == "libre" or (e.mode == "cache" and i == joueur and jeu == "cache")):
			r.append({"type": "enfant", "indice": i, "position": e.point_tete()})
	return r


## Le bouton pour l'enfant `k` : son jeu, ou « Touché ! », « Je reste le chat ! », « Trouvé ! ».
func interagir(k: int) -> bool:
	if not presents or k < 0 or k >= enfants.size():
		return false
	if jeu != "":
		if k != joueur:
			return false
		if jeu == "chat" and phase == "fuit":
			_attrape()
			return true
		if jeu == "chat" and phase == "choix":
			_rester_chat()
			return true
		if jeu == "cache" and phase in ["court", "cache"]:
			_trouve()
			return true
		return false
	var e := enfants[k]
	if e.mode != "libre":
		return false
	return jouer(k, e.prochain_jeu)


## Commence le jeu `quoi` avec l'enfant `k` : « chat » (elle est le chat), « cache » (il se cache, elle
## compte les yeux fermés) ou « cherche » (elle se cache, il compte puis la cherche).
func jouer(k: int, quoi: String) -> bool:
	var e := enfants[k]
	if e.mode == "poste" and e.poste >= 0:
		aire._liberer(e.poste, e)  # (il était sur un jeu : il en descend d'abord)
	e.accroupir(false)
	_renoncer(e)
	e.mode = "libre"
	jeu = quoi
	joueur = k
	temps_phase = 0.0
	temps_jeu = 0.0
	_visee = 0.0
	_loin = 0.0
	_attente_parole = 0.0
	var pj := _place_joueuse()
	match quoi:
		"cache":
			if not _partir_se_cacher(e, pj):
				jeu = ""
				return jouer(k, "chat")
			phase = "court"
			e.mode = "cache"
			_parler(e, "Ferme les yeux et compte jusqu'à dix !", true)
			_son("rire")
			_compte = 0
			_temps_compte = 0.0
			compte_joueuse.emit(1)
			_compte = 1
		"cherche":
			phase = "compte_enfant"
			e.mode = "cache"
			_compte = 0
			_parler(e, "D'accord ! Je compte jusqu'à dix, cache-toi !", true)
			_son("rire")
			var p := e.promeneur
			p.aller_vers(p.position)
			p.vitesse = 0.0
			# Il se tourne de l'autre côté (les yeux fermés, il ne regarde pas où elle va).
			if pj != Vector2.INF:
				p.cap = atan2(p.position.x - pj.x, p.position.y - pj.y)
		_:
			phase = "fuit"
			_parler(e, "C'est toi le chat ! Attrape-moi !", true)
			_son("rire")
	return true


## « Touché ! » : il rit ; elle peut choisir de rester le chat (« Je reste le chat ! ») ; sinon, c'est lui.
func _attrape() -> void:
	var e := enfants[joueur]
	phase = "choix"
	temps_phase = 0.0
	# Il recule de quelques pas en riant (une vraie poursuite, de loin, plutôt qu'un « Touché ! » collé).
	var p := e.promeneur
	var pj := _place_joueuse()
	var recul := p.position
	if pj != Vector2.INF:
		var loin := (p.position - pj).normalized() if p.position.distance_to(pj) > 0.05 else Vector2(1, 0)
		for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
			var q := pj + loin.rotated(a) * RECUL_CHAT
			if carte.libre(q) and carte.ligne_libre(p.position, q):
				recul = q
				break
	p.vitesse_suivre = 0.9 / 0.8
	p.aller_vers(recul)
	p.duree_etat = 4.0
	e.rejouir()
	_son("rire")
	touches += 1
	_parler(e, "Touché ! À moi d'être le chat ?", true)


## Elle veut rester le chat : il repart en riant.
func _rester_chat() -> void:
	var e := enfants[joueur]
	phase = "fuit"
	temps_phase = 0.0
	e.remove_meta("fatigue")
	_son("rire")
	_parler(e, "D'accord ! Attrape-moi encore !", true)


func _trouve() -> void:
	var e := enfants[joueur]
	e.accroupir(false)
	e.mode = "libre"
	phase = "fin"
	temps_phase = 0.0
	compte_joueuse.emit(0)
	e.rejouir()
	_son("juste")
	_parler(e, "Tu m'as trouvé ! Bravo !", true)
	_pause(e.promeneur, 1.5)


## Arrête le jeu en cours gentiment (elle entre dans une maison, la nuit tombe) : l'enfant se relève, dit
## `phrase` (rien si vide) et revient sur l'aire.
func arreter_jeu(phrase := "On rejoue plus tard ?") -> void:
	if jeu == "":
		return
	var e := enfants[joueur]
	compte_joueuse.emit(0)
	e.accroupir(false)
	e.remove_meta("fatigue")
	if phrase != "":
		_attente_parole = 0.0
		_parler(e, phrase)
	jeu = ""
	joueur = -1
	phase = ""
	parties_arretees += 1
	e.prochain_jeu = _jeu_suivant(e.prochain_jeu)
	_revenir(e)


func _jeu_suivant(quoi: String) -> String:
	match quoi:
		"chat":
			return "cache"
		"cache":
			return "cherche"
	return "chat"


## Après un jeu : sur l'aire, il reprend sa promenade ; loin d'elle, il y revient à pied par les passages.
func _revenir(e: Enfant) -> void:
	e.mode = "libre"
	_pause(e.promeneur, 1.0)
	if aire.sur_le_sol(e.promeneur.position, 2.0):
		return
	var c := carte.chemin(e.promeneur.position, aire.centre + Vector2(_hasard.randf_range(-2.0, 2.0), _hasard.randf_range(-1.0, 2.0)))
	if c.is_empty():
		e.promeneur.placer(aire.centre)
		return
	e.chemin.clear()
	for q in c:
		e.chemin.append(q)
	e.etape = 0
	e.mode = "revient"
	e.temps_mode = 0.0
	_vers_etape(e)


func _place_joueuse() -> Vector2:
	if joueuse and is_instance_valid(joueuse) and joueuse.is_inside_tree():
		return Vector2(joueuse.global_position.x, joueuse.global_position.z)
	return Vector2.INF


## Ses yeux et la caméra (monde) : ce qu'il ne faut pas voir d'une vraie cachette.
func yeux() -> Array[Vector3]:
	var r: Array[Vector3] = []
	var pj := _place_joueuse()
	if pj != Vector2.INF:
		r.append(Vector3(pj.x, joueuse.global_position.y + HAUTEUR_YEUX, pj.y))
	if camera and is_instance_valid(camera) and camera.is_inside_tree():
		r.append(camera.global_position)
	return r


func _avancer_jeu(delta: float, pj: Vector2) -> void:
	var e := enfants[joueur]
	var p := e.promeneur
	temps_phase += delta
	temps_jeu += delta
	_visee -= delta
	if pj == Vector2.INF:
		arreter_jeu("")
		return
	var d := p.position.distance_to(pj)
	# Elle est partie loin : jamais de jeu cassé sans rien dire. À chat et quand il se cache, il le dit
	# gentiment et revient sur l'aire ; quand il cherche, il vient la trouver (plus bas), sauf si elle a
	# quitté les abords de l'aire (plus de LOIN_CACHE m de son centre).
	var trop_loin := pj.distance_to(aire.centre) > LOIN_CACHE if jeu == "cherche" \
			else d > (LOIN_CACHE if jeu == "cache" else LOIN_DU_JEU)
	_loin = _loin + delta if trop_loin else 0.0
	if _loin > 2.5 or temps_jeu > DUREE_JEU_MAX:
		arreter_jeu()
		return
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
					_parler(e, "Je suis là ! Attrape-moi !")
			if vitesse <= 0.0:
				p.aller_vers(p.position)
				p.vitesse = move_toward(p.vitesse, 0.0, delta * 4.0)
				p.cap = lerp_angle(p.cap, atan2(pj.x - p.position.x, pj.y - p.position.y), 1.0 - exp(-4.0 * delta))
				if temps_phase > 16.0 and not e.has_meta("fatigue"):
					e.set_meta("fatigue", true)
					_parler(e, "Pfiou, je suis fatigué ! Viens me toucher !")
			elif _visee <= 0.0 or p.etat != "va":
				_visee = 0.4
				p.vitesse_suivre = vitesse / 0.8
				p.aller_vers(_point_de_fuite(p.position, pj))
				p.duree_etat = 2.0
			if vitesse > 0.0 and _hasard.randf() < delta * 0.25:
				_son("rire")
			p.avancer(delta, pj, Vector2(0, 1))
		"choix":
			# « Je reste le chat ! » ou, au bout de DUREE_CHOIX s, c'est lui le chat (il recule d'abord).
			if p.etat == "va" and temps_phase > 0.6:
				p.avancer(delta, pj, Vector2(0, 1))
			else:
				p.vitesse = move_toward(p.vitesse, 0.0, delta * 3.0)
				if temps_phase > 0.6:
					p.cap = lerp_angle(p.cap, atan2(pj.x - p.position.x, pj.y - p.position.y), 1.0 - exp(-5.0 * delta))
			if temps_phase > DUREE_CHOIX:
				phase = "compte"
				temps_phase = 0.0
				_attente_parole = 0.0
				_parler(e, "Un, deux, trois… j'arrive !")
		"compte":
			p.vitesse = move_toward(p.vitesse, 0.0, delta * 3.0)
			p.cap = lerp_angle(p.cap, atan2(pj.x - p.position.x, pj.y - p.position.y), 1.0 - exp(-5.0 * delta))
			if temps_phase > 1.6:
				phase = "poursuit"
				temps_phase = 0.0
				_son("rire")
		"poursuit":
			# Il marche vers elle en riant et s'arrête à un bras d'elle : « Touché ! » de la main.
			if d < DISTANCE_AMICALE + 0.15:
				e.rejouir()
				_finir_chat(e, "Touché ! Hi hi ! Bien joué !")
				return
			if temps_phase > DUREE_POURSUITE or d > 9.0:
				_finir_chat(e, "Tu cours trop vite ! Bravo !")
				return
			if _visee <= 0.0 or p.etat != "va":
				_visee = 0.3
				p.vitesse_suivre = VITESSE_POURSUITE / 0.8
				p.aller_vers(pj + (p.position - pj).normalized() * DISTANCE_AMICALE)
				p.duree_etat = 2.0
			if _attente_parole <= 0.0 and temps_phase > 1.0:
				_parler(e, "Hi hi ! Je vais t'attraper !")
				_attente_parole = 4.0
			p.avancer(delta, pj, Vector2(0, 1))
		"court":
			# Il court à sa cachette pendant qu'elle compte, les yeux fermés.
			_compter(delta)
			if _suivre_chemin(e, delta, pj) or temps_phase > 25.0:
				phase = "cache"
				temps_phase = 0.0
				if p.position.distance_to(_cachette) < 0.3:
					p.position = _cachette
				p.vitesse = 0.0
				e.accroupir(true)
				p.cap = atan2(_ecran.x - p.position.x, _ecran.y - p.position.y) if _ecran != Vector2.INF else p.cap
		"cache":
			_compter(delta)
			_avancer_cachette(e, delta, pj)
			if temps_phase > DUREE_CACHE_MAX:
				e.accroupir(false)
				_parler(e, "Je suis là ! Tu ne m'as pas trouvé !", true)
				e.rejouir()
				e.mode = "libre"
				phase = "fin"
				temps_phase = 0.0
				_pause(p, 1.5)
		"compte_enfant":
			# Il compte tout haut, tourné de l'autre côté ; elle a dix secondes pour se cacher.
			p.vitesse = 0.0
			var n := int(temps_phase / RYTHME_COMPTE_ENFANT) + 1
			if n != _compte and n <= 10:
				_compte = n
				_attente_parole = 0.0
				_parler(e, "%d…" % n)
			if temps_phase > RYTHME_COMPTE_ENFANT * 10.0 + 0.4:
				phase = "cherche"
				temps_phase = 0.0
				_attente_parole = 0.0
				_parler(e, "Prête ou pas, j'arrive !", true)
				_son("rire")
				_lieux_a_fouiller(e, pj)
		"cherche":
			# Il fouille deux cachettes près de lui (« Pas là… ») ; s'il la voit, il y va.
			if _la_voit(e, pj, 7.0) or _lieux.is_empty() or temps_phase > DUREE_FOUILLE:
				phase = "vient"
				temps_phase = 0.0
				_visee = 0.0
				if _attente_parole <= 0.0 or _la_voit(e, pj, 7.0):
					_attente_parole = 0.0
					_parler(e, "Je vais te trouver !")
			elif _suivre_chemin(e, delta, pj):
				_lieux.remove_at(0)
				fouilles += 1
				_attente_parole = 0.0
				_parler(e, "Pas là…")
				if not _lieux.is_empty():
					_vers_chemin(e, _lieux[0], VITESSE_CHERCHE)
		"vient":
			# Il vient la trouver où qu'elle soit (par les passages, le chemin refait quand elle bouge).
			if d < PORTEE_TROUVEE:
				_trouvee(e)
				return
			if temps_phase > DUREE_CHERCHE_MAX:
				arreter_jeu("Je ne te trouve pas… On rejoue plus tard ?")
				return
			if _visee <= 0.0:
				_visee = 1.2
				var but := pj + (p.position - pj).normalized() * (PORTEE_TROUVEE * 0.6)
				if not _vers_chemin(e, but, VITESSE_CHERCHE if d < 6.0 else VITESSE_ACCOURIR):
					_vers_chemin(e, pj, VITESSE_CHERCHE)
			_suivre_chemin(e, delta, pj)
		"fin":
			p.avancer(delta, pj, Vector2(0, 1))
			if temps_phase > 1.5:
				match jeu:
					"chat":
						parties_chat += 1
					"cache":
						parties_cache += 1
					_:
						parties_cherche += 1
				e.prochain_jeu = _jeu_suivant(jeu)
				e.remove_meta("fatigue")
				jeu = ""
				joueur = -1
				phase = ""
				e.attente_coucou = 20.0
				_revenir(e)


func _finir_chat(e: Enfant, phrase: String) -> void:
	phase = "fin"
	temps_phase = 0.0
	if not e.est_joyeux():
		e.rejouir()
	_son("juste")
	_parler(e, phrase, true)
	_pause(e.promeneur, 1.5)


## « Trouvée ! » : il l'a trouvée, il saute de joie.
func _trouvee(e: Enfant) -> void:
	phase = "fin"
	temps_phase = 0.0
	trouvees += 1
	var pj := _place_joueuse()
	if pj != Vector2.INF:
		e.promeneur.cap = atan2(pj.x - e.promeneur.position.x, pj.y - e.promeneur.position.y)
	e.mode = "libre"
	e.rejouir()
	_son("juste")
	_attente_parole = 0.0
	_parler(e, "Trouvée ! Hi hi ! Bien cachée !", true)
	_pause(e.promeneur, 1.5)


## Elle compte, les yeux fermés (le voile de Principal) : un nombre tous les `_rythme_compte` s ; le voile
## s'en va à « dix » quand il est caché (au plus quelques secondes de plus s'il court encore).
func _compter(delta: float) -> void:
	if _compte <= 0:
		return
	_temps_compte += delta
	if _temps_compte < _rythme_compte:
		return
	_temps_compte = 0.0
	if _compte < 10:
		_compte += 1
		compte_joueuse.emit(_compte)
	elif phase == "cache" or _compte > 14:
		_compte = 0
		compte_joueuse.emit(0)
	else:
		_compte += 1  # « dix… » : il arrive à sa cachette


## Caché : assis derrière sa cachette ; de temps en temps il se lève, se penche pour la regarder et rit
## tout bas, puis se rassied.
func _avancer_cachette(e: Enfant, delta: float, pj: Vector2) -> void:
	var p := e.promeneur
	p.vitesse = 0.0
	var cycle := fmod(temps_phase, PERIODE_COUCOU)
	var dehors := cycle > PERIODE_COUCOU - 1.4 and _compte == 0
	if dehors and e.accroupi:
		e.accroupir(false)
		coucous += 1
		if pj != Vector2.INF and p.position.distance_to(pj) < 9.0:
			_son("rire")
	elif not dehors and not e.accroupi and cycle < 0.5:
		e.accroupir(true)
		p.position = _cachette
	if dehors and _ecran != Vector2.INF:
		# Un pas de côté, la tête qui dépasse, tournée vers elle.
		var cote := (_cachette - _ecran).normalized().rotated(PI * 0.5)
		p.position = _cachette.lerp(_cachette + cote * 0.35, clampf((cycle - (PERIODE_COUCOU - 1.4)) / 0.3, 0.0, 1.0))
		if pj != Vector2.INF:
			p.cap = lerp_angle(p.cap, atan2(pj.x - p.position.x, pj.y - p.position.y), 1.0 - exp(-6.0 * delta))


## Où il va se cacher : une vraie cachette (Cachettes) qu'on ne voit ni de ses yeux ni de la caméra, de
## l'autre côté d'un buisson, d'un tronc, d'un rocher ou d'une maison, à 4–16 m de marche ; il y va par les
## passages. Faux s'il n'y en a pas.
func _partir_se_cacher(e: Enfant, pj: Vector2) -> bool:
	var c := cachette_pour(e)
	if c.is_empty():
		return false
	_cachette = c["point"]
	_ecran = c["centre"]
	var vers := _vers_chemin(e, _cachette, VITESSE_CACHER)
	# Elle compte plus ou moins vite selon le chemin (dix nombres le temps qu'il arrive).
	var l := carte.longueur_chemin(e.promeneur.position, _cachette)
	_rythme_compte = clampf(l / (VITESSE_CACHER * 0.8) / 9.0, 0.6, 1.0)
	return vers


## La cachette de l'enfant `e` : { point, abri, centre } (Cachettes.choisir), ou {} s'il n'y en a pas.
func cachette_pour(e: Enfant) -> Dictionary:
	if _cachettes == null:
		_cachettes = Cachettes.du_village(village)
	var y := yeux()
	if y.is_empty():
		return {}
	return _cachettes.choisir(carte, e.promeneur.position, y, HAUT_CACHE, 0.26, 4.0, 16.0, aire.centre, 15.0, _hasard)


## Les cachettes qu'il fouille d'abord (deux, à moins de 8 m de lui ; la plus loin d'elle d'abord).
func _lieux_a_fouiller(e: Enfant, pj: Vector2) -> void:
	_lieux.clear()
	if _cachettes == null:
		_cachettes = Cachettes.du_village(village)
	var places := _cachettes.places(carte, e.promeneur.position, e.promeneur.position, 8.0)
	places.shuffle()
	for place in places:
		var q: Vector2 = place["point"]
		if q.distance_to(e.promeneur.position) > 2.5 and _lieux.size() < 2 \
				and _lieux.all(func(x: Vector2) -> bool: return x.distance_to(q) > 3.0):
			_lieux.append(q)
	if pj != Vector2.INF:
		_lieux.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(pj) > b.distance_to(pj))
	if not _lieux.is_empty():
		_vers_chemin(e, _lieux[0], VITESSE_CHERCHE)


## Vrai s'il la voit, à moins de `portee` m (rien entre ses yeux et elle).
func _la_voit(e: Enfant, pj: Vector2, portee: float) -> bool:
	if pj == Vector2.INF or e.promeneur.position.distance_to(pj) > portee:
		return false
	if _cachettes == null:
		_cachettes = Cachettes.du_village(village)
	var oeil := Vector3(e.promeneur.position.x, e.sol + HAUTEUR_YEUX, e.promeneur.position.y)
	var une: Array[Vector3] = [oeil]
	return _cachettes.vu(une, Cachettes.points_corps(pj, joueuse.global_position.y, 1.0, 0.2, oeil))


## Il part vers `but` par les passages, à `vitesse` m/s ; faux s'il n'y a pas de chemin.
func _vers_chemin(e: Enfant, but: Vector2, vitesse: float) -> bool:
	var c := carte.chemin(e.promeneur.position, but)
	if c.is_empty():
		return false
	e.chemin.clear()
	for q in c:
		e.chemin.append(q)
	e.etape = 0
	var p := e.promeneur
	p.vitesse_suivre = vitesse / 0.8
	p.aller_vers(e.chemin[0])
	p.duree_etat = p.position.distance_to(e.chemin[0]) / vitesse + 4.0
	return true


## Un pas le long de son chemin ; vrai quand il est au bout.
func _suivre_chemin(e: Enfant, delta: float, pj: Vector2) -> bool:
	var p := e.promeneur
	if e.etape >= e.chemin.size():
		p.vitesse = move_toward(p.vitesse, 0.0, delta * 3.0)
		return true
	p.avancer(delta, pj, Vector2(0, 1))
	var but := e.chemin[e.etape]
	var dernier := e.etape == e.chemin.size() - 1
	if p.position.distance_to(but) < (0.13 if dernier else 0.3) or p.etat != "va":
		e.etape += 1
		if e.etape >= e.chemin.size():
			return true
		var suivant := e.chemin[e.etape]
		p.aller_vers(suivant)
		p.duree_etat = p.position.distance_to(suivant) / maxf(p.vitesse_suivre * 0.8, 0.1) + 4.0
	return false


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


func _avancer_cache(i: int, delta: float, _pj: Vector2) -> void:
	var e := enfants[i]
	var p := e.promeneur
	if i != joueur:
		# (Ne devrait pas arriver : un enfant en jeu sans jeu.) Il reprend sa promenade.
		e.accroupir(false)
		e.mode = "libre"
	e.sol = village.hauteur_sol(p.position)
	e.suivre_promeneur(delta)


# ---------------------------------------------------------------------------------------
# La nuit : rentrer à la maison, revenir le matin
# ---------------------------------------------------------------------------------------

## La nuit (vrai) : ils rentrent chez eux ; le matin (faux) : ils ressortent. `immediat` : tout de suite.
func regler_nuit(nuit: bool, immediat := false) -> void:
	presents = not nuit
	if nuit:
		arreter_jeu("")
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
		e.suivre_promeneur(delta)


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
