class_name Promeneur
extends RefCounted
## Le « cerveau » d'une petite créature qui se promène (lot 6 de la feuille de route 2, les animaux du
## village ; fait pour resservir aux petits monstres gentils de la nuit, lot 7, et aux enfants, lot 9).
## Il ne dessine rien et ne touche pas à la physique : tout se passe vu de dessus (x, z), sur une
## CartePassage. Le nœud qui le possède lit `position`, `cap`, `vitesse`, `etat`, `geste` et `regard`
## après chaque avancer(), et pose son corps en conséquence.
##
## États :
## - « pause » : immobile, avec un `geste` tiré au hasard dans `gestes` (s'asseoir, renifler, picorer…),
##   pendant 2 à 6 s ; puis un nouveau but au hasard dans son domaine (`domaine_centre`, `domaine_rayon`),
##   atteignable en ligne droite ;
## - « marche » : va vers `but` ; si le pas suivant tombe sur une case interdite, il essaie des directions
##   de plus en plus écartées (contournement), sinon il s'arrête et choisit un autre but ;
## - « regarde » : la joueuse est à moins de `distance_regard` m : il s'arrête et la regarde (`regard`),
##   en gardant son geste calme ;
## - « suit » : (suivre(), après une caresse) il la suit quelques secondes, un peu derrière elle ;
## - « va » : (aller_vers()) il va vers un point donné (des miettes pour les canards), puis s'y arrête ;
## - avec un `meneur` (les canetons derrière leur mère), il suit le meneur à `ecart_meneur` m.
## Toujours : il ne la gêne jamais. Aucun corps physique ; si elle s'approche à moins de `espace_joueuse`
## m, il glisse doucement de côté. Il s'écarte aussi des autres promeneurs (`voisins`).
## Il ne sort jamais des cases de son milieu (« sol » : LIBRE ; « eau » : EAU, pour les canards).
## - « dort » : (coucher(), la nuit, lot 7) il rentre à son coin, s'y couche (geste « dort ») et ne bouge
##   plus, sauf pour s'écarter d'elle ou d'un voisin ; reveiller() le remet en pause.

## Gestes calmes possibles (le nœud qui le possède sait les jouer).
var gestes: PackedStringArray = ["renifle"]
var carte: CartePassage
var milieu := "sol"
var position := Vector2.ZERO
## Cap (radians) : comme rotation.y d'un Node3D qui regarde vers +Z (direction (sin cap, cos cap)).
var cap := 0.0
## Vitesse actuelle (m/s), lissée.
var vitesse := 0.0
var vitesse_marche := 0.5
var vitesse_suivre := 1.4
## Rayon de son corps (m), pour s'écarter des voisins.
var rayon := 0.2
var domaine_centre := Vector2.ZERO
var domaine_rayon := 8.0
var distance_regard := 2.4
var espace_joueuse := 0.55
## Curieux : quand elle est là, il s'approche jusqu'à `distance_curiosite` m (les canards viennent au bord).
var curieux := false
var distance_curiosite := 0.9
## Quand il la suit : à cette distance (m) de côté.
var distance_suivre := 0.75
var etat := "pause"
var geste := ""
## Ce qu'il regarde (x, z), ou Vector2.INF.
var regard := Vector2.INF
var but := Vector2.INF
var meneur: Promeneur
var ecart_meneur := 0.45
var voisins: Array[Promeneur] = []
var hasard := RandomNumberGenerator.new()
## Temps passé dans l'état (s), et durée voulue (pause, suivre).
var temps_etat := 0.0
var duree_etat := 3.0
## Vrai si le dernier pas a été dévié (contournement) : les tests le comptent.
var devie := false
## La nuit (lot 7) : vrai une fois couché à son coin (coucher()).
var dort := false
var _va_dormir := false

var _vitesse_voulue := 0.0
## Vrai quand il rentre se coucher (il marche, sans courir).
var _vitesse_dodo := false
var _geste_arrivee := ""
var _attente_suivre := 0.0


func _init(c: CartePassage = null, graine := 0) -> void:
	carte = c
	hasard.seed = graine
	duree_etat = hasard.randf_range(0.5, 3.0)


## Pose le promeneur en `p` (ramené sur la case convenable la plus proche).
func placer(p: Vector2) -> void:
	position = p
	if carte and not carte.libre(p, milieu):
		var q := carte.plus_proche_libre(p, milieu, 4.0)
		if q != Vector2.INF:
			position = q


## Après une caresse : la suit pendant `duree` s, après `attente` s sur place.
func suivre(duree := 6.0, attente := 0.0) -> void:
	_changer("suit", duree + attente)
	_attente_suivre = attente


## Va vers `p` (puis s'y arrête en faisant `geste_arrivee`).
func aller_vers(p: Vector2, geste_arrivee := "") -> void:
	but = p
	_changer("va", 8.0)
	_geste_arrivee = geste_arrivee


## La nuit (lot 7) : il va se coucher à `lieu` (ramené sur une case convenable), puis dort.
func coucher(lieu: Vector2) -> void:
	if dort or _va_dormir:
		return
	var q := carte.plus_proche_libre(lieu, milieu, 3.0) if carte else lieu
	_va_dormir = true
	if q == Vector2.INF or q.distance_to(position) < 0.2:
		_endormir()
		return
	aller_vers(q, "dort")
	duree_etat = position.distance_to(q) / maxf(vitesse_suivre * 0.5, 0.1) + 4.0
	_vitesse_dodo = true


## Le matin : il se réveille (pause, puis il reprend sa promenade).
func reveiller() -> void:
	if not dort and not _va_dormir:
		return
	dort = false
	_va_dormir = false
	_vitesse_dodo = false
	_changer("pause", hasard.randf_range(0.5, 2.5))


func _endormir() -> void:
	_va_dormir = false
	_vitesse_dodo = false
	dort = true
	_changer("dort", 0.0, "dort")


## Un pas de `delta` s. `joueuse` : sa position (x, z) ; `avant_joueuse` : où elle regarde (x, z, unité).
func avancer(delta: float, joueuse := Vector2.INF, avant_joueuse := Vector2(0, 1)) -> void:
	if delta <= 0.0:
		return
	temps_etat += delta
	devie = false
	var d_joueuse := position.distance_to(joueuse) if joueuse != Vector2.INF else INF
	if dort:
		regard = Vector2.INF
		vitesse = move_toward(vitesse, 0.0, delta * 3.0)
		_ecarter(delta, d_joueuse, joueuse)
		return
	var cible := Vector2.INF
	var vit := 0.0
	regard = Vector2.INF
	match etat:
		"suit":
			if temps_etat > duree_etat or d_joueuse > 7.0:
				_changer("regarde" if d_joueuse < distance_regard else "pause", hasard.randf_range(2.0, 4.0))
			elif temps_etat < _attente_suivre:
				regard = joueuse  # d'abord la joie, sur place
			else:
				# À côté d'elle (le côté où il est déjà), un peu en arrière : jamais entre elle et la caméra.
				var cote := Vector2(avant_joueuse.y, -avant_joueuse.x)
				if (position - joueuse).dot(cote) < 0.0:
					cote = -cote
				cible = joueuse + cote * distance_suivre - avant_joueuse * 0.2
				vit = vitesse_suivre if position.distance_to(cible) > 0.2 else 0.0
				regard = joueuse
		"va":
			if position.distance_to(but) < 0.12 or temps_etat > duree_etat:
				if _va_dormir:
					_endormir()
					return
				_changer("pause", hasard.randf_range(1.5, 3.0), _geste_arrivee)
			else:
				cible = but
				vit = maxf(vitesse_marche, vitesse_suivre * 0.5) if _vitesse_dodo else vitesse_suivre * 0.8
	if etat in ["pause", "marche", "regarde"]:
		if meneur:
			# Derrière son meneur (les canetons), sans jamais se poser sur lui.
			var derriere := meneur.position - Vector2(sin(meneur.cap), cos(meneur.cap)) * ecart_meneur
			if position.distance_to(derriere) > 0.15:
				cible = derriere
				vit = clampf(position.distance_to(derriere) * 2.0, 0.0, maxf(meneur.vitesse * 1.3, vitesse_marche))
				if etat != "marche":
					_changer("marche", 1.0)
			elif etat == "marche":
				_changer("pause", 1.0, meneur.geste if meneur.etat == "pause" else _geste_au_hasard())
			if d_joueuse < distance_regard and meneur.etat == "regarde":
				regard = joueuse
		elif d_joueuse < distance_regard:
			if etat != "regarde":
				_changer("regarde", 0.0, geste if geste in ["assis", "couche"] else "")
			regard = joueuse
			if curieux and d_joueuse > distance_curiosite + 0.15:
				# Curieux (les canards) : il vient vers elle, autant que son milieu le permet.
				cible = joueuse + (position - joueuse).normalized() * distance_curiosite
				vit = vitesse_marche
		elif etat == "regarde" and d_joueuse > distance_regard + 0.5:
			_changer("pause", hasard.randf_range(0.5, 1.5))
		elif etat == "pause" and temps_etat > duree_etat:
			_nouveau_but()
		elif etat == "marche":
			if position.distance_to(but) < 0.15:
				_changer("pause", hasard.randf_range(2.0, 6.0), _geste_au_hasard())
			elif temps_etat > 25.0:
				_changer("pause", 1.0)
			else:
				cible = but
				vit = vitesse_marche
		if etat == "regarde" and temps_etat > 4.0 and geste == "" and hasard.randf() < delta * 0.3:
			geste = _geste_au_hasard()  # elle reste là : il s'installe (s'assoit, se lèche…)
	# Le pas vers la cible, en contournant.
	_vitesse_voulue = vit
	vitesse = move_toward(vitesse, _vitesse_voulue, delta * 3.0)
	var voulu_cap := cap
	if cible != Vector2.INF and vitesse > 0.01:
		var dir := (cible - position)
		var reste := dir.length()
		if reste > 0.001:
			dir /= reste
			var pas := minf(vitesse * delta, reste)
			var fait := _pas_libre(dir, pas)
			if fait == Vector2.INF:
				vitesse = 0.0
				if etat == "marche":
					_changer("pause", hasard.randf_range(0.5, 1.5), _geste_au_hasard())
			else:
				position += fait
				voulu_cap = atan2(fait.x, fait.y)
	elif regard != Vector2.INF and position.distance_to(regard) > 0.05:
		voulu_cap = atan2(regard.x - position.x, regard.y - position.y)
	_ecarter(delta, d_joueuse, joueuse)
	var vivacite := 6.0 if etat in ["suit", "va"] else 4.0
	cap = lerp_angle(cap, voulu_cap, 1.0 - exp(-vivacite * delta))


## Il ne la gêne jamais : il glisse de côté si elle vient sur lui ; et s'écarte des voisins.
func _ecarter(delta: float, d_joueuse: float, joueuse: Vector2) -> void:
	if d_joueuse < espace_joueuse:
		var loin := (position - joueuse).normalized() if d_joueuse > 0.01 else Vector2(sin(cap), cos(cap))
		var glisse := _pas_libre(loin, minf(espace_joueuse - d_joueuse, 2.5 * delta))
		if glisse != Vector2.INF:
			position += glisse
	for v in voisins:
		if v == self:
			continue
		var ecart := position - v.position
		var mini := rayon + v.rayon
		if ecart.length() < mini and ecart.length() > 0.001:
			var pousse := ecart.normalized() * minf(mini - ecart.length(), 0.6 * delta)
			if carte == null or carte.libre(position + pousse, milieu):
				position += pousse


## Le pas `pas` (m) dans la direction `dir`, ou dans une direction un peu écartée si elle est
## interdite ; Vector2.INF si aucune ne convient.
func _pas_libre(dir: Vector2, pas: float) -> Vector2:
	for k in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
		var d := dir.rotated(float(k) * 0.4)
		# On regarde un peu plus loin que le pas (le bout du museau).
		if carte == null or (carte.libre(position + d * (pas + rayon * 0.8), milieu) and carte.libre(position + d * pas, milieu)):
			devie = k != 0
			return d * pas
	return Vector2.INF


func _nouveau_but() -> void:
	var p := Vector2.INF
	if carte:
		p = carte.point_au_hasard(domaine_centre, domaine_rayon, milieu, hasard, position)
	else:
		var a := hasard.randf() * TAU
		p = domaine_centre + Vector2(cos(a), sin(a)) * hasard.randf() * domaine_rayon
	if p == Vector2.INF or p.distance_to(position) < 0.5:
		_changer("pause", hasard.randf_range(1.0, 3.0), _geste_au_hasard())
		return
	but = p
	_changer("marche", 0.0)


func _geste_au_hasard() -> String:
	return gestes[hasard.randi() % gestes.size()] if not gestes.is_empty() else ""


func _changer(nouvel_etat: String, duree: float, nouveau_geste := "") -> void:
	etat = nouvel_etat
	temps_etat = 0.0
	duree_etat = duree
	geste = nouveau_geste
