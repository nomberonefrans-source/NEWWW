class_name HelmScreen
extends Control
## A phosphor strip rendered only when its reading changes. The real meshes
## carrying the strips are attached to the two inner mounts of the helmet.
const DISPLAY := preload("res://third_party/fonts/RussoOne-Regular.ttf")
const BODY := preload("res://third_party/fonts/IBMPlexSans-Medium.ttf")
const MARK := Color("d6f7de")
const CALM := Color("57dcca")
const RUST := Color("ff5029")
const DIM := Color("23414a")
const IDLE := Color("1f3339")
const PINK := Color("ffbd66")
const PAPER := Color("ffe7ba")
const DARK := Color("07131a")
var game: GameSession
var health := false
var _stamp := ""
var progress := 0.0
var grip := 0.0

func update_reading() -> void:
	var read := ""
	if health:
		var suit := game.suit
		read = "%d %d %d" % [suit.hp, suit.grey, int(game.tick / 4.0) if suit.grey else 0]
	else:
		if game.weapon.equipped:
			progress = game.weapon.progress(game.tick, true)
		else:
			progress = clampf(float(game.tick - game.palm.started) / game.rules.palm_interval, 0.0, 1.0)
		if game.hero.hook:
			grip = clampf(1.0 - float(game.hero.hook.ready_at - game.tick) / game.rules.hook_cooldown, 0.0, 1.0)
		read = "%d %.2f %.2f %d %d %d" % [game.weapon.slot, progress, grip, int(game.input.pad), game.tools.discs, game.weapon.available.size()]
	if read != _stamp:
		_stamp = read
		queue_redraw()
		get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE

func _type(s: String, x: float, y: float, px: int, tint: Color, face: Font = DISPLAY, limit := 500) -> void:
	while px > 20 and face.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > limit:
		px -= 1
	draw_string(face, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func _block(x: float, y: float, w: float, h: float, colour: Color) -> void:
	draw_rect(Rect2(x, y, w, h), colour)

func _draw() -> void:
	if not is_instance_valid(game):
		return
	_block(0, 0, 552, 168, DARK)
	if health:
		_vital()
	else:
		_tool()

func _vital() -> void:
	var suit := game.suit
	var tone := RUST if suit.hp <= 30 else CALM
	var pos := Vector2(76, 80)
	for i in range(25):
		var angle := lerpf(-2.52, 2.52, float(i) / 24)
		var axis := Vector2.UP.rotated(angle)
		var lit := i * 4 < suit.hp
		draw_line(pos + axis * (49 if i % 4 else 39), pos + axis * 63, tone if lit else DIM, 6, true)
	_block(66, 51, 20, 58, tone)
	_block(47, 70, 58, 20, tone)
	_type(str(suit.hp), 154, 112, 117, MARK if suit.hp > 30 else RUST)
	_type(tr("SUIT"), 408, 48, 25, tone, DISPLAY, 132)
	if suit.grey:
		_type("+%02d" % suit.grey, 410, 102, 45, Color("bacad0"))
	else:
		for i in range(5):
			_block(415 + i * 24, 75, 13, 24, tone if suit.hp > i * 20 else DIM)
	var width := 379.0 / game.rules.max_hp
	_block(156, 126, 379, 22, IDLE)
	_block(156, 126, suit.hp * width, 22, tone)
	var start := 156.0 + suit.hp * width
	for piece in suit.portions:
		var left := clampf(float(piece.expires - game.tick) / game.rules.grey_life, 0.15, 1.0)
		_block(start, 126, piece.amount * width, 22, Color(MARK, left))
		start += piece.amount * width
	for i in range(1, 10):
		_block(156 + i * 37.9, 126, 3.4, 22, DARK)

func _tool() -> void:
	var slot := game.weapon.slot
	var cool := progress >= 0.999
	var heading := tr("WEAPON_%d" % slot if slot else "REEL_NAME").to_upper()
	_glyph(slot, PAPER if cool else PINK)
	var x := 173.0
	_type(heading, x, 65, 48, PAPER, DISPLAY, 350)
	var key := game.input.binding(&"alt_fire" if slot else &"palm")
	var tip := tr("ALT_%d" % slot if slot else "PALM")
	_type("%s   /   %s" % [key, tip], x, 110, 36, CALM if cool else PINK, BODY, 264 if slot == 6 else 348)
	for i in range(17):
		_block(x + i * 21, 127, 17, 17, (PINK if cool else RUST) if progress * 17 > i else DIM)
	for i in range(6):
		var owned := (i + 1) in game.weapon.available
		var chosen := i + 1 == slot
		_block(21 + 21 * i, 126 if chosen else 131, 14, 20 if chosen else 12, CALM if chosen else (PAPER if owned else IDLE))
	if game.hero.hook:
		_block(150, 22, 5, 86, IDLE)
		_block(150, 108 - 86 * grip, 5, 86 * grip, CALM)
	if slot == 6:
		for i in range(game.rules.disc_limit):
			draw_circle(Vector2(449 + i * 34, 92), 10, CALM if i >= game.tools.discs else DIM)

# A stencilled side elevation is recognisable even when text is too small.
func _glyph(slot: int, tint: Color) -> void:
	var p := Vector2(79, 70)
	match slot:
		0:
			draw_circle(p, 38, tint, false, 9, true)
			draw_circle(p, 13, tint)
			for i in range(6):
				var dir := Vector2.UP.rotated(i * TAU / 6.0)
				draw_line(p + dir * 13, p + dir * 35, CALM, 6, true)
		1:
			_block(24, 43, 100, 13, tint)
			_block(24, 42, 12, 44, tint)
			_block(42, 64, 86, 22, tint)
			_block(95, 80, 21, 32, tint)
			_block(104, 47, 12, 22, tint)
			_block(58, 70, 25, 9, DARK)
		2:
			for i in range(2):
				var at := p + Vector2(52 * i - 26, 0)
				draw_circle(at, 22, tint, false, 9, true)
			for y in [30, 102]:
				_block(36, y, 86, 8, tint)
		3:
			_block(25, 60, 101, 20, tint)
			draw_circle(p + Vector2.RIGHT * 25, 26, tint, false, 10, true)
			_block(27, 51, 9, 38, CALM)
		4:
			_block(64, 34, 30, 25, tint)
			_block(53, 29, 52, 9, tint)
			draw_circle(p + Vector2.DOWN * 11, 30, tint, false, 8, true)
			_block(57, 77, 44, 14, CALM)
		5:
			for i in range(6):
				var v := absf(i - 2.5) * 6
				_block(26 + 18 * i, 25 + v, 13, 90 - 2 * v, tint)
		6:
			draw_circle(p, 33, tint, false, 13, true)
			draw_circle(p, 11, CALM)
			for i in range(12):
				var dir := Vector2.UP.rotated(i * TAU / 12.0)
				draw_line(p + dir * 33, p + dir * 46, tint, 11, true)
