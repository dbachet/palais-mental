class_name EnfantsCamp
extends Node3D
## Les enfants du camp de la montagne (lot 11 de la feuille de route 2, demande de l'enfant : « montagne +
## feu de camp »). Deux enfants (Enfant, en mode « poste ») assis sur les bûches de chaque côté du feu
## (Montagne.buches_enfants, assis comme elle : ActionsMaison.pose_assise()), liste dans
## donnees/montagne.cfg. Chacun tient un bâton : feu allumé, sa guimauve dore au-dessus des flammes, il la
## croque (« Miam ! » de temps en temps) et en pique une autre ; feu éteint, le bâton attend, baissé.
## Ils disent bonjour quand elle arrive, se réjouissent quand le feu prend, la félicitent pour sa guimauve,
## lui souhaitent bonne nuit et bonjour au matin (Montagne les fait parler : dire_evenement()).
## Rien ne bouge en dehors de leurs gestes : aucun Promeneur, aucune requête physique.
## Budget : comme au village (Enfant : 5 ou 6 appels de dessin chacun, sans ombre portée), deux appels par
## bâton (la tige, la guimauve).

const FICHIER := "res://donnees/montagne.cfg"
## Durée (s) pour qu'une guimauve dore, et pause pour la croquer.
const DUREE_CUISSON := 5.0
const DUREE_CROQUER := 1.4
## Distance (m, à plat, au feu) où ils lui disent bonjour.
const DISTANCE_BONJOUR := 9.0

var montagne: Montagne
var enfants: Array[Enfant] = []
var batons: Array[Node3D] = []
var camera: Camera3D
## Ce qu'ils disent (section [enfants] de montagne.cfg) : clé -> phrase.
var phrases := {}
## Ce qui s'est passé (tests) : guimauves mangées par les enfants.
var guimauves := 0

var _cuisson: Array[float] = []
var _pause: Array[float] = []
var _bonjour_dit := false
var _attente_parole := 0.0
var _temps := 0.0
var _prochain := 0


## Crée les enfants de donnees/montagne.cfg, assis sur les bûches de la montagne `m`.
func construire(m: Montagne) -> void:
	montagne = m
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER) != OK:
		push_error("Montagne : impossible de lire %s" % FICHIER)
		return
	for cle in ["bonjour", "feu", "guimauve", "bonne_nuit", "matin", "soir", "miam"]:
		phrases[cle] = str(cfg.get_value("enfants", cle, ""))
	var liste: Array = cfg.get_value("enfants", "liste", [])
	for i in mini(liste.size(), m.buches_enfants.size()):
		var e := Enfant.creer(liste[i])
		e.mode = "poste"
		add_child(e)
		enfants.append(e)
		_asseoir(e, m.buches_enfants[i])
		var b := Montagne.creer_baton()
		add_child(b)
		batons.append(b)
		_cuisson.append(0.35 * i)
		_pause.append(0.0)


## Assis sur la bûche `siege`, face au feu (la même pose que la sienne).
func _asseoir(e: Enfant, siege: Dictionary) -> void:
	var pose := ActionsMaison.pose_assise(siege)
	var place: Vector3 = pose["place"]
	var devant: Vector3 = siege["devant"]
	e.transform = Transform3D(Basis(Vector3.UP, atan2(devant.x, devant.z)), Vector3(place.x, 0.0, place.z))
	var p := e.personnage
	if p == null:
		return
	p.position.y = float(pose["hauteur"]) + p.epaisseur_dessous()
	p.jouer_action("assise")
	if p.pose_assise:
		p.pose_assise.mollets = pose["mollets"]
		p.pose_assise.bras = pose["bras"]
	p.ramener_couettes(pose["couettes"])


func _process(delta: float) -> void:
	avancer(delta)


## Un pas de `delta` s : les bâtons, les guimauves, le bonjour.
func avancer(delta: float) -> void:
	_temps += delta
	_attente_parole = maxf(0.0, _attente_parole - delta)
	var allume := montagne.feu != null and montagne.feu.allume and montagne.feu.force > 0.5
	var reference := camera.global_position if camera and is_instance_valid(camera) and camera.is_inside_tree() else Vector3.INF
	for i in enfants.size():
		var e := enfants[i]
		e.avancer(delta)
		if reference != Vector3.INF:
			e.regler_detail(e.global_position.distance_to(reference))
		var b := batons[i]
		b.visible = e.visible
		if not e.visible or e.lointain:
			continue
		var main := Montagne.point_os(e.personnage, "hand_r") if e.personnage else e.global_position + Vector3(0, 0.4, 0)
		var feu := montagne.to_global(Montagne.FEU)
		var vers := Vector3(main.x - feu.x, 0.0, main.z - feu.z).normalized()
		var bout := feu + vers * 0.32 + Vector3(0, 0.42 + 0.025 * sin(_temps * 2.6 + i), 0)
		if not allume:
			bout = feu + vers * 0.7 + Vector3(0, 0.12, 0)  # le bâton attend, baissé
		elif _pause[i] > 0.0:
			_pause[i] -= delta
			if _pause[i] <= 0.0:
				_cuisson[i] = 0.0
				(b.get_node("Guimauve") as Node3D).visible = true
		else:
			_cuisson[i] += delta / DUREE_CUISSON
			if _cuisson[i] >= 1.0:
				# Croquée : une nouvelle guimauve après une petite pause.
				_pause[i] = DUREE_CROQUER
				(b.get_node("Guimauve") as Node3D).visible = false
				guimauves += 1
				var ici := _elle()
				if ici != Vector3.INF and Vector2(ici.x, ici.z).distance_to(Vector2(Montagne.FEU.x, Montagne.FEU.z)) < 6.0:
					_son("croquer")
				if guimauves % 3 == 1:
					_parler(e, str(phrases.get("miam", "Miam !")))
		Montagne.cuire(b, minf(_cuisson[i], 1.0))
		Montagne.orienter_baton(b, main, bout)
	# Le premier bonjour, quand elle approche du camp.
	var elle := _elle()
	if not _bonjour_dit and elle != Vector3.INF and not enfants.is_empty() \
			and Vector2(elle.x, elle.z).distance_to(Vector2(Montagne.FEU.x, Montagne.FEU.z)) < DISTANCE_BONJOUR:
		_bonjour_dit = true
		dire_evenement("bonjour")


## Sa place (repère de la montagne), ou Vector3.INF sans joueuse.
func _elle() -> Vector3:
	var j := montagne.joueuse if montagne else null
	if j == null or not is_instance_valid(j) or not j.is_inside_tree():
		return Vector3.INF
	return montagne.to_local(j.global_position)


## Un enfant dit la phrase `cle` (section [enfants] de montagne.cfg), à elle (avec la voix) : chacun son
## tour.
func dire_evenement(cle: String) -> void:
	if enfants.is_empty() or str(phrases.get(cle, "")) == "":
		return
	var e := enfants[_prochain % enfants.size()]
	_prochain += 1
	_attente_parole = 0.0
	_parler(e, phrases[cle], true)
	e.saluer()


func _parler(e: Enfant, phrase: String, voix := false) -> void:
	if _attente_parole > 0.0 and not voix:
		return
	_attente_parole = 2.5
	e.dire(phrase, voix)


func _son(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)
