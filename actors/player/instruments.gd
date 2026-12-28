class_name Instruments
extends RefCounted
## Camera-space models are decorative. The physical hand socket is on the camera.

const A := preload("res://levels/assembly.gd")
const BLUE := Color("28639b")
const SKY := Color("659fc9")
const RUBBER := Color("17222d")
const GLOVE := Color("364a5c")

var rig: Node3D
var punch: Node3D
var piston: Node3D
var reel: Node3D
var spool: Node3D
var ready_lamp: Node3D
var models := {}
var previous := 0
var _switched := -100
var _fired := -100
var _dashed := -100

func build(hero: PlayerMotor) -> void:
	rig = A.pivot(hero.camera, "Equipment")
	# Keep the entire model inside the player capsule, including at point-blank range.
	rig.scale = Vector3.ONE * 0.29
	punch = A.pivot(rig, "Punch")
	reel = A.pivot(rig, "Reel")
	build_punch(punch)
	var grip := A.new(punch)
	grip.box(Vector3(0.01, -0.117, 0.06), Vector3(0.115, 0.146, 0.16), RUBBER, false, Vector3(-0.33, 0, 0))
	for i in range(3):
		grip.box(Vector3(-0.005, -0.083 - i * 0.034, 0.004), Vector3(0.115, 0.03, 0.057), GLOVE)
	grip.box(Vector3(-0.053, -0.084, 0.087), Vector3(0.041, 0.041, 0.123), GLOVE, false, Vector3(0.42, 0, 0))
	grip.rod(Vector3(0.013, -0.152, 0.098), Vector3(0.132, -0.31, 0.37), 0.099, RUBBER)
	grip.finish()
	piston = A.pivot(punch, "Driver")
	var spring := A.new(piston)
	spring.cylinder(Vector3(0.028, -0.01, 0.056), 0.013, 0.259, A.EDGE, Vector3.RIGHT)
	spring.cylinder(Vector3(0.163, -0.01, 0.056), 0.023, 0.025, A.COPPER, Vector3.RIGHT)
	spring.finish()
	ready_lamp = A.pivot(punch, "Lamp")
	var lamp := A.new(ready_lamp)
	lamp.box(Vector3(0, 0.025, 0.174), Vector3(0.063, 0.009, 0.007), A.TEAL, true)
	lamp.finish()
	_build_reel()

static func build_punch(parent: Node3D) -> void:
	var b := A.new(parent)
	b.box(Vector3(0, -0.023, 0), Vector3(0.134, 0.114, 0.322), RUBBER)
	b.box(Vector3(0, -0.015, -0.016), Vector3(0.155, 0.073, 0.27), BLUE)
	b.box(Vector3(0, -0.01, 0.14), Vector3(0.125, 0.102, 0.051), A.STEEL)
	b.box(Vector3(0, 0.008, 0.167), Vector3(0.1, 0.051, 0.01), A.INK)
	b.box(Vector3(0, 0.033, -0.022), Vector3(0.074, 0.019, 0.24), A.DARK)
	b.box(Vector3(0, 0.044, -0.016), Vector3(0.03, 0.006, 0.205), A.COPPER)
	b.box(Vector3(0, 0.048, -0.016), Vector3(0.011, 0.003, 0.177), A.WARM, true)
	for side: int in [-1, 1]:
		var x := side * 0.071
		b.box(Vector3(x, 0.018, -0.075), Vector3(0.039, 0.094, 0.363), BLUE)
		b.box(Vector3(x, 0.067, -0.085), Vector3(0.036, 0.009, 0.344), SKY)
		b.box(Vector3(x, 0.054, -0.216), Vector3(0.046, 0.05, 0.049), A.INK)
		b.box(Vector3(x, 0.029, 0.084), Vector3(0.045, 0.084, 0.052), A.COPPER)
		b.box(Vector3(x, 0.072, 0.084), Vector3(0.046, 0.008, 0.019), A.ORANGE)
		b.box(Vector3(x, 0.033, -0.262), Vector3(0.04, 0.13, 0.042), BLUE)
		b.box(Vector3(x, 0.088, -0.237), Vector3(0.016, 0.014, 0.013), A.TEAL, true)
		for i in range(4):
			b.box(Vector3(x, 0.074, 0.021 - i * 0.038), Vector3(0.024, 0.008, 0.013), RUBBER)
		for z in [-0.175, 0.035]:
			b.cylinder(Vector3(side * 0.094, 0.026, z), 0.014, 0.009, A.EDGE, Vector3.RIGHT)
			b.cylinder(Vector3(side * 0.099, 0.026, z), 0.006, 0.009, A.INK, Vector3.RIGHT)
	b.box(Vector3(0, -0.007, -0.261), Vector3(0.145, 0.053, 0.047), BLUE)
	b.box(Vector3(0, 0.068, -0.26), Vector3(0.105, 0.021, 0.032), A.INK)
	b.box(Vector3(0, 0.077, -0.261), Vector3(0.013, 0.025, 0.019), A.WARM, true)
	b.cylinder(Vector3(0, -0.013, -0.189), 0.034, 0.221, A.STEEL, Vector3.FORWARD)
	b.cylinder(Vector3(0, -0.013, -0.306), 0.024, 0.05, A.COPPER, Vector3.FORWARD)
	b.cylinder(Vector3(0, -0.013, -0.33), 0.018, 0.008, A.DARK, Vector3.FORWARD)
	b.box(Vector3(0, -0.097, 0.05), Vector3(0.069, 0.13, 0.102), RUBBER)
	b.box(Vector3(-0.095, -0.015, -0.079), Vector3(0.008, 0.017, 0.14), A.BONE)
	b.sign_text("W1", Vector3(0, -0.004, 0.175), 0.031, A.BONE)
	b.finish()

func _build_reel() -> void:
	var b := A.new(reel)
	b.rod(Vector3(-0.102, -0.1, 0.265), Vector3(0.0, 0.0, 0.022), 0.086, RUBBER)
	b.box(Vector3(0, 0.003, -0.035), Vector3(0.157, 0.105, 0.162), GLOVE)
	b.box(Vector3(0, 0.034, -0.013), Vector3(0.185, 0.07, 0.19), RUBBER)
	b.box(Vector3(0, 0.072, 0.009), Vector3(0.18, 0.034, 0.133), A.COPPER)
	for i in range(4):
		b.box(Vector3(-0.061 + i * 0.039, 0.011, -0.145), Vector3(0.035, 0.085, 0.069), GLOVE)
		b.box(Vector3(-0.061 + i * 0.039, 0.049, -0.144), Vector3(0.025, 0.023, 0.043), A.STEEL_2)
	for i in range(3):
		b.box(Vector3(0.001, 0.063 + i * 0.01, 0.083), Vector3(0.092, 0.005, 0.012), A.INK)
	b.cylinder(Vector3(0, 0.093, -0.023), 0.09, 0.034, RUBBER)
	b.cylinder(Vector3(0, 0.112, -0.023), 0.078, 0.019, A.EDGE)
	b.cylinder(Vector3(0, 0.135, -0.023), 0.066, 0.04, A.TEAL, Vector3.UP, true)
	b.cylinder(Vector3(0, 0.159, -0.023), 0.078, 0.014, A.COPPER)
	b.cylinder(Vector3(0, 0.167, -0.023), 0.065, 0.008, A.INK)
	b.cylinder(Vector3(0, 0.176, -0.023), 0.027, 0.019, A.TEAL, Vector3.UP, true)
	b.finish()
	spool = A.pivot(reel, "Spool", Vector3(0, 0.173, -0.023))
	var wheel := A.new(spool)
	for i in range(8):
		var angle := i * PI / 4.0
		var offset := Vector3(0, 0, 0.047).rotated(Vector3.UP, angle)
		wheel.box(offset, Vector3(0.011, 0.012, 0.028), A.ORANGE, false, Vector3(0, angle, 0))
	wheel.finish()

func kick(tick: int) -> void:
	_fired = tick

func dash(tick: int) -> void:
	_dashed = tick

func sync(game: GameSession, sway := true) -> void:
	var t := game.tick
	var recoil := clampf(1 - float(t - _fired) / 10, 0, 1) if sway else 0.0
	var boost := clampf(1 - float(t - _dashed) / 16, 0, 1)
	var parry := clampf(1 - float(t - game.palm.started) / 16, 0, 1)
	var slot := game.weapon.slot
	if previous != slot:
		_switched = t
		previous = slot
		_fired = -100
		if slot > 1 and not models.has(slot):
			var model := Implements.new()
			model.build(rig, slot)
			models[slot] = model
	var draw := clampf(1.0 - float(t - _switched) / game.rules.swap_ticks, 0.0, 1.0)
	var speed := game.hero.velocity.slide(Vector3.UP).length()
	var stride := minf(speed / game.rules.top_speed, 1.0) if game.hero.grounded and sway else 0.0
	var bob := Vector3(0.009 * sin(t * 0.16), 0.009 * cos(t * 0.32), 0) * stride
	for id: int in models:
		var model: Implements = models[id]
		model.root.visible = id == slot
		if id == slot:
			model.root.position = Vector3(0.38, -0.302 - 0.086 * boost - 0.35 * draw, -0.661 + 0.099 * recoil) + bob
			model.root.rotation = Vector3(0.025 + 0.174 * recoil - 0.22 * draw, 0.193, -0.046 - 0.31 * draw)
			model.sync(t, recoil, t >= game.weapon.alt_ready_at)
	punch.visible = slot == 1
	punch.position = Vector3(0.31, -0.267 - 0.086 * boost - 0.35 * draw, -0.594 + 0.067 * recoil) + bob
	punch.rotation = Vector3(0.029 + 0.155 * recoil, 0.16, -0.035)
	piston.position.x = recoil * 0.093
	ready_lamp.visible = t >= game.weapon.alt_ready_at
	reel.position = Vector3(-0.302 + 0.13 * parry, -0.368 + 0.14 * parry, -0.475 - 0.15 * parry)
	reel.rotation = Vector3(0.36 + parry * 0.5, -0.28, -0.36)
	spool.rotation.y = t * 0.012 + boost * TAU
