class_name QueryWorld
extends RefCounted
## All casts query the current physics space. No references to another run's RID.

const TIE := 0.0001
const MISS := INF
var anchor: Node3D
var _sphere := SphereShape3D.new()

func _init(node: Node3D) -> void:
	anchor = node

func ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	if a.is_equal_approx(b):
		return {}
	var query := PhysicsRayQueryParameters3D.create(a, b, mask)
	query.collide_with_areas = true
	query.hit_from_inside = true
	return anchor.get_world_3d().direct_space_state.intersect_ray(query)

func clear(a: Vector3, b: Vector3) -> bool:
	return ray(a, b, Layers.WORLD).is_empty()

func aim(camera: Camera3D, reach: float) -> Dictionary:
	var origin := camera.global_position
	var goal := origin - camera.global_basis.z * reach
	var hit := ray(origin, goal, Layers.PLAYER_SHOT)
	if hit.is_empty():
		return {"position": goal, "collider": null, "normal": Vector3.ZERO}
	return hit

func sphere_cast(a: Vector3, b: Vector3, radius: float, mask: int) -> Dictionary:
	var space := anchor.get_world_3d().direct_space_state
	_sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _sphere
	query.transform = Transform3D(Basis.IDENTITY, a)
	query.collision_mask = mask
	query.collide_with_areas = true
	# cast_motion ignores initial overlaps. Always test that case, even for a zero step.
	var hits := space.intersect_shape(query, 8)
	if not hits.is_empty():
		return {"t": 0.0, "collider": hits[0].collider}
	if a == b:
		return {}
	query.motion = b - a
	var fraction := space.cast_motion(query)
	if fraction.is_empty() or fraction[0] >= 1.0:
		return {}
	var t := fraction[1]
	query.motion = Vector3.ZERO
	query.transform = Transform3D(Basis.IDENTITY, a.lerp(b, minf(1.0, t + 0.00001)))
	hits = space.intersect_shape(query, 8)
	# A wall still blocks the shot when the physics backend reports only a safe fraction.
	if hits.is_empty() and mask != Layers.WORLD:
		return {}
	return {"t": t, "collider": null if hits.is_empty() else hits[0].collider}

static func nearest(p: Vector3, a: Vector3, b: Vector3) -> Vector3:
	if a == b:
		return a
	return Geometry3D.get_closest_point_to_segment(p, a, b)

static func sweep_line(a: Vector3, b: Vector3, c: Vector3, d: Vector3, radius: float) -> float:
	# Time of entry into a closed capsule. The minimum of the distance function
	# can be well behind a wall, even when the near side of the capsule is in front.
	var squared := radius * radius
	if a.distance_squared_to(nearest(a, c, d)) <= squared:
		return 0.0
	if a == b:
		return MISS
	var closest: Vector3
	if c == d:
		closest = nearest(c, a, b)
	else:
		closest = Geometry3D.get_closest_points_between_segments(a, b, c, d)[0]
	if closest.distance_squared_to(nearest(closest, c, d)) > squared + 1e-7:
		return MISS
	var low := 0.0
	var high := clampf((closest - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
	for i in range(18):
		var mid := (low + high) * 0.5
		var point := a.lerp(b, mid)
		if point.distance_squared_to(nearest(point, c, d)) <= squared:
			high = mid
		else:
			low = mid
	return high
