extends Node3D

const DT := 1.0 / 60.0
const EYE := Vector3(0, 1, 0)
const NORTH := Vector3.FORWARD
const AIM := Vector3(0, 1, -31)
const CHANNEL := &"L01A"
@export var rules: Ruleset
@onready var player: PlayerMotor = $Player

var query: QueryWorld
var field: CableField
var palm: Palm
var world: ProjectileWorld
var errors := 0
var count := 0

func _check(ok: bool, reason: String) -> void:
	count += 1
	if not ok:
		errors += 1
		printerr("FAIL | ", reason)

func _fresh() -> void:
	field = CableField.new(rules, query)
	palm = Palm.new(rules, query)
	world = ProjectileWorld.new(rules, query, field, palm)

func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	query = QueryWorld.new(self)
	player.setup(rules)
	_input_edges()
	_motor()
	_cross()
	_intercept()
	_precedence()
	_buffer_and_lifetime()
	_health_and_receiver()
	print("BENCH | %d checks | %d failed" % [count, errors])
	get_tree().quit(1 if errors else 0)

func _input_edges() -> void:
	var router := InputRouter.new(rules)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.pressed = true
	router.collect(event)
	var command := router.consume(1)
	_check(command.tapped(&"dash") and command == router.consume(1), "input snapshot")
	event.echo = true
	router.collect(event)
	var second := router.consume(2)
	_check(not second.tapped(&"dash") and second.down(&"dash"), "held dash does not repeat")
	router.clear()
	event.pressed = false
	event.echo = false
	router.collect(event)
	_check(not router.consume(3).down(&"dash"), "focus reset")
	event.pressed = true
	router.collect(event)
	event.pressed = false
	router.collect(event)
	var tap := router.consume(4)
	_check(tap.tapped(&"dash") and tap.released.has(&"dash"), "tap between two frames")
	_check(router.binding(&"snap") == "F", "binding read through InputMap")
	router.pad = true
	_check(router.binding(&"snap") == "RB", "gamepad binding")

func _motor() -> void:
	_fresh()
	_check(player.warp(Vector3.ZERO), "spawn clear")
	var start := player.global_position
	var dashes := 0
	var distance := 0.0
	for tick in range(30):
		var cmd := CommandFrame.new(tick)
		cmd.move = Vector2.RIGHT
		if tick in [0, 8, 16]:
			cmd.pressed[&"dash"] = true
		var motion := player.step(cmd, DT)
		if motion.dashed:
			dashes += 1
		if motion.dash_finished:
			field.add(motion.line_a, motion.line_b, tick)
		if tick == 7:
			distance = start.distance_to(motion.finish)
			_check(absf(distance - 6.4) < 0.001 and field.active.size() == 1, "T02 free dash")
			_check(motion.line_a.is_equal_approx(Vector3.UP), "line at 1 m")
	_check(dashes == 2 and player.stock == 0, "T03 only two dashes")
	player.recharge(53)
	_check(player.stock == 0, "T03 no early recharge")
	player.recharge(54)
	_check(player.stock == 1, "T03 tick 54")
	player.recharge(108)
	_check(player.stock == 2, "T03 tick 108")
	_fresh()
	_check(player.warp(Vector3(0, 0, 6)), "spawn in front of wall")
	var into_wall := CommandFrame.new(110)
	into_wall.move = Vector2.RIGHT
	into_wall.pressed[&"dash"] = true
	var stopped := player.step(into_wall, DT)
	_check(stopped.dash_finished and stopped.finish.x <= 0.541, "T02 stopped before wall")
	_check(field.add(stopped.line_a, stopped.line_b, 110) == -1, "T02 short line rejected")
	_check(field.add(Vector3(-1, 1, 6), Vector3(2, 1, 6), 110) == -1, "wall cuts cable")
	print("T02 | %.4f m clear | %.4f m to wall | %d lines" % [distance, stopped.finish.x, field.active.size()])
	print("T03 | %d accepted | first recharge at 54" % dashes)

func _line(z: float, tick := 0) -> int:
	return field.add(Vector3(-3, 1, z), Vector3(3, 1, z), tick)

func _cross() -> void:
	_fresh()
	_line(-2)
	field.add(Vector3(0, 1, -4), Vector3(0, 1, 0), 0)
	var centre := Vector3(0, 1, -2)
	_check(field.intersection().is_equal_approx(centre), "T04 cross position")
	var start := Vector3(-1, 0, -3)
	var end := Vector3(1, 0, -1)
	_check(field.cross(2, start, end, 1.8, 0.36) == 36, "two independent trip hits")
	_check(field.cross(2, end, start, 1.8, 0.36) == 0, "no second trip")
	var batch := field.snap(true, AIM, 1)
	var damage := batch.damage_at(centre, query)
	_check(damage == 142 and batch.launches.is_empty(), "T04 46 + 46 + 50")
	_check(batch.damage_at(AIM, query) == 0, "empty cable has no ranged damage")
	_check(field.snap(true, AIM, 2) == null, "no double snap")
	_fresh()
	_line(0)
	field.add(Vector3(3, 1, 0), Vector3(3, 1, -3), 1)
	_check(field.intersection().is_finite(), "shared endpoint")
	_fresh()
	_line(0)
	_line(0.1)
	_check(not field.intersection().is_finite(), "parallel")
	_fresh()
	_line(6) # rejected by the wall
	field.add(Vector3(0, 1, 5), Vector3(0, 1, 7), 1)
	var blocked := field.snap(true, AIM, 2)
	_check(blocked.damage_at(Vector3(1.12, 1, 6), query) == 0, "impulse blocked by wall")
	print("T04 | %d snap damage without trip hits" % damage)

func _intercept() -> void:
	_fresh()
	_line(-1)
	_line(-2)
	var ring := world.spawn(Shot.Kind.RING, Vector3(0, 1, -3), Vector3.BACK * 180, 0, CHANNEL)
	world.advance(1, DT, EYE, NORTH, AIM)
	_check(ring.consumed and world.shots.is_empty(), "T05 shot consumed")
	_check(field.active[1].charges.size() == 1 and field.active[0].charges.is_empty(), "T05 earlier contact")
	_check(absf(ring.position.z + 2.41) < 0.0001, "first entry rather than nearest point")
	print("T05 | one catch, first entry z=%.5f" % ring.position.z)
	_fresh()
	_line(-2)
	_line(-2)
	world.spawn(Shot.Kind.RING, Vector3(0, 1, -3), Vector3.BACK * 180, 0, CHANNEL)
	world.advance(1, DT, EYE, NORTH, AIM)
	_check(field.active[0].charges.size() == 1 and field.active[1].charges.is_empty(), "same t picks lower ID")
	_fresh()
	_line(-2)
	for i in range(4):
		world.spawn(Shot.Kind.RING, Vector3(0, 1, -3), Vector3.BACK * 180, 0, CHANNEL)
	world.advance(1, DT, EYE, NORTH, AIM)
	_check(world.shots.size() == 1 and world.shots[0].id == 4, "fourth continues")
	var burst := field.snap(true, AIM, 1)
	_check(burst.launches.size() == 3, "three launches on same tick")
	world.release(burst, 1)
	world.advance(1, DT, EYE, NORTH, AIM)
	_check(world.shots[1].position == Vector3(0, 1, -2), "birth tick stationary")
	world.advance(2, DT, EYE, NORTH, AIM)
	_check(world.shots[1].position.z < -2.9 and world.shots[1].damage == 0, "returned training shot")
	_fresh()
	_line(-2)
	world.spawn(Shot.Kind.BLOCKED, Vector3(0, 1, -3), Vector3.BACK * 180, 0)
	world.spawn(Shot.Kind.RETURNED, Vector3(0, 1, -3), Vector3.BACK * 180, 0)
	world.advance(1, DT, EYE, NORTH, AIM)
	_check(field.active[0].charges.is_empty(), "non-interceptible and friendly projectiles")
	_check(QueryWorld.sweep_line(EYE, EYE, EYE, AIM, 0.1) == 0.0, "initial overlap")
	_check(not is_finite(QueryWorld.sweep_line(EYE, EYE, AIM, AIM, 0.1)), "zero length miss")

func _precedence() -> void:
	_fresh()
	_line(-1.99)
	var cmd := CommandFrame.new(1)
	cmd.pressed[&"palm"] = true
	palm.begin(cmd)
	world.spawn(Shot.Kind.RING, Vector3(0, 1, -3), Vector3.BACK * 120, 0, CHANNEL)
	world.advance(1, DT, EYE, NORTH, AIM)
	_check(palm.counter == 1 and field.active[0].charges.is_empty(), "T06 parry wins at same t")
	_check(world.shots.size() == 1 and world.shots[0].kind == Shot.Kind.DEFLECTED, "deflected once")
	print("T06 | %d deflections | %d beads" % [palm.counter, field.active[0].charges.size()])
	_fresh()
	field.add(Vector3(1.6, 1, 5), Vector3(1.6, 1, 7), 0)
	world.spawn(Shot.Kind.RING, Vector3(0, 1, 6), Vector3.RIGHT * 200, 0, CHANNEL)
	var hits := world.advance(1, DT, EYE, NORTH, AIM)
	_check(hits.size() == 1 and field.active[0].charges.is_empty(), "4 cm wall before line")
	_check(not query.sphere_cast(Vector3(0.92, 1, 6), Vector3(1.5, 1, 6), 0.09, Layers.WORLD).is_empty(), "wall initial overlap")

func _buffer_and_lifetime() -> void:
	_fresh()
	var oldest := _line(-1)
	_line(-2)
	_line(-3)
	_check(field.active.size() == 2 and field.active[0].id != oldest, "oldest replaced")
	field.expire(167)
	_check(field.active.size() == 2, "last live tick")
	field.expire(168)
	_check(field.active.is_empty() and world.shots.is_empty(), "quiet expiry")
	field.snap(true, AIM, 170)
	_line(0, 175)
	_check(field.snap(false, AIM, 175) != null, "six tick buffer")
	field.snap(true, AIM, 176)
	field.expire(182)
	_line(0, 182)
	_check(field.snap(false, AIM, 182) == null, "expired request")
	var shot := world.spawn(Shot.Kind.RING, EYE, NORTH, 182, &"", 10)
	field.capture(shot, field.active[0], 183)
	var charged := field.snap(true, AIM, 183)
	_check(charged.damage_at(EYE, query) == 58, "live charge +12")

func _health_and_receiver() -> void:
	var suit := Suit.new(rules)
	suit.damage(30, 0)
	suit.restore(mini(rules.snap_heal * 2, rules.snap_heal_limit))
	_check(suit.hp == 90 and suit.grey == 1, "T07 grey restore")
	suit.expire(240)
	_check(suit.grey == 0, "T07 expiry")
	var receiver := Receiver.new(CHANNEL)
	for kind in [Shot.Kind.RING, Shot.Kind.DEFLECTED, Shot.Kind.BLOCKED]:
		_check(not receiver.accept(world.spawn(kind, EYE, NORTH, 0, CHANNEL)), "wrong type")
	_check(not receiver.accept(world.spawn(Shot.Kind.RETURNED, EYE, NORTH, 0, &"R2")), "wrong channel")
	var valid := world.spawn(Shot.Kind.RETURNED, EYE, NORTH, 0, CHANNEL)
	_check(receiver.accept(valid) and not receiver.accept(valid), "one activation")
	_check(not receiver.manual_release(true), "manual cannot reopen")
