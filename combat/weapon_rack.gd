class_name WeaponRack
extends RefCounted
## Immutable aim per shot. The two clocks for each tool survive swapping.

signal fired(point: Vector3, normal: Vector3)
signal marked(point: Vector3)
signal switched(number: int)

const SLOTS := [&"slot_1", &"slot_2", &"slot_3", &"slot_4", &"slot_5", &"slot_6"]
var rules: Ruleset
var query: QueryWorld
var slot := 0
var available: Array[int] = []
var equipped: bool:
	get: return slot != 0
var ready_at: int:
	get: return _primary[slot]
var alt_ready_at: int:
	get: return _secondary[slot]
var locked_until := 0
var mark_until := -1
var _mark_point := Vector3.INF
var _mark_target: Node3D
var _primary := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
var _secondary := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
var _period: PackedInt32Array
var _alt_period: PackedInt32Array

func _init(config: Ruleset, space: QueryWorld) -> void:
	rules = config
	query = space
	_period = PackedInt32Array([0, rules.rivet_interval, rules.bellows_interval, rules.lancet_interval,
		rules.brine_interval, rules.choir_interval, rules.breaker_interval])
	_alt_period = PackedInt32Array([0, rules.mark_interval, rules.bellows_alt_interval,
		rules.lancet_alt_interval, rules.brine_alt_interval, rules.choir_alt_interval, rules.breaker_alt_interval])

func grant(tick: int, number := 1) -> bool:
	if number < 1 or number > SLOTS.size() or number in available:
		return false
	available.append(number)
	available.sort()
	equip(number, tick)
	return true

func equip(number: int, tick: int) -> bool:
	if number == slot or number not in available:
		return false
	slot = number
	locked_until = maxi(locked_until, tick + rules.swap_ticks)
	switched.emit(slot)
	return true

func select(cmd: CommandFrame) -> void:
	if not equipped:
		return
	for number in available:
		if cmd.tapped(SLOTS[number - 1]):
			equip(number, cmd.tick)
			return
	var delta := int(cmd.tapped(&"next")) - int(cmd.tapped(&"previous"))
	if delta != 0:
		var next := posmod(available.find(slot) + delta, available.size())
		equip(available[next], cmd.tick)

func progress(tick: int, alt := false) -> float:
	if not equipped:
		return 0
	var cooldown: int = (alt_ready_at if alt else ready_at) - tick
	var period: int = _alt_period[slot] if alt else _period[slot]
	return 1.0 - clampf(float(cooldown) / period, 0.0, 1.0)

func beacon(tick: int) -> Vector3:
	if tick >= mark_until or not is_instance_valid(_mark_target) or not _mark_target.is_inside_tree():
		return Vector3.INF
	if (_mark_target is Area3D and _mark_target.collision_layer == 0
			and not _mark_target.is_visible_in_tree()):
		return Vector3.INF
	return _mark_target.to_global(_mark_point)

func clear_mark() -> void:
	_mark_target = null
	_mark_point = Vector3.INF
	mark_until = -1

func _range(alt: bool) -> float:
	match slot:
		1: return rules.mark_range if alt else rules.reach
		2: return rules.shove_distance if alt else rules.pellet_range
		3: return rules.spear_range
		4: return rules.arc_range if alt else rules.reach
		5: return rules.resonator_range if alt else rules.wave_range
		_: return rules.reach

func prepare(cmd: CommandFrame, player: PlayerMotor, discs := 0, can_recall := false) -> Dictionary:
	select(cmd)
	if not equipped or cmd.tick < locked_until:
		return {}
	var alt := cmd.tapped(&"alt_fire")
	if alt and cmd.tick < alt_ready_at:
		return {}
	if not alt and (not cmd.down(&"fire") or cmd.tick < ready_at):
		return {}
	if slot == 6 and ((alt and not can_recall) or (not alt and discs >= rules.disc_limit)):
		return {}
	var aim := query.aim(player.camera, _range(alt))
	var hand := player.hand.global_position
	var origin := player.camera.global_position
	var wall := query.ray(origin, hand, Layers.WORLD)
	if wall.is_empty():
		wall = query.ray(hand, aim.position, Layers.WORLD)
	if not wall.is_empty():
		aim = wall
	if alt and slot in [1, 5]:
		if not aim.collider or aim.collider.collision_layer & (Layers.MECHANISM | Layers.USE):
			return {}
		if slot == 5 and not aim.collider.collision_layer & Layers.WORLD:
			return {}
	aim["slot"] = slot
	aim["alt"] = alt
	aim["tick"] = cmd.tick
	aim["start"] = origin
	aim["hand"] = hand
	aim["forward"] = -player.camera.global_basis.z
	return aim

func commit(plan: Dictionary) -> int:
	if plan.is_empty() or plan.get("spent", false) or plan.slot != slot or plan.tick < locked_until:
		return 0
	plan["spent"] = true
	var tick: int = plan.tick
	locked_until = tick + rules.fire_lock
	if plan.alt:
		_secondary[slot] = tick + _alt_period[slot]
		if slot == 1:
			mark_until = tick + rules.mark_life
			_mark_target = plan.collider
			_mark_point = _mark_target.to_local(plan.position + plan.normal * 0.03)
			marked.emit(plan.position)
			return 0
	else:
		_primary[slot] = tick + _period[slot]
	fired.emit(plan.position, plan.normal)
	return rules.rivet_damage if slot == 1 else 0
