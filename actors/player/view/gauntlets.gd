extends RefCounted
## Plated pressure gloves. The palm faces inwards on the weapon grip and
## downwards under the winch. The spooling mechanism has its own axis.
const F := preload("res://actors/player/view/forge.gd")
const LEATHER := Color("443937")
const COAT := Color("254363")
const ENAMEL := Color("366b86")
const RED := Color("bf4326")
const AXLE := Vector3(-0.012, 0.117, -0.012)

static func _sleeve(b: F, start: Vector3, finish: Vector3) -> void:
	var axis := start.direction_to(finish)
	var length := start.distance_to(finish)
	b.barrel(start.lerp(finish, 0.5), 0.082, length, COAT, F.GRIP, axis, 12, 0.015)
	b.taper(start.lerp(finish, 0.68), 0.081, 0.121, length * 0.64, COAT, F.GRIP, axis, 14)
	for i in range(6):
		b.barrel(start + axis * (0.008 + 0.012 * i), 0.084 + 0.002 * i, 0.011, F.DARK, F.GRIP, axis, 14, 0.003)
	b.barrel(start + axis * 0.082, 0.102, 0.031, F.STEEL, F.METAL, axis, 16, 0.006)
	b.barrel(start + axis * 0.108, 0.109, 0.039, ENAMEL, F.PAINT, axis, 12, 0.007)
	b.barrel(start + axis * 0.137, 0.107, 0.023, F.GOLD, F.BRASS, axis, 16, 0.005)
	b.barrel(start + axis * 0.163, 0.104, 0.033, F.DARK, F.GRIP, axis, 16, 0.005)
	b.barrel(start + axis * 0.2, 0.107, 0.018, F.IVORY, F.INK, axis, 16, 0.004)

static func trigger_hand(b: F) -> void:
	_sleeve(b, Vector3(0.028, -0.159, 0.12), Vector3(0.153, -0.318, 0.405))
	b.block(Vector3(0.033, -0.145, 0.067), Vector3(0.106, 0.134, 0.168), LEATHER, 0.037, F.GRIP, Vector3(-0.31, -0.13, 0))
	for i in range(4):
		var at := Vector3(0.011, -0.099 - 0.033 * i, -0.022 + 0.013 * i)
		b.block(at, Vector3(0.095, 0.033, 0.049), F.DARK, 0.012, F.GRIP, Vector3(-0.21, -0.18, 0))
		b.block(at + Vector3(-0.05, -0.002, 0.019), Vector3(0.045, 0.032, 0.067),
				LEATHER, 0.01, F.GRIP, Vector3(-0.19, -0.28, 0))
		b.block(at + Vector3(-0.067, -0.001, 0.018), Vector3(0.021, 0.026, 0.033), F.ARMORED, 0.006)
	b.block(Vector3(-0.034, -0.123, 0.117), Vector3(0.063, 0.072, 0.09), LEATHER, 0.022, F.GRIP, Vector3(0.56, 0.42, 0))
	b.block(Vector3(-0.063, -0.096, 0.065), Vector3(0.042, 0.048, 0.08), F.DARK, 0.014, F.GRIP, Vector3(0.37, 0.19, 0))
	b.block(Vector3(-0.067, -0.085, 0.062), Vector3(0.041, 0.038, 0.051), ENAMEL, 0.009, F.PAINT, Vector3(0.37, 0.19, 0))
	b.bolt(Vector3(-0.076, -0.101, 0.09), Vector3.BACK, 0.007)

static func tether_hand(b: F) -> void:
	_sleeve(b, Vector3(-0.022, -0.024, 0.086), Vector3(-0.116, -0.107, 0.369))
	b.block(Vector3(-0.003, -0.013, -0.051), Vector3(0.177, 0.114, 0.234), LEATHER, 0.033, F.GRIP)
	b.block(Vector3(0, 0.026, -0.086), Vector3(0.196, 0.058, 0.142), COAT, 0.019)
	for i in range(4):
		var joint := Vector3(0.071 - i * 0.046, 0.003 - i * 0.004, -0.176 + absf(i - 1) * 0.009)
		b.block(joint, Vector3(0.047, 0.086, 0.098), F.DARK, 0.015, F.GRIP, Vector3(-0.2, 0, 0))
		b.block(joint + Vector3(0, 0.039, -0.006), Vector3(0.042, 0.034, 0.066), ENAMEL, 0.008, F.PAINT, Vector3(-0.27, 0, 0))
		b.block(joint + Vector3(0, 0.045, 0.047), Vector3(0.038, 0.023, 0.032), F.STEEL, 0.005, F.METAL)
		b.block(joint + Vector3(0, -0.044, -0.046), Vector3(0.042, 0.073, 0.057), LEATHER, 0.012, F.GRIP, Vector3(0.57, 0, 0))
		b.block(joint + Vector3(0, -0.071, -0.011), Vector3(0.041, 0.034, 0.063), F.DARK, 0.013, F.GRIP)
		b.block(joint + Vector3(0, 0.055, -0.017), Vector3(0.027, 0.007, 0.012), F.IVORY, 0.002, F.INK)
	b.block(Vector3(0.093, -0.02, -0.074), Vector3(0.074, 0.081, 0.137), LEATHER, 0.025, F.GRIP, Vector3(-0.34, -0.25, 0))
	b.block(Vector3(0.106, -0.059, -0.147), Vector3(0.063, 0.063, 0.087), F.DARK, 0.019, F.GRIP, Vector3(-0.65, 0.17, 0))
	b.block(Vector3(0.115, -0.021, -0.129), Vector3(0.041, 0.044, 0.069), F.ARMORED, 0.009, F.METAL, Vector3(-0.62, 0.17, 0))
	# Pressure casting, worm gear, return line and top two stock windows.
	b.block(Vector3(0, 0.041, -0.011), Vector3(0.208, 0.067, 0.206), ENAMEL, 0.015)
	b.block(Vector3(-0.009, 0.054, 0.083), Vector3(0.169, 0.071, 0.049), COAT, 0.01)
	b.block(Vector3(-0.009, 0.07, 0.103), Vector3(0.124, 0.052, 0.028), F.SHADOW, 0.006, F.GRIP)
	for s: int in [-1, 1]:
		b.barrel(Vector3(s * 0.098, 0.035, -0.039), 0.032, 0.162, F.COPPER, F.BRASS, F.AXIS, 10, 0.008)
		b.bolt(Vector3(s * 0.094, 0.075, -0.08), Vector3.UP, 0.013)
		b.bolt(Vector3(s * 0.096, 0.066, 0.064), Vector3.UP, 0.01)
	b.hose(Vector3(0.102, 0.028, -0.087), Vector3(0.192, 0.125, 0.043),
			Vector3(0.081, 0.105, 0.153), Vector3(0.022, 0.022, 0.234), 0.013, RED, F.GRIP, 12)
	b.barrel(AXLE - Vector3.UP * 0.041, 0.099, 0.035, F.DARK, F.GRIP, Vector3.UP, 20, 0.006)
	b.barrel(AXLE - Vector3.UP * 0.024, 0.096, 0.015, F.STEEL, F.METAL, Vector3.UP, 20, 0.003)
	for i in range(6):
		b.barrel(AXLE + Vector3.UP * (i * 0.005 - 0.014), 0.082, 0.005, F.GOLD if i % 3 else F.CYAN,
				F.BRASS if i % 3 else F.LIT, Vector3.UP, 24, 0.001)
	b.barrel(AXLE + Vector3.UP * 0.016, 0.096, 0.016, F.DARK, F.METAL, Vector3.UP, 24, 0.004)

static func charge(b: F) -> void:
	b.block(Vector3(0, 0, 0.024), Vector3(0.036, 0.022, 0.008), F.CYAN, 0.003, F.LIT)

static func ratchet(b: F) -> void:
	b.barrel(Vector3.UP * 0.028, 0.087, 0.019, F.COPPER, F.BRASS, Vector3.UP, 20, 0.003, 0.066)
	b.barrel(Vector3.UP * 0.027, 0.064, 0.009, COAT, F.PAINT, Vector3.UP, 20)
	b.barrel(Vector3.UP * 0.033, 0.03, 0.017, F.EDGE, F.METAL, Vector3.UP, 10, 0.004)
	b.barrel(Vector3.UP * 0.045, 0.022, 0.011, F.DARK, F.GRIP, Vector3.UP, 12, 0.003)
	b.barrel(Vector3.UP * 0.051, 0.011, 0.009, F.CYAN, F.LIT, Vector3.UP)
	for i in range(10):
		var a := float(i) * TAU / 10.0
		var dir := Vector3.BACK.rotated(Vector3.UP, a)
		b.block(dir * 0.049 + Vector3.UP * 0.035, Vector3(0.013, 0.009, 0.037),
				F.STEEL, 0.003, F.METAL, Vector3.UP * (a + 0.28))
		b.block(dir * 0.085 + Vector3.UP * 0.031, Vector3(0.022, 0.016, 0.017),
				F.GOLD, 0.003, F.BRASS, Vector3.UP * (a + 0.26))
		if i % 2 == 0:
			b.bolt(dir * 0.076 + Vector3.UP * 0.038, Vector3.UP, 0.006)
