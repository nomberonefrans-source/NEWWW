class_name Lens
extends ColorRect
## One post pass in both renderers. The simulation publishes state at 60 Hz.
## The sole clock here advances only when the game advances.
const FILTER := preload("res://levels/finish/lens.gdshader")
const MAP := preload("res://levels/finish/patina.png")
var finish := ShaderMaterial.new()
var lights: Array[Node] = []
var env: Environment
var session: GameSession
var options: GameOptions
var _engine := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	finish.shader = FILTER
	finish.set_shader_parameter("flecks", MAP)
	material = finish
	_engine = RenderingServer.get_current_rendering_method()

func attach(game: GameSession, prefs: GameOptions) -> void:
	session = game
	options = prefs
	var world: WorldEnvironment = session.level.find_children("*", "WorldEnvironment", true, false)[0]
	world.environment = world.environment.duplicate()
	env = world.environment
	lights = session.level.find_children("*", "DirectionalLight3D", true, false)
	var open := session.arena and session.arena.free_mode
	finish.set_shader_parameter("sunlit", float(open))
	env.ambient_light_energy = 0.38 if open else 0.33
	env.ambient_light_color = Color("97bfe0") if open else Color("8aa8c2")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.1
	env.tonemap_exposure = 1.14
	env.fog_density = 0.011 if open else 0.012
	env.fog_light_energy = 0.32
	env.fog_light_color = Color("d06940") if open else Color("436375")
	match session.stage.left(3):
		"L04":
			env.ambient_light_color = Color("dfbda6")
			env.fog_light_color = Color("ca8744")
		"L05":
			env.ambient_light_color = Color("a4cba5")
			env.fog_light_color = Color("548c77")
			env.fog_density = 0.018
		"L06", "R2":
			env.ambient_light_color = Color("abd3dd")
			env.fog_light_color = Color("47949f")
		"L07":
			env.ambient_light_color = Color("d5adae")
			env.fog_light_color = Color("8d4932")
		"L08":
			env.ambient_light_color = Color("8fb5ce")
			env.fog_light_color = Color("3f7d83")
		"L09":
			env.ambient_light_color = Color("a2b0e1")
			env.fog_light_color = Color("283873")
	env.fog_sun_scatter = 0.045
	env.glow_bloom = 0.026
	env.glow_strength = 0.88
	env.glow_hdr_threshold = 1.06
	env.glow_intensity = 0.61
	configure()

func configure() -> void:
	var high: bool = options.values.POST
	var advanced := high and _engine == "forward_plus" and DisplayServer.get_name() != "headless"
	finish.set_shader_parameter("strength", 1.0 if high else 0.0)
	finish.set_shader_parameter("grain", 0.52 if options.values.GRAIN else 0.0)
	finish.set_shader_parameter("split", 0.52 if options.values.SWAY else 0.0)
	env.glow_enabled = high
	if _engine == "forward_plus":
		env.ssao_enabled = advanced
		env.ssao_radius = 1.17
		env.ssao_intensity = 2.4
		env.ssao_power = 1.42
		env.ssao_detail = 0.75
		env.ssao_light_affect = 0.54
		env.ssr_enabled = advanced and options.values.REFLECT
		env.ssr_max_steps = 28
		env.ssr_depth_tolerance = 0.25
	for lamp: DirectionalLight3D in lights:
		lamp.shadow_enabled = options.values.SHADOWS
		lamp.shadow_opacity = 0.84
		lamp.directional_shadow_max_distance = 53.0
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		lamp.directional_shadow_blend_splits = true
		lamp.shadow_bias = 0.04
		lamp.shadow_normal_bias = 0.9

func sync(guide: LessonGuide) -> void:
	var then := clampf((guide.flash_until - session.tick) / 16.0, 0.0, 1.0)
	var surge := float(session.hero.dash_left) / session.rules.dash_ticks
	finish.set_shader_parameter("clock", float(session.tick % 3600) / 60.0)
	finish.set_shader_parameter("rush", sqrt(surge) if options.values.SWAY else 0.0)
	finish.set_shader_parameter("injury", then if options.values.FLASH else 0.0)
