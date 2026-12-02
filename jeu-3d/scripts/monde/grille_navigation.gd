class_name GrilleNavigation
extends RefCounted
## Grille de navigation vue de dessus (AStarGrid2D) construite à partir d'obstacles simples :
## cercles et boîtes tournées, comme `Village.obstacles` ou `Interieur.obstacles`.
## Sert aux tests (« chaque porte est atteignable depuis la place ») et pourra servir plus tard
## (aller vers une cachette).

var astar := AStarGrid2D.new()
var origine := Vector2.ZERO
var pas := 0.5


## `zone` : rectangle du terrain (x, z) ; `rayon` : demi-largeur de la joueuse (obstacles gonflés d'autant).
func _init(zone: Rect2, obstacles: Array, rayon := 0.3, taille_case := 0.5) -> void:
	pas = taille_case
	origine = zone.position
	astar.region = Rect2i(0, 0, ceili(zone.size.x / pas), ceili(zone.size.y / pas))
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for x in astar.region.size.x:
		for y in astar.region.size.y:
			var p := centre_case(Vector2i(x, y))
			for o: Dictionary in obstacles:
				if dans_obstacle(o, p, rayon):
					astar.set_point_solid(Vector2i(x, y), true)
					break


## Vrai si `p` est dans l'obstacle gonflé de `marge`.
static func dans_obstacle(o: Dictionary, p: Vector2, marge := 0.0) -> bool:
	var centre: Vector2 = o["centre"]
	if o["type"] == "cercle":
		return p.distance_to(centre) <= float(o["rayon"]) + marge
	var d := p - centre
	# Même convention que rotation.y d'un Node3D : on ramène le point dans le repère de la boîte.
	var local := Basis(Vector3.UP, -float(o["angle"])) * Vector3(d.x, 0.0, d.y)
	var demi: Vector2 = o["demi"]
	return absf(local.x) <= demi.x + marge and absf(local.z) <= demi.y + marge


func case_de(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - origine.x) / pas), floori((p.y - origine.y) / pas))


func centre_case(c: Vector2i) -> Vector2:
	return origine + (Vector2(c) + Vector2(0.5, 0.5)) * pas


func est_libre(p: Vector2) -> bool:
	var c := case_de(p)
	return astar.is_in_boundsv(c) and not astar.is_point_solid(c)


## Chemin (liste de points) de `a` à `b`, vide s'il n'y en a pas.
func chemin(a: Vector2, b: Vector2) -> PackedVector2Array:
	var ca := case_de(a)
	var cb := case_de(b)
	if not (astar.is_in_boundsv(ca) and astar.is_in_boundsv(cb)):
		return PackedVector2Array()
	if astar.is_point_solid(ca) or astar.is_point_solid(cb):
		return PackedVector2Array()
	var cases := astar.get_id_path(ca, cb)
	var points := PackedVector2Array()
	for c in cases:
		points.append(centre_case(c))
	return points
