extends Node3D
## Run at different visual rates. All attacks go through WeaponRack.prepare.
const MACHINE := preload("res://actors/enemies/runner.tscn")
const WATCH := preload("res://data/watch.tres")
@onready var hero: PlayerMotor = $Hero
var rules: Ruleset = WATCH.duplicate(true)
var roster: Array[Runner] = []
var query: QueryWorld
var field: CableField
var weapon: WeaponRack
var hits: DamageQueue
var tools: ToolWorld
var points := StyleMeter.new()
var tick := 0
var events: Array[String] = []
var failures := 0
var checks := 0
var pellets := 0
var main: Runner
var side: Runner
var far: Runner
var route: Array[Vector3] = [Vector3(0, 8, -6)]
var flight_top := 0.0
var bounce := 0


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | t=", tick, " ", note)

func _add(at: Vector3, kind: Runner.Kind = Runner.Kind.SKATE) -> Runner:
	var enemy: Runner = MACHINE.instantiate()
	enemy.position = at
	add_child(enemy)
	enemy.setup(rules, 0, INF, kind, roster.size() + 1)
	enemy.hp = 10000
	enemy.facing.rotation.y = PI
	roster.append(enemy)
	return enemy

func _ready() -> void:
	hero.setup(rules)
	query = QueryWorld.new(self)
	field = CableField.new(rules, query)
	weapon = WeaponRack.new(rules, query)
	hits = DamageQueue.new(roster, points)
	tools = ToolWorld.new(hero, hits, field, weapon)
	tools.trace.connect(func(_a: Vector3, _b: Vector3, mode: StringName):
		if mode == &"PELLET":
			pellets += 1)
	hits.contact.connect(func(enemy: Runner, amount: int):
		events.append("%d.%d+%d" % [tick, enemy.id, amount]))
	for slot in range(1, 7):
		_check(weapon.grant(-100, slot), "grant")
	weapon.equip(1, -100)
	_check(not weapon.grant(-100, 6) and not weapon.equip(7, -100), "duplicate and invalid IDs refused")
	main = _add(Vector3(0, 0, -5.05))
	side = _add(Vector3(1.75, 0, -5.4))
	far = _add(Vector3(-1.85, 0, -5.4))
	points.note(&"CATCH")
	points.killed(&"BEAD")
	_check(points.points == 276 and is_equal_approx(points.multiplier, 1.45), "score example")
	points = StyleMeter.new()
	hits.style = points

func _look(target: Vector3) -> void:
	var dir := hero.camera.global_position.direction_to(target)
	hero.yaw.rotation.y = atan2(-dir.x, -dir.z)
	hero.pitch.rotation.x = asin(dir.y)

func _commands(cmd: CommandFrame) -> void:
	match tick:
		0:
			_look(main.centre())
			cmd.pressed = {&"fire": true, &"alt_fire": true}
		1:
			_check(weapon.beacon(tick).is_finite() and main.hp == 10000, "W1 alt priority")
			cmd.pressed[&"slot_2"] = true
		8, 9: cmd.pressed[&"fire"] = true
		10:
			_check(pellets == 8 and main.hp == 9928, "W2 8 x 9 at five metres")
			cmd.pressed[&"slot_1"] = true
		18:
			cmd.pressed[&"fire"] = true
		19:
			_check(main.hp == 9904 and weapon.beacon(tick).is_finite(), "W1 and mark retained")
			cmd.pressed[&"slot_2"] = true
		27:
			cmd.pressed = {&"slot_2": true, &"fire": true}
		28:
			_check(pellets == 8 and weapon.ready_at == 47 and weapon.locked_until == 27, "T09 no reload on switch")
		47: cmd.pressed[&"fire"] = true
		48:
			_check(pellets == 16, "W2 available precisely at deadline")
			cmd.pressed[&"slot_3"] = true
		56: cmd.pressed[&"fire"] = true
		65:
			_check(main.pin_until > tick and main.hp == 9768, "W3 spear and pin")
			cmd.pressed[&"slot_5"] = true
		73: cmd.pressed[&"fire"] = true
		86:
			_check(main.pin_until < tick and main.hp == 9676, "W5 breaks pin for +40")
			cmd.pressed[&"slot_4"] = true
		94: cmd.pressed[&"fire"] = true
		111:
			_check(tools.pools.size() == 1 and far.wet_until > tick and main.hp == 9650, "W4 capsule and 3 wet")
			cmd.pressed[&"alt_fire"] = true
		112:
			_check(side.hp == 9970 and far.hp == 9975 and main.hp == 9615, "W4 arc 35/30/25")
			cmd.pressed[&"slot_6"] = true
		120: cmd.pressed[&"alt_fire"] = true
		121:
			_check(weapon.alt_ready_at == 0, "empty recall free")
			_look(main.global_position + Vector3.UP * 1.4)
			cmd.pressed[&"fire"] = true
		139:
			_check(bounce == 1 and tools.discs == 1, "W6 reflects at 4 cm wall")
		145:
			_check(main.hp == 9519, "disc hits once per outward leg")
			cmd.pressed[&"alt_fire"] = true
		154:
			_check(tools.discs == 0 and tools.recallable == 0, "W6 arrives at hand")
			field.add(Vector3(-3, 1.1, -3.5), Vector3(3, 1.1, -3.5), tick)
		156: cmd.pressed[&"fire"] = true
		170:
			_check(main.hp == 9451 and field.active[0].charges.is_empty(), "disc redirects for +20")
			cmd.pressed[&"slot_3"] = true
		178: cmd.pressed[&"alt_fire"] = true
		189:
			_check(main.drilled_until > tick, "drill lasts after impact")
			cmd.pressed[&"slot_5"] = true
		197:
			_look(Vector3(0, 0, -3))
			cmd.pressed[&"alt_fire"] = true
		203: cmd.pressed[&"fire"] = true
		211:
			_check(not tools.resonator.is_finite() and hero.velocity.y > 0 and main.silent_until > tick, "resonator detonation and boost")
			cmd.pressed[&"slot_2"] = true
		219:
			_look(main.centre())
			cmd.pressed[&"alt_fire"] = true
		221:
			_check(main.push_until > tick and hero.velocity.z > 5, "W2 reverse impulse")
		240:
			_check(main.slammed_wall and main.global_position.z > -8, "W2 wall collision")
			_check(hero.warp(Vector3(0, 0, 1)), "reset for hook")
			hero.hook = Grapple.new(rules, query, route, roster)
			_look(route[0])
		241, 242, 243, 244, 245, 246, 247, 248, 249, 250, 251, 252:
			cmd.held[&"hook"] = true
		253:
			_check(hero.hook.moving and hero.global_position.y > 2, "hook pulls hero at fixed speed")
			cmd.held[&"hook"] = true
			cmd.pressed[&"jump"] = true
		254:
			_check(not hero.hook.anchor.is_finite() and hero.hook.ready_at == 292, "jump releases and clocks hook")
		292:
			_check(hero.warp(Vector3(0, 0, 1)), "return for light target")
			_look(side.centre())
			cmd.held[&"hook"] = true
		293:
			_check(hero.hook.towing and side.pull.length() > 17, "light machine pulled toward hero")
			cmd.held[&"hook"] = true
			cmd.pressed[&"dash"] = true
		294: _check(hero.dash_left > 0 and not hero.hook.anchor.is_finite(), "dash wins over tether")

func _physics_process(dt: float) -> void:
	var cmd := CommandFrame.new(tick)
	hits.begin(tick)
	_commands(cmd)
	var motion := hero.step(cmd, dt)
	if tick > 219 and tick < 240:
		main.step(tick, dt, hero, motion)
	var plan := weapon.prepare(cmd, hero, tools.discs, tools.recallable > 0)
	tools.advance(tick, dt, main.global_position + Vector3.UP * 1.4)
	tools.fire(plan)
	tools.fire(plan)
	hits.resolve(not hero.grounded)
	for flight in tools.flights:
		bounce = maxi(bounce, flight.bounces)
	flight_top = maxf(flight_top, hero.global_position.y)
	if tick == 304:
		print("T09 | W1–W6 | %d checks | %d failed" % [checks, failures])
		print("TOOLS | hits=%s peak=%.4f" % [events, flight_top])
		set_physics_process(false)
		get_tree().quit(1 if failures else 0)
	tick += 1
