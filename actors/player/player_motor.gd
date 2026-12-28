class_name PlayerMotor
extends CharacterBody3D

class Motion:
	var start: Vector3
	var finish: Vector3
	var dash_finished := false
	var line_a: Vector3
	var line_b: Vector3
	var slammed := false
	var landed := false
	var jumped := false
	var dashed := false

@onready var hull: CollisionShape3D = $Hull
@onready var yaw: Node3D = $Yaw
@onready var pitch: Node3D = $Yaw/Pitch
@onready var camera: Camera3D = $Yaw/Pitch/Camera
@onready var hand: Marker3D = $Yaw/Pitch/Camera/Hand

var rules: Ruleset
var hook: Grapple
var conveyor := Vector3.ZERO
var wind := Vector3.ZERO
var _external := Vector3.ZERO
var stock: int
var recharge_at := -1
var protected_until := -1
var dash_left := 0
var low := false
var grounded := false
var sliding := false
var slamming := false
var _dash_start: Vector3
var _dash_dir: Vector3
var _dash_velocity: Vector3
var _line_height: float
var _jump_until := -1
var _ledge_until := -1
var _wall_count := 0
var _wall_normal := Vector3.ZERO
var _slide_until := -1
var _upright := 0
var _rebound_until := -1

func setup(config: Ruleset) -> void:
	rules = config
	stock = rules.dash_stock
	_upright = rules.stand_ticks
	floor_max_angle = deg_to_rad(rules.max_slope)
	hull.shape.radius = rules.radius
	_apply_profile(false)
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(rules.horizontal_fov * 0.5)) * 9.0 / 16.0))

func _free_at(feet: Vector3, height: float, mask: int) -> bool:
	# Leave a tiny skin at the feet so a supporting floor is not an overlap.
	var probe := CapsuleShape3D.new()
	probe.radius = rules.radius - 0.002
	probe.height = height - 0.004
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * height * 0.5)
	query.collision_mask = mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func warp(feet: Vector3) -> bool:
	if not _free_at(feet, rules.height, Layers.HERO_MOVE):
		return false
	global_position = feet
	_external = Vector3.ZERO
	conveyor = Vector3.ZERO
	velocity = Vector3.ZERO
	dash_left = 0
	sliding = false
	slamming = false
	_upright = rules.stand_ticks
	_jump_until = -1
	_ledge_until = -1
	_rebound_until = -1
	_wall_count = 0
	_wall_normal = Vector3.ZERO
	collision_mask = Layers.HERO_MOVE
	_apply_profile(false)
	grounded = test_move(global_transform, Vector3.DOWN * 0.02)
	reset_physics_interpolation()
	return true

func _apply_profile(short: bool) -> void:
	low = short
	hull.shape.height = rules.slide_height if low else rules.height
	hull.position.y = hull.shape.height * 0.5
	yaw.position.y = rules.slide_eye if low else rules.eye

func set_profile(short: bool) -> bool:
	if low == short:
		return true
	if not short and not _free_at(global_position, rules.height, Layers.HERO_MOVE):
		return false
	_apply_profile(short)
	return true

func recharge(tick: int) -> void:
	while recharge_at >= 0 and tick >= recharge_at:
		stock += 1
		recharge_at = recharge_at + rules.dash_recharge if stock < rules.dash_stock else -1

func reward_parry(tick: int) -> void:
	if recharge_at >= 0:
		recharge_at = maxi(tick, recharge_at - rules.parry_recharge)
		recharge(tick)

func begin_dash(direction: Vector3, tick: int) -> bool:
	if dash_left > 0 or stock == 0:
		return false
	_dash_start = global_position
	_dash_dir = direction.normalized() if direction.length_squared() > 0.0 else -yaw.global_basis.z
	_dash_velocity = velocity
	_line_height = rules.low_line_height if low else rules.line_height
	dash_left = rules.dash_ticks
	protected_until = tick + rules.dash_shield
	stock -= 1
	if recharge_at < 0:
		recharge_at = tick + rules.dash_recharge
	sliding = false
	slamming = false
	collision_mask = Layers.WORLD
	return true

func _end_dash(motion: Motion, blocked: bool) -> void:
	# The end can be inside a machine even though the dash itself ignores machines.
	var last := global_position
	var step_count := ceili(last.distance_to(_dash_start) / 0.04)
	for index in range(step_count + 1):
		var sample := last.lerp(_dash_start, float(index) / maxi(1, step_count))
		if _free_at(sample, hull.shape.height, Layers.MACHINE):
			global_position = sample
			break
	dash_left = 0
	collision_mask = Layers.HERO_MOVE
	velocity = _dash_dir * maxf(rules.exit_speed, _dash_velocity.dot(_dash_dir))
	if blocked:
		velocity = Vector3.ZERO
	velocity.y = _dash_velocity.y
	grounded = test_move(global_transform, Vector3.DOWN * 0.025)
	motion.dash_finished = true
	motion.line_a = _dash_start + Vector3.UP * _line_height
	motion.line_b = global_position + Vector3.UP * _line_height

func _probe_wall(wish: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var forward := wish.normalized() if not wish.is_zero_approx() else -yaw.global_basis.z
	for i in range(8):
		var direction := forward.rotated(Vector3.UP, i * PI / 4.0)
		for height in [0.7, 1.3]:
			var a := global_position + Vector3.UP * float(height)
			var b := a + direction * (rules.radius + rules.wall_probe)
			var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, Layers.WORLD))
			if wall.is_empty():
				continue
			var normal: Vector3 = wall.normal
			if absf(normal.y) < 0.15 and normal.dot(_wall_normal) <= rules.wall_alignment:
				return normal.slide(Vector3.UP).normalized()
	return Vector3.ZERO

func _try_jump(tick: int, wish: Vector3) -> bool:
	if tick >= _jump_until or slamming:
		return false
	if grounded or tick < _ledge_until:
		if not set_profile(false):
			return false
		velocity.y = rules.rebound_speed if tick < _rebound_until else rules.jump_speed
		_rebound_until = -1
	elif _wall_count < rules.wall_limit:
		var normal := _probe_wall(wish)
		if normal.is_zero_approx():
			return false
		_wall_count += 1
		_wall_normal = normal
		velocity = normal * rules.wall_speed + Vector3.UP * rules.wall_jump_speed
	else:
		return false
	sliding = false
	grounded = false
	_jump_until = -1
	_ledge_until = -1
	return true

func _can_slam() -> bool:
	var origin := global_position
	var target := origin + Vector3.DOWN * rules.slam_clearance
	var ray := PhysicsRayQueryParameters3D.create(origin, target, Layers.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func impulse(change: Vector3) -> void:
	_external += change

func _walk(cmd: CommandFrame, wish: Vector3, dt: float, motion: Motion) -> void:
	var tick := cmd.tick
	var lateral := velocity.slide(Vector3.UP)
	if grounded:
		_wall_count = 0
		_wall_normal = Vector3.ZERO
		_ledge_until = tick + rules.coyote_ticks + 1
	if cmd.tapped(&"slide"):
		if grounded and _upright >= rules.stand_ticks:
			var course := lateral.normalized()
			if lateral.is_zero_approx():
				course = wish.normalized() if not wish.is_zero_approx() else -yaw.global_basis.z
			lateral = course * maxf(rules.slide_speed, lateral.length())
			sliding = true
			_slide_until = tick + rules.slide_ticks
			_upright = 0
			set_profile(true)
		elif not grounded and not slamming and _can_slam():
			slamming = true
	if sliding and (not cmd.down(&"slide") or tick >= _slide_until or not grounded):
		sliding = false
	if not sliding:
		set_profile(false)
	_upright = mini(rules.stand_ticks, _upright + 1) if grounded and not low else 0
	if sliding:
		if tick > _slide_until - rules.slide_ticks:
			lateral = lateral.move_toward(Vector3.ZERO, rules.slide_loss * dt)
	else:
		var rate := rules.air_control
		if grounded:
			rate = rules.braking if wish.is_zero_approx() else rules.acceleration
		# Let a well-timed jump carry a slide or blast past normal run speed.
		var speed := rules.top_speed
		if not grounded and not wish.is_zero_approx():
			speed = maxf(speed, lateral.dot(wish.normalized()))
		lateral = lateral.move_toward(wish * speed, rate * dt)
	lateral = lateral.limit_length(rules.speed_limit)
	velocity.x = lateral.x
	velocity.z = lateral.z
	var was_grounded := grounded
	motion.jumped = motion.jumped or _try_jump(tick, wish)
	if not _external.is_zero_approx():
		velocity += _external
		var capped := velocity.slide(Vector3.UP).limit_length(rules.speed_limit)
		velocity.x = capped.x
		velocity.z = capped.z
		if _external.y > 0:
			slamming = false
			_ledge_until = -1
		_external = Vector3.ZERO
	if slamming:
		velocity.y = -rules.slam_speed
	else:
		# Integrate gravity in two half-steps. move_and_slide uses the midpoint
		# velocity, preserving the specified launch speed and ballistic apex.
		velocity.y -= rules.gravity * dt * 0.5
	var drift := (conveyor if was_grounded else Vector3.ZERO) + wind
	velocity += drift
	move_and_slide()
	velocity -= drift
	grounded = is_on_floor()
	if not grounded and not slamming and not is_on_ceiling():
		velocity.y -= rules.gravity * dt * 0.5
	motion.landed = grounded and not was_grounded
	if grounded and slamming:
		slamming = false
		motion.slammed = true
		_rebound_until = tick + rules.rebound_ticks + 1

func step(cmd: CommandFrame, dt: float) -> Motion:
	var motion := Motion.new()
	motion.start = global_position
	recharge(cmd.tick)
	yaw.rotation.y = wrapf(yaw.rotation.y - cmd.look.x, -PI, PI)
	var limit := deg_to_rad(rules.pitch_limit)
	pitch.rotation.x = clampf(pitch.rotation.x - cmd.look.y, -limit, limit)
	var wish := yaw.global_basis * Vector3(cmd.move.x, 0, cmd.move.y).limit_length(1.0)
	if cmd.tapped(&"jump"):
		_jump_until = cmd.tick + rules.jump_buffer
	if cmd.tapped(&"dash"):
		motion.dashed = begin_dash(wish, cmd.tick)
	if hook and hook.step(cmd, self, dt, cmd.tick < _jump_until):
		motion.jumped = true
		grounded = false
		slamming = false
		_ledge_until = -1
		_jump_until = -1
	if dash_left > 0:
		var collision := move_and_collide(_dash_dir * rules.dash_step)
		dash_left -= 1
		if collision or dash_left == 0:
			_end_dash(motion, collision != null)
	elif hook and hook.moving:
		sliding = false
		slamming = false
		_ledge_until = -1
		set_profile(false)
		move_and_slide()
		grounded = is_on_floor()
	else:
		_walk(cmd, wish, dt, motion)
	motion.finish = global_position
	return motion
