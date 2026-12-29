class_name BossCore
extends Runner
## Shared hand-off between the encounter, the boss-specific state machine
## and the visor. Individual bosses own all their attacks and cleanup.
signal opened(glove: bool)
signal phase_changed(number: int)
signal landed(point: Vector3)
signal hazard(amount: int)

var deck: Deck
var phase := 1
var exposed_until := -1
var _query: QueryWorld
var _victim: PlayerMotor

func mount(_level: Deck, _config: Ruleset, _player: PlayerMotor, _sensor: QueryWorld, _tick: int) -> void:
	pass

func thresholds() -> Array[float]:
	return []

func warning_key(_tick: int) -> String:
	return ""

func hint(_tick: int) -> StringName:
	return &""

func parry_point(_eye: Vector3) -> Vector3:
	return Vector3.INF

func _mount_frame(level: Deck, config: Ruleset, player: PlayerMotor, query: QueryWorld, tick: int,
		identity: Kind, health: int, size: Vector3, aperture: float) -> void:
	deck = level
	rules = config
	_victim = player
	_query = query
	kind = identity
	boss = true
	heavy = true
	hp_max = health
	hp = health
	height = size.y
	hurt_radius = minf(size.x, size.y) * 0.5
	previous = position
	until = tick + rules.wait_ticks
	state = State.WAIT
	parryable = false
	collision_layer = 0
	collision_mask = 0
	$Hull.disabled = true
	var torso := BoxShape3D.new()
	torso.size = size
	$BodyZone/Hull.shape = torso
	$BodyZone/Hull.position.y = height * 0.5
	eye.position = Vector3(0, height * 0.5, -size.z * 0.5 - 0.2)
	var lens := SphereShape3D.new()
	lens.radius = aperture
	$Facing/Eye/Hull.shape = lens
	facing.rotation.y = PI
	reset_physics_interpolation()

func _part(at: Vector3, radius: float) -> Area3D:
	var part := Area3D.new()
	part.position = at
	part.collision_layer = Layers.HURT
	part.collision_mask = 0
	part.monitoring = false
	var hit := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	hit.shape = ball
	part.add_child(hit)
	facing.add_child(part)
	return part

func _point_contact(one: Vector3, two: Vector3, radius: float, zone: Area3D) -> float:
	if zone.collision_layer == 0:
		return INF
	var point := zone.global_position
	var size: float = zone.get_child(0).shape.radius
	return QueryWorld.sweep_line(one, two, point, point, radius + size)

func sweep(one: Vector3, two: Vector3, radius: float) -> Dictionary:
	var best := INF
	var which: Area3D
	for zone in components():
		var t := _point_contact(one, two, radius, zone)
		if t < best:
			which = zone
			best = t
	return {"t": best, "zone": which}

func components() -> Array[Area3D]:
	return [eye]
