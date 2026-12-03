class_name CartePassage
extends RefCounted
## Carte des passages vue de dessus (lot 6 de la feuille de route 2, les animaux ; faite pour resservir
## aux petits monstres de la nuit, lot 7, et aux enfants, lot 9) : une grille de cases de PAS m qui dit,
## pour chaque case, si l'on peut y marcher (LIBRE), si c'est de l'eau où l'on nage (EAU), ou si c'est
## interdit (BLOQUE : maisons, arbres, bancs, clôtures, fontaine, rive de la mare, hors du terrain).
##
## Construite une fois depuis les obstacles simples du village (`Village.obstacles` : cercles et boîtes
## tournées, gonflés d'une marge) et ses zones d'eau (ZoneEau) ; ensuite tout est une simple lecture
## de tableau : aucun rayon ni requête physique pendant le jeu (très bon marché, même pour 20 promeneurs).
## Seules les cases de la boîte de chaque obstacle sont visitées à la construction.

const LIBRE := 0
const BLOQUE := 1
const EAU := 2

## Taille d'une case (m).
var pas := 0.25
## Coin (x, z) de la grille.
var origine := Vector2.ZERO
var nx := 0
var nz := 0
var cases := PackedByteArray()
## Retours iPad (cache-cache) : la grille de recherche de chemin (cases de 2 × 2), faite à la première
## demande (chemin()), puis gardée ; à refaire si la carte change (oublier_chemins()).
var _astar: AStarGrid2D


## Une carte qui couvre `terrain` (x, z), toute libre au départ.
func _init(terrain := Rect2(-30, -30, 60, 60), taille_case := 0.25) -> void:
	pas = taille_case
	origine = terrain.position
	nx = maxi(1, ceili(terrain.size.x / pas))
	nz = maxi(1, ceili(terrain.size.y / pas))
	cases.resize(nx * nz)
	cases.fill(LIBRE)


## La carte d'un village : le terrain moins `bord` m le long de la clôture, ses obstacles gonflés de
## `marge` m, ses zones d'eau (le fond à plus de `marge_eau` m du bord est EAU ; la rive, de `marge_eau`
## m dans l'eau à `rive` m dehors, est BLOQUE : ni les uns n'y marchent, ni les canards n'y nagent).
static func depuis_village(v: Village, marge := 0.3, bord := 1.6, marge_eau := 0.45, rive := 0.55) -> CartePassage:
	var demi := v.cote * 0.5
	var carte := CartePassage.new(Rect2(-demi, -demi, v.cote, v.cote))
	carte.bloquer_hors_de(Rect2(-demi + bord, -demi + bord, v.cote - 2.0 * bord, v.cote - 2.0 * bord))
	for o: Dictionary in v.obstacles:
		carte.ajouter_obstacle(o, marge)
	# Lot 9 : là où les balançoires se balancent, personne ne se promène.
	if v.aire:
		for o: Dictionary in v.aire.zones_interdites:
			carte.ajouter_obstacle(o, marge)
	if v.mare:
		carte.ajouter_eau(v.mare, marge_eau, rive)
	return carte


func indice(p: Vector2) -> int:
	var i := floori((p.x - origine.x) / pas)
	var k := floori((p.y - origine.y) / pas)
	if i < 0 or k < 0 or i >= nx or k >= nz:
		return -1
	return k * nx + i


func centre_case(i: int, k: int) -> Vector2:
	return origine + Vector2((i + 0.5) * pas, (k + 0.5) * pas)


## La valeur de la case sous `p` (BLOQUE hors de la carte).
func valeur(p: Vector2) -> int:
	var n := indice(p)
	return BLOQUE if n < 0 else cases[n]


## Vrai si `p` convient au milieu `milieu` (« sol » : case LIBRE ; « eau » : case EAU).
func libre(p: Vector2, milieu := "sol") -> bool:
	return valeur(p) == (EAU if milieu == "eau" else LIBRE)


## Vrai si tout le segment de `a` à `b` convient au milieu (lu tous les demi-pas).
func ligne_libre(a: Vector2, b: Vector2, milieu := "sol") -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / (pas * 0.5)))
	for s in n + 1:
		if not libre(a.lerp(b, float(s) / n), milieu):
			return false
	return true


## Un point au hasard dans le disque (`centre`, `rayon`) qui convient au milieu et qu'on atteint en
## ligne droite depuis `depuis` (s'il est donné) ; Vector2.INF après `essais` tirages ratés.
func point_au_hasard(centre: Vector2, rayon: float, milieu: String, hasard: RandomNumberGenerator,
		depuis := Vector2.INF, essais := 12) -> Vector2:
	for e in essais:
		var a := hasard.randf() * TAU
		var r := sqrt(hasard.randf()) * rayon
		var p := centre + Vector2(cos(a), sin(a)) * r
		if not libre(p, milieu):
			continue
		if depuis != Vector2.INF and not ligne_libre(depuis, p, milieu):
			continue
		return p
	return Vector2.INF


## Le point le plus proche de `p` qui convient au milieu (recherche en anneaux, jusqu'à `portee` m) ;
## Vector2.INF s'il n'y en a pas.
func plus_proche_libre(p: Vector2, milieu := "sol", portee := 3.0) -> Vector2:
	if libre(p, milieu):
		return p
	var anneaux := ceili(portee / pas)
	for r in range(1, anneaux + 1):
		var meilleur := Vector2.INF
		for s in 8 * r:
			var a := TAU * s / (8 * r)
			var q := p + Vector2(cos(a), sin(a)) * r * pas
			if libre(q, milieu) and (meilleur == Vector2.INF or q.distance_to(p) < meilleur.distance_to(p)):
				meilleur = q
		if meilleur != Vector2.INF:
			return meilleur
	return Vector2.INF


## Tout ce qui est hors de `zone` devient BLOQUE.
func bloquer_hors_de(zone: Rect2) -> void:
	for k in nz:
		for i in nx:
			if not zone.has_point(centre_case(i, k)):
				cases[k * nx + i] = BLOQUE


## Un obstacle (format de Village.obstacles), gonflé de `marge` m, devient BLOQUE.
func ajouter_obstacle(o: Dictionary, marge: float) -> void:
	var c: Vector2 = o["centre"]
	var etendue: float
	if o["type"] == "cercle":
		etendue = float(o["rayon"]) + marge
	else:
		etendue = (o["demi"] as Vector2).length() + marge
	_parcourir(Rect2(c - Vector2.ONE * etendue, Vector2.ONE * etendue * 2.0), func(n: int, p: Vector2) -> void:
		if GrilleNavigation.dans_obstacle(o, p, marge):
			cases[n] = BLOQUE)


## Une zone d'eau : EAU à plus de `marge_eau` m du bord, BLOQUE de là jusqu'à `rive` m hors de l'eau.
func ajouter_eau(z: ZoneEau, marge_eau: float, rive: float) -> void:
	var c := Vector2(z.global_position.x, z.global_position.z) if z.is_inside_tree() else Vector2(z.position.x, z.position.z)
	var demi := Vector2(z.rayon, z.rayon) if z.forme == "cercle" else z.taille * 0.5
	demi += Vector2.ONE * (rive + pas)
	_parcourir(Rect2(c - demi, demi * 2.0), func(n: int, p: Vector2) -> void:
		var d := z.distance_au_bord(Vector3(p.x, z.niveau() if z.is_inside_tree() else z.position.y, p.y))
		if d > marge_eau:
			cases[n] = EAU
		elif d > -rive:
			cases[n] = BLOQUE)


## Nombre de cases d'une valeur (tests).
func compter(v: int) -> int:
	return cases.count(v)


func _parcourir(boite: Rect2, f: Callable) -> void:
	var i0 := clampi(floori((boite.position.x - origine.x) / pas), 0, nx - 1)
	var k0 := clampi(floori((boite.position.y - origine.y) / pas), 0, nz - 1)
	var i1 := clampi(floori((boite.end.x - origine.x) / pas), 0, nx - 1)
	var k1 := clampi(floori((boite.end.y - origine.y) / pas), 0, nz - 1)
	for k in range(k0, k1 + 1):
		for i in range(i0, i1 + 1):
			f.call(k * nx + i, centre_case(i, k))


# --- Chemins (retours iPad : l'enfant qui cherche vient la trouver où qu'elle soit) ---

## Le chemin de `a` à `b` à pied (« sol ») : une suite de points (sans `a`, avec `b` ramené sur une case
## libre) qu'on suit en ligne droite d'un point à l'autre ; vide si `b` est inatteignable.
func chemin(a: Vector2, b: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	var depart := plus_proche_libre(a, "sol", 1.5)
	var arrivee := plus_proche_libre(b, "sol", 2.0)
	if depart == Vector2.INF or arrivee == Vector2.INF:
		return r
	if ligne_libre(depart, arrivee):
		r.append(arrivee)
		return r
	if _astar == null:
		_construire_astar()
	var ca := _case_astar(depart)
	var cb := _case_astar(arrivee)
	if not _astar.is_in_boundsv(ca) or not _astar.is_in_boundsv(cb):
		return r
	var etape := pas * 2.0
	var bruts := _astar.get_point_path(ca, cb, true)
	if bruts.is_empty():
		return r
	# Le chemin brut va de case en case : on ne garde que les points où il faut tourner (on va le plus
	# loin possible en ligne droite depuis chaque point gardé).
	var points: Array[Vector2] = []
	for q in bruts:
		points.append(origine + q + Vector2(etape, etape) * 0.5)
	points.append(arrivee)
	var ici := depart
	var k := 0
	while k < points.size():
		var loin := k
		for j in range(points.size() - 1, k - 1, -1):
			if ligne_libre(ici, points[j]):
				loin = j
				break
		ici = points[loin]
		r.append(ici)
		k = loin + 1
	return r


## Longueur (m) du chemin à pied de `a` à `b` (INF s'il n'y en a pas).
func longueur_chemin(a: Vector2, b: Vector2) -> float:
	var c := chemin(a, b)
	if c.is_empty():
		return INF
	var l := 0.0
	var ici := a
	for q in c:
		l += ici.distance_to(q)
		ici = q
	return l


func oublier_chemins() -> void:
	_astar = null


func _case_astar(p: Vector2) -> Vector2i:
	var c := Vector2i(floori((p.x - origine.x) / (pas * 2.0)), floori((p.y - origine.y) / (pas * 2.0)))
	if _astar.is_in_boundsv(c) and _astar.is_point_solid(c):
		# Le point est libre mais sa grosse case ne l'est pas tout à fait : la voisine libre la plus proche.
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			if _astar.is_in_boundsv(c + d) and not _astar.is_point_solid(c + d):
				return c + d
	return c


## Une grosse case (2 × 2 cases) est praticable si ses quatre cases sont LIBRE.
func _construire_astar() -> void:
	_astar = AStarGrid2D.new()
	var mx := nx / 2
	var mz := nz / 2
	_astar.region = Rect2i(0, 0, mx, mz)
	_astar.cell_size = Vector2(pas * 2.0, pas * 2.0)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for k in mz:
		for i in mx:
			var n := (k * 2) * nx + i * 2
			if cases[n] != LIBRE or cases[n + 1] != LIBRE or cases[n + nx] != LIBRE or cases[n + nx + 1] != LIBRE:
				_astar.set_point_solid(Vector2i(i, k))
