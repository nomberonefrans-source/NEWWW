class_name Instruments
extends RefCounted
## Camera-space equipment is a visual child of the camera. Aim, traces and
## tether sweeps always read the motor's unanimated hand and reel sockets.
const A := preload("res://levels/assembly.gd")
const F := preload("res://actors/player/view/forge.gd")
const G := preload("res://actors/player/view/gauntlets.gd")
const LOCATIONS := [
	Vector3.ZERO, Vector3(0.302, -0.241, -0.61), Vector3(0.37, -0.29, -0.674),
	Vector3(0.338, -0.284, -0.639), Vector3(0.354, -0.298, -0.657),
	Vector3(0.392, -0.315, -0.691), Vector3(0.361, -0.319, -0.683)
]
const KICK := [0.0, 0.097, 0.172, 0.14, 0.094, 0.147, 0.108]

var rig: Node3D
var cradle: Node3D
var reel: Node3D
var spool: Node3D
var lamps: Array[MeshInstance3D] = []
var burst: MeshInstance3D
var light: OmniLight3D
var models := {}
var previous := 0
var _switched := -100
var _fired := -100
var _dashed := -100
var _phase := 0.0
var _spring := Vector2.ZERO

func build(hero: PlayerMotor) -> void:
	rig = A.pivot(hero.camera, "Equipment")
	cradle = A.pivot(rig, "Grip")
	F.attach(cradle, "GloveR", G.trigger_hand)
	reel = A.pivot(rig, "Winch")
	F.attach(reel, "GloveL", G.tether_hand)
	spool = F.attach(reel, "Ratchet", G.ratchet, G.AXLE)
	for i in range(hero.rules.dash_stock):
		lamps.append(F.attach(reel, "SpoolLamp", G.charge, Vector3(-0.03 + 0.046 * i, 0.074, 0.095)))
	burst = F.attach(cradle, "Burst", _flash)
	light = OmniLight3D.new()
	light.name = "Ignition"
	light.light_color = Color("ff8832")
	light.light_energy = 2.6
	light.omni_range = 2.4
	light.shadow_enabled = false
	cradle.add_child(light)

static func build_punch(parent: Node3D) -> void:
	Implements.new().build(parent, 1)

func _flash(b: F) -> void:
	b.taper(Vector3(0, 0, -0.053), 0.073, 0.024, 0.106, F.WHITE, F.LIT)
	b.taper(Vector3(0, 0, -0.155), 0.002, 0.073, 0.098, F.AMBER, F.LIT)
	for i in range(7):
		var ray := Vector3.UP.rotated(Vector3.BACK, TAU * i / 7.0)
		var tip := ray * (0.119 + 0.054 * (i % 3)) + Vector3.FORWARD * 0.112
		b.taper(tip * 0.5, 0.019, 0.001, tip.length(), F.HOT if i % 2 else F.AMBER, F.LIT, tip.normalized(), 5)

func kick(tick: int) -> void:
	_fired = tick

func dash(tick: int) -> void:
	_dashed = tick

func _switch(slot: int, tick: int) -> void:
	if previous:
		var old: Implements = models[previous]
		old.root.visible = false
	_switched = tick
	previous = slot
	_fired = -100
	if slot:
		if not models.has(slot):
			var model := Implements.new()
			model.build(cradle, slot)
			models[slot] = model
		models[slot].root.visible = true

func sync(game: GameSession, sway := true, flash := true) -> void:
	var hero := game.hero
	var t := game.tick
	var slot := game.weapon.slot
	if previous != slot:
		_switch(slot, t)
	# Draw all six tools at the same angular size at every world FOV.
	# Keep the nearest lens at 0.059 m and the longest muzzle inside the wall radius.
	var factor := tan(deg_to_rad(hero.camera.fov * 0.5)) / (tan(deg_to_rad(52.0)) * 9.0 / 16.0)
	rig.scale = Vector3(factor, factor, 1.0) * 0.209
	var age := t - _fired
	var impulse := clampf(1.0 - float(age) / 14.0, 0, 1)
	var recoil := impulse * impulse if sway else 0.0
	var boost := clampf(1 - float(t - _dashed) / 16, 0, 1)
	var parry := clampf(1 - float(t - game.palm.started) / 16, 0, 1)
	var line := 1.0 if hero.hook and hero.hook.anchor.is_finite() else 0.0
	var draw := clampf(1.0 - float(t - _switched) / game.rules.swap_ticks, 0.0, 1.0)
	var speed := hero.velocity.slide(Vector3.UP).length()
	var stride := minf(speed / game.rules.top_speed, 1.0) if hero.grounded and sway else 0.0
	_phase = fmod(_phase + stride * 0.158, TAU)
	var desired := Vector2(clampf(hero.velocity.dot(hero.yaw.global_basis.x) * 0.002, -0.04, 0.04),
			clampf(hero.velocity.y * 0.002, -0.025, 0.032))
	_spring = _spring.lerp(desired, 0.23) if sway else Vector2.ZERO
	var bob := Vector3(0.012 * sin(_phase), 0.007 * cos(_phase * 2), 0) * stride
	var shift := Vector3(-_spring.x, -_spring.y - 0.058 * boost * float(sway), 0)
	var lower := draw * draw
	cradle.visible = slot > 0
	if slot:
		var model: Implements = models[slot]
		var kickback: float = KICK[slot] * recoil
		cradle.position = LOCATIONS[slot] + bob + shift + Vector3(0, -0.337 * lower - 0.02 * parry, kickback * 0.54)
		cradle.rotation = Vector3(0.02 + kickback - 0.19 * lower, 0.243 + _spring.x,
				-0.054 - lower * 0.41 - kickback * 0.3 - _spring.x)
		model.sync(t, impulse, game.weapon.progress(t, true))
		burst.visible = flash and age < 3 and slot in [1, 2, 3]
		light.visible = burst.visible
		if burst.visible:
			burst.position = Implements.MUZZLES[slot]
			burst.rotation.z = _fired * 2.4
			burst.scale = Vector3.ONE * (1.0 - age * 0.3) * (1.2 if slot == 2 else 0.69)
			light.position = burst.position
			light.light_energy = 1.85 - age * 0.58
	var palm := maxf(parry, line * 0.78)
	reel.position = Vector3(-0.328 + 0.114 * palm, -0.335 + 0.111 * palm, -0.55 - 0.124 * palm) - bob * 0.65 + shift
	reel.rotation = Vector3(0.256 + 0.212 * palm, -0.34 + 0.07 * palm, -0.29 - 0.27 * palm)
	spool.rotation.y = t * 0.009 + boost * TAU + parry * PI + (t * 0.1 if line else 0.0)
	for i in range(lamps.size()):
		lamps[i].visible = hero.stock > i
