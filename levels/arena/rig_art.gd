class_name RigArt
extends RefCounted
## Interaction models remain separate from collision and mission rules.
const A := preload("res://levels/assembly.gd")
const Habitat := preload("res://levels/arena/habitat_art.gd")
var homes: Habitat
const Gallery := preload("res://levels/arena/air_art.gd")
const Fittings := preload("res://levels/arena/fittings.gd")
var fittings := Fittings.new()
var gallery: Gallery
var game: GameSession
var deck: Deck
var pivots := {}
var projectors: Array[Node3D] = []
var lamps: Array[Node3D] = []
var warnings: Array[Node3D] = []
var belt: Node3D
var exit: Node3D
var stamp: Label3D
var bridge: Node3D
var shift: Node3D

func build(session: GameSession) -> void:
	game = session
	deck = session.arena
	if deck.key.left(3) in ["L04", "L05", "L06", "R2"]:
		gallery = Gallery.new()
		gallery.build(deck)
	if deck.key.left(3) in ["L07", "L08", "L09"]:
		homes = Habitat.new()
		homes.build(deck)
	if deck.destructibles.has("CASING"):
		fittings.casing(deck.destructibles.CASING.zone)
	for code: String in deck.markers:
		var pivot := A.pivot(deck.equipment, code, deck.markers[code])
		pivots[code] = pivot
		match code:
			"W2", "W3", "W4", "W5", "W6":
				var model := Implements.new()
				model.build(pivot, code.right(1).to_int())
				model.root.scale = Vector3.ONE * 1.85
				var grip := A.new(pivot)
				for sign_: int in [-1, 1]:
					grip.rod(Vector3(sign_ * 0.73, -1.01, 0), Vector3(sign_ * 0.73, 0.07, 0), 0.063, A.COPPER)
					grip.box(Vector3(sign_ * 0.73, 0.078, 0), Vector3(0.21, 0.112, 0.128), A.WARM, true)
				grip.cylinder(Vector3.DOWN * 1.05, 1.0, 0.066, A.TEAL, Vector3.UP, true)
				grip.finish()
			"WINDOW", "TESTIMONY", "RELAY_L", "RELAY_R", "PONTOON", "CONNECT", "TOKEN", "ASSEMBLY", "Z07":
				homes.install(pivot, code)
			"PIPE": _pipe(pivot)
			"BADGE", "PIN_L", "PIN_R": _pillar(pivot)
			"HOMES", "AIRFLOW", "FLOW", "PHOTO", "VALVE_1", "VALVE_2", "VALVE_3", "DIVERT":
				fittings.build(pivot, code)
			_: _panel(pivot, code)
	for i in range(deck.targets.size()):
		_receiver(i)
	if deck.key == "L02C":
		_belts()
	if deck.bridge:
		_bridge()
	exit = A.pivot(deck.equipment, "Open", Deck.p(0, deck.depth, 4.04))
	var light := A.new(exit)
	light.box(Vector3(0, 0, 0.34), Vector3(4.02, 0.179, 0.081), A.TEAL, true)
	light.finish()
	# The endless arena reuses one bounded rack, even after hundreds of waves.
	if deck.free_mode:
		for i in range(Deck.V.list_limit):
			warnings.append(_port())
	sync()

func _panel(pivot: Node3D, code: String) -> void:
	var b := A.new(pivot)
	pivot.rotation.y = -PI * 0.5 * signf(pivot.position.x)
	if code == "Z05":
		pivot.rotation.y = 0
		pivot.scale = Vector3.ONE * 0.4
		pivot.position.y = 0.58
	var trial := Deck.V.trials(code)
	var tint := A.GOLD if trial else A.TEAL
	b.box(Vector3.ZERO, Vector3(1.42, 2.09, 0.32), A.DARK)
	b.box(Vector3(0, 0, 0.166), Vector3(1.19, 1.92, 0.098), A.COPPER)
	b.box(Vector3(0, 0.24, 0.216), Vector3(0.98, 1.15, 0.091), A.INK)
	var id := b.sign_text(code, Vector3(0, 0.39, 0.268), 0.37, tint)
	# A recording is labelled with its catalogue code. Translating that code
	# would project the entire diary entry through the room.
	id.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for i in range(4):
		b.box(Vector3(0.0, -0.28 + i * 0.12, 0.264), Vector3(0.59, 0.04, 0.05), tint, true)
	b.box(Vector3(0, -0.66, 0.264), Vector3(0.53, 0.18, 0.19), A.DARK)
	b.box(Vector3(0, -0.66, 0.372), Vector3(0.45, 0.073, 0.036), tint, true)
	if trial:
		b.arc(Vector3.ZERO, 1.35, 0.114, 0.18, tint, true)
	b.finish()

func _pipe(pivot: Node3D) -> void:
	var b := A.new(pivot)
	b.cylinder(Vector3.ZERO, 0.41, 0.62, A.COPPER, Vector3.BACK)
	b.cylinder(Vector3.BACK * 0.35, 0.56, 0.126, A.ORANGE, Vector3.BACK)
	b.cylinder(Vector3.BACK * 0.423, 0.46, 0.026, A.DARK, Vector3.BACK)
	b.arc(Vector3.BACK * 0.45, 0.43, 0.061, 0.076, A.TEAL, true)
	for i in range(7):
		b.box(Vector3(0, i * 0.09 - 0.27, 0.464), Vector3(0.63, 0.049, 0.06), A.COPPER)
	b.sign_text("42", Vector3(0, 0.89, 0.06), 0.51, A.WARM)
	b.finish()

func _pillar(pivot: Node3D) -> void:
	var b := A.new(pivot)
	b.cylinder(Vector3.DOWN * 0.51, 0.262, 1.0, A.INK)
	b.cylinder(Vector3.DOWN * 0.96, 0.44, 0.12, A.COPPER)
	b.box(Vector3.ZERO, Vector3(0.68, 0.59, 0.61), A.STEEL)
	b.cylinder(Vector3.UP * 0.38, 0.27, 0.19, A.TEAL, Vector3.UP, true)
	b.cylinder(Vector3.UP * 0.48, 0.22, 0.045, A.WARM)
	b.box(Vector3.BACK * 0.318, Vector3(0.39, 0.054, 0.06), A.TEAL, true)
	b.finish()

func _receiver(i: int) -> void:
	var body := deck.targets[i]
	if deck.pads[i].z < body.position.z:
		body.rotation.y = PI
	var b := A.new(body)
	b.cylinder(Vector3.ZERO, 1.002, 0.2, A.INK, Vector3.BACK)
	b.arc(Vector3.BACK * 0.17, 0.83, 0.092, 0.088, A.WHITE, true)
	for x in [-0.306, 0.0, 0.306]:
		b.box(Vector3(x, 0.07, 0.2), Vector3(0.159, 0.61, 0.11), A.WHITE, true)
	b.box(Vector3(0, -0.24, 0.2), Vector3(0.765, 0.15, 0.081), A.WHITE, true)
	for side: int in [-1, 1]:
		b.rod(Vector3(0.73 * side, 0.45, 0), Vector3(0.73 * side, deck.height - body.position.y, 0), 0.078, A.COPPER)
	b.finish()
	var head := A.pivot(deck.equipment, "Repeat", deck.emitters[i])
	projectors.append(head)
	b = A.new(head)
	b.cylinder(Vector3(0, -0.75, -0.22), 0.66, 0.44, A.INK)
	b.cylinder(Vector3(0, -0.56, -0.22), 0.49, 0.36, A.COPPER)
	b.cylinder(Vector3(0, 0, -0.33), 0.57, 0.68, A.STEEL_2, Vector3.BACK)
	b.cylinder(Vector3(0, 0, 0.031), 0.49, 0.08, A.INK, Vector3.BACK)
	b.arc(Vector3.BACK * 0.093, 0.34, 0.066, 0.061, A.WARM, true, 0.49)
	b.finish()
	var lamp := A.pivot(head, "Lamp", Vector3(0, 0.64, 0))
	lamps.append(lamp)
	b = A.new(lamp)
	b.box(Vector3.ZERO, Vector3(0.6, 0.093, 0.11), A.GOLD, true)
	b.finish()

func _belts() -> void:
	belt = A.pivot(deck.equipment, "Conveyors")
	var b := A.new(belt)
	for side: int in [-1, 1]:
		for i in range(12):
			for sign_: int in [-1, 1]:
				b.box(Deck.p(7 * side + 0.47 * sign_, 8 + i * 2, 0.086),
						Vector3(1.28, 0.017, 0.132), A.BONE, false, Vector3(0, sign_ * 0.67, 0))
	b.finish()

func _bridge() -> void:
	bridge = A.pivot(deck.equipment, "Eject")
	var b := A.new(bridge)
	for side: int in [-1, 1]:
		for i in range(7):
			for sign_: int in [-1, 1]:
				b.box(Deck.p(side * 1.54, 12 + 1.3 * i + 0.25 * sign_, 0.104), Vector3(0.85, 0.032, 0.19),
						A.RED, true, Vector3(0, side * sign_ * 0.84, 0))
	b.finish()
	shift = A.pivot(deck.equipment, "Wind")
	b = A.new(shift)
	for i in range(6):
		for col in range(5):
			for side: int in [-1, 1]:
				b.box(Deck.p(col * 5 - 10, 4 + i * 5 + side * 0.31, 0.102),
					Vector3(1.13, 0.031, 0.16), A.GOLD, true, Vector3(0, side * 0.72, 0))
	b.finish()
	stamp = A.new(deck.equipment).sign_text("417", Deck.p(0, 35.22, 7), 3, A.GOLD)

func _port() -> Node3D:
	var marker := A.pivot(deck.equipment, "Port")
	var b := A.new(marker)
	b.cylinder(Vector3(0, 0.04, 0), 1.24, 0.056, A.ORANGE, Vector3.UP, true)
	b.cylinder(Vector3(0, 0.077, 0), 1.12, 0.054, A.INK)
	for i in range(6):
		var at := Vector3(1.05, 0.09, 0).rotated(Vector3.UP, i * PI / 3.0)
		b.rod(at, at + Vector3.UP * 1.15, 0.033, A.ORANGE, true)
		b.rod(at * 0.57, at, 0.093, A.ORANGE, true)
	b.finish()
	return marker

func sync() -> void:
	var t := game.tick
	var op := game.operation
	if homes:
		homes.sync(t, op)
	if gallery:
		gallery.sync(t, op)
	fittings.sync(op)
	exit.visible = deck.opened
	for key: String in pivots:
		var node: Node3D = pivots[key]
		node.visible = not op.used.has(key) or fittings.lights.has(key) or key == "PHOTO"
		if homes and homes.kept.has(key):
			node.visible = true
		if key == "TOKEN":
			node.visible = node.visible and game.cleared
		elif key.begins_with("W") and key.right(1).is_valid_int():
			node.visible = op.can_use(key)
			node.rotation.y = 0.013 * t
		elif key.begins_with("PIN") or Deck.V.trials(key):
			node.visible = node.visible and game.cleared
	if belt and not deck.opened:
		belt.position.z = fmod(t * Deck.V.lane_speed / 60.0, 2.0)
	if bridge:
		var boss := op.boss as Weighmaster
		bridge.visible = boss and boss.bridge_at > 0 and (t % 18) < 12
		shift.visible = boss and boss.hp > 0 and boss.move == Weighmaster.Move.WIND and boss.busy()
		if shift.visible:
			shift.scale.x = boss.gust
		stamp.visible = game.cleared
	for i in range(deck.targets.size()):
		deck.targets[i].visible = i == op.lane and op.receiver != null
		projectors[i].visible = deck.targets[i].visible
		lamps[i].visible = op.volley_at >= 0 and (t >= op.volley_at - game.rules.warning_ticks and t < op.volley_at + 21)
	var list := op.director.warnings
	while warnings.size() < list.size():
		warnings.append(_port())
	for i in range(warnings.size()):
		var node := warnings[i]
		node.visible = i < list.size()
		if node.visible:
			if node.position != list[i].point:
				node.position = list[i].point
				node.reset_physics_interpolation()
			node.rotation.y = t * 0.085
			node.scale.y = 0.36 + 1.6 * clampf(1.0 - (list[i].until - t) / float(game.rules.port_ticks), 0.0, 1.0)
