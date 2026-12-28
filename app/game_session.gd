class_name GameSession
extends Node
## Sole physics coordinator. Tests supply CommandFrames to this same step().

signal updated
signal restart_requested
signal cue(event: StringName, point: Vector3)
signal completed
signal defeated

const ROOM := preload("res://levels/l01/room_a.tscn")
const HERO := preload("res://actors/player/player.tscn")
const RUNNER := preload("res://actors/enemies/runner.tscn")
const WATCH := preload("res://data/watch.tres")

var rules: Ruleset
var room: RoomA
var hero: PlayerMotor
var runner: Runner
var input: InputRouter
var query: QueryWorld
var field: CableField
var palm: Palm
var shots: ProjectileWorld
var weapon: WeaponRack
var suit: Suit
var receiver: Receiver
var tick := 0
var auto_step := true
var generation := 0
var aiming_at: Object
var target := Vector3.ZERO
var cross_visible := false
var beacon_visible := false
var near_panel := false
var port: Marker3D
var spawn_at := -1
var cleared := false
var finished := false
var replay := false
var held_restart := 0
var caught := 0
var returns := 0
var score := 0
var _deflect_reward := false

func setup(slot: Node3D, world_number: int, previously_opened := false) -> void:
	generation = world_number
	replay = previously_opened
	rules = WATCH.duplicate(true)
	input = InputRouter.new(rules)
	room = ROOM.instantiate()
	slot.add_child(room)
	hero = HERO.instantiate()
	hero.position = room.actors.to_local(room.spawn.global_position)
	room.actors.add_child(hero)
	hero.setup(rules)
	hero.reset_physics_interpolation()
	query = QueryWorld.new(room)
	field = CableField.new(rules, query)
	palm = Palm.new(rules, query)
	shots = ProjectileWorld.new(rules, query, field, palm)
	weapon = WeaponRack.new(rules, query)
	suit = Suit.new(rules)
	receiver = Receiver.new(RoomA.CHANNEL)
	receiver.activated.connect(_open_brake)
	receiver.rejected.connect(_reject)
	field.charge_changed.connect(_caught)
	palm.deflected.connect(_deflect)

func _physics_process(dt: float) -> void:
	if auto_step and not finished and suit and suit.hp > 0:
		step(input.consume(tick), dt)

func _open_brake(manual: bool) -> void:
	room.open_door(room.gate)
	room.brake.collision_layer = 0
	room.manual_enabled = false
	if not manual:
		returns += 1
	cue.emit(&"override" if manual else &"brake", room.brake.global_position)

func _reject() -> void:
	cue.emit(&"reject", room.brake.global_position)

func _deflect(training: bool) -> void:
	if not training:
		_deflect_reward = true

func _caught(_id: int, count: int, training: bool) -> void:
	caught += 1
	if count == 1 and not training:
		score += 60

func _spawn_runner() -> void:
	if not receiver.opened or runner or hero.global_position.z > -26.0:
		return
	if not port or port.global_position.distance_to(hero.global_position) < rules.spawn_distance:
		port = null
		for marker in room.ports.get_children():
			if marker.global_position.distance_to(hero.global_position) >= rules.spawn_distance:
				port = marker
				spawn_at = tick + rules.port_ticks
				cue.emit(&"port", port.global_position)
				break
	elif tick >= spawn_at:
		runner = RUNNER.instantiate()
		runner.position = room.actors.to_local(port.global_position)
		room.actors.add_child(runner)
		runner.setup(rules, tick, room.gate.global_position.z)
		runner.reset_physics_interpolation()
		runner.announced.connect(_windup)
		port = null
		cue.emit(&"runner", runner.global_position)

func _windup() -> void:
	cue.emit(&"windup", runner.centre())

func _aim() -> void:
	var aim := query.aim(hero.camera, rules.reach)
	target = aim.position
	aiming_at = aim.collider
	near_panel = (room.manual_enabled or replay) and not receiver.opened and room.panel_in_reach(hero, query, rules.use_distance)

func _resolve_weapon(plan: Dictionary) -> int:
	var damage := weapon.commit(plan)
	if damage <= 0:
		return 0
	var zone: Object = plan.collider
	if zone == room.rivet:
		room.break_rivet()
		cue.emit(&"lock", room.rivet.global_position)
	elif zone == room.brake:
		_reject()
	elif runner and runner.owns(zone):
		return roundi(damage * rules.eye_multiplier) if zone == runner.eye else damage
	return 0

func _runner_contact(motion: PlayerMotor.Motion) -> int:
	var trips := field.cross(runner.id, runner.previous, runner.global_position,
			rules.runner_height, rules.runner_radius)
	if trips > 0:
		runner.slow_until = tick + rules.slow_ticks
	var centre := runner.centre()
	if motion.slammed and centre.distance_to(motion.finish) <= rules.slam_radius and query.clear(motion.finish + Vector3.UP * 0.1, centre):
		runner.lift = rules.slam_lift
		trips += rules.slam_damage
	if palm.active(tick) and palm.in_sector(hero.camera.global_position, -hero.camera.global_basis.z, centre):
		if runner.pending_hit or runner.attacking:
			palm.parry(false)
			runner.stun(tick)
			trips += rules.parry_damage
		elif palm.strike(tick):
			trips += rules.palm_damage
	return trips

func _lost_footing() -> void:
	suit.damage(rules.fall_damage, tick, true)
	if suit.hp == 0:
		return
	if not hero.warp(room.last_safe.global_position):
		if not hero.warp(room.spawn.global_position):
			push_error("L01 A: both landing markers occupied")
			restart_requested.emit()
			return
	cue.emit(&"fall", hero.global_position)

func _update_mission(cmd: CommandFrame, motion: PlayerMotor.Motion) -> void:
	if not weapon.equipped:
		var at := room.pickup.global_position
		var nearest := QueryWorld.nearest(at, motion.start + Vector3.UP, motion.finish + Vector3.UP)
		if nearest.distance_to(at) <= rules.pickup_radius and query.clear(nearest, at):
			weapon.grant(tick)
			room.pickup.visible = false
			cue.emit(&"pickup", at)
	if cmd.tapped(&"use") and near_panel:
		receiver.manual_release(room.manual_enabled or replay)
	if runner and runner.hp == 0 and not cleared:
		cleared = true
		weapon.clear_mark()
		room.open_door(room.exit_gate)
		cue.emit(&"clear", runner.centre())
	if cleared and hero.global_position.z < -RoomA.DEPTH - 0.8:
		finished = true
		completed.emit()

func step(cmd: CommandFrame, dt: float) -> void:
	if cmd.tick != tick or finished or suit.hp == 0:
		return
	held_restart = held_restart + 1 if cmd.down(&"restart") else 0
	if held_restart >= rules.restart_hold:
		restart_requested.emit()
		return
	# 1–3. Snapshot time, enemy intent and one motion per actor.
	field.expire(tick)
	suit.expire(tick)
	_spawn_runner()
	if runner and not cleared:
		runner.decide(tick, hero, query)
	var motion := hero.step(cmd, dt)
	if runner and not cleared:
		runner.step(tick, dt, hero, motion)
	room.update_position(hero)
	if hero.global_position.y < -6.0:
		_lost_footing()
	if motion.dashed:
		cue.emit(&"dash", motion.start)
	if motion.jumped:
		cue.emit(&"jump", motion.start)
	if motion.landed:
		cue.emit(&"land", motion.finish)
	# 4. Record the real dash endpoints before testing this tick's contacts.
	if motion.dash_finished:
		field.add(motion.line_a, motion.line_b, tick)
	palm.begin(cmd)
	_aim()
	var plan := weapon.prepare(cmd, hero)
	if not receiver.opened and room.project(tick, shots, rules):
		cue.emit(&"project", room.projector.global_position)
	# 5. Shots created on the current tick never move yet.
	var damage := 0
	var incoming := 0
	var impacts := shots.advance(tick, dt, hero.camera.global_position, -hero.camera.global_basis.z, target)
	for contact in impacts:
		var shot: Shot = contact.shot
		if contact.collider == room.brake:
			receiver.accept(shot)
		elif runner and runner.owns(contact.collider):
			damage += shot.damage
		elif contact.collider == hero:
			incoming = maxi(incoming, shot.damage)
		if shot.kind == Shot.Kind.RETURNED:
			cue.emit(&"impact", contact.point)
	if runner and not cleared:
		damage += _runner_contact(motion)
		if runner.pending_hit:
			incoming = maxi(incoming, rules.runner_damage)
			runner.pending_hit = false
	# 6. Resolve F ahead of W1, including the last catch on this tick.
	var heal := 0
	var batch := field.snap(cmd.tapped(&"snap"), target, tick, weapon.beacon(tick))
	if batch:
		weapon.clear_mark()
		shots.release(batch, tick)
		if runner and not cleared:
			var direct := batch.damage_at(runner.centre(), query)
			damage += direct
			if direct > 0:
				heal = mini(rules.snap_heal_limit, rules.snap_heal)
	damage += _resolve_weapon(plan)
	# 7–9. Damage, then recovery for a living hero, then the room and the HUD.
	if damage > 0 and runner:
		runner.hurt(damage)
		cue.emit(&"hit", runner.centre())
	if incoming > 0 and tick >= hero.protected_until:
		suit.damage(incoming, tick)
	if _deflect_reward:
		hero.reward_parry(tick)
		heal += rules.parry_heal
		_deflect_reward = false
	suit.restore(heal)
	if suit.hp > 0:
		_update_mission(cmd, motion)
	else:
		defeated.emit()
	cross_visible = field.intersection().is_finite()
	var mark := weapon.beacon(tick)
	beacon_visible = mark.is_finite() and query.clear(hero.camera.global_position, mark)
	tick += 1
	updated.emit()
