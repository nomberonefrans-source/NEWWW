class_name PauseSheet
extends Control

enum Page { GAME, PAUSE, JOURNAL, LOST, COMPLETE }
signal choice(action: StringName)
const TITLE := preload("res://third_party/fonts/RussoOne-Regular.ttf")
const BODY := preload("res://third_party/fonts/IBMPlexSans-Medium.ttf")
const WHITE := Color("f4f8f5")
const TEAL := Color("62eadc")
const MUTED := Color("abc2c7")
const INK := Color("0b1e2a")

var page := Page.GAME
var session: GameSession
var guide: LessonGuide
var _buttons: Array[Button] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	hide()

func display(which: Page, game: GameSession, help: LessonGuide) -> void:
	session = game
	guide = help
	page = which
	for button in _buttons:
		button.hide()
		button.queue_free()
	_buttons.clear()
	visible = page != Page.GAME
	if not visible:
		return
	if page == Page.JOURNAL:
		_button(&"BACK")
	elif page == Page.PAUSE:
		_button(&"RESUME")
		_button(&"JOURNAL_TOGGLE")
		_button(&"RETRY")
		_button(&"MUTED" if AudioServer.is_bus_mute(0) else &"MUTE")
		_button(&"EXIT")
	else:
		_button(&"RETRY")
		_button(&"EXIT")
	_layout()
	_buttons[0].grab_focus()
	queue_redraw()

func _button(key: StringName) -> void:
	var button := Button.new()
	button.text = tr(key)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", BODY)
	button.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("193645") if state == "normal" else Color("255163")
		style.border_width_left = 4
		style.border_color = Color("3c6472") if state == "normal" else TEAL
		style.content_margin_left = 24.0
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_color_override("font_focus_color", TEAL)
	button.add_theme_color_override("font_hover_color", TEAL)
	button.pressed.connect(_select.bind(key))
	_buttons.append(button)
	add_child(button)

func _select(key: StringName) -> void:
	if key == &"MUTE" or key == &"MUTED":
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		display(Page.PAUSE, session, guide)
		_buttons[3].grab_focus()
		return
	choice.emit(key)

func _layout() -> void:
	var origin := (size * 0.5 - Vector2(474, 291)).round()
	for i in range(_buttons.size()):
		var button := _buttons[i]
		button.size = Vector2(391, 54)
		button.position = origin + Vector2(0, 211 + i * 65)
		if page == Page.JOURNAL:
			button.position = origin + Vector2(0, 552)
		if page in [Page.COMPLETE, Page.LOST]:
			button.position = origin + Vector2(0, 370 + i * 64)

func _label(text: String, at: Vector2, px: int, color := WHITE, font: Font = BODY) -> void:
	draw_string(font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw() -> void:
	if not visible or not is_instance_valid(session):
		return
	var p := (size * 0.5 - Vector2(474, 291)).round()
	draw_rect(Rect2(Vector2.ZERO, size), Color("06121be8"))
	draw_rect(Rect2(p, Vector2(948, 2)), Color("36515e"))
	draw_rect(Rect2(p, Vector2(117, 3)), TEAL)
	_label(tr("GAME_NAME"), p + Vector2(0, 37), 22, TEAL, TITLE)
	_label(tr("LEVEL_HEADER"), p + Vector2(648, 36), 17, MUTED, TITLE)
	var heading: String = ["", "PAUSE", "JOURNAL", "GAME_OVER", "COMPLETED"][page]
	_label(tr(heading), p + Vector2(0, 125), 56, WHITE, TITLE)
	match page:
		Page.PAUSE:
			_label(tr(guide.title), p + Vector2(0, 170), 22, MUTED)
			_controls(p + Vector2(531, 205))
		Page.JOURNAL:
			_journal(p)
		Page.COMPLETE:
			_label(tr("RECAP_MANUAL" if session.receiver.bypassed else "RECAP_SUCCESS"), p + Vector2(0, 197), 28, TEAL, TITLE)
			_label(tr("RECAP_CAUGHT") + "     " + str(session.caught), p + Vector2(0, 251), 23)
			_label(tr("RECAP_TRAINING"), p + Vector2(0, 294), 21, MUTED)
		Page.LOST:
			var fell := session.hero.global_position.y < -6
			_label(tr("RECAP_FALL" if fell else "RECAP_RUNNER"), p + Vector2(0, 200), 26, Color("ff9a79"), TITLE)
			_label(tr("DEATH_FALL" if fell else "DEATH_ADVICE"), p + Vector2(0, 264), 22)
	if page != Page.JOURNAL:
		_label(tr("TAGLINE"), p + Vector2(0, 591), 15, MUTED, TITLE)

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
		"LOG_USE": input.binding(&"use"), "LOG_RESTART": input.binding(&"restart"),
	}
	_label(tr("LOG_CONTROLS"), p, 16, TEAL, TITLE)
	for entry in controls:
		p.y += 36
		draw_line(p + Vector2(0, 11), p + Vector2(411, 11), Color("2d4751"))
		_label(tr(entry), p, 18)
		_label(controls[entry], p + Vector2(276, 0), 16, TEAL, TITLE)

func _journal(p: Vector2) -> void:
	_label(tr(guide.title), p + Vector2(0, 178), 23, TEAL, TITLE)
	for i in range(3):
		_label(tr("LOG_TIP_%d" % (i + 1)), p + Vector2(0, 217 + i * 30), 19)
	_label(tr("LOG_TITLE"), p + Vector2(0, 339), 16, TEAL, TITLE)
	for i in range(guide.history.size()):
		_label(tr(guide.history[i]), p + Vector2(0, 375 + i * 32), 20, MUTED)
