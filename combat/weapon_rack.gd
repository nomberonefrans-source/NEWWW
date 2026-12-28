class_name WeaponRack
extends RefCounted
## L01 only grants W1. Its beacon survives switching and is consumed once per snap.

signal fired(point: Vector3, normal: Vector3)
signal marked(point: Vector3)
var equipped := false
var rules: Ruleset
var query: QueryWorld
var ready_at := 0
var alt_ready_at := 0
var locked_until := 0
var mark_until := -1
var _mark_point := Vector3.INF
var _mark_target: Node3D

func _init(config: Ruleset, space: QueryWorld) -> void:
	rules = config
	query = space

func grant(tick: int) -> bool:
	if equipped:
		return false
	equipped = true
	locked_until = tick + rules.swap_ticks
	return true

func beacon(tick: int) -> Vector3:
	if tick >= mark_until:
		return Vector3.INF
	if is_instance_valid(_mark_target):
		return _mark_target.to_global(_mark_point)
	return _mark_point

func clear_mark() -> void:
	_mark_target = null
	_mark_point = Vector3.INF
	mark_until = -1

func prepare(cmd: CommandFrame, player: PlayerMotor) -> Dictionary:
	if not equipped or cmd.tick < locked_until:
		return {}
	var alt := cmd.tapped(&"alt_fire")
	if alt and cmd.tick < alt_ready_at:
		return {}
	if not alt and (not cmd.down(&"fire") or cmd.tick < ready_at):
		return {}
	var aim := query.aim(player.camera, rules.mark_range if alt else rules.reach)
	var wall := query.ray(player.hand.global_position, aim.position, Layers.WORLD)
	if not wall.is_empty():
		aim = wall
	if alt and (not aim.collider or aim.collider.collision_layer & (Layers.MECHANISM | Layers.USE)):
		return {}
	aim["alt"] = alt
	aim["tick"] = cmd.tick
	return aim

func commit(plan: Dictionary) -> int:
	if plan.is_empty() or plan.get("spent", false):
		return 0
	plan["spent"] = true
	var tick: int = plan.tick
	locked_until = tick + rules.fire_lock
	if plan.alt:
		alt_ready_at = tick + rules.mark_interval
		mark_until = tick + rules.mark_life
		_mark_target = plan.collider
		_mark_point = _mark_target.to_local(plan.position + plan.normal * 0.03)
		marked.emit(plan.position)
		return 0
	ready_at = tick + rules.rivet_interval
	fired.emit(plan.position, plan.normal)
	return rules.rivet_damage
