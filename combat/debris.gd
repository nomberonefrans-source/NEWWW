extends RefCounted
## Fixed size, short-lived effects. No RigidBody nodes, random gameplay calls
## or variable frame time. A downward cast at each burst supplies a bounce plane.
const A := preload("res://levels/assembly.gd")
const UP := Vector3.UP
const TICK := 1.0 / 60.0
const MAX_FRAGMENTS := 224
const MAX_TRAILS := 216

class Particle:
	var point: Vector3
	var velocity: Vector3
	var rotation: Basis
	var spin: Basis
	var size: Vector3
	var rgb: Color
	var floor_y: float
	var life: int
	var duration: int
	var bounces := 0
	var new_slot := true

class Cloud:
	var sparks: bool
	var batch: MultiMesh
	var parts: Array[Particle] = []
	var count: int
	var overwrite := 0

	func _init(parent: Node3D, hot: bool, amount: int) -> void:
		sparks = hot
		count = amount
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		if hot:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color = Color(2.97, 2.34, 2.02)
		else:
			material.metallic = 0.53
			material.roughness = 0.42
		var mesh := BoxMesh.new()
		mesh.material = material
		batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = count
		batch.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.name = "Filaments" if hot else "Clippings"
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

	func emit(p: Particle) -> void:
		if parts.size() < count:
			parts.append(p)
		else:
			parts[overwrite] = p
			overwrite = (overwrite + 1) % count

	func step() -> void:
		if parts.is_empty():
			return
		# Removing by swap keeps the instance order dense and prevents a long
		# interpolation smear when one expired fragment gives its slot to another.
		for i in range(parts.size() - 1, -1, -1):
			var p := parts[i]
			p.life -= 1
			if p.life <= 0:
				if i != parts.size() - 1:
					parts[i] = parts.back()
					parts[i].new_slot = true
				parts.pop_back()
				continue
			p.velocity.y -= 24.0 * TICK
			p.point += p.velocity * TICK
			if p.point.y < p.floor_y:
				p.point.y = p.floor_y
				p.velocity *= Vector3(0.71, -0.43, 0.71)
				p.bounces += 1
				if p.bounces > 2:
					p.velocity = Vector3.ZERO
					p.spin = Basis.IDENTITY
			if sparks:
				p.velocity *= 0.945
				if not p.velocity.is_zero_approx():
					p.rotation = Basis(Quaternion(UP, p.velocity.normalized()))
			else:
				p.rotation = p.spin * p.rotation
		batch.visible_instance_count = parts.size()
		for i in range(parts.size()):
			var p := parts[i]
			var trail := p.size
			var hue := p.rgb
			if sparks:
				var t := float(p.life) / p.duration
				trail.y *= (0.4 + 0.06 * p.velocity.length()) * t
				hue = p.rgb.darkened((1.0 - t) * 0.53)
			trail *= minf(1, p.life / 8.0)
			batch.set_instance_color(i, hue)
			batch.set_instance_transform(i, Transform3D(p.rotation * Basis.from_scale(trail), p.point))
			if p.new_slot:
				batch.reset_instance_physics_interpolation(i)
				p.new_slot = false

var scraps: Cloud
var embers: Cloud
var source: QueryWorld
var camera: Camera3D
var lamp: OmniLight3D
var _rng := RandomNumberGenerator.new()
var _life := 0
var _last := -1

func build(session: GameSession) -> void:
	_rng.seed = 4117
	source = session.query
	camera = session.hero.camera
	scraps = Cloud.new(session.fx, false, MAX_FRAGMENTS)
	embers = Cloud.new(session.fx, true, MAX_TRAILS)
	lamp = OmniLight3D.new()
	lamp.name = "Induction"
	lamp.shadow_enabled = false
	lamp.omni_range = 4.7
	lamp.omni_attenuation = 1.76
	lamp.visible = false
	session.fx.add_child(lamp)

func _axis() -> Vector3:
	return Vector3.UP.rotated(Vector3.RIGHT, acos(_rng.randf_range(-1.0, 1.0))).rotated(UP, _rng.randf() * TAU)

func burst(at: Vector3, normal: Vector3, tint: Color, amount: int, broken := false) -> void:
	if not at.is_finite():
		return
	var point := at + normal * 0.076
	var ray := source.ray(point + UP * 0.021, point - UP * 18.0, Layers.WORLD)
	var bottom := point.y - 20.0 if ray.is_empty() else float(ray.position.y)
	var eye := camera.global_position
	if broken:
		lamp.position = point.move_toward(eye, 0.45)
		lamp.reset_physics_interpolation()
		lamp.light_color = tint
		_life = 8
	for i in range(amount):
		var spark := not broken or i % 5 < 3
		var p := Particle.new()
		var dir := _axis()
		if broken:
			dir.y = dir.y * 0.66 + 0.47
		else:
			dir += normal * 0.93 + UP * 0.33
		var radius := _rng.randf_range(0.05, 0.267) if broken else 0.031
		p.point = point + radius * dir
		p.velocity = dir * _rng.randf_range(4.9, 15.8 if spark else 9.8)
		p.floor_y = bottom + (0.017 if spark else 0.066)
		p.rotation = Basis(dir.normalized(), 0.56 * i)
		p.spin = Basis(_axis(), _rng.randf_range(-0.412, 0.412))
		if spark:
			var width := _rng.randf_range(0.011, 0.034)
			p.size = Vector3(width, _rng.randf_range(0.129, 0.47), width)
			p.rgb = tint.lerp(A.WARM, _rng.randf_range(0.039, 0.627))
			p.life = _rng.randi_range(13, 35 if broken else 21)
			embers.emit(p)
		else:
			p.size = Vector3(_rng.randf_range(0.071, 0.232), _rng.randf_range(0.03, 0.139),
					_rng.randf_range(0.171, 0.367))
			p.rgb = [A.COPPER, A.STEEL_2, A.BONE, A.STEEL, A.RED, A.EDGE][i % 6]
			p.life = _rng.randi_range(45, 87)
			scraps.emit(p)
		p.duration = p.life

func update(tick: int, flash: bool) -> void:
	if tick != _last:
		embers.step()
		scraps.step()
		_last = tick
		_life = maxi(0, _life - 1)
	lamp.visible = _life > 0 and flash
	if lamp.visible:
		lamp.light_energy = 5.24 * _life * _life / 64.0
