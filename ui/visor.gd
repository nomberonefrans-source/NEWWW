class_name Visor
extends Control

const TITLE := preload("res://third_party/fonts/RussoOne-Regular.ttf")
const BODY := preload("res://third_party/fonts/IBMPlexSans-Medium.ttf")
const INK := Color("08151ff0")
const DARK := Color("07141dd6")
const WHITE := Color("f4f8f5")
const MUTED := Color("b6ccd0")
const TEAL := Color("62eadc")
const WARM := Color("fff3cb")
const GOLD := Color("ffd04c")
const RED := Color("f05143")

var game: GameSession
var guide: LessonGuide
var center: Vector2

func attach(session: GameSession, help: LessonGuide) -> void:
	game = session
	guide = help
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()

func _rect(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)

func _type(text: String, x: float, y: float, px: int, tint := WHITE, font: Font = BODY) -> void:
	draw_string(font, Vector2(x, y).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func _width(text: String, px: int, font: Font = BODY) -> float:
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)

func _plate(x: float, y: float, width: float, height: float, accent: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + width, y),
		Vector2(x + width, y + height - 10), Vector2(x + width - 10, y + height), Vector2(x, y + height)]), DARK)
	_rect(x, y, 3, height, accent)

func _capsule(text: String, y: float, tint: Color, key := "", px := 18) -> void:
	var label := tr(text)
	var key_w := _width(key, px - 2, TITLE) + 22.0 if not key.is_empty() else 0.0
	var width := _width(label, px) + 32 + key_w
	var left := center.x - width * 0.5
	_rect(left, y, width, 39, INK)
	if key_w > 0:
		_rect(left + 8, y + 7, key_w - 6, 25, TEAL)
		_type(key, left + 16, y + 25, px - 2, INK, TITLE)
	_type(label, left + 16 + key_w, y + 26, px, tint)

func _draw() -> void:
	if not is_instance_valid(game) or not game.room or not guide:
		return
	center = (size * 0.5).round()
	_objective()
	_wayfinding()
	_crosshair()
	_gauges()
	_prompt()
	_health()
	_loadout()
	if game.tick < guide.flash_until:
		var alpha := 0.7 * float(guide.flash_until - game.tick) / 16
		for x in [0, int(size.x) - 6]:
			_rect(x, 0, 6, size.y, Color(RED, alpha))

func _objective() -> void:
	var label := tr(guide.title)
	var width := maxf(308, _width(label, 21, TITLE) + 42)
	_plate(28, 26, width, 76, TEAL)
	_type(tr("LEVEL_HEADER"), 46, 49, 13, TEAL, TITLE)
	_type(label, 46, 78, 21, WHITE, TITLE)
	for i in range(7):
		_rect(46 + i * 25, 90, 21, 2, TEAL if i < guide.index else Color("405a64"))
	var key := game.input.binding(&"journal")
	var length := _width(key, 14, TITLE)
	var x := size.x - 134 - length
	_rect(x, 27, length + 106, 33, DARK)
	_type(key, x + 11, 49, 14, TEAL, TITLE)
	_type(tr("HELP_LABEL"), x + 21 + length, 49, 15, WHITE)
	if game.room.volley_at >= 0 and not game.receiver.opened:
		var dt := game.room.volley_at - game.tick
		if dt <= 0:
			dt += game.rules.repeat_ticks
		var progress := clampf(1.0 - float(dt) / game.rules.repeat_ticks, 0, 1)
		_rect(28, 108, 192, 32, DARK)
		_type(tr("RINGS"), 43, 130, 14, WARM, TITLE)
		_rect(104, 121, 98, 6, Color("364c53"))
		_rect(104, 121, 98 * progress, 6, GOLD)
		for i in range(3):
			_rect(105 + 33 * i, 120, 2, 8, DARK)
	elif game.cleared:
		_rect(28, 108, 205, 32, DARK)
		_type(tr("STAMP"), 42, 130, 14, WARM, TITLE)

func _wayfinding() -> void:
	if guide.point.is_finite():
		_indicator(guide.point, TEAL if not game.runner or game.cleared else GOLD, false)
	var mark := game.weapon.beacon(game.tick)
	if mark.is_finite():
		_indicator(mark, GOLD, true)
	if (game.room.manual_enabled or game.replay) and not game.receiver.opened and not game.near_panel:
		_indicator(game.room.panel.global_position, WARM, false)

func _indicator(point: Vector3, tint: Color, beacon: bool) -> void:
	var camera := game.hero.camera
	var offset := camera.to_local(point)
	if offset.length_squared() < 0.01:
		return
	var pos := camera.unproject_position(point)
	var edge := camera.is_position_behind(point) or not Rect2(Vector2(42, 55), size - Vector2(84, 128)).has_point(pos)
	if edge:
		var direction := Vector2(offset.x, -offset.y)
		if offset.z > 0:
			direction.x = signf(offset.x + 0.00001) * maxf(absf(direction.x), offset.z)
		if direction.is_zero_approx():
			direction = Vector2.RIGHT
		direction = direction.normalized()
		var half := center - Vector2(49, 87)
		var factor := maxf(absf(direction.x / half.x), absf(direction.y / half.y))
		pos = center + direction / factor
		var wing := direction.orthogonal() * 7.5
		var tip := pos + direction * 15
		var points := PackedVector2Array([pos + wing, tip, pos - wing, pos + wing])
		draw_polyline(points, INK, 5, true)
		if not beacon or game.beacon_visible:
			draw_colored_polygon(points, tint)
		else:
			draw_polyline(points, tint, 2, true)
		return
	if pos.distance_to(center) < 45 or beacon:
		return
	if game.runner and not game.cleared:
		pos.y -= 52
	elif guide.point == game.room.brake.position:
		pos.y -= 69
	else:
		pos.y -= 27
	for i in range(2):
		var color := INK if i == 0 else tint
		var width := 6 if i == 0 else 3
		draw_polyline(PackedVector2Array([pos - Vector2(9, 5), pos + Vector2(0, 2), pos + Vector2(9, -5)]), color, width, true)

func _crosshair() -> void:
	var tint := WHITE
	if game.aiming_at == game.room.brake or game.aiming_at == game.room.rivet:
		tint = TEAL
	if game.runner and game.runner.owns(game.aiming_at):
		tint = GOLD
	for i in range(2):
		var color := INK if i == 0 else tint
		var width := 4.0 if i == 0 else 1.8
		draw_arc(center, 5.2, 0, TAU, 22, color, width, true)
		for j in range(4):
			var axis := Vector2.RIGHT.rotated(j * PI * 0.5)
			draw_line(center + axis * 9, center + axis * 15, color, width, true)
			if game.tick - guide.last_hit < 8:
				var mark := axis.rotated(PI / 4)
				draw_line(center + mark * 13, center + mark * 22, color, width, true)
	if game.held_restart > 0:
		var progress := float(game.held_restart) / game.rules.restart_hold
		draw_arc(center, 68, -PI / 2, TAU * progress - PI / 2, 75, GOLD, 5, true)
		_type(tr("HOLD_T"), center.x - 33, center.y - 84, 15, GOLD, TITLE)

func _gauges() -> void:
	var player := game.hero
	var rules := game.rules
	for i in range(rules.dash_stock):
		var x := center.x + (i - rules.dash_stock * 0.5) * 40 + 3
		var y := center.y + 27
		var amount := 0.0
		if i < player.stock:
			amount = 1
		elif i == player.stock:
			amount = clampf(1.0 - float(player.recharge_at - game.tick) / rules.dash_recharge, 0.0, 1.0)
		_rect(x - 2, y - 2, 38, 8, INK)
		_rect(x, y, 34 * amount, 4, TEAL)
	for i in range(game.field.active.size()):
		var line := game.field.active[i]
		var left := center.x + (i - game.field.active.size() * 0.5) * 68 + 3
		var y := center.y + 39
		var remaining := line.expires - game.tick + 1
		var length := 56.0 * remaining / rules.line_life
		_rect(left - 2, y, 64, 23, DARK)
		_rect(left + 2, y + 16, length, 2, TEAL)
		for j in range(rules.capacity):
			var p := Vector2(left + 12 + j * 18, y + 8)
			if remaining <= 30:
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), WARM, j < line.charges.size(), -1.0 if j < line.charges.size() else 1.0)
			else:
				draw_circle(p, 3.4, WHITE, j < line.charges.size(), -1.0 if j < line.charges.size() else 1.0, true)
	if game.cross_visible:
		var p := center + Vector2(0, 74)
		draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 7, p + Vector2.RIGHT * 6,
				p + Vector2.DOWN * 7, p + Vector2.LEFT * 6]), TEAL)

func _prompt() -> void:
	_capsule(guide.hint, size.y - 156, WHITE, guide.key, 19)
	var tick := game.tick
	if tick < guide.notice_until:
		_capsule(guide.notice, size.y - 111, GOLD)
	elif game.room.manual_enabled and not game.near_panel and not game.receiver.opened:
		_capsule("OVERRIDE_READY", size.y - 111, WARM)
	elif tick > 0 and tick < 88:
		var x := center.x - 106
		var y := size.y - 96
		_rect(x - 15, y - 14, 247, 35, DARK)
		for i in range(3):
			_rect(x + i * 6, y - 6, 3, 18, WHITE if tick >= 1 + i * 14 else MUTED.darkened(0.5))
		_rect(x + 24, y - 4, 13, 13, TEAL if tick >= 71 else MUTED.darkened(0.5))
		_type(tr("KNOCK" if tick < 71 else "REPLY"), x + 51, y + 8, 16, WARM)
	elif tick < guide.subtitle_until:
		_capsule(guide.subtitle, size.y - 98, WARM, "", 18)

func _health() -> void:
	var base := size.y - 28
	var suit := game.suit
	var max_hp := game.rules.max_hp
	_plate(28, base - 83, 224, 83, RED if suit.hp <= 30 else TEAL)
	_type(str(suit.hp), 43, base - 29, 43, WHITE, TITLE)
	_type(tr("SUIT"), 146, base - 46, 13, MUTED, TITLE)
	if suit.grey > 0:
		_type("+%d" % suit.grey, 145, base - 27, 18, Color("b9c1c3"), TITLE)
	_rect(45, base - 20, 188, 8, Color("344952"))
	var factor := 188.0 / max_hp
	_rect(45, base - 20, suit.hp * factor, 8, RED if suit.hp <= 30 else TEAL)
	var offset := 45.0 + suit.hp * factor
	for portion in suit.portions:
		var alpha := clampf(float(portion.expires - game.tick) / game.rules.grey_life, 0.25, 1.0)
		_rect(offset, base - 20, portion.amount * factor, 8, Color(WHITE, alpha))
		offset += portion.amount * factor
	for i in range(1, 10):
		_rect(45 + i * 18.8, base - 20, 1.5, 8, DARK)

func _loadout() -> void:
	var x := size.x - 253
	var y := size.y - 105
	var gun := game.weapon.equipped
	var ready := game.weapon.alt_ready_at if gun else game.palm.started + game.rules.palm_interval
	var total := game.rules.mark_interval if gun else game.rules.palm_interval
	var amount := clampf(1.0 - float(ready - game.tick) / total, 0, 1)
	_plate(x, y, 225, 77, WARM)
	if gun:
		# W1 staple silhouette.
		_rect(x + 16, y + 27, 39, 12, WHITE)
		_rect(x + 42, y + 36, 10, 17, WHITE)
		_rect(x + 15, y + 17, 6, 13, WHITE)
		_rect(x + 15, y + 17, 28, 5, WHITE)
	else:
		draw_circle(Vector2(x + 36, y + 36), 17, TEAL, false, 4, true)
		draw_circle(Vector2(x + 36, y + 36), 6, WHITE, true, -1, true)
	_type(tr("SLOT_NAME" if gun else "REEL_NAME"), x + 70, y + 28, 17, WHITE, TITLE)
	_type(game.input.binding(&"alt_fire" if gun else &"palm") + "   /   " + tr("MARK" if gun else "PALM"), x + 70, y + 49, 15, MUTED)
	_rect(x + 70, y + 59, 133, 4, Color("3d545e"))
	_rect(x + 70, y + 59, 133 * amount, 4, WARM)
