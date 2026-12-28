class_name Shot
extends RefCounted

enum Kind { RING, RETURNED, DEFLECTED, BLOCKED }

var id: int
var kind: Kind
var position: Vector3
var velocity: Vector3
var radius: float
var born: int
var expires: int
var consumed := false
## Empty for live fire. A training token keeps its channel even after a deflection.
var channel: StringName
var damage: int
var owner_kind := 0

func _init(number: int, type: Kind, source: Vector3, speed: Vector3,
		tick: int, config: Ruleset, training: StringName, power: int) -> void:
	id = number
	kind = type
	position = source
	velocity = speed
	radius = config.shot_radius
	born = tick
	expires = tick + config.shot_life + 1
	channel = training
	damage = power if channel.is_empty() else 0
