extends SceneTree
## Offline material authoring. No texture generation occurs during play.
## godot --headless --script tools/cast_steel.gd
const SIDE := 1024
var rng := RandomNumberGenerator.new()
var map := Image.create(SIDE, SIDE, false, Image.FORMAT_RGB8)

func _field(frequency: float, octaves: int, offset: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = 417 + offset
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.fractal_lacunarity = 2.15
	n.fractal_gain = 0.57
	n.frequency = frequency
	return n.get_seamless_image(SIDE, SIDE, false, false, 0.18)

func _scratch(at: Vector2, axis: Vector2, reach: int, thickness: float, value: float) -> void:
	var norm := axis.orthogonal()
	for i in range(reach):
		var amount := i / float(reach)
		var taper := pow(sin(PI * amount), 0.45)
		var p := at + axis * i + norm * (sin(i * 0.021) * 0.31 + rng.randf_range(-0.21, 0.21))
		if rng.randf() < 0.09:
			continue
		for k in range(-1, 2):
			var xy := p + norm * k
			var x := posmod(roundi(xy.x), SIDE)
			var y := posmod(roundi(xy.y), SIDE)
			var old := map.get_pixel(x, y)
			old.g = maxf(old.g, taper * value * clampf(thickness - absf(k), 0.0, 1.0))
			map.set_pixel(x, y, old)

func _initialize() -> void:
	rng.seed = 1935
	var scale := _field(0.008, 7, 16)
	var pitting := _field(0.19, 4, 33)
	var grit := _field(0.062, 5, 72)
	var drip := _field(0.018, 4, 48)
	for y in range(SIDE):
		for x in range(SIDE):
			var chatter := rng.randf()
			var p := pitting.get_pixel(x, y).r
			var g := grit.get_pixel(x, y).r
			var v := scale.get_pixel(x, y).r
			var streak := drip.get_pixel(x * 4 % SIDE, y).r
			var wear := (v - 0.5) * 1.24 + 0.5 + (p - 0.5) * 0.25 + (g - 0.5) * 0.31 + (streak - 0.5) * 0.32
			var tooth := 0.44 * p + g * 0.31 + 0.25 * chatter
			var sand := maxf(0, (tooth - 0.61) * 2.25)
			map.set_pixel(x, y, Color(clampf(wear, 0.0, 1.0), sand, tooth))
	for i in range(1120):
		var axis := Vector2.RIGHT.rotated(rng.randf() * PI)
		if i % 3 == 1:
			axis = Vector2.RIGHT.rotated(rng.randf_range(-0.098, 0.098))
		var pos := Vector2(rng.randf(), rng.randf()) * SIDE
		var length := int(rng.randf_range(4.0, 30.0) * (5 if i % 21 == 0 else 1))
		for j in range(rng.randi_range(1, 4)):
			var shift := axis.orthogonal() * rng.randf_range(-12, 12)
			_scratch(pos + shift, axis, length, rng.randf_range(0.65, 1.38), rng.randf_range(0.12, 0.99))
	var result := map.save_png("res://levels/finish/patina.png")
	print("FINISH | steel texture ", error_string(result))
	quit(result)
