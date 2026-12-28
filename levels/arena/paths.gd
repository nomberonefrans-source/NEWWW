class_name DeckPaths
extends RefCounted
## Two heights at a grid location can be different nodes. This keeps the
## passages below a catwalk open. Slopes derive from the collision planes.
var graph := AStar3D.new()
var cells := {}
var _next_check := {}
var _tracked := {}
var _next_id := 1

func bake(deck: Deck) -> void:
	var sectors: Array[Dictionary] = []
	for part in deck.pieces:
		if part.kind not in [&"WALL", &"NORTH", &"SOUTH", &"ROOF", &"GATE", &"HALL"]:
			var size: Vector3 = part.size
			var centre: Vector3 = part.centre
			var slope: float = part.rot.x
			var half := Vector2(size.x, size.z * cos(slope)) * 0.5
			var footprint := Vector2(centre.x, centre.z)
			var offset := Vector2(0, sin(slope) * size.y * 0.5)
			var top := centre.y + cos(slope) * size.y * 0.5
			sectors.append({"bounds": Rect2(footprint + offset - half, half * 2),
				"top": top, "bottom": centre.y - size.y * 0.5, "slope": tan(slope),
				"centre": centre.z + offset.y, "rise": size.y})
	for x in range(-int(deck.width * 0.5), int(deck.width * 0.5)):
		for z in range(-int(deck.depth), 0):
			var pos := Vector2(x + 0.5, z + 0.5)
			var floors: Array[Vector2] = []
			for sector in sectors:
				if not sector.bounds.has_point(pos):
					continue
				var altitude: float = sector.top + (sector.centre - pos.y) * sector.slope
				floors.append(Vector2(altitude, altitude - sector.rise))
			for layer in floors:
				if not _blocked(floors, layer.x):
					_point(Vector2i(x, z), Vector3(pos.x, layer.x, pos.y))

func _blocked(floors: Array[Vector2], at: float) -> bool:
	for obstacle in floors:
		if obstacle.y < at + 1.82 and obstacle.x > at + 0.02:
			return true
	return false

func _point(key: Vector2i, point: Vector3) -> void:
	if not cells.has(key):
		cells[key] = []
	for old: int in cells[key]:
		if graph.get_point_position(old).distance_to(point) < 0.05:
			return
	graph.add_point(_next_id, point)
	cells[key].append(_next_id)
	# Cardinal connections cannot cut diagonally through the corner of a support.
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.UP]:
		for other: int in cells.get(key + direction, []):
			if absf(graph.get_point_position(other).y - point.y) <= 0.65:
				graph.connect_points(other, _next_id)
	_next_id += 1

func route(start: Vector3, finish: Vector3) -> PackedVector3Array:
	if graph.get_point_count() == 0:
		return PackedVector3Array()
	var a := graph.get_closest_point(start)
	var b := graph.get_closest_point(finish)
	return graph.get_point_path(a, b, true)

func update(enemy: Runner, goal: Vector3, tick: int, query: QueryWorld) -> void:
	if enemy.kind == Runner.Kind.GULL or enemy.boss:
		return
	var previous: Vector3 = _tracked.get(enemy.id, Vector3.INF)
	if tick < _next_check.get(enemy.id, 0) and previous.distance_to(goal) < 1.5 and enemy.global_position.distance_to(enemy.waypoint) > 0.5:
		return
	_next_check[enemy.id] = tick + 15
	_tracked[enemy.id] = goal
	enemy.waypoint = Vector3.INF
	var start := enemy.global_position
	var flat := (goal - start).slide(Vector3.UP)
	if flat.length_squared() < 0.35:
		return
	var sideways := flat.normalized().cross(Vector3.UP) * (enemy.hurt_radius + 0.07)
	if absf(goal.y - start.y) < 0.9 and enemy.stuck < 45:
		var delta := Vector3.UP * 0.4
		if query.clear(start + delta + sideways, goal + delta + sideways) and query.clear(start + delta - sideways, goal + delta - sideways):
			return
	var points := route(start, goal)
	for i in range(1, points.size()):
		if (points[i] - start).slide(Vector3.UP).length() > 0.4:
			enemy.waypoint = points[i]
			return

func forget(id: int) -> void:
	_tracked.erase(id)
	_next_check.erase(id)
