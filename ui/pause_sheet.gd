class_name PauseSheet
extends Control

enum Page { GAME, TITLE, PAUSE, JOURNAL, LOST, COMPLETE, OPTIONS, AUDIO, ASSISTS, VIDEO,
		MAP, PROFILES, CREDITS, WHEEL }
signal choice(action: StringName)
const V := preload("res://data/voyage.tres")
const TITLE := preload("res://third_party/fonts/RussoOne-Regular.ttf")
const BODY := preload("res://third_party/fonts/IBMPlexSans-Medium.ttf")
const WHITE := Color("f4f8f5")
const TEAL := Color("62eadc")
const MUTED := Color("abc2c7")
const INK := Color("0b1e2a")
const GOLD := Color("ffc066")
const RED := Color("fa6848")
const HEADS := ["", "", "PAUSE", "JOURNAL", "GAME_OVER", "COMPLETED", "OPTIONS", "AUDIO",
		"ASSISTS", "VIDEO", "MAP", "PROFILES", "CREDITS", "TACTICAL"]

var page := Page.GAME
var session: GameSession
var guide: LessonGuide
var options: GameOptions
var profile: ProfileStore
var grade := {}
var journal_index := 0
var _poster: TitlePoster
var _buttons: Array[Button] = []
var _origin: Vector2
var _log_pages := 3
var _files := 1
var _archive: Array = []
var _acts := 1
var _act := 0
var _trials: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_poster = TitlePoster.new()
	add_child(_poster)
	_poster.hide()
	resized.connect(_layout)
	hide()

func _process(_dt: float) -> void:
	if visible and page == Page.WHEEL:
		queue_redraw()

func wheel_slot() -> int:
	var value := Input.get_vector("look_left", "look_right", "look_up", "look_down", 0.34)
	if value.length_squared() < 0.04:
		value = Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.34)
	if value.length_squared() < 0.04:
		return 0
	var slots := session.weapon.available
	var index := posmod(roundi((value.angle() + PI * 0.5) / TAU * slots.size()), slots.size())
	return slots[index]

func refresh() -> void:
	var index := 0
	for i in range(_buttons.size()):
		if _buttons[i].has_focus():
			index = i
	display(page, session, guide, index)

func display(which: Page, game: GameSession, help: LessonGuide, selection := 0) -> void:
	session = game
	guide = help
	if which == Page.MAP and page != Page.MAP:
		var checkpoint: String = profile.data.checkpoint if page == Page.TITLE else game.stage
		if V.trials(checkpoint):
			checkpoint = V.trial_mission(checkpoint)
		_act = maxi(0, floori((checkpoint.substr(1, 2).to_int() - 1) / 3.0))
	page = which
	for button in _buttons:
		button.hide()
		button.queue_free()
	_buttons.clear()
	visible = page != Page.GAME
	_poster.visible = page == Page.TITLE
	if _trials.is_empty():
		for id: String in V.decks:
			if V.trials(id):
				_trials.append(id)
	if not visible:
		return
	match page:
		Page.TITLE:
			var resume: bool = profile.data.revision > 0 and profile.data.run.has("hp")
			_button(&"STORY", tr("RESUME") if resume else tr("START"))
			_button(&"ARENA")
			_button(&"MAP")
			_button(&"OPTIONS")
			_button(&"PROFILES", tr("PROFILES") + "    /    0%d" % profile.slot)
			_button(&"CREDITS")
			_button(&"EXIT")
		Page.PAUSE:
			_button(&"RESUME")
			_button(&"RETRY")
			_button(&"JOURNAL_TOGGLE")
			if game.stage == "FREE":
				_button(&"STORY", tr("BACK_STORY"))
			elif game.arena and game.arena.trial:
				_button(&"TRIAL_BACK")
			else:
				_button(&"ARENA")
			_button(&"OPTIONS")
			_button(&"MAP")
			_button(&"HOME")
			if profile.dirty and not profile.read_only:
				_button(&"SAVE_RETRY")
		Page.JOURNAL:
			_files = ceili(V.missions.size() / 8.0)
			_archive = profile.data.heard.duplicate()
			for id in guide.history:
				if String(id) not in _archive:
					_archive.append(String(id))
			_log_pages = 2 + _files + ceili(_archive.size() / 10.0)
			journal_index = clampi(journal_index, 0, _log_pages - 1)
			_button(&"BACK")
			_button(&"LOG_PREV")
			_button(&"LOG_NEXT")
		Page.MAP:
			_acts = ceili(V.missions.size() / 3.0)
			_act = clampi(_act, 0, _acts - 1)
			for i in range(3):
				var id := "L%02d" % (3 * _act + i + 1)
				if id in profile.data.unlocked:
					_button(StringName("GO_" + id + "A"), id + "     " + tr(id))
			for id in _trials:
				var origin := V.trial_mission(id).right(2).to_int() - 1
				if floori(origin / 3.0) == _act and profile.trial_available(id):
					_button(StringName("GO_" + id), id + "      " + tr(id))
			if _acts > 1:
				_button(&"MAP_PREV")
				_button(&"MAP_NEXT")
			_button(&"BACK")
		Page.PROFILES:
			for i in range(1, 4):
				var other := ProfileStore.new(profile.folder)
				var valid := other.open(i)
				var nameplate := tr("EMPTY_PROFILE") if not other.data.revision else String(other.data.checkpoint)
				if not valid:
					nameplate = tr("DAMAGED_PROFILE")
				_button(StringName("PROFILE_" + str(i)), "0%d    /    %s" % [i, nameplate])
			_button(&"BACK")
		Page.LOST:
			_button(&"RETRY")
			_button(&"JOURNAL_TOGGLE")
			_button(&"HOME")
		Page.COMPLETE:
			if not V.missions[V.chapter(game.stage)].after.is_empty():
				_button(&"NEXT_MISSION")
			else:
				_button(&"ARENA")
			_button(&"REPLAY")
			_button(&"MAP")
			_button(&"HOME")
		Page.OPTIONS:
			_preferences(["MODE", "MOUSE_X", "MOUSE_Y", "INVERT_X", "INVERT_Y", "RAPID"])
			for id: StringName in [&"VIDEO", &"AUDIO", &"ASSISTS", &"DEFAULTS", &"BACK"]:
				_button(id)
		Page.VIDEO:
			_preferences(["FOV", "VSYNC", "FPS_CAP", "STATS", "SHADOWS", "REFLECT", "POST", "GRAIN", "SWAY", "FLASH", "UI_SCALE"])
			_button(&"BACK")
		Page.AUDIO:
			_preferences(GameOptions.BUSES)
			_button(&"BACK")
		Page.ASSISTS:
			_preferences(["SPEED", "PARRY_PLUS", "IMMORTAL", "AUTO_F", "SUBS", "SUB_BG"])
			_button(&"BACK")
		Page.CREDITS: _button(&"BACK")
	_layout()
	if not _buttons.is_empty():
		_buttons[clampi(selection, 0, _buttons.size() - 1)].grab_focus()
	queue_redraw()

func _preferences(keys: Array) -> void:
	for id: String in keys:
		var raw: Variant = options.values[id]
		var value := str(raw)
		if raw is bool:
			value = tr("OPT_ON" if raw else "OPT_OFF")
		elif id == "MODE":
			value = tr(value)
		elif id in ["MOUSE_X", "MOUSE_Y"]:
			value = "%.3f°" % raw
		elif id == "FOV":
			value += "°"
		elif id == "FPS_CAP":
			value = tr("OPT_UNLIMITED") if raw == 0 else str(raw)
		else:
			value += "%"
		_button(StringName("OPTION_" + id), tr("OPT_" + id) + "      /      " + value)

func _button(key: StringName, caption := "") -> void:
	var button := Button.new()
	button.set_meta("action", key)
	button.text = caption if not caption.is_empty() else tr(key)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var front := page == Page.TITLE
	button.add_theme_font_override("font", TITLE if front else BODY)
	button.add_theme_font_size_override("font_size", 18 if front or page == Page.PAUSE else 20)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		var lit: bool = state != "normal"
		style.bg_color = Color("193645") if not lit else Color("255163")
		if front:
			style.bg_color = Color("101f28e5") if not lit else Color("f2dfb7")
		style.border_width_left = 4
		style.border_color = Color("3c6472") if not lit else (RED if front else TEAL)
		style.content_margin_left = 21.0
		style.content_margin_right = 12.0
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", TEAL if key == &"ARENA" else WHITE)
	button.add_theme_color_override("font_focus_color", INK if front else TEAL)
	button.add_theme_color_override("font_hover_color", INK if front else TEAL)
	button.add_theme_color_override("font_pressed_color", INK if front else TEAL)
	button.pressed.connect(_select.bind(key))
	button.mouse_entered.connect(_hover.bind(button))
	_buttons.append(button)
	add_child(button)

func _hover(button: Button) -> void:
	if button.visible and button.is_visible_in_tree():
		button.grab_focus()

func _select(key: StringName) -> void:
	if page == Page.MAP and key in [&"MAP_PREV", &"MAP_NEXT"]:
		_act = posmod(_act + (-1 if key == &"MAP_PREV" else 1), _acts)
		display(Page.MAP, session, guide)
		return
	if key == &"LOG_PREV" or key == &"LOG_NEXT":
		journal_index = posmod(journal_index + (-1 if key == &"LOG_PREV" else 1), _log_pages)
		queue_redraw()
		return
	choice.emit(key)

func _layout() -> void:
	_origin = (size * 0.5 - Vector2(484, 304)).round()
	for i in range(_buttons.size()):
		var button := _buttons[i]
		var xy := Vector2(0, 200 + i * 51)
		var dims := Vector2(409, 44)
		match page:
			Page.TITLE:
				xy = Vector2(size.x * 0.074, size.y * 0.249 + 76 + i * 52) - _origin
				dims = Vector2(421, 44)
			Page.JOURNAL:
				xy = Vector2([0, 584, 781][i], 556)
				dims = Vector2(260 if i == 0 else 183, 46)
			Page.MAP:
				var index := _buttons.size() - i
				dims = Vector2(414, 49)
				xy = Vector2(0, 193 + i * 59)
				if index == 1:
					xy.y = 542
				elif _acts > 1 and index <= 3:
					xy = Vector2((3 - index) * 214.0, 480)
					dims.x = 200
			Page.PROFILES:
				xy = Vector2(0, 190 + i * 61)
				dims = Vector2(414, 52)
			Page.COMPLETE:
				xy = Vector2(0, 341 + i * 58)
				dims = Vector2(381, 49)
			Page.LOST:
				xy = Vector2(0, 331 + i * 62)
				dims = Vector2(381, 51)
			Page.OPTIONS, Page.VIDEO, Page.AUDIO, Page.ASSISTS:
				xy = Vector2(499 * floori(i / 6.0), 171 + i % 6 * 60)
				dims = Vector2(469, 49)
			Page.CREDITS: xy = Vector2(0, 548)
		button.size = dims
		button.position = (_origin + xy).round()

func _label(text: String, at: Vector2, px: int, color := WHITE, font: Font = BODY, limit := 968.0) -> void:
	while px > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > limit:
		px -= 1
	draw_string(font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	if not visible or not is_instance_valid(session) or page == Page.TITLE:
		return
	var p := _origin
	draw_rect(Rect2(Vector2.ZERO, size), Color("06121bf2"))
	if page == Page.WHEEL:
		_wheel()
		return
	draw_rect(Rect2(p, Vector2(968, 2)), Color("36515e"))
	draw_rect(Rect2(p, Vector2(124, 3)), TEAL)
	_label(tr("GAME_NAME"), p + Vector2(0, 37), 22, TEAL, TITLE)
	var title := session.stage.to_upper() + "    /    " + tr(V.chapter(session.stage)).to_upper()
	_label(title, p + Vector2(619, 36), 16, MUTED, TITLE, 345)
	_label(tr(HEADS[page]), p + Vector2(0, 116), 56, WHITE, TITLE)
	match page:
		Page.PAUSE:
			_label(tr(guide.title), p + Vector2(0, 165), 22, MUTED)
			_controls(p + Vector2(517, 158))
		Page.JOURNAL: _journal(p)
		Page.COMPLETE: _result(p)
		Page.LOST: _lost(p)
		Page.MAP: _map(p)
		Page.PROFILES: _label(tr("PROFILE_ADVICE"), p + Vector2(0, 157), 19, MUTED)
		Page.CREDITS:
			for i in range(5):
				_label(tr("CREDIT_%d" % i), p + Vector2(0, 202 + i * 54), 21, WHITE if i % 2 == 0 else MUTED)
		Page.OPTIONS, Page.VIDEO, Page.AUDIO, Page.ASSISTS:
			_label(tr("TIP_" + HEADS[page]), p + Vector2(0, 578), 19, MUTED)
	if not profile.status.is_empty() and page != Page.JOURNAL:
		_label(tr(profile.status), p + Vector2(0, 627), 16, RED)

func _controls(p: Vector2) -> void:
	var input := session.input
	var move := tr("KEY_MOVE") if input.pad else " ".join([
		input.binding(&"move_forward"), input.binding(&"move_left"),
		input.binding(&"move_back"), input.binding(&"move_right")])
	var controls := {
		"LOG_WALK": move, "LOG_JUMP": input.binding(&"jump"),
		"LOG_SLIDE": input.binding(&"slide"), "LOG_DASH": input.binding(&"dash"),
		"LOG_SHOOT": input.binding(&"fire") + " / " + input.binding(&"alt_fire"),
		"LOG_SNAP": input.binding(&"snap"), "LOG_PALM": input.binding(&"palm"),
		"LOG_USE": input.binding(&"use"), "LOG_HOOK": input.binding(&"hook"),
		"LOG_SLOT": input.binding(&"wheel") if input.pad else input.binding(&"slot_1") + " – " + input.binding(&"slot_6"),
		"LOG_RESTART": input.binding(&"restart"),
	}
	_label(tr("LOG_CONTROLS"), p, 16, TEAL, TITLE)
	for entry in controls:
		p.y += 33
		draw_line(p + Vector2(0, 10), p + Vector2(439, 10), Color("2d4751"))
		_label(tr(entry), p, 18)
		_label(controls[entry], p + Vector2(290, 0), 16, TEAL, TITLE, 143)
	_label(tr("CHECKPOINT") + "    " + profile.data.checkpoint, p + Vector2(0, 55), 16, GOLD, TITLE)

func _journal(p: Vector2) -> void:
	_label("%02d / %02d" % [journal_index + 1, _log_pages], p + Vector2(780, 108), 22, TEAL, TITLE)
	if journal_index == 0:
		_label(tr(guide.title), p + Vector2(0, 171), 23, TEAL, TITLE)
		for i in range(3):
			var key := "LOG_TIP_%d" % (i + 1) if session.room else "BLITZ_%d" % i
			_label(tr(key), p + Vector2(0, 211 + i * 30), 19)
		_label(tr("LOG_TITLE"), p + Vector2(0, 320), 16, TEAL, TITLE)
		var start := maxi(0, guide.history.size() - 5)
		for i in range(start, guide.history.size()):
			_label(tr(guide.history[i]), p + Vector2(0, 357 + (i - start) * 32), 20, MUTED)
	elif journal_index == 1:
		for i in range(6):
			var pos := p + Vector2(0, 171 + i * 59)
			_label("%02d" % (i + 1), pos, 20, TEAL, TITLE)
			_label(tr("WEAPON_%d" % (i + 1)), pos + Vector2(53, 0), 19, WHITE, TITLE)
			_label(tr("DESC_%d" % (i + 1)), pos + Vector2(259, 0), 18, MUTED, BODY, 706.0)
	elif journal_index < 2 + _files:
		var start := (journal_index - 2) * 8
		_label(tr("ARCHIVE") + "    /    %02d  —  %02d" % [profile.data.finds.size(), V.missions.size()],
				p + Vector2(0, 167), 19, GOLD, TITLE)
		for i in range(start, mini(start + 8, V.missions.size())):
			var id := "Z%02d" % (i + 1)
			var read: bool = id in profile.data.finds
			var y := 216 + (i - start) * 41
			_label(id, p + Vector2(0, y), 18, GOLD if read else MUTED, TITLE)
			_label(tr(id) if read else tr("FILE_MISSING"), p + Vector2(65, y), 19, WHITE if read else MUTED, BODY, 885)
	else:
		var start := (journal_index - 2 - _files) * 10
		_label(tr("LOG_RECORDINGS").to_upper(), p + Vector2(0, 167), 19, TEAL, TITLE)
		for i in range(start, mini(start + 10, _archive.size())):
			_label(tr(_archive[i]), p + Vector2(0, 209 + (i - start) * 34), 19, WHITE, BODY, 951)

func _map(p: Vector2) -> void:
	_label(tr("MAP_HINT"), p + Vector2(0, 159), 19, MUTED)
	var x := p.x + 524
	var caption := tr("ACT_%d" % (_act + 1)).to_upper()
	_label(caption, Vector2(x - 47, p.y + 217), 21, GOLD, TITLE, 467)
	draw_line(Vector2(x - 30, p.y + 272), Vector2(x - 30, p.y + 465), Color("3b5663"), 3)
	for i in range(3):
		var number := 3 * _act + i + 1
		var id := "L%02d" % number
		if not id in V.missions:
			continue
		var y := p.y + 278 + i * 96
		var current: bool = profile.data.checkpoint.begins_with(id)
		var available: bool = id in profile.data.unlocked
		var node := Vector2(x - 30, y - 6)
		draw_circle(node, 12, INK)
		draw_circle(node, 10, TEAL if available else MUTED, false, 3, true)
		if current:
			draw_circle(node, 16, GOLD, false, 2, true)
		if id in profile.data.finished:
			draw_circle(node, 5, TEAL)
		_label(id + "    /    " + (tr(id) if available else tr("LOCKED")), Vector2(x, y),
				19, WHITE if available else MUTED, TITLE, 285)
		if not available:
			continue
		var file := "Z%02d" % number
		_label(tr("FILE_COUNT") + "   " + ("1 / 1" if file in profile.data.finds else "0 / 1"),
				Vector2(x, y + 32), 16, MUTED)
		var category: String = options.values.MODE + ("_ASSIST" if options.assisted() else "")
		var key := profile.result_key(id, category, session.rules.revision)
		if profile.data.records.has(key):
			var record: Dictionary = profile.data.records[key]
			_label("%s    %06d" % [record.rank, record.points], Vector2(x + 309, y), 19, GOLD, TITLE)
		draw_line(Vector2(x, y + 53), Vector2(x + 442, y + 53), Color("36515e"))
	_label(tr("CHECKPOINT") + "   " + profile.data.checkpoint, Vector2(x, p.y + 577), 19, TEAL, TITLE)

func _time(seconds: int) -> String:
	return "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]

func _result(p: Vector2) -> void:
	if grade.is_empty():
		return
	var id := V.chapter(session.stage)
	var spec: Dictionary = V.missions[id]
	_label(id + "    /    " + tr(id), p + Vector2(0, 171), 24, TEAL, TITLE)
	_label(grade.rank, p + Vector2(0, 303), 142, GOLD, TITLE)
	_label("%d / 100" % grade.total, p + Vector2(146, 247), 32, WHITE, TITLE)
	_label(tr("WITH_HELP" if session.assisted else session.difficulty), p + Vector2(146, 284), 18, MUTED, TITLE)
	var x := p.x + 439
	var fields := [tr("SCORE"), tr("TIME"), tr("HURT"), tr("DEATHS")]
	var values := ["%d / %d" % [grade.points, spec.goal], _time(ceili(grade.elapsed / 60.0)) + " / " + _time(spec.seconds),
			str(grade.wounds), str(grade.deaths)]
	for i in range(fields.size()):
		_label(fields[i], Vector2(x, p.y + 172 + i * 40), 19, MUTED)
		_label(values[i], Vector2(x + 273, p.y + 172 + i * 40), 20, WHITE, TITLE)
	_label("K   " + tr("K_" + id), Vector2(x, p.y + 348), 17, TEAL if grade.special else MUTED, BODY, 506)
	_label(tr("ARCHIVE") + "   %d / %d       R   %d / %d" % [profile.data.finds.size(), V.missions.size(), profile.data.brakes.size(), _trials.size()], Vector2(x, p.y + 387), 18, GOLD)
	var i := 0
	for line: String in V.decks[session.stage].get("outro", []):
		_label(tr(line), Vector2(x, p.y + 448 + i * 37), 17, WHITE, BODY, 512)
		i += 1

func _lost(p: Vector2) -> void:
	if session.stage == "FREE":
		var score := session.operation.director.finished_waves
		_label(tr("CLEARED_COUNT") + "    %d" % score, p + Vector2(0, 177), 25, RED, TITLE)
		_label(tr("SCORE") + "    %d" % session.meter.points, p + Vector2(0, 217), 20)
	else:
		_label(tr("CAUSE_%d" % session.cause), p + Vector2(0, 195), 27, RED, TITLE)
	_label(tr("TIP_%d" % session.cause), p + Vector2(0, 263), 22, WHITE)

func _wheel() -> void:
	var chosen := wheel_slot()
	var center := size * 0.5
	var slots := session.weapon.available
	for i in range(slots.size()):
		var point := center + Vector2.UP.rotated(TAU * i / slots.size()) * 216
		var lit := slots[i] == chosen
		draw_circle(point, 83, TEAL if lit else INK, true, -1, true)
		draw_circle(point, 83, TEAL, false, 2, true)
		_label(str(slots[i]), point - Vector2(12, 6), 36, INK if lit else TEAL, TITLE)
		var nameplate := tr("WEAPON_%d" % slots[i])
		var pixels := TITLE.get_string_size(nameplate, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_label(nameplate, point + Vector2(-pixels * 0.5, 26), 16, INK if lit else WHITE, TITLE)
	_label(tr("TACTICAL"), center - Vector2(103, -8), 22, WHITE, TITLE)
