class_name Helm
extends RefCounted
## Floating projection is kept separate from the aim camera. The machined
## carriers and their screens are actual geometry on its near side.
const F := preload("res://actors/player/view/forge.gd")
const GLASS := preload("res://ui/helm_glass.gdshader")
const MONITOR := preload("res://ui/helm_screen.gd")
const DEPTH := 0.059
var mounts: Array[Node3D] = []
var panels: Array[HelmScreen] = []
var game: GameSession
var _aspect := Vector2.ZERO
var _angle := 0.0
var _scale := 0
var _lean := Vector2.ZERO

func build(session: GameSession) -> void:
	game = session
	for side: int in [-1, 1]:
		var mount := Node3D.new()
		mount.name = "Vitals" if side < 0 else "Armament"
		game.hero.camera.add_child(mount)
		mounts.append(mount)
		F.attach(mount, "ScopeL" if side < 0 else "ScopeR", _housing.bind(side))
		var framebuffer := SubViewport.new()
		framebuffer.name = "Phosphor"
		framebuffer.size = Vector2i(552, 168)
		framebuffer.disable_3d = true
		framebuffer.gui_disable_input = true
		framebuffer.render_target_update_mode = SubViewport.UPDATE_ONCE
		mount.add_child(framebuffer)
		var display := MONITOR.new()
		display.game = game
		display.health = side == -1
		framebuffer.add_child(display)
		display.size = framebuffer.size
		panels.append(display)
		var face := MeshInstance3D.new()
		var glass := QuadMesh.new()
		glass.size = Vector2(0.552, 0.168)
		var mat := ShaderMaterial.new()
		mat.shader = GLASS
		mat.set_shader_parameter("phosphor", framebuffer.get_texture())
		glass.material = mat
		face.mesh = glass
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.position.z = 0.001
		mount.add_child(face)

func _housing(b: F, side: int) -> void:
	b.block(Vector3(0, 0, -0.038), Vector3(0.654, 0.225, 0.053), F.DARK, 0.022)
	b.block(Vector3(0, 0, -0.011), Vector3(0.601, 0.196, 0.018), F.STEEL, 0.007, F.METAL)
	b.block(Vector3(0, 0, -0.005), Vector3(0.58, 0.191, 0.009), F.SHADOW, 0.004, F.GRIP)
	for h: int in [-1, 1]:
		b.block(Vector3(0, 0.094 * h, 0.004), Vector3(0.576, 0.01, 0.012), F.DARK, 0.003)
		b.block(Vector3(0, 0.088 * h, 0.005), Vector3(0.548, 0.002, 0.003), F.COPPER, 0, F.BRASS)
		b.block(Vector3(h * 0.298, 0, -0.003), Vector3(0.031, 0.186, 0.02), F.ARMORED, 0.006)
		for q: int in [-1, 1]:
			b.bolt(Vector3(h * 0.298, q * 0.066, 0.008), Vector3.BACK, 0.009)
	b.block(Vector3(side * 0.386, 0, -0.029), Vector3(0.159, 0.127, 0.036), F.SHADOW, 0.008, F.GRIP)
	for i in range(4):
		b.block(Vector3(side * (0.33 + i * 0.02), 0, 0.002), Vector3(0.012, 0.119, 0.021), F.ARMORED, 0.005, F.METAL)
	for i in range(3):
		b.block(Vector3(-side * 0.3, 0.019 * (i - 1), 0.008), Vector3(0.014, 0.006, 0.003),
				F.CYAN if side < 0 else F.AMBER, 0, F.LIT)

func sync(options: GameOptions) -> void:
	var camera := game.hero.camera
	var dims := camera.get_viewport().get_visible_rect().size
	if dims.x < 1 or dims.y < 1:
		return
	var changed: bool = dims != _aspect or _angle != camera.fov or _scale != options.values.UI_SCALE
	_angle = camera.fov
	_aspect = dims
	_scale = options.values.UI_SCALE
	var mpp := 2.0 * DEPTH * tan(deg_to_rad(_angle * 0.5)) / dims.y
	var width := minf(246 * _scale / 100.0, dims.x * 0.315)
	var pixel := width / 0.654
	var lateral := game.hero.velocity.dot(game.hero.yaw.global_basis.x)
	var desired := Vector2(clampf(-lateral * 0.28, -7, 7), clampf(-game.hero.velocity.y * 0.24, -5, 5))
	_lean = _lean.lerp(desired if options.values.SWAY else Vector2.ZERO, 0.17)
	for i in range(2):
		var side := -1 if i == 0 else 1
		var panel := mounts[i]
		var centre := Vector2(side * (dims.x * 0.5 - width * 0.5 - 23.0), -dims.y * 0.5 + pixel * 0.115 + 19)
		centre += _lean
		panel.position = Vector3(centre.x * mpp, centre.y * mpp, -DEPTH)
		panel.scale = Vector3.ONE * (pixel * mpp)
		panel.rotation = Vector3(-0.056, -side * 0.125, side * 0.037)
		if changed:
			panel.reset_physics_interpolation()
		panels[i].update_reading()
