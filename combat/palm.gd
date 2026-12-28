class_name Palm
extends RefCounted

signal deflected(training: bool)
var rules: Ruleset
var query: QueryWorld
var started := -1000
var used := false
var counter := 0

func _init(config: Ruleset, space: QueryWorld) -> void:
	rules = config
	query = space

func begin(cmd: CommandFrame) -> void:
	if cmd.tapped(&"palm") and cmd.tick >= started + rules.palm_interval:
		started = cmd.tick
		used = false

func in_sector(eye: Vector3, forward: Vector3, point: Vector3) -> bool:
	var dist := eye.distance_to(point)
	if dist > rules.palm_range + 0.0001:
		return false
	if dist > 0.0001 and forward.dot(eye.direction_to(point)) < cos(deg_to_rad(rules.palm_angle * 0.5)):
		return false
	return query.clear(eye, point)

func active(tick: int) -> bool:
	return tick >= started and tick < started + rules.palm_ticks and not used

func parry(training: bool) -> void:
	used = true
	counter += 1
	deflected.emit(training)

func strike(tick: int) -> bool:
	return not used and tick == started + rules.palm_contact - 1
