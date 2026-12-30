class_name GameSession
extends Node
## Sole physics coordinator. Tests supply CommandFrames to this same step().

signal updated
signal restart_requested
signal cue(event: StringName, point: Vector3)
signal completed
signal defeated
signal found(id: String)
signal travel(id: String)
signal machine_created(machine: Runner)

const ROOM := preload("res://levels/l01/room_a.tscn")
const DECK := preload("res://levels/arena/deck.tscn")
const HERO := preload("res://actors/player/player.tscn")
const RUNNER := preload("res://actors/enemies/runner.tscn")
const WATCH := preload("res://data/watch.tres")
const V := preload("res://data/voyage.tres")

var rules: Ruleset
var stage: String
var level: Node3D
var fx: Node3D
var room: RoomA
var arena: Deck
var operation: Operation
var hero: PlayerMotor
var runner: Runner
var enemies: Array[Runner] = []
var ampoules: Array[Dictionary] = []
var input: InputRouter
var query: QueryWorld
var field: CableField
var palm: Palm
var shots: ProjectileWorld
var weapon: WeaponRack
var tools: ToolWorld
var hits: DamageQueue
var meter := StyleMeter.new()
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
var score: int:
	get: return meter.points
var _deflect_reward := false
var difficulty := "WATCH"
var assisted := false
var speed_percent := 100
var _step_budget := 0
var cause := 0
var _incoming := 0
var _terrain := 0
var _terrain_kind := 0
var _heal := 0

func setup(slot: Node3D, world_number: int, previously_opened := false,
		id := "L01A", data: Dictionary = {}) -> void:
	generation = world_number
	replay = previously_opened
	stage = id
	assert(V.valid(id))
	rules = WATCH.duplicate(true)
	difficulty = data.get("mode", "WATCH")
	assisted = data.get("assisted", false)
	rules.tune(difficulty)
	input = InputRouter.new(rules)
	meter.restore(data.get("meter", {}))
	level = ROOM.instantiate() if id == "L01A" else DECK.instantiate()
	slot.add_child(level)
	hero = HERO.instantiate()
	if id == "L01A":
		room = level
		fx = room.fx
		hero.position = room.actors.to_local(room.spawn.global_position)
		room.actors.add_child(hero)
	else:
		arena = level
		arena.build(id)
		fx = arena.fx
		hero.position = arena.spawn.position
		arena.actors.add_child(hero)
	hero.setup(rules)
	hero.reset_physics_interpolation()
	query = QueryWorld.new(level)
	field = CableField.new(rules, query)
	palm = Palm.new(rules, query)
	shots = ProjectileWorld.new(rules, query, field, palm)
	weapon = WeaponRack.new(rules, query)
	suit = Suit.new(rules)
	hits = DamageQueue.new(enemies, meter)
	tools = ToolWorld.new(hero, hits, field, weapon)
	tools.mechanism.connect(_mechanism)
	tools.effect.connect(_effect)
	hits.contact.connect(_hit)
	hits.killed.connect(_kill)
	field.charge_changed.connect(_caught)
	palm.deflected.connect(_deflect)
	suit.hurt.connect(_hurt)
	if room:
		receiver = Receiver.new(RoomA.CHANNEL)
		receiver.activated.connect(_open_brake)
		receiver.rejected.connect(_reject)
	else:
		operation = Operation.new(self, data)

func _physics_process(dt: float) -> void:
	if auto_step and not finished and suit and suit.hp > 0:
		# Accessibility slowdown skips complete physics callbacks. Changing delta would
		# desync dash increments, cooldowns and CharacterBody3D movement.
		_step_budget += speed_percent
		if _step_budget >= 100:
			_step_budget -= 100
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

func _caught(id: int, _count: int, training: bool) -> void:
	caught += 1
	if training:
		return
	for line in field.active:
		if line.id == id:
			var real := line.charges.count(&"")
			if real == 1:
				meter.note(&"CATCH")
			if real >= 3:
				meter.triple_catch = true
			break

func _hurt(_amount: int) -> void:
	meter.hurt()

func _hit(enemy: Runner, _amount: int) -> void:
	cue.emit(&"hit", enemy.centre())

func _kill(enemy: Runner, method: StringName) -> void:
	if method == &"CRUSH" and V.chapter(stage) == "L02":
		meter.special = true
	cue.emit(&"wreck", enemy.centre())
	if enemy.heavy and not enemy.boss and not enemy.owner_id:
		ampoules.append({"point": enemy.centre(), "id": enemy.id, "expires": tick + rules.ampoule_life})

func _effect(event: StringName, point: Vector3) -> void:
	cue.emit(event, point)

func _ring(start: Vector3, speed: Vector3, damage: int, kind: int) -> void:
	var shot := shots.spawn(Shot.Kind.RING, start, speed, tick, &"", damage)
	shot.owner_kind = kind
	cue.emit(&"project", start)

func _pulse(origin: Vector3, goal: Vector3) -> void:
	tools.trace.emit(origin, goal, &"BEAM")
	cue.emit(&"project", origin)

func _warn(enemy: Runner) -> void:
	cue.emit(&"windup", enemy.centre())

func register(enemy: Runner) -> void:
	enemy.announced.connect(_warn.bind(enemy))
	enemy.ring.connect(_ring.bind(enemy.kind))
	enemy.pulse.connect(_pulse)
	machine_created.emit(enemy)
	cue.emit(&"runner", enemy.global_position)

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
		enemies.append(runner)
		register(runner)
		port = null

func _aim() -> void:
	var aim := query.aim(hero.camera, rules.reach)
	target = aim.position
	aiming_at = aim.collider
	if room:
		near_panel = (room.manual_enabled or replay) and not receiver.opened and room.panel_in_reach(hero, query, rules.use_distance)

func _mechanism(zone: Object, amount: int) -> void:
	if not room:
		operation.strike(zone, amount)
		return
	if zone == room.rivet:
		room.break_rivet()
		cue.emit(&"lock", room.rivet.global_position)
	elif zone == room.brake:
		_reject()

func _lost_footing() -> void:
	if operation:
		operation.fall()
	cause = 0
	suit.damage(rules.fall_damage, tick, true)
	if suit.hp == 0:
		return
	if hero.hook:
		hero.hook.release(tick)
	var safe := room.last_safe.global_position if room else operation.last_safe
	var fallback := room.spawn.global_position if room else arena.spawn.global_position
	if not hero.warp(safe) and not hero.warp(fallback):
		restart_requested.emit()
		return
	cue.emit(&"fall", hero.global_position)

func finish() -> void:
	if not finished:
		finished = true
		completed.emit()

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
		finish()

func _attack(amount: int, kind: int) -> void:
	if amount > _incoming:
		_incoming = amount
		cause = kind

func hazard(amount: int, kind: int) -> void:
	if amount > _terrain:
		_terrain = amount
		_terrain_kind = kind

func _impact(impact: Dictionary) -> void:
	var shot: Shot = impact.shot
	var collider: Object = impact.collider
	if room and collider == room.brake:
		receiver.accept(shot)
	elif collider == hero:
		_attack(shot.damage, shot.owner_kind)
	elif collider and collider is Area3D:
		if arena and collider in arena.targets:
			operation.accept(shot, collider)
		elif arena and collider.collision_layer & Layers.MECHANISM:
			operation.strike(collider, shot.damage)
		else:
			var method := &"BEAD" if shot.kind == Shot.Kind.RETURNED else &"PARRY"
			hits.hit(hits.find(collider), shot.damage, method, shot.position - shot.velocity.normalized(), 0, collider)
	if shot.kind == Shot.Kind.RETURNED:
		cue.emit(&"impact", impact.point)

func _glove() -> void:
	if not palm.active(tick):
		return
	var eye := hero.camera.global_position
	var facing := -hero.camera.global_basis.z
	var closest: Runner
	var distance := INF
	for enemy in enemies:
		var at := enemy.centre()
		if enemy is BossCore and enemy.parryable and (enemy.attacking or enemy.pending_hit):
			at = enemy.parry_point(eye)
			if not at.is_finite():
				continue
		if not palm.in_sector(eye, facing, at):
			continue
		if enemy.parryable and (enemy.pending_hit or enemy.attacking):
			palm.parry(false)
			if V.chapter(stage) == "L08" and enemy.kind == Runner.Kind.COLLECTOR:
				meter.special = true
			enemy.stun(tick)
			hits.hit(enemy, rules.parry_damage, &"PARRY", eye)
			return
		if palm.strike(tick) and eye.distance_to(at) < distance:
			closest = enemy
			distance = eye.distance_to(at)
	if closest:
		hits.hit(closest, rules.palm_damage, &"PALM", eye)

func _contact(enemy: Runner, motion: PlayerMotor.Motion) -> void:
	if enemy.wire:
		_attack(enemy.wire.cross(tick, motion, hero.hull.shape.height), enemy.kind)
	var trips := field.cross(enemy.id, enemy.previous, enemy.global_position, enemy.height, enemy.hurt_radius)
	if trips > 0:
		if not enemy.boss:
			enemy.slow_until = tick + rules.slow_ticks
		hits.hit(enemy, trips, &"TRIP")
	if motion.slammed and enemy.centre().distance_to(motion.finish) <= rules.slam_radius and query.clear(motion.finish + Vector3.UP * 0.1, enemy.centre()):
		if not enemy.heavy:
			enemy.lift = rules.slam_lift
		hits.hit(enemy, rules.slam_damage, &"SLAM")
	if enemy.pending_hit:
		_attack(enemy.power, enemy.kind)
		enemy.pending_hit = false
	_attack(enemy.impact_amount, enemy.kind)
	enemy.impact_amount = 0
	if enemy.slammed_wall:
		hits.hit(enemy, rules.shove_impact, &"CRUSH")
		enemy.slammed_wall = false
	if enemy.global_position.y < -6.0:
		hits.hit(enemy, enemy.hp, &"CRUSH" if tick < enemy.credited_until else &"FALL")

func _snap(cmd: CommandFrame) -> void:
	var pressed := cmd.tapped(&"snap")
	if rules.auto_return:
		for line in field.active:
			if tick == line.expires - 1 and &"" in line.charges:
				pressed = true
	var batch := field.snap(pressed, target, tick, weapon.beacon(tick))
	if not batch:
		return
	weapon.clear_mark()
	shots.release(batch, tick)
	var victims := 0
	var crossed := false
	for enemy in enemies:
		if enemy.wire and enemy.wire.expires > tick:
			for burst in batch.bursts:
				if burst.hits(enemy.wire.a, query) or burst.hits(enemy.wire.b, query):
					enemy.wire.disarm()
					cue.emit(&"lock", enemy.wire.a)
					break
		var damaged := false
		var point := enemy.centre()
		for burst in batch.bursts:
			var hit_point := point
			# A high hull can overlap a cable at its lower rim.
			if enemy.boss:
				hit_point.y = clampf(burst.a.y, enemy.global_position.y, enemy.global_position.y + enemy.height)
			if not burst.hits(hit_point, query):
				continue
			var at := QueryWorld.nearest(hit_point, burst.a, burst.b)
			if hits.hit(enemy, burst.damage, &"SNAP", at):
				damaged = true
				if burst.a == burst.b:
					crossed = true
		if damaged:
			victims += 1
			if tick < enemy.wet_until:
				hits.hit(enemy, rules.electric_bonus, &"ARC")
				enemy.wet_until = -1
				enemy.dry_until = tick + rules.dry_ticks
	if crossed:
		meter.note(&"CROSS")
	if victims >= 3:
		meter.note(&"NET")
		cue.emit(&"net", hero.global_position)
	_heal += mini(rules.snap_heal_limit, rules.snap_heal * victims)

func _cleanup() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if enemy.hp == 0:
			enemies.remove_at(i)
			if arena and not enemy.boss:
				operation.director.paths.forget(enemy.id)
				enemy.queue_free()
	for i in range(ampoules.size() - 1, -1, -1):
		var item := ampoules[i]
		if tick >= item.expires:
			ampoules.remove_at(i)
		elif hero.camera.global_position.distance_to(item.point) <= rules.ampoule_range and query.clear(hero.camera.global_position, item.point):
			suit.ampoule()
			cue.emit(&"supply", item.point)
			ampoules.remove_at(i)

func _move(cmd: CommandFrame, dt: float) -> PlayerMotor.Motion:
	if room:
		_spawn_runner()
		if runner and not cleared:
			runner.decide(tick, hero, query)
	else:
		operation.plan(cmd)
	var motion := hero.step(cmd, dt)
	for enemy in enemies:
		enemy.step(tick, dt, hero, motion)
		if stage == "L04B" and enemy.kind == Runner.Kind.ROLLER and enemy.is_on_wall():
			operation.support_impact(enemy)
	if room:
		room.update_position(hero)
	if hero.global_position.y < -6.0:
		_lost_footing()
	if motion.dashed:
		cue.emit(&"dash", motion.start)
	if motion.jumped:
		cue.emit(&"jump", motion.start)
	if motion.landed:
		cue.emit(&"slam" if motion.slammed else &"land", motion.finish)
	if motion.dash_finished:
		field.add(motion.line_a, motion.line_b, tick)
	return motion

func step(cmd: CommandFrame, dt: float) -> void:
	if cmd.tick != tick or finished or suit.hp == 0:
		return
	held_restart = held_restart + 1 if cmd.down(&"restart") else 0
	if held_restart >= rules.restart_hold:
		restart_requested.emit()
		return
	_incoming = 0
	_terrain = 0
	_heal = 0
	# 1–3. Immutable command, clocks, enemy intent, one physical move.
	hits.begin(tick)
	field.expire(tick)
	suit.expire(tick)
	if not (arena and arena.trial):
		meter.advance(not enemies.is_empty(), hero.grounded)
	var motion := _move(cmd, dt)
	# 4–5. The new cable and the palm participate in this tick. New shots do not.
	palm.begin(cmd)
	_aim()
	var plan := weapon.prepare(cmd, hero, tools.discs, tools.recallable > 0)
	if room and not receiver.opened and room.project(tick, shots, rules):
		cue.emit(&"project", room.projector.global_position)
	var impacts := shots.advance(tick, dt, hero.camera.global_position, -hero.camera.global_basis.z, target)
	for impact in impacts:
		_impact(impact)
	tools.advance(tick, dt, target)
	_glove()
	for enemy in enemies:
		_contact(enemy, motion)
	if _deflect_reward:
		meter.note(&"PARRY")
		hero.reward_parry(tick)
		_heal += rules.parry_heal
		_deflect_reward = false
	# 6. F can return the very last catch of the tick. A new mark belongs to the next snap.
	_snap(cmd)
	tools.fire(plan)
	# 7–9. Health first. Recovery never revives. Only a survivor can advance the mission.
	if _incoming > 0 and tick >= hero.protected_until:
		suit.damage(roundi(_incoming * rules.received), tick)
	if _terrain > 0 and suit.damage(roundi(_terrain * rules.received), tick, false, true) > 0:
		cause = _terrain_kind
		if stage == "L06C":
			meter.special = false
	hits.resolve(not hero.grounded)
	suit.restore(_heal)
	_cleanup()
	if suit.hp <= 0:
		defeated.emit()
	elif room:
		_update_mission(cmd, motion)
	else:
		operation.update(cmd)
	cross_visible = field.intersection().is_finite()
	var mark := weapon.beacon(tick)
	beacon_visible = mark.is_finite() and query.clear(hero.camera.global_position, mark)
	tick += 1
	updated.emit()
