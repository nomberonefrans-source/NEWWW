extends Node3D
## The same physical commands execute at 60 Hz. Only rendering and the
## number of mouse packets per physical tick change between invocations.

const Pilot := preload("res://tests/pilot.gd")
var game := GameSession.new()
var pilot := Pilot.new(Pilot.Route.DIRECT)
var mouse: InputRouter
var stick: InputRouter
var packet_count := 0
var pixels := Vector2.ZERO
var turn := Vector2.ZERO
var turn_stick := Vector2.ZERO
var apex := 0.0
var dash_start: Vector3
var dash_range := 0.0
var catches: Array[int] = []
var fired: Array[int] = []
var opened := -1
var total_frames := 0
var errors := 0

func _ready() -> void:
	game.auto_step = false
	add_child(game)
	game.setup(self, 1)
	mouse = InputRouter.new(game.rules)
	stick = InputRouter.new(game.rules)
	game.field.charge_changed.connect(_capture)
	game.weapon.fired.connect(_fire)
	game.receiver.activated.connect(_brake)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL | ", reason)
		errors += 1

func _capture(_id: int, _count: int, _training: bool) -> void:
	catches.append(game.tick)

func _fire(_at: Vector3, _normal: Vector3) -> void:
	fired.append(game.tick)

func _brake(bypass: bool) -> void:
	_check(not bypass and opened < 0, "brake opened through wrong channel")
	opened = game.tick

func _process(dt: float) -> void:
	total_frames += 1
	# Exactly 800 horizontal and 300 vertical pixels in the first rendered second.
	# At 360 fps a physics tick consumes up to six render frames of input.
	if pixels.x < 800:
		var ratio := minf(total_frames * dt, 1.0)
		var next := Vector2(800, -300) * ratio
		var event := InputEventMouseMotion.new()
		event.screen_relative = next - pixels
		mouse.collect(event, true)
		pixels = next
		packet_count += 1

func _physics_process(dt: float) -> void:
	var t := game.tick
	_check(is_equal_approx(dt, 1.0 / 60), "unexpected physics delta")
	if t < 100:
		turn += mouse.consume(t).look
	_check(mouse.consume(t) == mouse.consume(t), "input snapshot reused")
	if t == 100:
		Input.action_press(&"look_right", 1.0)
	if t == 160:
		Input.action_release(&"look_right")
	turn_stick += stick.consume(t).look
	var cmd: CommandFrame = pilot.command(game)
	if cmd.tapped(&"dash"):
		dash_start = game.hero.global_position
	game.step(cmd, dt)
	var pos := game.hero.global_position
	game.step(cmd, dt)
	_check(game.tick == t + 1 and game.hero.global_position == pos, "duplicate tick accepted")
	apex = maxf(apex, pos.y)
	if not game.field.active.is_empty():
		dash_range = dash_start.distance_to(game.field.active[0].b - Vector3.UP)
	if game.finished or t > 850:
		_check(game.finished, "playthrough did not reach the elevator")
		_check(absf(apex - 2.32) < 0.01, "jump apex")
		_check(absf(dash_range - 6.4) < 0.002 and catches.size() == 3, "dash and catches")
		_check(opened >= 0 and fired.size() >= 3, "W1 and brake")
		_check(absf(rad_to_deg(turn.x) - 72) < 0.002, "horizontal mouse sensitivity")
		_check(absf(rad_to_deg(turn.y) + 27) < 0.002, "vertical mouse sensitivity")
		_check(absf(rad_to_deg(turn_stick.x) - 320) < 0.002, "analog rate")
		print("INPUT | frames=%d packets=%d mouse=(%.3f,%.3f) stick=%.3f" % [
				total_frames, packet_count, rad_to_deg(turn.x), rad_to_deg(turn.y), rad_to_deg(turn_stick.x)])
		print("RATE | jump=%.4f dash=%.4f catches=%s brake=%d fire=%s exit=%d | %d failed" % [
				apex, dash_range, catches, opened, fired, game.tick, errors])
		set_physics_process(false)
		get_tree().quit(1 if errors else 0)
