class_name TitlePoster
extends Control
## Vector key art drawn at viewport resolution. The only continuous motion
## here is the suspended tally tag on the menu, independent of the game clock.

const DISPLAY := preload("res://third_party/fonts/RussoOne-Regular.ttf")
const UI := preload("res://third_party/fonts/IBMPlexSans-Medium.ttf")
const DARK := Color("091219")
const PAPER := Color("f1e3bb")
const HOT := Color("f25732")
const MINT := Color("75f9da")
var tag: Node2D
var clock := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tag = Node2D.new()
	tag.draw.connect(_tag)
	add_child(tag)
	resized.connect(_position)
	_position()

func _position() -> void:
	tag.position = Vector2(size.x * 0.728, size.y * -0.138)
	tag.scale = Vector2.ONE * minf(size.x / 1280.0, size.y / 720.0)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	tag.rotation = -0.145 + 0.046 * sin(clock * 1.36) + 0.012 * cos(clock * 2.17)

func _text(label: String, x: float, y: float, px: int, tint: Color, font: Font = DISPLAY) -> void:
	draw_string(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)

func _beam(x: float, top: float, width: float, direction: float, tint: Color) -> void:
	var root := Vector2(x, top)
	var tip := root + Vector2(direction * width, -42)
	_rect(x - 10, top, 20, size.y - top, tint)
	_rect(x - 26, top - 11, 51, 35, tint)
	_rect(x - 5, top - 75, 10, 76, tint)
	draw_line(root, tip, tint, 13)
	draw_line(root + Vector2.UP * 75, tip, tint, 3)
	draw_line(root + Vector2.UP * 75, root + Vector2(-direction * 69, 4), tint, 3)
	draw_line(root, root + Vector2(-direction * 75, 0), tint, 11)
	draw_line(tip, tip + Vector2.DOWN * 130, tint, 2)
	_rect(tip.x - 12, tip.y + 125, 24, 23, tint)
	for i in range(8):
		var pos := root.lerp(tip, (i + 0.5) / 8)
		draw_line(pos - Vector2(0, 8), pos + Vector2(6, 5), tint, 4)
	_rect(x - 3, top - 78, 6, 6, PAPER)

func _sky() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), size, Vector2(0, h)]),
		PackedColorArray([Color("140e1e"), Color("582238"), Color("ff9260"), Color("932336")]))
	var sun := Vector2(w * 0.795, h * 0.452)
	var rng := RandomNumberGenerator.new()
	rng.seed = 417
	for i in range(45):
		var y := rng.randf_range(0, h * 0.73)
		_rect(w * rng.randf_range(0.31, 0.97), y, rng.randf_range(14, 320), rng.randf_range(1, 8), Color("c02e3439"))
	draw_circle(sun, h * 0.374, HOT, true, -1, true)
	draw_circle(sun, h * 0.341, Color("ffa658"), true, -1, true)
	draw_arc(sun, h * 0.396, 0, TAU, 100, Color("fe754c"), 2.0, true)
	for i in range(14):
		var y := sun.y - h * 0.134 + i * h * 0.03
		_rect(w * 0.44, y, w, 1 + 0.42 * i, Color("7a202550"))
	for layer in range(3):
		var color: Color = [Color("893039"), Color("542536"), Color("251928")][layer]
		var x := w * 0.36
		while x < w:
			var top := rng.randf_range(0.2 + layer * 0.19, 0.67 + layer * 0.09) * h
			var span := rng.randf_range(15.0, 84.0)
			_rect(x, top, span, h - top, color)
			_rect(x + 5, top - 14, span * 0.66, 14, color)
			_rect(x + span * 0.51, top - 38, 2, 29, color)
			_rect(x + span * 0.51, top - 38, 2, 3, HOT)
			for j in range(11):
				var row := top + 9 + j * 11
				if row < h * 0.87 and rng.randf() > 0.48:
					_rect(x + 6, row, span * 0.19, 3, Color("ff9058"))
					if rng.randf() > 0.45:
						_rect(x + span * 0.51, row, span * 0.27, 3, HOT)
			x += span + rng.randf_range(1.0, 9.0)
	_beam(w * 0.945, h * 0.311, 201, -1, Color("301b29"))
	_beam(w * 0.554, h * 0.432, 141, 1, Color("291725"))
	_beam(w * 0.985, h * 0.68, 118, -1, DARK)
	for i in range(5):
		var y := h * 0.751 + i * 8
		var points := PackedVector2Array()
		for j in range(37):
			var t := j / 36.0
			points.append(Vector2(w * (0.45 + 0.55 * t), y + sin(t * PI) * (122 - i * 6) - t * 110))
		draw_polyline(points, Color("1e151f"), 4.0 if i == 0 else 1.7, true)
	_rect(0, h * 0.918, w, h * 0.082, DARK)
	for i in range(60):
		_rect(24.0 * i, h * 0.89, 4.0, h * 0.03, DARK)
	_rect(0, h * 0.89, w, 4, DARK)
	_rect(0, 0, w * 0.355, h, DARK)
	draw_polygon(PackedVector2Array([Vector2(w * 0.355, 0), Vector2(w * 0.723, 0),
			Vector2(w * 0.60, h), Vector2(w * 0.355, h)]),
		PackedColorArray([DARK, Color(DARK, 0.0), Color(DARK, 0.16), DARK]))

func _draw() -> void:
	_sky()
	var x := floorf(size.x * 0.074)
	var baseline := floorf(size.y * 0.249)
	var top := baseline - 118
	_rect(x, top - 14, 27, 19, HOT)
	_rect(x + 4, top - 10, 19, 3, DARK)
	_rect(x + 10, top - 4, 7, 5, DARK)
	_text(tr("TITLE_KICKER"), x + 39, top + 1, 15, HOT)
	_text("KEEL", x - 4, baseline, 100, PAPER)
	var split := x + DISPLAY.get_string_size("KEEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x - 4
	_text("BREAK", split, baseline, 100, HOT)
	_rect(x, baseline - 24, 578, 3, DARK)
	_rect(x - 3, baseline - 21, 182, 2, Color("e5d9b5"))
	_text(tr("TAGLINE"), x + 2, baseline + 31, 17, MINT)
	_rect(x, size.y - 48, 511, 1, Color("36505a"))
	_text(tr("BUILD_TAG"), x, size.y - 22, 14, Color("7b9eab"), UI)
	_text("04 / 17", size.x - 165, size.y - 22, 13, Color("7b9eab"))
	for i in range(9):
		_rect(size.x - 103 + i * 7, size.y - 36, 2 if i % 3 else 4, 16, Color("4a6773"))

func _plate(offset: Vector2, shrink: float, color: Color) -> void:
	var contour := PackedVector2Array([Vector2(-158, -170), Vector2(-102, -229), Vector2(100, -229), Vector2(158, -170),
		Vector2(158, 197), Vector2(124, 232), Vector2(-126, 232), Vector2(-158, 197)])
	for i in range(contour.size()):
		contour[i] = contour[i] * shrink + offset
	tag.draw_colored_polygon(contour, color)

func _print(label: String, at: Vector2, px: int, color: Color) -> void:
	tag.draw_string(DISPLAY, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _tag() -> void:
	for i in range(14):
		var at := Vector2(0, 10 + i * 19)
		var wide := 11.5 if i % 2 == 0 else 5.0
		for j in range(2):
			var points := PackedVector2Array()
			for n in range(23):
				var angle := TAU * n / 22
				points.append(at + Vector2(cos(angle) * wide, sin(angle) * 17.5))
			tag.draw_polyline(points, DARK if j == 0 else Color("96734f"), 12 if j == 0 else 5, true)
		tag.draw_line(at + Vector2(wide, -9), at + Vector2(wide, 3), PAPER, 2.5)
	tag.draw_set_transform(Vector2(0, 459))
	_plate(Vector2(14, 18), 1.03, Color("100f19ba"))
	_plate(Vector2(4, 8), 1.018, Color("41191c"))
	_plate(Vector2(2, 4), 1.02, Color("986337"))
	_plate(Vector2.ZERO, 1.0, Color("ffe3ad"))
	_plate(Vector2.ZERO, 0.975, Color("bea47c"))
	_plate(Vector2.ZERO, 0.914, Color("825b40"))
	_plate(Vector2.ZERO, 0.899, Color("e5ca96"))
	_plate(Vector2.ZERO, 0.872, Color("d6b884"))
	for i in range(5):
		var radius := 32.0 - i * 4.2
		var tint: Color = [Color("805c41"), PAPER, Color("77482c"), Color("291820"), DARK][i]
		tag.draw_circle(Vector2(0, -179), radius, tint, true, -1, true)
	tag.draw_line(Vector2(0, -231), Vector2(0, -180), DARK, 13, true)
	tag.draw_line(Vector2(0, -231), Vector2(0, -180), Color("ac8b60"), 7, true)
	tag.draw_line(Vector2(3, -231), Vector2(3, -180), PAPER, 2, true)
	var brown := Color("49342a")
	_print(tr("TAG_PORT"), Vector2(-109, -114), 18, brown)
	tag.draw_line(Vector2(-117, -94), Vector2(117, -94), brown, 3)
	_print("417", Vector2(-117, 18), 123, PAPER)
	_print("417", Vector2(-119, 15), 123, DARK)
	for i in range(32):
		var length := 17 if i % 4 == 0 else 7
		var x := -118 + i * 7.6
		tag.draw_line(Vector2(x, 35), Vector2(x, 35 + length), brown, 2)
	tag.draw_set_transform(Vector2(0, 563), -0.139)
	tag.draw_rect(Rect2(-119, -32, 238, 64), Color("af3229"), false, 6)
	_print(tr("SIGN_EMPTY"), Vector2(-94, 22), 59, Color("af3229"))
	tag.draw_set_transform(Vector2(0, 459))
	_print(tr("TAG_TITLE"), Vector2(-108, 175), 16, brown)
	var scratches := RandomNumberGenerator.new()
	scratches.seed = 76
	for i in range(145):
		var a := Vector2(scratches.randf_range(-138, 137), scratches.randf_range(-145, 191))
		var end := a + Vector2(scratches.randf_range(-14, 16), scratches.randf_range(-7, 13))
		tag.draw_line(a, end, Color("59393036") if i % 4 else Color("ffffee62"), 1.5)
	tag.draw_set_transform(Vector2.ZERO)
