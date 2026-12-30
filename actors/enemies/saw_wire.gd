class_name SawWire
extends RefCounted
## A pair of destructible wall pins. The endpoints are fixed in world space
## while the carrier moves. All damage reads the exact span drawn by the rig.
var a := Vector3.ZERO
var b := Vector3.ZERO
var pins: Array[Area3D] = []
var hp: Array[int] = []
var expires := -1
var charged_at := -1
var next_hit := -1
var power: int
var rules: Ruleset

func _init(owner: Runner, damage: int) -> void:
	rules = owner.rules
	power = damage
	for i in range(2):
		var zone := Area3D.new()
		zone.collision_layer = 0
		zone.collision_mask = 0
		zone.monitoring = false
		zone.top_level = true
		var socket := SphereShape3D.new()
		socket.radius = rules.wire_socket
		var probe := CollisionShape3D.new()
		probe.shape = socket
		zone.add_child(probe)
		owner.add_child(zone)
		pins.append(zone)
	owner.died.connect(disarm)
	disarm()

func show_line(tick: int, windup: int, left: Vector3, right: Vector3, health: int) -> void:
	a = left
	b = right
	hp.assign([health, health])
	charged_at = tick + windup
	expires = charged_at + rules.wire_life
	next_hit = charged_at
	for i in range(2):
		pins[i].position = a if i == 0 else b
		pins[i].collision_layer = Layers.MECHANISM
		pins[i].visible = true
		pins[i].reset_physics_interpolation()

func disarm() -> void:
	expires = -1
	for pin in pins:
		pin.collision_layer = 0
		pin.visible = false

func strike(pin: Object, amount: int) -> bool:
	var i := pins.find(pin)
	if i < 0 or expires < 0:
		return false
	hp[i] = maxi(0, hp[i] - amount)
	if hp[i] == 0:
		disarm()
	return true

func cross(tick: int, motion: PlayerMotor.Motion, height: float) -> int:
	if expires < 0:
		return 0
	if tick >= expires:
		disarm()
		return 0
	if tick < next_hit:
		return 0
	var low := rules.radius
	var high := height - low
	var from := motion.start + Vector3.UP * clampf(a.y - motion.start.y, low, high)
	var to := motion.finish + Vector3.UP * clampf(a.y - motion.finish.y, low, high)
	if is_finite(QueryWorld.sweep_line(from, to, a, b, rules.radius + rules.wire_radius)):
		next_hit = tick + rules.wire_delay
		return power
	return 0
