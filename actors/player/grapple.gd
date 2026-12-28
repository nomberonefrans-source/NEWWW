class_name Grapple
extends RefCounted
## A tether has exactly one moving end. The motor owns the player transform.
## A light target receives its velocity just before its own physics step.

signal attached(at: Vector3)
signal detached
var rules: Ruleset
var query: QueryWorld
var rings: Array[Vector3] = []
var targets: Array[Runner]
var anchor := Vector3.INF
var preview := Vector3.INF
var towing := false
var moving := false
var ready_at := 0
var until := -1
var _owner: Runner
var _attached_to_machine := false
var _candidate: Runner
var _best_cos := 0.0
var _best_dist := INF

func _init(config: Ruleset, space: QueryWorld, points: Array[Vector3], enemies: Array[Runner]) -> void:
	rules = config
	query = space
	rings = points
	targets = enemies

func _consider(origin: Vector3, forward: Vector3, point: Vector3, machine: Runner) -> void:
	var offset := point - origin
	var distance := offset.length()
	if distance > rules.hook_distance or distance <= rules.hook_stop:
		return
	var alignment := forward.dot(offset / distance)
	if alignment < _best_cos or (is_equal_approx(alignment, _best_cos) and distance >= _best_dist):
		return
	if not query.clear(origin, point):
		return
	_best_cos = alignment
	_best_dist = distance
	preview = point
	_candidate = machine

func scan(origin: Vector3, forward: Vector3) -> void:
	preview = Vector3.INF
	_candidate = null
	_best_dist = INF
	_best_cos = cos(deg_to_rad(rules.hook_half_angle))
	for point in rings:
		_consider(origin, forward, point, null)
	for enemy in targets:
		if enemy.hp > 0:
			_consider(origin, forward, enemy.centre(), enemy)

func _attach(tick: int) -> void:
	_owner = _candidate
	_attached_to_machine = _owner != null
	anchor = preview
	towing = _owner != null and not _owner.heavy
	until = tick + rules.hook_duration
	if towing:
		_owner.pin_until = -1
		_owner.push_until = -1
		if _owner.kind == Runner.Kind.GULL:
			_owner.stun(tick)
	attached.emit(anchor)

func release(tick: int) -> void:
	if not anchor.is_finite():
		return
	anchor = Vector3.INF
	towing = false
	moving = false
	_owner = null
	_attached_to_machine = false
	ready_at = tick + rules.hook_cooldown
	detached.emit()

func step(cmd: CommandFrame, hero: PlayerMotor, dt: float, jump_buffered: bool) -> bool:
	moving = false
	var tick := cmd.tick
	if hero.dash_left > 0:
		release(tick)
		return false
	var origin := hero.camera.global_position
	if not anchor.is_finite():
		if tick < ready_at:
			preview = Vector3.INF
			return false
		scan(origin, -hero.camera.global_basis.z)
		if not cmd.down(&"hook") or not preview.is_finite():
			return false
		_attach(tick)
	if _attached_to_machine:
		if not is_instance_valid(_owner) or _owner.hp <= 0 or not _owner.visible:
			release(tick)
			return false
		anchor = _owner.centre()
	var dist := anchor.distance_to(origin)
	if dist <= rules.hook_stop + 0.001:
		# Hitting the stop removes only inward speed. Voluntary release keeps
		# momentum, as does jumping along the tangent before reaching the stop.
		if not towing and hero.velocity.dot(anchor - origin) > 0:
			hero.velocity = hero.velocity.slide(origin.direction_to(anchor))
		release(tick)
		return false
	if not cmd.down(&"hook") or tick >= until or dist > rules.hook_distance or not query.clear(origin, anchor):
		release(tick)
		return false
	var direction := origin.direction_to(anchor)
	if jump_buffered:
		hero.velocity = hero.velocity.slide(direction) * rules.hook_keep + Vector3.UP * rules.hook_launch
		release(tick)
		return true
	var limit := (dist - rules.hook_stop) / dt
	if towing:
		_owner.pull = -direction * minf(limit, rules.hook_return_speed)
	else:
		var tangent := hero.velocity.slide(direction)
		hero.velocity = (direction * minf(limit, rules.hook_speed) + tangent).limit_length(rules.hook_speed)
		moving = true
	return false
