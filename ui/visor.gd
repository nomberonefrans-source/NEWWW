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
var options: GameOptions
var view: Vector2
var zoom := 1.0
var issue := ""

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

func _capsule(text: String, y: float, tint: Color, key := "", px := 18, speech := false) -> void:
	if text.is_empty():
		return
	var label := tr(text)
	var limit := view.x - (540 if y > view.y - 112 else 40)
	if speech:
		limit = view.x - 64
		if _width(label, px) + 32 > view.x - 520:
			y = view.y - 199
	while px > 13 and _width(label, px) + _width(key, px) + 55 > limit:
		px -= 1
	var key_w := _width(key, px - 2, TITLE) + 22.0 if not key.is_empty() else 0.0
	var width := _width(label, px) + 32 + key_w
	var left := center.x - width * 0.5
	var bg := Color(INK, options.values.SUB_BG / 100.0) if speech and options else INK
	_rect(left, y, width, 39, bg)
	if key_w > 0:
		_rect(left + 8, y + 7, key_w - 6, 25, TEAL)
		_type(key, left + 16, y + 25, px - 2, INK, TITLE)
	_type(label, left + 16 + key_w, y + 26, px, tint)

func _draw() -> void:
	if not is_instance_valid(game) or not game.level or not guide:
		return
	zoom = options.values.UI_SCALE / 100.0 if options else 1.0
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * zoom)
	view = size / zoom
	center = (view * 0.5).round()
	if game.room:
		_objective()
	else:
		_campaign()
		_style()
		_warnings()
		_boss()
	_wayfinding()
	_crosshair()
	_gauges()
	_prompt()
	_health()
	_loadout()
	if not issue.is_empty():
		_capsule(issue, 106, RED, "", 16)
	if options and options.values.STATS:
		_type("%d FPS    /    60 Hz" % Engine.get_frames_per_second(), 29, view.y - 128, 14, WHITE, TITLE)
	if game.tick < guide.flash_until and (not options or options.values.FLASH):
		var alpha := 0.7 * float(guide.flash_until - game.tick) / 16
		for x in [0, int(view.x) - 6]:
			_rect(x, 0, 6, view.y, Color(RED, alpha))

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
	var x := view.x - 134 - length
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
	if game.room and (game.room.manual_enabled or game.replay) and not game.receiver.opened and not game.near_panel:
		_indicator(game.room.panel.global_position, WARM, false)

func _indicator(point: Vector3, tint: Color, beacon: bool) -> void:
	var camera := game.hero.camera
	var offset := camera.to_local(point)
	if offset.length_squared() < 0.01:
		return
	var pos := camera.unproject_position(point) / zoom
	var edge := camera.is_position_behind(point) or not Rect2(Vector2(42, 55), view - Vector2(84, 128)).has_point(pos)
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
	elif game.room and guide.point == game.room.brake.position:
		pos.y -= 69
	else:
		pos.y -= 27
	for i in range(2):
		var color := INK if i == 0 else tint
		var width := 6 if i == 0 else 3
		draw_polyline(PackedVector2Array([pos - Vector2(9, 5), pos + Vector2(0, 2), pos + Vector2(9, -5)]), color, width, true)

func _crosshair() -> void:
	var tint := WHITE
	if (game.room and game.aiming_at in [game.room.brake, game.room.rivet]) or (game.arena and game.aiming_at in game.arena.targets):
		tint = TEAL
	var victim := game.hits.find(game.aiming_at)
	if victim:
		tint = GOLD
		if not victim.boss:
			_rect(center.x - 30, center.y - 36, 60, 6, INK)
			_rect(center.x - 29, center.y - 35, 58.0 * victim.hp / victim.hp_max, 4, GOLD)
	if game.hero.hook and (game.hero.hook.preview.is_finite() or game.hero.hook.anchor.is_finite()):
		draw_arc(center, 23, -0.68, 0.68, 12, TEAL, 3.5, true)
		draw_arc(center, 23, PI - 0.68, PI + 0.68, 12, TEAL, 3.5, true)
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
			var p := Vector2(left + (j + 0.5) * 60.0 / rules.capacity, y + 8)
			if remaining <= 30:
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), WARM, j < line.charges.size(), -1.0 if j < line.charges.size() else 1.0)
			else:
				draw_circle(p, 3.4, WHITE, j < line.charges.size(), -1.0 if j < line.charges.size() else 1.0, true)
	if game.cross_visible:
		var p := center + Vector2(0, 74)
		draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 7, p + Vector2.RIGHT * 6,
				p + Vector2.DOWN * 7, p + Vector2.LEFT * 6]), TEAL)

func _prompt() -> void:
	_capsule(guide.hint, view.y - 156, WHITE, guide.key, 19)
	var tick := game.tick
	if tick < guide.notice_until:
		_capsule(guide.notice, view.y - 111, GOLD)
	elif game.room and game.room.manual_enabled and not game.near_panel and not game.receiver.opened:
		_capsule("OVERRIDE_READY", view.y - 111, WARM)
	elif guide.collected_until > tick:
		_capsule(guide.collected, view.y - 201, WARM, "", 17, true)
	elif game.room and tick > 0 and tick < 88:
		var x := center.x - 106
		var y := view.y - 96
		_rect(x - 15, y - 14, 247, 35, DARK)
		for i in range(3):
			_rect(x + i * 6, y - 6, 3, 18, WHITE if tick >= 1 + i * 14 else MUTED.darkened(0.5))
		_rect(x + 24, y - 4, 13, 13, TEAL if tick >= 71 else MUTED.darkened(0.5))
		_type(tr("KNOCK" if tick < 71 else "REPLY"), x + 51, y + 8, 16, WARM)
	elif tick < guide.subtitle_until and (not options or options.values.SUBS):
		_capsule(guide.subtitle, view.y - 101, WARM, "", 18, true)

func _health() -> void:
	var base := view.y - 28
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
	var x := view.x - 253
	var y := view.y - 105
	var gun := game.weapon.equipped
	var ready := game.weapon.alt_ready_at if gun else game.palm.started + game.rules.palm_interval
	var amount := game.weapon.progress(game.tick, true) if gun else clampf(1.0 - float(ready - game.tick) / game.rules.palm_interval, 0, 1)
	var slot := game.weapon.slot
	_plate(x, y, 225, 77, WARM)
	if slot > 1:
		_icon(slot, x + 34, y + 34)
	elif gun:
		# W1 staple silhouette.
		_rect(x + 16, y + 27, 39, 12, WHITE)
		_rect(x + 42, y + 36, 10, 17, WHITE)
		_rect(x + 15, y + 17, 6, 13, WHITE)
		_rect(x + 15, y + 17, 28, 5, WHITE)
	else:
		draw_circle(Vector2(x + 36, y + 36), 17, TEAL, false, 4, true)
		draw_circle(Vector2(x + 36, y + 36), 6, WHITE, true, -1, true)
	_type(tr("WEAPON_%d" % slot if gun else "REEL_NAME").to_upper(), x + 70, y + 28, 17, WHITE, TITLE)
	_type(game.input.binding(&"alt_fire" if gun else &"palm") + "   /   " + tr("ALT_%d" % slot if gun else "PALM"), x + 70, y + 49, 15, MUTED)
	_rect(x + 70, y + 59, 133, 4, Color("3d545e"))
	_rect(x + 70, y + 59, 133 * amount, 4, WARM)
	if game.weapon.available.size() > 1:
		var num := game.weapon.available.size()
		for index in range(num):
			var n := game.weapon.available[index]
			var left := x + 225 - (num - index) * 37
			_rect(left, y - 30, 33, 25, TEAL if n == slot else DARK)
			_type(str(n), left + 11, y - 12, 16, INK if n == slot else WHITE, TITLE)
	if game.hero.hook:
		var fraction := clampf(1.0 - float(game.hero.hook.ready_at - game.tick) / game.rules.hook_cooldown, 0, 1)
		_type(game.input.binding(&"hook"), x - 42, y + 45, 16, TEAL, TITLE)
		draw_arc(Vector2(x - 36, y + 39), 19, -PI / 2.0, -PI / 2.0 + fraction * TAU, 32, TEAL, 3, true)

func _icon(slot: int, x: float, y: float) -> void:
	var mid := Vector2(x, y)
	match slot:
		2:
			for sign_: int in [-1, 1]:
				draw_circle(mid + Vector2.RIGHT * 10 * sign_, 9, WHITE, false, 4, true)
				_rect(x - 15, y + sign_ * 14, 30, 2, WARM)
		3:
			_rect(x - 19, y - 3, 39, 6, WHITE)
			_rect(x - 18, y - 6, 7, 12, WARM)
			draw_circle(mid + Vector2.RIGHT * 9, 11, WHITE, false, 3, true)
		4:
			draw_circle(mid + Vector2.DOWN * 5, 13, TEAL, false, 4, true)
			_rect(x - 7, y - 16, 14, 11, WHITE)
			_rect(x - 10, y + 5, 20, 4, TEAL)
		5:
			for i in range(5):
				_rect(x - 19 + 7 * i, y - 13 + i, 5, 26 - 2 * i, WARM)
		6:
			draw_circle(mid, 13, WHITE, false, 4, true)
			for i in range(10):
				var delta := Vector2.RIGHT.rotated(i * TAU / 10)
				draw_line(mid + delta * 15, mid + delta * 20, WARM, 4, true)

func _campaign() -> void:
	var op := game.operation
	var deck := game.arena
	var director := op.director
	var head := tr(guide.title).to_upper()
	var subtitle := game.stage + "    /    " + tr(GameSession.V.chapter(game.stage))
	if deck.free_mode:
		head = tr("WAVES").to_upper() + "   %02d" % maxi(1, director.wave)
		if not director.modifier.is_empty():
			head += "   /   " + tr(director.modifier).to_upper()
		if director.next_wave > game.tick:
			head = tr("BREAK") + "   %.1f" % ((director.next_wave - game.tick) / 60.0)
		subtitle = tr("FREE").to_upper() + "    /    %06d" % game.score
	elif deck.trial:
		subtitle = "R1    /    " + tr("R1").to_upper() + "    /    %d / 3" % op.lane
	elif director.armed:
		head = tr("WAVES").to_upper() + "   %d / %d" % [director.wave, GameSession.V.decks[game.stage].waves.size()]
	var text_width := maxf(248, maxf(_width(subtitle.to_upper(), 13, TITLE), _width(head, 21, TITLE)) + 38)
	_plate(26, 24, text_width, 67, TEAL)
	_type(subtitle.to_upper(), 43, 46, 13, TEAL, TITLE)
	_type(head, 43, 75, 21, WHITE, TITLE)
	if op.station_until > game.tick:
		_type(tr("SAFE_HP"), 40, 114, 16, TEAL)
	if game.tick < guide.flash_hand:
		var pos := Vector2(view.x * 0.2, view.y * 0.39)
		var shade := Color(TEAL, 0.27 * (guide.flash_hand - game.tick) / 105.0)
		draw_circle(pos, 31, shade)
		for i in range(5):
			var dir := Vector2.UP.rotated(-1.2 + i * 0.43)
			draw_line(pos + dir * 23, pos + dir * (61 - 5 * absf(i - 2)), shade, 12, true)

func _style() -> void:
	var meter := game.meter
	if game.arena.trial:
		return
	var x := view.x - 221
	var rank := meter.rank()
	var color := TEAL if meter.multiplier < 1.75 else (GOLD if meter.multiplier < 2.35 else RED)
	_plate(x, 24, 193, 68, color)
	_type(rank, x + 14, 74, 47, color, TITLE)
	_type("×%.2f" % meter.multiplier, x + 75, 50, 22, WHITE, TITLE)
	_type("%07d" % meter.points, x + 75, 75, 16, MUTED, TITLE)
	_rect(x + 7, 88, 178.0 * (meter.multiplier - 1.0) / 2.0, 3, color)
	for i in range(meter.last.size()):
		var action := meter.last[i]
		if meter.elapsed - action.at > 240:
			continue
		var y := 98 + 28 * i
		var label := tr("STYLE_" + String(action.kind))
		var length := _width(label, 16) + 81
		_rect(view.x - length - 28, y, length, 24, DARK)
		_type(label, view.x - length - 18, y + 17, 16, WHITE)
		_type("+%d" % action.points, view.x - 89, y + 17, 15, color, TITLE)

func _boss() -> void:
	var boss := game.operation.boss
	if not boss or boss.hp <= 0:
		return
	var length := minf(438.0, view.x - 590.0)
	var x := center.x - length * 0.5 + 24
	_plate(x, 25, length, 62, RED)
	var nameplate := tr("BOSS_NAME") if length > 340 else tr("GOAL_BOSS")
	_type(nameplate, x + 16, 49, 16, WHITE, TITLE)
	_type("%d" % boss.hp, x + length - 68, 49, 16, RED, TITLE)
	_rect(x + 14, 62, length - 28, 10, Color("423441"))
	_rect(x + 14, 62, (length - 28) * boss.hp / boss.hp_max, 10, RED)
	for point in [game.rules.scale_phase_three, game.rules.scale_phase_two]:
		_rect(x + 14 + (length - 28) * point, 60, 3, 14, INK)
	var move := ""
	if game.tick < boss.exposed_until:
		move = "VULNERABLE"
	elif boss.busy():
		move = ["GUN_WARN", "DROP_WARN", "TARE_WARN", "WIND_WARN", "VULNERABLE"][boss.move]
	if not move.is_empty():
		var text := tr(move).to_upper()
		var width := _width(text, 15, TITLE)
		_rect(center.x - width * 0.5 - 9, 91, width + 18, 25, INK)
		_type(text, center.x - width * 0.5, 109, 15, GOLD, TITLE)

func _warnings() -> void:
	var camera := game.hero.camera
	for machine in game.enemies:
		if machine.state != Runner.State.WINDUP:
			continue
		var at := machine.centre()
		var danger := machine.kind == Runner.Kind.GAUGE or (not machine.parryable and not machine.ranged)
		var color := RED if danger else (GOLD if machine.parryable else WARM)
		var screen := camera.unproject_position(at) / zoom
		var outside := camera.is_position_behind(at) or not Rect2(Vector2(52, 85), view - Vector2(104, 226)).has_point(screen)
		if outside:
			_indicator(at, color, false)
		elif not machine.boss:
			var radius := clampf(513.0 / maxf(3.0, at.distance_to(camera.global_position)), 19.0, 96.0)
			var strength := 1.0 - clampf(float(machine.until - game.tick) / machine.windup, 0, 1)
			var top := screen + Vector2.UP * (radius * 1.3 + 11)
			_rect(top.x - 27, top.y - 2, 54, 6, INK)
			_rect(top.x - 26, top.y - 1, 52 * strength, 4, color)
			if machine.kind == Runner.Kind.GAUGE:
				var hit := machine.target_point
				if not camera.is_position_behind(hit):
					draw_line(screen, camera.unproject_position(hit) / zoom, RED, 2.0)
	for shot in game.shots.shots:
		if shot.kind != Shot.Kind.RING or not shot.channel.is_empty():
			continue
		var aim := shot.position.direction_to(game.hero.global_position + Vector3.UP)
		if aim.dot(shot.velocity.normalized()) < 0.96 or not camera.is_position_behind(shot.position):
			continue
		_indicator(shot.position, WARM, false)
