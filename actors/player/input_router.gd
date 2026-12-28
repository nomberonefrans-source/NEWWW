class_name InputRouter
extends RefCounted

const BUTTONS: Array[StringName] = [
	&"dash", &"jump", &"slide", &"snap", &"fire", &"alt_fire", &"use", &"palm", &"restart",
	&"slot_1", &"slot_2", &"slot_3", &"slot_4", &"slot_5", &"slot_6", &"hook", &"previous", &"next",
]
const PAD_NAMES := {
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_A: "A", JOY_BUTTON_B: "B",
	JOY_BUTTON_Y: "Y", JOY_BUTTON_X: "X", JOY_BUTTON_DPAD_DOWN: "↓",
	JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→", JOY_BUTTON_DPAD_UP: "↑",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View",
}

var pad := false
var rules: Ruleset
var _motion := Vector2.ZERO
var _held := {}
var _pressed := {}
var _released := {}
var _last: CommandFrame

func _init(config: Ruleset) -> void:
	rules = config

func clear() -> void:
	_held.clear()
	_pressed.clear()
	_released.clear()
	_motion = Vector2.ZERO
	_last = null

func collect(event: InputEvent, captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) -> void:
	if event is InputEventMouseMotion:
		if captured:
			_motion += event.screen_relative
			pad = false
		return
	if event.is_echo():
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadButton or absf(event.axis_value) > rules.stick_deadzone:
			pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	for action in BUTTONS:
		if event.is_action_pressed(action) and not _held.has(action):
			if action.begins_with("slot_"):
				for other: StringName in _pressed.keys():
					if other.begins_with("slot_"):
						_pressed.erase(other)
			_pressed[action] = true
			# Scroll wheels can emit repeated press-only packets.
			if not (event is InputEventMouseButton and action in [&"next", &"previous"]):
				_held[action] = true
		elif event.is_action_released(action) and _held.has(action):
			_released[action] = true
			_held.erase(action)

func consume(tick: int) -> CommandFrame:
	if _last and _last.tick == tick:
		return _last
	var frame := CommandFrame.new(tick)
	frame.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back", rules.stick_deadzone)
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down", rules.stick_deadzone)
	stick = stick.normalized() * pow(stick.length(), rules.stick_curve)
	var degrees := _motion * rules.mouse_degrees + stick * rules.stick_degrees / Engine.physics_ticks_per_second
	frame.look = Vector2(deg_to_rad(degrees.x), deg_to_rad(degrees.y))
	if rules.invert_x:
		frame.look.x *= -1.0
	if rules.invert_y:
		frame.look.y *= -1.0
	frame.held = _held.duplicate()
	frame.pressed = _pressed
	frame.released = _released
	_motion = Vector2.ZERO
	_pressed = {}
	_released = {}
	_last = frame
	return frame

func binding(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if pad:
			if event is InputEventJoypadButton:
				return PAD_NAMES.get(event.button_index, event.as_text())
			if event is InputEventJoypadMotion:
				match event.axis:
					JOY_AXIS_TRIGGER_RIGHT: return "RT"
					JOY_AXIS_TRIGGER_LEFT: return "LT"
					JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "LS"
					_: return "RS"
		elif event is InputEventMouseButton:
			return tr("KEY_PRIMARY") if event.button_index == MOUSE_BUTTON_LEFT else tr("KEY_SECONDARY")
		elif event is InputEventKey:
			var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
			return tr("KEY_SPACE") if key == KEY_SPACE else OS.get_keycode_string(key)
	return "—"
