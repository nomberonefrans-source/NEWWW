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
var _headline := ""
var _goal_until := 0

func attach(session: GameSession, help: LessonGuide) -> void:
	game = session
	_headline = ""
	_goal_until = 0
	guide = help
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()

func _rect(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)

func _type(text: String, x: float, y: float, px: int, tint := WHITE, font: Font = BODY) -> void:
	var pos := Vector2(x, y).round()
	draw_string_outline(font, pos + Vector2.DOWN, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4 if px >= 24 else 3, Color(INK, 0.78 * tint.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func _width(text: String, px: int, font: Font = BODY) -> float:
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)

# Feather the two sides of a strip of tinted glass. This leaves the scene
# visible on both sides even when the player scales up the text.
func _shade(x: float, y: float, w: float, h: float, opacity: float, fade: float = 32.0) -> void:
	if opacity <= 0:
		return
	var cold := Color(INK, opacity)
	var blank := Color(INK, 0)
	_rect(x, y, w, h, cold)
	for side: int in [-1, 1]:
		var edge := x if side < 0 else x + w
		var end := edge + fade * side
		draw_polygon(PackedVector2Array([Vector2(edge, y), Vector2(edge, y + h),
				Vector2(end, y + h), Vector2(end, y)]), PackedColorArray([cold, cold, blank, blank]))

func _caption(text: String, y: float, tint: Color, key := "", px := 18, speech := false) -> void:
	if text.is_empty():
		return
	var label := tr(text)
	var limit := view.x - 80.0
	if y > view.y - 118:
		limit = maxf(205, view.x - 592)
		if _width(label, px) + 45 > limit:
			y = view.y - 205
			limit = view.x - 100
	while px > 13 and _width(label, px) + _width(key, px) + 48 > limit:
		px -= 1
	var key_w := _width(key, px - 3, TITLE) + 32.0 if not key.is_empty() else 0.0
	var width := _width(label, px) + key_w
	var left := center.x - width * 0.5
	var opacity: float = options.values.SUB_BG / 100.0 if speech and options else 0.71
	_shade(left - 6, y, width + 12, 33, opacity)
	if key_w > 0:
		var cap := key_w - 10
		_rect(left, y + 5, cap, 24, Color("456369"))
		_rect(left, y + 4, cap, 21, WARM)
		draw_string(TITLE, Vector2(left + 11, y + 20).round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, px - 3, INK)
	_type(label, left + key_w, y + 23, px, tint)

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
	if not issue.is_empty():
		_caption(issue, 106, RED, "", 16)
	if options and options.values.STATS:
		_type("%d FPS    /    60 Hz" % Engine.get_frames_per_second(), 29, view.y - 128, 14, WHITE, TITLE)
	if game.tick < guide.flash_until and (not options or options.values.FLASH):
		var alpha := 0.7 * float(guide.flash_until - game.tick) / 16
		for x in [0, int(view.x) - 6]:
			_rect(x, 0, 6, view.y, Color(RED, alpha))

func _heading(prefix: String, label: String, step := 0) -> void:
	if label != _headline:
		_headline = label
		_goal_until = game.tick + 242
	if game.tick >= _goal_until:
		return
	var px := 21
	var available := minf(440, view.x * 0.61)
	while px > 14 and _width(label, px, TITLE) > available:
		px -= 1
	# Salt-stained datum and two diagonal marks on the inside of the visor.
	for i in range(2):
		var p := Vector2(30 + i * 7, 42)
		draw_line(p, p + Vector2(5, -12), INK, 6, true)
		draw_line(p, p + Vector2(5, -12), GOLD, 3, true)
	_type(prefix.to_upper(), 51, 42, 14, WARM, TITLE)
	_type(label, 29, 69, px, WHITE, TITLE)
	if step:
		for i in range(7):
			var u := Vector2(32 + 23 * i, 81)
			draw_line(u, u + Vector2(18, 0), INK, 5)
			draw_line(u, u + Vector2(18, 0), TEAL if i < step else Color("497278"), 2)

func _objective() -> void:
	_heading(tr("LEVEL_HEADER"), tr(guide.title), guide.index)
	if game.tick < 260:
		var key := game.input.binding(&"journal")
		var label := tr("HELP_LABEL")
		var x := view.x - 30 - _width(label, 16)
		_type(key, x - 12 - _width(key, 16, TITLE), 42, 16, TEAL, TITLE)
		_type(label, x, 42, 16, WHITE)
	if game.room.volley_at >= 0 and not game.receiver.opened:
		var dt := game.room.volley_at - game.tick
		if dt <= 0:
			dt += game.rules.repeat_ticks
		var progress := clampf(1.0 - float(dt) / game.rules.repeat_ticks, 0, 1)
		_type(tr("RINGS"), 32, 109, 14, WARM, TITLE)
		for i in range(3):
			var p := Vector2(110 + i * 22, 103)
			draw_circle(p, 7, INK, false, 5, true)
			draw_circle(p, 7, MUTED, false, 1, true)
			draw_arc(p, 7, -PI * 0.5, -PI * 0.5 + TAU * progress, 24, GOLD, 3, true)
	elif game.cleared:
		_type(tr("STAMP"), 31, 107, 14, WARM, TITLE)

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
	if (game.room and game.aiming_at in [game.room.brake, game.room.rivet]) or (game.arena and game.aiming_at is Area3D and game.aiming_at in game.arena.targets):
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
		draw_arc(center, 3.4, 0, TAU, 20, color, width, true)
		for j in range(4):
			var axis := Vector2.RIGHT.rotated(j * PI * 0.5)
			draw_line(center + axis * 6, center + axis * 12, color, width, true)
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
		var x := center.x + (i - rules.dash_stock * 0.5) * 29 + 3
		var y := center.y + 22
		var amount := 0.0
		if i < player.stock:
			amount = 1
		elif i == player.stock:
			amount = clampf(1.0 - float(player.recharge_at - game.tick) / rules.dash_recharge, 0.0, 1.0)
		_rect(x - 1, y - 1, 25, 5, INK)
		_rect(x, y, 23 * amount, 3, TEAL)
	for i in range(game.field.active.size()):
		var line := game.field.active[i]
		var left := center.x + (i - game.field.active.size() * 0.5) * 68 + 3
		var y := center.y + 31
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
		var p := center + Vector2(0, 62)
		draw_colored_polygon(PackedVector2Array([p + Vector2.UP * 7, p + Vector2.RIGHT * 6,
				p + Vector2.DOWN * 7, p + Vector2.LEFT * 6]), TEAL)

func _prompt() -> void:
	_caption(guide.hint, view.y - 156, WHITE, guide.key, 19)
	var tick := game.tick
	if tick < guide.notice_until:
		_caption(guide.notice, view.y - 115, GOLD)
	elif game.room and game.room.manual_enabled and not game.near_panel and not game.receiver.opened:
		_caption("OVERRIDE_READY", view.y - 115, WARM)
	elif guide.collected_until > tick:
		_caption(guide.collected, view.y - 201, WARM, "", 17, true)
	elif game.room and tick > 0 and tick < 88:
		var x := center.x - 106
		var y := view.y - 96
		_shade(x - 10, y - 14, 235, 32, 0.63)
		for i in range(3):
			_rect(x + i * 6, y - 6, 3, 18, WHITE if tick >= 1 + i * 14 else MUTED.darkened(0.5))
		_rect(x + 24, y - 4, 13, 13, TEAL if tick >= 71 else MUTED.darkened(0.5))
		_type(tr("KNOCK" if tick < 71 else "REPLY"), x + 51, y + 8, 16, WARM)
	elif tick < guide.subtitle_until and (not options or options.values.SUBS):
		_caption(guide.subtitle, view.y - 101, WARM, "", 18, true)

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
		subtitle = game.stage + "    /    " + tr(game.stage).to_upper() + "    /    %d / 3" % (op.contacts if game.stage == "R2" else op.lane)
	elif director.armed:
		head = tr("WAVES").to_upper() + "   %d / %d" % [director.wave, GameSession.V.decks[game.stage].waves.size()]
	if not op.boss or op.boss.hp <= 0:
		_heading(subtitle, head)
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
	if game.arena.trial or meter.last.is_empty():
		return
	var age: int = meter.elapsed - meter.last[0].at
	if age >= 260 and meter.multiplier <= 1.0:
		return
	var rank := meter.rank()
	var color := TEAL if meter.multiplier < 1.75 else (GOLD if meter.multiplier < 2.35 else RED)
	var right := view.x - 30
	var kick := maxf(0.0, 1.0 - age / 12.0)
	var px := 51 + roundi(kick * 8)
	var lean := Transform2D.IDENTITY
	lean.x = Vector2(zoom, 0)
	lean.y = Vector2(-0.18 * zoom, zoom)
	lean.origin = Vector2(right - 143, 72) * zoom
	draw_set_transform_matrix(lean)
	_type(rank, 0, 0, px, color, TITLE)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * zoom)
	var mult := "×%.2f" % meter.multiplier
	var label := "%07d" % meter.points
	_type(mult, right - _width(mult, 23, TITLE), 49, 23, WHITE, TITLE)
	_type(label, right - _width(label, 17, TITLE), 72, 17, WARM, TITLE)
	for i in range(20):
		var p := Vector2(right - i * 7.4 - 5, 84)
		var filled := meter.multiplier > 1.0 + i * 0.10
		draw_line(p, p + Vector2(2, -5), INK, 7)
		draw_line(p, p + Vector2(2, -5), color if filled else Color("5e7179"), 4)
	for i in range(meter.last.size()):
		var action := meter.last[i]
		var elapsed: int = meter.elapsed - action.at
		if elapsed > 200:
			continue
		var visible_for := clampf((200 - elapsed) / 35.0, 0, 1)
		var y := 111 + 23 * i
		var text := tr("STYLE_" + String(action.kind))
		var value := "+%d" % action.points
		_type(text, right - _width(text, 16) - 58, y, 16, Color(WHITE, visible_for))
		_type(value, right - _width(value, 15, TITLE), y, 15, Color(color, visible_for), TITLE)

func _boss() -> void:
	var boss := game.operation.boss
	if not boss or boss.hp <= 0:
		return
	var length := minf(448.0, view.x - 390.0)
	var x := center.x - length * 0.5
	var nameplate := tr("BOSS_%d" % boss.kind).to_upper()
	var readout := str(boss.hp)
	_type(nameplate, x, 42, 18, WHITE, TITLE)
	_type(readout, x + length - _width(readout, 18, TITLE), 42, 18, WARM, TITLE)
	_rect(x - 3, 49, length + 6, 15, INK)
	_rect(x, 52, length, 9, Color("573036"))
	var width := length * boss.hp / boss.hp_max
	_rect(x, 52, width, 9, RED)
	_rect(x, 52, width, 2, Color("ffab71"))
	for i in range(1, 32):
		_rect(x + length * i / 32, 52, 1, 9, Color(INK, 0.52))
	for point in boss.thresholds():
		var at := Vector2(x + length * point, 63)
		draw_line(at, at + Vector2.UP * 12, INK, 5)
		draw_line(at, at + Vector2.UP * 12, WARM, 2)
	# Port and starboard are reversed in the boss's local frame.
	var zones := boss.components()
	for i in range(1, zones.size()):
		var part := zones[i]
		var left := part.position.x > 0
		var p := Vector2(x - 22 if left else x + length + 22, 52)
		var available := part.collision_layer != 0
		var remaining := 1.0
		if boss is Weighmaster:
			available = available and game.tick >= boss.lock_until
		elif boss is RescueCrane:
			available = available and game.tick >= boss.lock_until
			remaining = 1.0 - float(boss.hand_load[i - 1]) / boss.rules.crane_hand_hp
		elif boss is Drydock:
			remaining = float(boss.seals[i - 1]) / boss.rules.dock_nozzle_hp
		draw_circle(p, 15, INK)
		draw_circle(p, 11, Color("716161"), false, 2, true)
		if available:
			draw_arc(p, 11, -PI * 0.5, -PI * 0.5 + TAU * remaining, 32, GOLD, 3, true)
			if boss is Weighmaster:
				_type(str(2 - i), p.x - 4, p.y + 5, 13, WARM, TITLE)
			else:
				draw_circle(p, 4, WARM)
		else:
			for h in [-1, 1]:
				draw_line(p - Vector2(h * 6, 6), p + Vector2(h * 6, 6), MUTED, 2, true)
	var move := boss.warning_key(game.tick)
	if not move.is_empty():
		var text := tr(move).to_upper()
		var w := _width(text, 16, TITLE)
		_shade(center.x - w * 0.5 - 9, 69, w + 18, 26, 0.72)
		_type(text, center.x - w * 0.5, 88, 16, GOLD, TITLE)

func _warnings() -> void:
	var camera := game.hero.camera
	for machine in game.enemies:
		var holding := machine.state == Runner.State.SALVO and machine.kind in [Runner.Kind.ORGAN, Runner.Kind.COLLECTOR]
		if machine.state != Runner.State.WINDUP and not holding:
			continue
		var at := machine.centre()
		var danger := machine.kind in [Runner.Kind.GAUGE, Runner.Kind.COMPASS, Runner.Kind.CAISSON] or (holding and machine.kind == Runner.Kind.ORGAN) or (not machine.parryable and not machine.ranged)
		var color := RED if danger else (GOLD if machine.parryable else WARM)
		var screen := camera.unproject_position(at) / zoom
		var outside := camera.is_position_behind(at) or not Rect2(Vector2(52, 85), view - Vector2(104, 226)).has_point(screen)
		if outside:
			_indicator(at, color, false)
		elif not machine.boss:
			var radius := clampf(513.0 / maxf(3.0, at.distance_to(camera.global_position)), 19.0, 96.0)
			var charge := machine.windup
			if holding:
				charge = game.rules.organ_delay if machine.kind == Runner.Kind.ORGAN else game.rules.magnet_pull
			var strength := 1.0 - clampf(float(machine.until - game.tick) / charge, 0, 1)
			var top := screen + Vector2.UP * (radius * 1.3 + 11)
			_rect(top.x - 27, top.y - 2, 54, 6, INK)
			_rect(top.x - 26, top.y - 1, 52 * strength, 4, color)
			if machine.kind == Runner.Kind.GAUGE or (holding and machine.kind == Runner.Kind.ORGAN):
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
