class_name Implements
extends RefCounted
## Each tool has its own silhouette and one driven mechanical assembly.
const A := preload("res://levels/assembly.gd")
const RUBBER := Color("17222d")
const VERD := Color("277b77")
const IRON := Color("496177")
const ENAMEL := Color("dfd6bc")
const RED := Color("ce3f25")
const HONEY := Color("ffbf4a")

var root: Node3D
var active: Node3D
var lamp: Node3D
var type: int

func build(parent: Node3D, id: int) -> void:
	root = A.pivot(parent, "W%d" % id)
	active = A.pivot(root, "Actuator")
	lamp = A.pivot(root, "Lamp")
	type = id
	var b := A.new(root)
	var moving := A.new(active)
	var glow := A.new(lamp)
	b.box(Vector3(0, -0.125, 0.025), Vector3(0.085, 0.18, 0.094), RUBBER, false, Vector3(-0.41, 0, 0))
	b.rod(Vector3(0, -0.148, 0.083), Vector3(0.162, -0.31, 0.387), 0.105, RUBBER)
	for i in range(4):
		b.box(Vector3(-0.017, -0.104 - i * 0.031, -0.019), Vector3(0.114, 0.028, 0.054), IRON)
	match type:
		2: _bellows(b, moving)
		3: _spear(b, moving)
		4: _brine(b, moving)
		5: _choir(b, moving)
		6: _blade(b, moving)
	b.box(Vector3(0, -0.013, 0.156), Vector3(0.138, 0.116, 0.058), A.INK)
	b.box(Vector3(0, 0.002, 0.185), Vector3(0.101, 0.054, 0.014), RUBBER)
	b.sign_text("W%d" % type, Vector3(0, 0.001, 0.195), 0.038, A.WHITE)
	glow.box(Vector3(0, 0.038, 0.188), Vector3(0.076, 0.01, 0.009), A.TEAL, true)
	for sign_: int in [-1, 1]:
		b.cylinder(Vector3(sign_ * 0.053, -0.045, 0.184), 0.008, 0.018, A.EDGE, Vector3.BACK)
	b.finish()
	moving.finish()
	glow.finish()

func _bellows(b: Assembly, moving: Assembly) -> void:
	b.box(Vector3(0, -0.039, 0.017), Vector3(0.278, 0.137, 0.27), RED)
	b.box(Vector3(0, -0.017, 0.127), Vector3(0.242, 0.111, 0.049), A.COPPER)
	for side: int in [-1, 1]:
		var x := side * 0.081
		b.cylinder(Vector3(x, 0.003, -0.137), 0.086, 0.41, A.INK, Vector3.FORWARD)
		b.cylinder(Vector3(x, 0.013, -0.323), 0.09, 0.16, IRON, Vector3.FORWARD)
		b.cylinder(Vector3(x, 0.013, -0.405), 0.092, 0.034, RED, Vector3.FORWARD)
		b.cylinder(Vector3(x, 0.013, -0.425), 0.064, 0.013, RUBBER, Vector3.FORWARD)
		b.box(Vector3(side * 0.165, -0.013, -0.057), Vector3(0.029, 0.058, 0.38), RED)
		b.box(Vector3(side * 0.165, 0.02, -0.053), Vector3(0.017, 0.012, 0.29), HONEY, true)
		for i in range(8):
			moving.cylinder(Vector3(x, 0, 0.103 - i * 0.043), 0.098, 0.026, ENAMEL, Vector3.FORWARD)
			moving.cylinder(Vector3(x, 0, 0.08 - i * 0.043), 0.088, 0.018, IRON, Vector3.FORWARD)
		b.box(Vector3(side * 0.077, 0.103, -0.051), Vector3(0.035, 0.027, 0.36), RED)
		b.cylinder(Vector3(side * 0.051, 0.12, 0.095), 0.008, 0.034, A.BONE, Vector3.RIGHT)
		b.box(Vector3(side * 0.079, 0.116, -0.212), Vector3(0.018, 0.013, 0.023), HONEY, true)
	b.box(Vector3(0, 0.044, 0.137), Vector3(0.25, 0.035, 0.063), RED)
	b.box(Vector3(0, 0.081, 0.079), Vector3(0.07, 0.078, 0.041), A.INK)
	b.box(Vector3(0, 0.093, 0.106), Vector3(0.027, 0.036, 0.014), A.WARM, true)

func _spear(b: Assembly, moving: Assembly) -> void:
	b.box(Vector3(0, 0, -0.125), Vector3(0.156, 0.126, 0.54), IRON)
	b.box(Vector3(0, -0.035, -0.126), Vector3(0.175, 0.061, 0.556), A.DARK)
	b.box(Vector3(0, 0.075, -0.18), Vector3(0.07, 0.064, 0.508), RUBBER)
	moving.box(Vector3(0, 0.089, -0.232), Vector3(0.037, 0.053, 0.594), A.EDGE)
	moving.box(Vector3(0, 0.116, -0.232), Vector3(0.012, 0.006, 0.58), HONEY, true)
	moving.box(Vector3(0, 0.074, -0.512), Vector3(0.061, 0.057, 0.061), HONEY, false, Vector3(0, PI * 0.25, 0))
	for i in range(7):
		b.box(Vector3(0, 0.041, 0.095 - i * 0.078), Vector3(0.191, 0.084, 0.041), A.COPPER)
		b.box(Vector3(0, 0.086, 0.095 - i * 0.078), Vector3(0.193, 0.01, 0.016), A.BONE)
	b.arc(Vector3(0, 0.012, 0.026), 0.142, 0.027, 0.054, A.COPPER)
	b.arc(Vector3(0, 0.012, 0.058), 0.142, 0.01, 0.015, HONEY, true, 0.53)
	b.cylinder(Vector3(-0.149, 0.0, 0.09), 0.034, 0.118, A.DARK, Vector3.FORWARD)

func _brine(b: Assembly, moving: Assembly) -> void:
	b.box(Vector3(0, -0.032, -0.052), Vector3(0.19, 0.118, 0.39), VERD)
	b.cylinder(Vector3(0, 0.045, -0.11), 0.127, 0.317, A.INK, Vector3.FORWARD)
	b.cylinder(Vector3(0, 0.05, -0.092), 0.129, 0.284, VERD, Vector3.FORWARD)
	b.cylinder(Vector3(0, 0.05, -0.102), 0.13, 0.11, A.TEAL, Vector3.FORWARD, true)
	b.cylinder(Vector3(0, 0.044, -0.302), 0.094, 0.116, ENAMEL, Vector3.FORWARD)
	b.cylinder(Vector3(0, 0.048, -0.368), 0.064, 0.062, A.INK, Vector3.FORWARD)
	for i in [-0.239, -0.178, -0.026, 0.045]:
		b.cylinder(Vector3(0, 0.05, i), 0.138, 0.024, A.COPPER, Vector3.FORWARD)
	for side: int in [-1, 1]:
		b.rod(Vector3(0.11 * side, 0.14, 0.043), Vector3(0.11 * side, 0.14, -0.283), 0.017, ENAMEL)
		b.cylinder(Vector3(side * 0.121, -0.024, -0.068), 0.046, 0.377, VERD, Vector3.FORWARD)
		b.cylinder(Vector3(side * 0.121, -0.024, 0.113), 0.04, 0.024, HONEY, Vector3.FORWARD)
	var at := Vector3(0, 0.104, 0.094)
	b.cylinder(at, 0.091, 0.056, A.INK, Vector3.FORWARD)
	b.cylinder(at + Vector3.BACK * 0.034, 0.075, 0.021, ENAMEL, Vector3.FORWARD)
	active.position = at + Vector3.BACK * 0.048
	for i in range(16):
		var rot := TAU * i / 16.0
		moving.box(Vector3.UP.rotated(Vector3.BACK, rot) * 0.06, Vector3(0.008, 0.014, 0.006), VERD, false, Vector3(0, 0, rot))
	moving.box(Vector3(0, 0.021, 0), Vector3(0.009, 0.061, 0.01), RED)
	moving.cylinder(Vector3.ZERO, 0.013, 0.018, RUBBER, Vector3.FORWARD)

func _choir(b: Assembly, moving: Assembly) -> void:
	b.box(Vector3(0, 0, -0.11), Vector3(0.204, 0.18, 0.483), A.DARK)
	b.box(Vector3(0, 0.037, 0.082), Vector3(0.249, 0.095, 0.127), A.COPPER)
	b.box(Vector3(0, 0.095, 0.083), Vector3(0.103, 0.023, 0.099), A.INK)
	for side: int in [-1, 1]:
		b.cylinder(Vector3(side * 0.135, 0, -0.066), 0.052, 0.392, A.COPPER, Vector3.FORWARD)
		b.cylinder(Vector3(side * 0.135, 0, 0.135), 0.038, 0.022, HONEY, Vector3.FORWARD, true)
	for i in range(6):
		var at := Vector3(0, 0.02 + 0.008 * i, -0.048 - 0.058 * i)
		moving.box(at, Vector3(0.29 + i * 0.011, 0.207, 0.037), A.COPPER)
		moving.box(at + Vector3.UP * 0.104, Vector3(0.29 + i * 0.011, 0.018, 0.037), HONEY)
		moving.box(at + Vector3.UP * 0.117, Vector3(0.041, 0.012, 0.033), A.WARM, true)
	b.box(Vector3(0, -0.007, -0.42), Vector3(0.348, 0.234, 0.051), A.INK)
	b.box(Vector3(0, -0.007, -0.455), Vector3(0.318, 0.211, 0.062), ENAMEL)

func _blade(b: Assembly, moving: Assembly) -> void:
	b.box(Vector3(0, -0.044, -0.03), Vector3(0.216, 0.138, 0.38), HONEY)
	b.box(Vector3(0, -0.041, -0.112), Vector3(0.238, 0.073, 0.44), RUBBER)
	active.position = Vector3(0, 0.025, -0.115)
	moving.cylinder(Vector3.ZERO, 0.167, 0.118, IRON, Vector3.RIGHT)
	for i in range(18):
		var angle := TAU * i / 18
		var tooth := Vector3(0, 0.172, 0).rotated(Vector3.RIGHT, angle)
		moving.box(tooth, Vector3(0.135, 0.042, 0.038), ENAMEL, false, Vector3(angle + 0.35, 0, 0))
		if i % 2 == 0:
			moving.box(tooth * 0.87, Vector3(0.145, 0.024, 0.027), RED, true, Vector3(angle, 0, 0))
	for sign_: int in [-1, 1]:
		b.cylinder(active.position + Vector3.RIGHT * sign_ * 0.101, 0.129, 0.047, HONEY, Vector3.RIGHT)
		b.cylinder(active.position + Vector3.RIGHT * sign_ * 0.133, 0.081, 0.032, RUBBER, Vector3.RIGHT)
		b.cylinder(active.position + Vector3.RIGHT * sign_ * 0.156, 0.031, 0.024, A.EDGE, Vector3.RIGHT)
		b.box(Vector3(0.115 * sign_, 0.012, -0.275), Vector3(0.023, 0.102, 0.345), HONEY)
	b.rod(Vector3(-0.15, 0.034, -0.11), Vector3(-0.16, 0.12, -0.016), 0.02, IRON)
	b.cylinder(Vector3(-0.201, 0.12, -0.016), 0.026, 0.133, A.COPPER, Vector3.RIGHT)

func sync(tick: int, recoil: float, ready: bool) -> void:
	lamp.visible = ready
	match type:
		2: active.scale.z = 1.0 - 0.64 * recoil
		3: active.position.z = 0.157 * recoil
		4: active.rotation.z = 0.8 * sin(tick * 0.046) + 1.3 * recoil
		5: active.position.z = 0.059 * recoil
		6: active.rotation.x = tick * -0.16 - 3.1 * recoil
