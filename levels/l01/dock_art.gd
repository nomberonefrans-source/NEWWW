class_name DockArt
extends RefCounted
## Static set dressing. Volumes, points of interaction and doors belong to RoomA.

const A := preload("res://levels/assembly.gd")
const FRONT := Vector3.BACK
const CREAM := Color("d8c598")
const ENAMEL := Color("a6b6aa")
const WATER := preload("res://levels/l01/sea.gdshader")
const FLOOR_TEXT := Vector3(-PI / 2, 0, 0)
var b: Assembly
var room: RoomA
var _rng := RandomNumberGenerator.new()

func build(level: RoomA) -> void:
	room = level
	_rng.seed = 417
	b = Assembly.new(A.pivot(room.geometry, "Vesta"))
	_sea()
	_well()
	_deck()
	_sides()
	_ceiling()
	_partition(room.lock, 0)
	_partition(room.gate, 1)
	_partition(room.exit_gate, 2)
	_passage()
	_guidance()
	b.finish(true)
	_lamps()

func _sea() -> void:
	var backdrop := MeshInstance3D.new()
	var shell := BoxMesh.new()
	shell.size = Vector3(68, 90, 100)
	var water := ShaderMaterial.new()
	water.shader = WATER
	shell.material = water
	backdrop.mesh = shell
	backdrop.position = Vector3(0, -26, -23)
	b.root.add_child(backdrop)
	# Warm occupied blocks outside the steel hull. Windows have a fixed pattern.
	for side: int in [-1, 1]:
		for i in range(7):
			var x := side * _rng.randf_range(16, 27)
			var z := 1.0 - i * 7.2
			var top := _rng.randf_range(-5, 6)
			_building(Vector3(x, top, z), 0 if side > 0 else PI, 8)
	for i in range(5):
		_building(Vector3(-12 + i * 6, 2.0 - (i % 2) * 2, -54.0 - (i % 3) * 1.8), PI / 2, 6)
	for x in [-7.0, 1.0, 8.0]:
		_building(Vector3(x, -10, -13), PI / 2, 10)

func _building(at: Vector3, angle: float, rows: int) -> void:
	var axes := Basis(Vector3.UP, angle)
	var hull := Color("173947").lerp(A.DARK, _rng.randf_range(0.0, 0.68))
	var turns := Vector3(0, angle, 0)
	b.box(at - Vector3(0, 20, 0), Vector3(5, 40, 6.2), hull, false, turns)
	b.box(at, Vector3(5.3, 0.35, 6.48), A.STEEL, false, turns)
	b.box(at + Vector3(0, 0.47, 0), Vector3(2.8, 0.8, 3.3), A.INK, false, turns)
	for row in range(rows):
		var y := -1.3 - row * 2.5
		b.box(at + axes * Vector3(-2.53, y - 0.91, 0), Vector3(0.4, 0.2, 6.2), A.INK, false, turns)
		for col in range(4):
			var window := at + axes * Vector3(-2.54, y, col * 1.47 - 2.2)
			var on := _rng.randf() < 0.56
			var tint := Color("e49658").lerp(A.WARM, _rng.randf()) if on else Color("214654")
			b.box(window, Vector3(0.12, 1.12, 0.88), tint, on, turns)
			b.box(window + axes * Vector3(-0.07, 0.14, 0), Vector3(0.05, 0.06, 0.9), A.INK, false, turns)

func _well() -> void:
	# The viewing pane ends at d=6. The surface beyond the yellow lip is open.
	A.pane(b.root, Vector3(0, -0.022, -3), Vector3(18, 0.04, 6), Color(0.19, 0.53, 0.59, 0.28))
	for x in range(-9, 10, 2):
		b.box(Vector3(x, -0.135, -3), Vector3(0.1, 0.27, 6), A.INK)
		b.box(Vector3(x, -0.006, -3), Vector3(0.052, 0.014, 5.98), A.EDGE)
		if abs(x) == 3:
			b.box(Vector3(x, -0.25, -3), Vector3(0.42, 0.46, 6), A.STEEL)
			b.box(Vector3(x, 0, -3), Vector3(0.09, 0.02, 5.8), A.TEAL, true)
	for d in [0, 2, 4, 6]:
		b.box(Vector3(0, -0.12, -d), Vector3(18, 0.24, 0.085), A.STEEL_2)
		for x in range(-9, 10, 2):
			b.box(Vector3(x, -0.01, -d), Vector3(0.25, 0.04, 0.25), A.STEEL)
			b.cylinder(Vector3(x, 0.006, -d), 0.048, 0.033, A.EDGE)
	for d in [6, 10]:
		b.box(Vector3(0, -0.25, -d), Vector3(18, 0.5, 0.24), A.INK)
		b.box(Vector3(0, -0.12, -d), Vector3(18, 0.23, 0.255), A.COPPER)
		b.box(Vector3(0, -0.04, -d), Vector3(18, 0.1, 0.26), A.GOLD, true)
		for i in range(35):
			b.box(Vector3(-8.6 + i * 0.5, 0.014, -d), Vector3(0.21, 0.012, 0.27), A.DARK, false, Vector3(0, -0.43, 0))
	for side: int in [-1, 1]:
		for i in range(8):
			var d := (float(i) + 0.5) * 0.25
			var centre := Vector3(RoomA.STAIR_X, -RoomA.DIP * (1 - d / 2.0), -8 + side * d)
			b.box(centre - Vector3(0, 0.11, 0), Vector3(3, 0.22, 0.25), A.STEEL_2)
			b.box(centre + Vector3(0, 0.005, -side * 0.1), Vector3(3, 0.015, 0.048), CREAM)
		for dx in [-1.45, 1.45]:
			var x: float = RoomA.STAIR_X + dx
			b.rod(Vector3(x, 0.08, -8 + side * 2), Vector3(x, -RoomA.DIP + 0.08, -8), 0.059, A.TEAL, true)
		for y in range(7):
			b.box(Vector3(side * 8.7, -2 - y * 3, -5), Vector3(0.5, 0.7, 12), A.STEEL)
			b.box(Vector3(side * 8.4, -1.9 - y * 3, -5), Vector3(0.1, 0.07, 10), A.TEAL, true)
		for x in [3.1, 5.9, 8.5]:
			b.rod(Vector3(side * x, -0.35, -4), Vector3(side * x, -24, -4), 0.19, A.STEEL)
			b.rod(Vector3(side * x - 0.3, -0.35, -4), Vector3(side * x - 0.3, -24, -4), 0.08, A.COPPER)
	b.box(Vector3(0, -1.75, -10.22), Vector3(18, 3.1, 0.45), A.STEEL)
	b.box(Vector3(0, -0.66, -9.97), Vector3(5, 0.09, 0.1), A.TEAL, true)
	b.sign_text("SIGN_HOLD", Vector3(0, -1.18, -9.96), 0.36, A.BONE)

func _deck() -> void:
	b.box(Vector3(0, -0.33, -25), Vector3(18, 0.34, 30), A.INK)
	for row in range(15):
		for col in range(9):
			var x := col * 2 - 8
			var z := -11 - row * 2
			var tint := Color("38525f") if absi(x) <= 2 else Color("2e4854")
			tint = tint.lerp(A.INK, _rng.randf_range(0, 0.15))
			b.box(Vector3(x, -0.083, z), Vector3(1.976, 0.166, 1.976), tint)
			if col == 0 or col == 8 or abs(x) == 4:
				for i in range(6):
					b.box(Vector3(x, 0.005, z - 0.71 + i * 0.28), Vector3(0.31, 0.01, 0.091), A.INK)
	for side: int in [-1, 1]:
		for x in [2.45, 5.32, 8.42]:
			b.box(Vector3(side * x, 0.002, -25), Vector3(0.11, 0.012, 29.97), A.EDGE)
			b.box(Vector3(side * (x + 0.11), 0.003, -25), Vector3(0.063, 0.012, 29.97), A.INK)
		for i in range(15):
			b.box(Vector3(side * 2.21, 0.008, -11 - i * 2), Vector3(0.065, 0.008, 1.58), CREAM)
			b.box(Vector3(side * 3.5, 0.008, -11 - i * 2), Vector3(0.49, 0.009, 0.05), A.STEEL_2)
			b.box(Vector3(side * 6.05, 0.001, -11 - i * 2), Vector3(0.24, 0.013, 1.76), A.COPPER)
		for d in [12.0, 18.0, 26.0, 32.0, 38.0]:
			b.box(Vector3(side * 1.95, 0.012, -d), Vector3(0.13, 0.024, 1.28), A.TEAL, true)

func _sides() -> void:
	b.box(Vector3(0, 5, 0.15), Vector3(18, 10, 0.3), A.INK)
	for side: int in [-1, 1]:
		b.box(Vector3(0, 1, 0.0), Vector3(17, 0.07, 0.1), A.TEAL, true)
		b.box(Vector3(9.15 * side, 0.56, -20), Vector3(0.3, 1.12, 40), A.STEEL)
		b.box(Vector3(9.12 * side, 8.1, -20), Vector3(0.24, 4, 40), A.INK)
		b.box(Vector3(8.91 * side, 1.13, -20), Vector3(0.36, 0.12, 40), CREAM)
		b.box(Vector3(8.94 * side, 6.17, -20), Vector3(0.25, 0.24, 40), A.STEEL_2)
		A.pane(b.root, Vector3(9.03 * side, 3.6, -20), Vector3(0.04, 5, 40), Color(0.11, 0.66, 0.72, 0.13))
		for y in [0.26, 0.54, 7.5]:
			b.rod(Vector3(8.78 * side, y, -40), Vector3(8.78 * side, y, 0), 0.105, A.COPPER)
		for segment in range(10):
			var z := -2.0 - segment * 4
			b.box(Vector3(8.97 * side, 3.64, z), Vector3(0.12, 0.09, 4), A.STEEL)
			b.box(Vector3(8.97 * side, 3.64, z), Vector3(0.12, 5.0, 0.06), A.STEEL)
			b.box(Vector3(8.89 * side, 6.75, z), Vector3(0.26, 0.83, 3.7), ENAMEL)
			b.box(Vector3(8.67 * side, 6.58, z), Vector3(0.12, 0.12, 2.45), A.DARK)
			b.box(Vector3(8.59 * side, 6.57, z), Vector3(0.05, 0.07, 2.15), A.WARM, true)
			for sign_ in [-1, 1]:
				var centre := Vector3(side * 8.93, 5.93, z + sign_ * 1.71)
				b.box(centre, Vector3(0.25, 0.93, 0.82), A.STEEL, false, Vector3(PI / 4, 0, 0))
		for i in range(11):
			var z := -4.0 * i
			b.box(Vector3(8.76 * side, 4.3, z), Vector3(0.5, 8.6, 0.54), A.STEEL)
			b.box(Vector3(8.48 * side, 3.35, z), Vector3(0.14, 4.8, 0.23), A.STEEL_2)
			b.box(Vector3(8.43 * side, 1.07, z), Vector3(0.26, 0.34, 0.61), A.COPPER)
			b.box(Vector3(8.46 * side, 2.26, z), Vector3(0.17, 1.13, 0.11), A.TEAL, true)
			b.box(Vector3(7.46 * side, 8.17, z), Vector3(0.52, 4.83, 0.6), A.STEEL, false, Vector3(0, 0, side * PI / 4))
			b.box(Vector3(7.28 * side, 8.01, z), Vector3(0.25, 4.8, 0.72), A.STEEL_2, false, Vector3(0, 0, side * PI / 4))
			for y in [1.0, 3.55, 4.4, 5.4]:
				b.cylinder(Vector3(8.39 * side, y, z), 0.086, 0.07, A.EDGE, Vector3.RIGHT)

func _ceiling() -> void:
	b.box(Vector3(0, 10.23, -20), Vector3(18, 0.5, 40), A.DARK)
	for i in range(11):
		b.box(Vector3(0, 9.84, -4 * i), Vector3(18, 0.58, 0.47), A.STEEL)
		b.box(Vector3(0, 9.52, -4 * i), Vector3(16, 0.14, 0.6), A.STEEL_2)
		if i == 10:
			continue
		for side: int in [-1, 1]:
			var z := -2.0 - i * 4
			b.box(Vector3(side * 3.3, 9.42, z), Vector3(1.4, 0.36, 3.6), A.STEEL)
			b.box(Vector3(side * 3.3, 9.22, z), Vector3(1.1, 0.16, 3.17), A.DARK)
			b.box(Vector3(side * 3.3, 9.09, z), Vector3(0.75, 0.1, 2.73), Color("d2f4f6"), true)
			for x in [0.24, 1.08, 5.65]:
				b.cylinder(Vector3(side * x, 9.31, z), 0.24, 4, A.COPPER if x == 1.08 else A.STEEL, FRONT)
				b.cylinder(Vector3(side * x, 9.31, z), 0.29, 0.34, A.EDGE, FRONT)

func _partition(door: Node3D, index: int) -> void:
	var z := door.position.z
	var title: String = ["SIGN_VESTA", "SIGN_BRAKE", "SIGN_EXIT"][index]
	var tint := CREAM if index == 0 else A.STEEL_2
	b.box(Vector3(0, 7, z), Vector3(18, 6, 0.46), A.INK)
	b.box(Vector3(0, 5.88, z + 0.25), Vector3(17.88, 3.11, 0.18), A.STEEL)
	b.box(Vector3(0, 7.8, z + 0.18), Vector3(18, 0.36, 0.48), A.COPPER)
	b.box(Vector3(0, 7.64, z + 0.31), Vector3(18, 0.06, 0.33), A.ORANGE, true)
	b.box(Vector3(0, 6.16, z + 0.36), Vector3(8.8, 1.91, 0.24), A.INK)
	b.box(Vector3(0, 6.16, z + 0.51), Vector3(8.47, 1.59, 0.1), A.DARK)
	b.sign_text(title, Vector3(0, 6.16, z + 0.58), 1.08, A.BONE)
	b.box(Vector3(0, 4.43, z + 0.36), Vector3(5, 0.68, 0.5), A.INK)
	b.box(Vector3(0, 4.47, z + 0.62), Vector3(3.99, 0.12, 0.05), A.WARM, true)
	b.box(Vector3(0, 4.02, z), Vector3(4.26, 0.12, 1.4), A.STEEL_2)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 5.5, 2, z), Vector3(7, 4, 0.48), A.STEEL)
		b.box(Vector3(side * 5.6, 2.56, z + 0.29), Vector3(6.14, 3.6, 0.18), A.INK)
		b.box(Vector3(side * 5.6, 2.55, z + 0.4), Vector3(5.84, 3.31, 0.09), tint)
		b.box(Vector3(side * 5.6, 1.27, z + 0.46), Vector3(5.86, 0.41, 0.05), A.COPPER)
		b.box(Vector3(side * 6.56, 5.95, z + 0.4), Vector3(3.7, 1.8, 0.36), A.INK)
		for i in range(6):
			b.box(Vector3(side * 6.56, 5.25 + i * 0.25, z + 0.61), Vector3(3.4, 0.1, 0.26), A.STEEL_2, false, Vector3(0.29, 0, 0))
		b.box(Vector3(side * 2.26, 2.2, z + 0.21), Vector3(0.49, 4.4, 0.98), A.DARK)
		b.box(Vector3(side * 2.26, 2.25, z + 0.71), Vector3(0.36, 4.2, 0.13), A.STEEL_2)
		b.box(Vector3(side * 2.26, 2.34, z + 0.79), Vector3(0.115, 2.72, 0.04), A.TEAL, true)
		for y in [0.32, 0.65, 3.99]:
			b.box(Vector3(side * 2.26, y, z + 0.81), Vector3(0.4, 0.16, 0.08), A.COPPER)
		for i in range(4):
			b.box(Vector3(side * (3.18 + i * 1.6), 0.38, z + 0.29), Vector3(1.46, 0.28, 0.18), A.INK)
			b.cylinder(Vector3(side * (3.18 + i * 1.6), 0.36, z + 0.4), 0.06, 0.05, A.EDGE, FRONT)
		# Rear face of the bulkhead.
		b.box(Vector3(side * 5.5, 2.25, z - 0.3), Vector3(6.39, 3.47, 0.12), A.STEEL_2)
		b.box(Vector3(side * 2.19, 2.03, z - 0.46), Vector3(0.23, 3.9, 0.12), A.INK)
		b.box(Vector3(side * 2.18, 2.11, z - 0.55), Vector3(0.08, 3.08, 0.05), A.TEAL, true)
		if side == -1:
			b.sign_text("0%d" % (index + 1), Vector3(-5.51, 2.83, z + 0.47), 2.85, A.INK)
		elif index == 0:
			b.box(Vector3(5.49, 2.88, z + 0.48), Vector3(4.55, 1.32, 0.04), Color("a53628"), false, Vector3(0, 0, 0.083))
			b.box(Vector3(5.49, 2.88, z + 0.52), Vector3(4.35, 1.12, 0.04), CREAM, false, Vector3(0, 0, 0.083))
			b.sign_text("SIGN_EMPTY", Vector3(5.49, 2.88, z + 0.55), 1.03, Color("a53628"), Vector3(0, 0, 0.083))
		else:
			b.sign_text("SIGN_UP" if index == 2 else "SIGN_SERVO", Vector3(5.62, 2.81, z + 0.47), 0.75, A.INK)
	var leaves := A.new(door)
	leaves.box(Vector3(0, 2, 0), Vector3(4, 4, 0.41), A.DARK)
	for side: int in [-1, 1]:
		leaves.box(Vector3(side, 2, 0.21), Vector3(1.92, 3.94, 0.16), A.STEEL_2)
		leaves.box(Vector3(side, 2, 0.3), Vector3(1.72, 3.74, 0.07), A.STEEL)
		leaves.box(Vector3(side * 0.14, 2, 0.35), Vector3(0.08, 3.78, 0.1), A.COPPER)
		for i in range(7):
			leaves.box(Vector3(side * (0.29 + i * 0.26), 0.31, 0.35), Vector3(0.13, 0.38, 0.08), A.GOLD, false, Vector3(0, 0, -0.45))
		for i in range(3):
			leaves.box(Vector3(side * 1.36, 1.1 + i * 0.65, 0.34), Vector3(0.93, 0.16, 0.11), A.INK)
		leaves.box(Vector3(side * 1.1, 3.22, 0.36), Vector3(1.2, 0.12, 0.05), A.ORANGE, true)
	leaves.finish()
	if index == 0:
		var bolt := A.new(room.rivet)
		bolt.cylinder(Vector3(0, 0, 0.14), 0.89, 0.15, A.INK, FRONT)
		bolt.arc(Vector3(0, 0, 0.23), 0.68, 0.096, 0.06, A.ORANGE, true)
		bolt.cylinder(Vector3(0, 0, 0.26), 0.5, 0.34, A.WHITE, FRONT, true)
		bolt.cylinder(Vector3(0, 0, 0.44), 0.17, 0.035, A.INK, FRONT)
		bolt.cylinder(Vector3(0, 0, 0.46), 0.081, 0.03, A.WHITE, FRONT, true)
		bolt.finish()

func _passage() -> void:
	for side: int in [-1, 1]:
		b.box(Vector3(side * 3.06, 2.5, -43), Vector3(0.14, 5, 6), A.STEEL)
		b.box(Vector3(side * 2.91, 2.5, -43), Vector3(0.2, 0.16, 6), A.WARM, true)
	b.box(Vector3(0, -0.12, -43), Vector3(6, 0.24, 6), A.STEEL_2)
	b.box(Vector3(0, 5.1, -43), Vector3(6, 0.2, 6), A.INK)
	for y in [0.5, 4.6]:
		b.box(Vector3(0, y, -46), Vector3(6, 1, 0.3), A.STEEL)
	for x in [-2, 2]:
		b.box(Vector3(x, 2.5, -46), Vector3(0.12, 5, 0.26), A.INK)

func _guidance() -> void:
	for i in range(2):
		for side: int in [-1, 1]:
			b.box(Vector3(0.23 * side, 0.026, -4.65 - 0.47 * i), Vector3(0.55, 0.017, 0.13), A.TEAL, true, Vector3(0, -0.59 * side, 0))
			b.box(Vector3(0.23 * side, 0.026, -19.9 - 0.47 * i), Vector3(0.55, 0.017, 0.13), A.BONE, true, Vector3(0, -0.59 * side, 0))
	b.sign_text("SIGN_STAIRS", Vector3(-5.9, 0.043, -5.05), 0.48, A.WARM, FLOOR_TEXT)
	for x in [-3.0, 3.0]:
		b.cylinder(Vector3(x, 0.024, -23), 1.02, 0.03, A.INK)
		b.cylinder(Vector3(x, 0.044, -23), 0.89, 0.017, A.TEAL, Vector3.UP, true)
		b.cylinder(Vector3(x, 0.057, -23), 0.8, 0.015, A.STEEL)
		for z in [-1.4, 1.4]:
			b.box(Vector3(x, 0.024, -23 + z), Vector3(1.95, 0.04, 0.18), A.TEAL, true)
	b.box(Vector3(-0.2, 0.069, -23), Vector3(5.6, 0.013, 0.15), A.TEAL, true)
	for side: int in [-1, 1]:
		b.box(Vector3(2.63, 0.084, -23 + side * 0.3), Vector3(0.95, 0.022, 0.18), A.TEAL, true, Vector3(0, side * 0.76, 0))
		b.box(Vector3(side * 0.61, 0.022, -24), Vector3(0.08, 0.014, 9.4), A.INK)
	for i in range(10):
		b.box(Vector3(0, 0.025, -19.35 - i * 0.95), Vector3(0.09, 0.012, 0.55), A.GOLD, true)
	b.sign_text("SIGN_DASH", Vector3(-3.0, 0.052, -20.8), 0.5, A.TEAL, FLOOR_TEXT)

func _lamps() -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-19, 58, 0)
	key.light_color = Color("b9ecff")
	key.light_energy = 2.12
	b.root.add_child(key)
	for d in [3, 12, 22, 31, 39]:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 6.4, -d)
		light.omni_range = 10.0
		light.omni_attenuation = 1.1
		light.light_color = Color("95e9ff")
		light.light_energy = 4.9
		b.root.add_child(light)
	for d in [14.3, 32.2]:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 3.3, -d)
		light.omni_range = 6.0
		light.light_color = Color("ffb976")
		light.light_energy = 7.6
		b.root.add_child(light)
