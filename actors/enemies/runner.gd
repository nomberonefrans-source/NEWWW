class_name Runner
extends CharacterBody3D
## One E01 in room A. Walk the centre of the gate before curving toward the hero.

enum State { WAIT, APPROACH, WINDUP, LUNGE, SKID, STUN, DEAD }
signal announced
signal struck(amount: int)
signal died

const LIFE_ID := 1
@onready var facing: Node3D = $Facing
@onready var eye: Area3D = $Facing/Eye
@onready var body: Area3D = $BodyZone
var rules: Ruleset
var state := State.WAIT
var hp: int
var previous: Vector3
var until := 0
var ready_at := 0
var slow_until := 0
var course := Vector3.FORWARD
var remaining := 0.0
var attacking := false
var pending_hit := false
var lift := 0.0
var gate_z: float

func setup(config: Ruleset, tick: int, door_z: float) -> void:
	rules = config
	gate_z = door_z
	hp = rules.runner_hp
	until = tick + rules.wait_ticks
	previous = global_position
	for hull in [$Hull, $BodyZone/Hull]:
		hull.shape.height = rules.runner_height
		hull.shape.radius = rules.runner_radius
		hull.position.y = rules.runner_height * 0.5

func centre() -> Vector3:
	return global_position + Vector3.UP * rules.runner_height * 0.5

func owns(zone: Object) -> bool:
	return zone == eye or zone == body

func stun(tick: int) -> void:
	state = State.STUN
	until = tick + rules.stun_ticks
	attacking = false
	pending_hit = false
	eye.collision_layer = 0

func hurt(amount: int) -> void:
	if amount <= 0 or state == State.DEAD:
		return
	hp = maxi(0, hp - amount)
	struck.emit(amount)
	if hp == 0:
		state = State.DEAD
		collision_layer = 0
		collision_mask = 0
		eye.collision_layer = 0
		body.collision_layer = 0
		visible = false
		died.emit()

func _goal(target: Vector3) -> Vector3:
	var pos := global_position
	var side := signf(pos.z - gate_z)
	if (target.z - gate_z) * side < 0.0:
		if absf(pos.z - gate_z) > 1.1 and absf(pos.x) > 1.15:
			return Vector3(0, 0, gate_z + side * 1.05)
		return Vector3(0, 0, gate_z - side * 1.2)
	return target

func decide(tick: int, hero: PlayerMotor, query: QueryWorld) -> void:
	if state == State.DEAD:
		return
	if state in [State.WAIT, State.STUN] and tick >= until:
		state = State.APPROACH
	if state == State.WINDUP and tick >= until:
		state = State.LUNGE
		remaining = rules.runner_distance
		attacking = true
	if state != State.APPROACH:
		return
	var target := hero.global_position
	var offset := (_goal(target) - global_position).slide(Vector3.UP)
	course = offset.normalized()
	var distance := offset.length()
	if distance > 4.5 and absf(global_position.z - gate_z) > 2.0:
		course = course.rotated(Vector3.UP, 0.2)
	if centre().distance_to(target + Vector3.UP) <= rules.runner_trigger and tick >= ready_at:
		if query.clear(centre(), target + Vector3.UP):
			state = State.WINDUP
			course = (target - global_position).slide(Vector3.UP).normalized()
			until = tick + rules.runner_windup
			ready_at = tick + rules.runner_interval
			announced.emit()
	if not course.is_zero_approx():
		facing.look_at(facing.global_position + course)

func step(tick: int, dt: float, hero: PlayerMotor, motion: PlayerMotor.Motion) -> void:
	if state == State.DEAD:
		return
	previous = global_position
	collision_mask = Layers.WORLD | Layers.MACHINE
	if hero.dash_left == 0 and not motion.dash_finished:
		collision_mask |= Layers.HERO
	var speed := 0.0
	if state == State.APPROACH and centre().distance_to(hero.global_position + Vector3.UP) > 1.4:
		speed = rules.runner_speed
	elif state == State.LUNGE or state == State.SKID:
		speed = minf(remaining / dt, rules.runner_lunge_speed if state == State.LUNGE else rules.runner_speed)
	if tick < slow_until:
		speed *= rules.slow_factor
	lift -= rules.gravity * dt
	velocity = course * speed + Vector3.UP * lift
	move_and_slide()
	lift = velocity.y
	if state == State.LUNGE:
		var from := previous + Vector3.UP * rules.runner_height * 0.5 - motion.start
		var to := centre() - motion.finish
		var axis_a := Vector3.UP * rules.radius
		var axis_b: Vector3 = Vector3.UP * (hero.hull.shape.height - rules.radius)
		var reach := rules.radius + rules.runner_radius + 0.27
		pending_hit = is_finite(QueryWorld.sweep_line(from, to, axis_a, axis_b, reach))
	if state in [State.LUNGE, State.SKID]:
		remaining -= speed * dt
		if remaining <= 0.0001 or is_on_wall() or pending_hit:
			if state == State.LUNGE and not pending_hit:
				state = State.SKID
				remaining = rules.runner_skid
				eye.collision_layer = Layers.HURT
			else:
				state = State.APPROACH
				eye.collision_layer = 0
			attacking = false
