class_name Machinery
extends RefCounted
## Pivots are visual only. No doors, attacks or hits are triggered from animations.

const A := preload("res://levels/assembly.gd")
const FRONT := Vector3.BACK
var cradle: Node3D
var brake: Node3D
var rail: Node3D
var head: Node3D
var release_lamp: Node3D
var channel_lamp: Node3D
var steps: Node3D
var port_light: Node3D
var lamps: Array[Node3D] = []
var spoons: Array[Node3D] = []
var _release := -1

func build(room: RoomA) -> void:
	_pickup(room)
	_projector(room)
	_brake(room)
	_override(room)
	_steps(room)
	_pipe(room)

func _pickup(room: RoomA) -> void:
	cradle = A.pivot(room.pickup, "W1")
	Instruments.build_punch(cradle)
	cradle.scale = Vector3.ONE * 1.95
	var b := A.new(room.pickup)
	b.cylinder(Vector3(0, -0.96, 0), 0.85, 0.065, A.INK)
	b.cylinder(Vector3(0, -0.91, 0), 0.66, 0.04, A.ORANGE, Vector3.UP, true)
	b.cylinder(Vector3(0, -0.87, 0), 0.59, 0.05, A.STEEL)
	for side: int in [-1, 1]:
		b.box(Vector3(0.57 * side, -0.56, 0), Vector3(0.055, 0.56, 0.05), A.COPPER)
		b.box(Vector3(0.57 * side, -0.22, 0), Vector3(0.073, 0.14, 0.07), A.WARM, true)
	b.finish()

func _projector(room: RoomA) -> void:
	head = A.pivot(room.projector, "Drum")
	var b := A.new(head)
	b.box(Vector3(0, -0.89, -0.39), Vector3(1.65, 0.2, 1.49), A.INK)
	b.cylinder(Vector3(0, -0.74, -0.4), 0.64, 0.16, A.STEEL_2)
	b.cylinder(Vector3(0, -0.63, -0.4), 0.5, 0.09, A.COPPER)
	for side: int in [-1, 1]:
		b.box(Vector3(0.46 * side, -0.29, -0.44), Vector3(0.26, 0.95, 0.79), A.STEEL)
		b.cylinder(Vector3(0.62 * side, -0.011, -0.45), 0.18, 0.17, A.COPPER, Vector3.RIGHT)
	b.cylinder(Vector3(0, 0, -0.59), 0.55, 0.79, A.COPPER, FRONT)
	b.cylinder(Vector3(0, 0, -0.22), 0.47, 0.34, A.STEEL_2, FRONT)
	b.cylinder(Vector3(0, 0, -0.016), 0.431, 0.09, A.DARK, FRONT)
	b.arc(Vector3(0, 0, 0.038), 0.339, 0.054, 0.054, A.WARM, true, 0.52)
	b.cylinder(Vector3(0, 0, 0.033), 0.19, 0.07, A.INK, FRONT)
	b.cylinder(Vector3(0, 0, 0.081), 0.077, 0.038, A.ORANGE, FRONT, true)
	b.finish()
	for i in range(3):
		var lamp := A.pivot(head, "Charge", Vector3(0.19 * (i - 1), 0.57, -0.14))
		lamps.append(lamp)
		var light := A.new(lamp)
		light.box(Vector3.ZERO, Vector3(0.12, 0.126, 0.086), A.WARM, true)
		light.finish()

func _brake(room: RoomA) -> void:
	brake = A.pivot(room, "Hoist", room.brake.position)
	rail = A.pivot(room, "GuideRopes", room.brake.position)
	var cables := A.new(rail)
	var b := A.new(brake)
	for side: int in [-1, 1]:
		cables.rod(Vector3(side * 0.91, 0.44, -0.23), Vector3(side * 0.91, 1.83, -0.23), 0.086, A.DARK)
		cables.rod(Vector3(side * 1.17, 0.44, -0.45), Vector3(side * 1.17, 1.83, -0.45), 0.042, A.COPPER)
		b.box(Vector3(side * 1.1, 0, -0.29), Vector3(0.29, 1.62, 0.7), A.COPPER)
		for y in [-0.53, 0.53]:
			b.cylinder(Vector3(side * 1.1, y, 0.088), 0.082, 0.12, A.EDGE, FRONT)
		b.box(Vector3(side * 1.18, 0.15, 0.09), Vector3(0.065, 0.48, 0.11), A.GOLD, true)
	cables.finish()
	var mount := A.new(room)
	mount.box(Vector3(0, 4.85, -31.42), Vector3(3.1, 0.28, 0.8), A.COPPER)
	for sign_: int in [-1, 1]:
		mount.box(Vector3(sign_ * 1.16, 4.85, -32.6), Vector3(0.3, 0.25, 2.56), A.INK)
	mount.finish()
	b.cylinder(Vector3(0, 0, -0.37), 1.23, 0.65, A.INK, FRONT)
	b.cylinder(Vector3(0, 0, 0.018), 1.05, 0.16, A.STEEL_2, FRONT)
	b.cylinder(Vector3(0, 0, 0.124), 0.94, 0.062, A.DARK, FRONT)
	b.arc(Vector3(0, 0, 0.183), 0.812, 0.079, 0.05, A.WHITE, true, 0.0, 44)
	b.arc(Vector3(0, 0, 0.19), 0.61, 0.029, 0.05, A.COPPER, false)
	for x in [-0.316, 0.0, 0.316]:
		b.box(Vector3(x, 0.07, 0.216), Vector3(0.175, 0.62, 0.11), A.WHITE, true)
	b.box(Vector3(0, -0.28, 0.216), Vector3(0.81, 0.17, 0.11), A.WHITE, true)
	b.finish()
	release_lamp = A.pivot(room, "Released", room.gate.position + Vector3(0, 4.46, 0.77))
	var on := A.new(release_lamp)
	on.box(Vector3.ZERO, Vector3(4.1, 0.19, 0.08), A.TEAL, true)
	on.finish()
	port_light = A.pivot(room, "Warning")
	var port := A.new(port_light)
	port.cylinder(Vector3(0, 0.026, 0), 1.26, 0.05, A.ORANGE, Vector3.UP, true)
	port.cylinder(Vector3(0, 0.06, 0), 1.1, 0.03, A.INK)
	port.finish()
	port_light.visible = false
	release_lamp.visible = false

func _override(room: RoomA) -> void:
	var b := A.new(room.panel)
	b.box(Vector3(0, 0, -0.21), Vector3(1.11, 1.55, 0.6), A.DARK)
	b.box(Vector3(0, 0, 0.12), Vector3(0.92, 1.36, 0.12), A.COPPER)
	b.box(Vector3(0, 0.081, 0.22), Vector3(0.71, 0.97, 0.11), A.INK)
	b.cylinder(Vector3(0, 0.19, 0.29), 0.22, 0.18, A.STEEL_2, FRONT)
	b.finish()
	channel_lamp = A.pivot(room.panel, "Emergency")
	var lamp := A.new(channel_lamp)
	lamp.cylinder(Vector3(0, 0.19, 0.381), 0.2, 0.042, A.WHITE, FRONT, true)
	lamp.box(Vector3(0, -0.24, 0.3), Vector3(0.53, 0.077, 0.03), A.TEAL, true)
	lamp.finish()
	channel_lamp.visible = false

func _steps(room: RoomA) -> void:
	steps = A.pivot(room, "Footprints")
	var b := A.new(steps)
	for i in range(8):
		var at := Vector3(-3.2 + i * 0.91, 0.095, -22.9 + 0.2 * (-1 if i % 2 == 0 else 1))
		b.box(at, Vector3(0.24, 0.024, 0.196), A.WARM, true)
		b.box(at - Vector3.RIGHT * 0.25, Vector3(0.11, 0.024, 0.18), A.WARM, true)
		b.cylinder(at + Vector3.RIGHT * 0.122, 0.098, 0.021, A.WARM, Vector3.UP, true)
	b.finish()
	steps.visible = false

func _pipe(room: RoomA) -> void:
	var b := A.new(room)
	b.rod(Vector3(-3.75, 0.68, -2.7), Vector3(-3.75, 0.68, -5.88), 0.096, A.COPPER)
	for z in [-3.0, -5.66]:
		b.cylinder(Vector3(-3.75, 0.34, z), 0.092, 0.68, A.STEEL)
		b.cylinder(Vector3(-3.75, 0.68, z), 0.16, 0.106, A.EDGE, FRONT)
	b.finish()
	for i in range(5):
		var spoon := A.pivot(room, "Spoon", Vector3(-3.65, 0.69, -3.46 - i * 0.36))
		var part := A.new(spoon)
		part.rod(Vector3.ZERO, Vector3(0, -0.27, 0), 0.019, A.EDGE)
		part.ball(Vector3(0, -0.306, 0), Vector3(0.04, 0.13, 0.081), A.BONE)
		part.finish()
		spoons.append(spoon)

func sync(game: GameSession) -> void:
	var t := game.tick
	var room := game.room
	cradle.position.y = 0.07 * sin(t * 0.04)
	cradle.rotation.y = 1.19 + 0.18 * sin(t * 0.029)
	port_light.visible = game.port != null
	if game.port:
		port_light.global_position = game.port.global_position
	if game.receiver.opened and _release < 0:
		_release = t
	var progress := clampf(float(t - _release) / 39, 0.0, 1.0) if _release >= 0 else 0.0
	brake.position.y = room.brake.position.y + 3.1 * smoothstep(0, 1, progress)
	brake.rotation.z = progress * PI
	rail.position.y = brake.position.y
	rail.visible = progress < 0.41
	head.position.y = -1.75 * smoothstep(0.0, 0.74, progress)
	head.visible = progress < 0.74
	release_lamp.visible = game.receiver.opened
	steps.visible = room.misses >= game.rules.footprints_after and not game.receiver.opened
	channel_lamp.visible = (room.manual_enabled or game.replay) and not game.receiver.opened
	for i in range(3):
		var dt := room.volley_at - t + i * game.rules.ring_spacing
		if dt <= 0:
			dt += game.rules.repeat_ticks
		lamps[i].visible = not game.receiver.opened and dt <= game.rules.warning_ticks
	for i in range(spoons.size()):
		spoons[i].rotation.z = sin(t * 0.22 - i * 0.75) * (0.58 if t < 130 else 0.09)
