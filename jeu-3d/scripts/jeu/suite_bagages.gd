class_name SuiteBagages
extends Node3D
## Lot « Sac à dos, valise, cuisine et salle de bain » : ce qu'on voit des bagages (les règles sont dans
## Bagages). Créé par la scène principale, comme SuiteCompagnons.
## - Le sac à dos porté est sur son dos : un maillage fait par code (ModelesBagages) dans un
##   BoneAttachment3D de l'os spine_03 (il suit le haut du corps quand elle marche, court, saute). Il
##   est caché quand elle nage, et quand elle est assise ou allongée (il passerait dans le dossier ou
##   le matelas).
## - La valise portée la suit en roulant derrière elle : elle avance sur le chemin exact que la joueuse
##   vient de parcourir (des points tous les 4 cm), à DISTANCE_VALISE derrière elle ; ce chemin est libre
##   (elle y est passée), donc la valise ne traverse ni mur ni meuble. Elle penche en roulant (poignée
##   sortie vers elle), se redresse à l'arrêt. Elle attend au bord de l'eau, pendant un saut, et quand
##   la joueuse est assise ou occupée. Changement de lieu : elle revient juste derrière elle.
## - Dans Ma maison, le coin des bagages (clé `bagages` de [meubler], maison_6.cfg : entre le miroir et
##   la plante, contre le mur nord, sur des cases où l'on ne pose rien) montre les bagages qu'elle ne
##   porte pas : le sac à dos accroché à une patère, la valise debout dessous. Près du coin, le gros
##   bouton propose « Prendre le sac à dos » ou « Prendre la valise ».
## - Petites animations : un objet mis dans un bagage y vole en arc et rapetisse (« bloup »), le
##   bagage fait un petit bond ; un objet sorti vole du bagage à sa place en grandissant.
## Budget : un appel de dessin pour le sac à dos, un pour la valise, un par bagage du coin.

## Le texte du gros bouton devant le coin des bagages.
const PRENDRE := {"sac_a_dos": "Prendre le sac à dos", "valise": "Prendre la valise"}
## Distance (m, le long de son chemin) entre elle et le milieu de la valise.
const DISTANCE_VALISE := 0.5
## Un point du chemin tous les tant (m) ; on garde au plus LONGUEUR_CHEMIN m de chemin.
const PAS_CHEMIN := 0.04
const LONGUEUR_CHEMIN := 2.0
## Au-delà de cet écart (m) entre deux images, elle a été déplacée d'un coup (entrée dans une maison…).
const SAUT_LIEU := 1.2
## Inclinaison de la valise qui roule (radians), et vitesse (m/s) au-dessus de laquelle elle roule.
const PENCHE := 0.42
const SEUIL_ROULE := 0.15
## Portée (m, à plat) du coin des bagages dans Ma maison (la place de l'atelier, devant le miroir, est plus loin).
const PORTEE_COIN := 0.95
## Avance (m) donnée au coin des bagages pour le gros bouton (il passe avant la plante et le miroir voisins).
const PRIORITE_COIN := 1.0
## Durée du vol d'un objet vers un bagage ou hors d'un bagage (s).
const DUREE_VOL := 0.55
## Le sac à dos dans le repère du squelette de la fille chibi, mesuré (idle) : la pose de l'os spine_03
## (ModificateurChibi compris : torse × 0,62) et le point de contact du sac avec son dos (milieu du dos,
## habits compris), son dos étant à z = -0,145 et ses épaules à y = 1,30 (repère du squelette).
const POSE_SPINE_03 := Transform3D(Basis(Vector3(0.603432, 0.000697, 0.142372), Vector3(-0.032945, 0.603849, 0.13668),
		Vector3(-0.138509, -0.140593, 0.587749)), Vector3(-0.004133, 1.153989, -0.04174))
const DOS_SAC := Vector3(0.0, 1.15, -0.168)
## Jusqu'où les bretelles descendent devant (m dans le monde, du dos du sac au devant de sa poitrine).
const PROFONDEUR_TORSE := 0.165

var joueuse: Joueuse
## Le sac à dos sur elle (null s'il n'est pas porté) et son attache.
var sac: MeshInstance3D
var _attache: BoneAttachment3D
var _squelette: Skeleton3D
## La valise qui la suit (cachée si elle n'est pas portée).
var valise: Node3D
var _corps_valise: MeshInstance3D
var _chemin: Array[Vector3] = []
var _penche := 0.0
var _arret := 0.0
var _cap_valise := 0.0
var _derniere := Vector3.INF
## Dans Ma maison : le coin des bagages et la maison.
var ma_maison: MaMaison
var coin := Vector3.INF
var _coin: Node3D
var _signature := ""


func _ready() -> void:
	valise = Node3D.new()
	valise.name = "Valise"
	valise.top_level = true
	add_child(valise)
	_corps_valise = ModelesBagages.instance(ModelesBagages.valise(true), "Corps")
	valise.add_child(_corps_valise)
	valise.visible = false
	Sauvegarde.bagages_changes.connect(mettre_a_jour)
	Sauvegarde.rechargee.connect(mettre_a_jour)


func suivre(j: Joueuse) -> void:
	joueuse = j
	mettre_a_jour()
	replacer()


## Refait ce qui doit l'être après un changement des bagages portés.
func mettre_a_jour() -> void:
	var porte_valise := Bagages.porte(Bagages.VALISE)
	if porte_valise and not valise.visible:
		replacer()
	valise.visible = porte_valise
	_signature = ""
	_verifier_sac()
	_montrer_coin()


## Le squelette de la joueuse (il change quand on refait son personnage).
func _squelette_joueuse() -> Skeleton3D:
	if not is_instance_valid(joueuse):
		return null
	var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage
	if modele == null or modele.personnage == null:
		return null
	return modele.personnage.squelette


## Met (ou enlève) le sac à dos sur son dos.
func _verifier_sac() -> void:
	var sq := _squelette_joueuse()
	var voulu := Bagages.porte(Bagages.SAC) and sq != null
	if voulu and is_instance_valid(_attache) and _squelette == sq and _attache.get_parent() == sq:
		return
	if is_instance_valid(_attache):
		_attache.get_parent().remove_child(_attache)
		_attache.queue_free()
	_attache = null
	sac = null
	_squelette = sq
	if not voulu:
		return
	_attache = BoneAttachment3D.new()
	_attache.name = "SacADos"
	_attache.bone_name = "spine_03"
	sq.add_child(_attache)
	sac = ModelesBagages.instance(ModelesBagages.sac_a_dos(PROFONDEUR_TORSE), "Sac")
	# Taille du monde quelle que soit l'échelle du squelette, posé là où il touche son dos (repère de l'os).
	var echelle := maxf(sq.global_basis.get_scale().x, 0.01)
	sac.transform = POSE_SPINE_03.affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE / echelle), DOS_SAC)
	_attache.add_child(sac)


## Vrai quand le sac à dos ne doit pas se voir : elle nage, ou elle est assise ou allongée (son modèle
## est déplacé ou couché par l'action en cours).
func _sac_cache() -> bool:
	if not is_instance_valid(joueuse):
		return true
	if joueuse.etat_eau == "nage":
		return true
	var modele := joueuse.get_node_or_null("Modele") as Node3D
	return modele != null and (modele.position.length() > 0.02 or absf(modele.rotation.x) > 0.01 or not modele.visible)


func _process(delta: float) -> void:
	if not is_instance_valid(joueuse) or not joueuse.is_inside_tree():
		return
	if Bagages.porte(Bagages.SAC) and (not is_instance_valid(_attache) or _squelette != _squelette_joueuse()):
		_verifier_sac()
	if is_instance_valid(sac):
		sac.visible = not _sac_cache()
	if valise.visible or Bagages.porte(Bagages.VALISE):
		_suivre_valise(delta)


# ---------------------------------------------------------------------------------------
# La valise qui roule derrière elle
# ---------------------------------------------------------------------------------------

## Remet la valise juste derrière elle (changement de lieu), sans traverser un mur.
func replacer() -> void:
	if not is_instance_valid(joueuse) or not joueuse.is_inside_tree():
		return
	var p := joueuse.global_position
	var derriere := -joueuse.global_basis.z
	derriere.y = 0.0
	derriere = derriere.normalized() if derriere.length() > 0.01 else Vector3.BACK
	var place := p + derriere * DISTANCE_VALISE
	if not _ligne_libre(p, place):
		place = p
	_chemin = [place, p]
	_derniere = p
	_penche = 0.0
	_cap_valise = atan2(p.x - place.x, p.z - place.z) if place.distance_to(p) > 0.05 else joueuse.rotation.y
	_poser_valise(place)


## Vrai si rien (murs, maisons, meubles à collision : couche 1) n'est entre `a` et `b`, à 15 cm du sol.
func _ligne_libre(a: Vector3, b: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var requete := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.15, 0), b + Vector3(0, 0.15, 0), 1)
	requete.exclude = [joueuse.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(requete).is_empty()


## Vrai quand elle avance d'elle-même sur le sol (le chemin s'allonge) : ni en l'air, ni dans l'eau,
## ni occupée (assise, sur une balançoire…).
func _chemin_libre() -> bool:
	return joueuse.is_on_floor() and joueuse.etat_eau == "" and not joueuse.occupee and joueuse.visible


func _suivre_valise(delta: float) -> void:
	var p := joueuse.global_position
	if _derniere == Vector3.INF or p.distance_to(_derniere) > SAUT_LIEU:
		replacer()
		return
	_derniere = p
	var vitesse := Vector2(joueuse.velocity.x, joueuse.velocity.z).length()
	if _chemin_libre():
		if _chemin.is_empty() or p.distance_to(_chemin[-1]) >= PAS_CHEMIN:
			_chemin.append(p)
		_couper_chemin()
	else:
		vitesse = 0.0
	# Le point du chemin à DISTANCE_VALISE derrière elle (en remontant depuis le dernier point du chemin).
	var cible := _point_derriere()
	var actuel := valise.global_position
	var bouge := actuel.distance_to(cible) > 0.005
	var place := cible if bouge else actuel
	if bouge:
		var vers := p - place
		if Vector2(vers.x, vers.z).length() > 0.05:
			_cap_valise = lerp_angle(_cap_valise, atan2(vers.x, vers.z), 1.0 - exp(-10.0 * delta))
	_arret = 0.0 if vitesse > SEUIL_ROULE else _arret + delta
	var voulu := PENCHE if _arret < 0.25 else 0.0
	_penche = lerpf(_penche, voulu, 1.0 - exp(-6.0 * delta))
	_poser_valise(place)


func _couper_chemin() -> void:
	var longueur := 0.0
	for k in range(_chemin.size() - 1, 0, -1):
		longueur += _chemin[k].distance_to(_chemin[k - 1])
		if longueur > LONGUEUR_CHEMIN:
			_chemin = _chemin.slice(k - 1)
			return


func _point_derriere() -> Vector3:
	if _chemin.is_empty():
		return joueuse.global_position
	var reste := DISTANCE_VALISE
	var depuis := joueuse.global_position if _chemin_libre() else _chemin[-1]
	if not _chemin_libre():
		# Elle attend (eau, saut, assise) : la valise ne bouge pas.
		return valise.global_position
	for k in range(_chemin.size() - 1, -1, -1):
		var d := depuis.distance_to(_chemin[k])
		if d >= reste:
			return depuis.lerp(_chemin[k], reste / maxf(d, 0.0001))
		reste -= d
		depuis = _chemin[k]
	return _chemin[0]


## Pose la valise en `place` (ses roulettes au sol), tournée vers son cap, penchée autour de ses roulettes.
func _poser_valise(place: Vector3) -> void:
	var axe := Vector3(0.0, ModelesBagages.ROULETTES.x, ModelesBagages.ROULETTES.y)
	var penche := Transform3D(Basis(), axe) * Transform3D(Basis(Vector3.RIGHT, _penche), Vector3.ZERO) * Transform3D(Basis(), -axe)
	valise.global_transform = Transform3D(Basis(Vector3.UP, _cap_valise), place) * penche


# ---------------------------------------------------------------------------------------
# Le coin des bagages de Ma maison
# ---------------------------------------------------------------------------------------

## Entre dans Ma maison `m` (null : on en sort) : son coin des bagages.
func entrer_maison(m: MaMaison) -> void:
	ma_maison = m
	coin = Vector3.INF
	if m:
		var cfg := ConfigFile.new()
		cfg.load(Interieur.chemin_config(m.interieur.numero))
		var v: Variant = cfg.get_value("meubler", "bagages", null)
		if v is Vector3:
			coin = v
	_montrer_coin()


func _montrer_coin() -> void:
	if is_instance_valid(_coin):
		_coin.get_parent().remove_child(_coin)
		_coin.queue_free()
	_coin = null
	if not is_instance_valid(ma_maison) or coin == Vector3.INF:
		return
	_coin = Node3D.new()
	_coin.name = "CoinBagages"
	_coin.position = coin
	ma_maison.add_child(_coin)
	# La patère (toujours là), le sac à dos accroché, la valise debout dessous, contre le mur.
	var patere := MeshInstance3D.new()
	var bouton := SphereMesh.new()
	bouton.radius = 0.035
	bouton.height = 0.05
	patere.mesh = bouton
	var m := StandardMaterial3D.new()
	m.albedo_color = ModelesBagages.ROSE_FONCE
	patere.material_override = m
	patere.position = Vector3(0, 0.82, -0.17)
	_coin.add_child(patere)
	if not Bagages.porte(Bagages.SAC):
		var s := ModelesBagages.instance(ModelesBagages.sac_a_dos(0.0), "SacAccroche")
		# Accroché par le haut, le dos contre le mur (son dos regarde le mur : -Z de la pièce).
		s.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.72, -0.1))
		_coin.add_child(s)
	if not Bagages.porte(Bagages.VALISE):
		var v := ModelesBagages.instance(ModelesBagages.valise(false), "ValiseDebout")
		v.position = Vector3(0, 0, -0.02)
		_coin.add_child(v)


## Ce que propose le gros bouton près du coin des bagages : { id (le bagage), texte, distance } ou {}.
func cible_proche(p: Vector3) -> Dictionary:
	if not is_instance_valid(_coin):
		return {}
	var c := _coin.global_position
	var d := Vector2(p.x - c.x, p.z - c.z).length()
	if d > PORTEE_COIN:
		return {}
	for id in Bagages.IDS:
		if not Bagages.porte(id):
			return {"id": id, "texte": PRENDRE[id], "distance": d}
	return {}


## Elle prend le bagage `id` (coin de Ma maison, ou Magasin de meubles) : il est sur elle.
func prendre(id: String) -> bool:
	if not Bagages.porter(id):
		return false
	_jouer("trouve")
	if is_instance_valid(joueuse):
		var personnage := _personnage()
		if personnage and joueuse.is_on_floor() and not joueuse.occupee:
			personnage.jouer_action("interagir")
	if id == Bagages.VALISE:
		replacer()
	return true


# ---------------------------------------------------------------------------------------
# Animations : mettre dans un bagage, sortir d'un bagage
# ---------------------------------------------------------------------------------------

## Le point (monde) où un objet entre dans le bagage `id` (le haut du sac sur son dos, ou de la valise).
func bouche(id: String) -> Vector3:
	if id == Bagages.SAC and is_instance_valid(sac):
		return sac.global_transform * Vector3(0, ModelesBagages.SAC.y * 0.5, -ModelesBagages.SAC.z * 0.5)
	if id == Bagages.VALISE and valise.visible:
		return valise.global_transform * Vector3(0, ModelesBagages.DESSOUS_VALISE + ModelesBagages.VALISE.y, 0)
	return joueuse.global_position + Vector3(0, 0.5, 0) if is_instance_valid(joueuse) else Vector3.ZERO


## Une copie de l'objet `cle` de Décorer, centrée sur le milieu de son modèle (pour le faire voler).
static func copie(cle: String) -> MeshInstance3D:
	var chemin := MaMaison.chemin_modele(cle)
	var boite := Assembleur.boite_modele(chemin)
	var a := Assembleur.new()
	a.couleurs = Interieur.PALETTE_MEUBLES
	var palette := ObjetsATrouver.palette() if MaMaison.est_food(cle) else null
	if MaMaison.est_food(cle) and palette == null and ObjetsATrouver.matiere():
		a.garder_matiere(ObjetsATrouver.matiere().resource_name, ObjetsATrouver.matiere())
	a.ajouter_modele(chemin, Transform3D(Basis.IDENTITY, -boite.get_center()), Color.WHITE, palette)
	var mi := a.instance("Vol")
	if mi:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Fait voler une copie de `cle` de `depart` (transformation monde de l'objet, son centre compris) vers
## le bagage `id` : arc, rapetisse, tourne ; à l'arrivée, « bloup » et petit bond du bagage.
func voler_vers_bagage(cle: String, depart: Transform3D, id: String) -> void:
	var mi := copie(cle)
	if mi == null:
		return
	mi.top_level = true
	add_child(mi)
	var base := depart.basis
	var origine := depart.origin
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(mi):
			return
		var fin := bouche(id)
		var u := smoothstep(0.0, 1.0, t)
		var p := origine.lerp(fin, u) + Vector3(0, 0.35 * sin(PI * t), 0)
		var echelle := lerpf(1.0, 0.18, u)
		mi.global_transform = Transform3D(Basis(Vector3.UP, TAU * u) * base.scaled(Vector3.ONE * echelle), p), 0.0, 1.0, DUREE_VOL)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
		_jouer("trouve")
		_rebondir(id))


## Fait voler une copie de `cle` du bagage `id` vers `arrivee` (transformation monde de l'objet posé,
## centre compris) en grandissant ; `fini` est appelé à l'arrivée (l'objet posé se montre).
func voler_hors_du_bagage(cle: String, id: String, arrivee: Transform3D, fini := Callable()) -> void:
	var mi := copie(cle)
	if mi == null:
		if fini.is_valid():
			fini.call()
		return
	mi.top_level = true
	add_child(mi)
	var depart := bouche(id)
	_rebondir(id)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(mi):
			return
		var u := smoothstep(0.0, 1.0, t)
		var p := depart.lerp(arrivee.origin, u) + Vector3(0, 0.4 * sin(PI * t), 0)
		var echelle := lerpf(0.18, 1.0, u)
		mi.global_transform = Transform3D(Basis(Vector3.UP, TAU * (1.0 - u)) * arrivee.basis.scaled(Vector3.ONE * echelle), p), 0.0, 1.0, DUREE_VOL)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
		_jouer("trouve")
		if fini.is_valid():
			fini.call())


## Le bagage fait un petit bond (il vient de recevoir ou de donner un objet).
func _rebondir(id: String) -> void:
	var cible: Node3D = sac if id == Bagages.SAC else _corps_valise
	if not is_instance_valid(cible):
		return
	# L'échelle de repos est gardée une fois : deux bonds de suite ne le font pas grossir.
	if not cible.has_meta("echelle_repos"):
		cible.set_meta("echelle_repos", cible.scale)
	var depart: Vector3 = cible.get_meta("echelle_repos")
	var tween := create_tween()
	tween.tween_property(cible, "scale", depart * 1.15, 0.09)
	tween.tween_property(cible, "scale", depart, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _personnage() -> PersonnageQuaternius:
	var modele := joueuse.get_node_or_null("Modele") as ModelePersonnage if is_instance_valid(joueuse) else null
	return modele.personnage if modele else null


func _jouer(nom: String) -> void:
	var sons := get_node_or_null("/root/Sons")
	if sons:
		sons.jouer(nom)
