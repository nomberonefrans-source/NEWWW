class_name GameOptions
extends RefCounted
## Only validated scalar preferences are persisted. An attempt remembers if
## help was ever enabled, even when it is turned off before the exit.

const MODES := ["RAID", "WATCH", "STORM"]
const BUSES := ["Master", "Music", "Weapon", "Threat", "Machinery", "Voice", "Ambience", "UI"]
const CHOICES := {
	"FOV": [80, 88, 96, 104, 112, 120],
	"MOUSE_X": [0.045, 0.060, 0.075, 0.090, 0.105, 0.12, 0.15, 0.18, 0.24],
	"MOUSE_Y": [0.045, 0.060, 0.075, 0.090, 0.105, 0.12, 0.15, 0.18, 0.24],
	"INVERT_X": [false, true], "INVERT_Y": [false, true],
	"VSYNC": [true, false], "FPS_CAP": [0, 60, 120, 144, 165, 240, 360, 500],
	"SUBS": [true, false], "SWAY": [true, false], "FLASH": [true, false],
	"UI_SCALE": [75, 90, 100, 115, 130, 145, 160],
	"RAPID": [false, true], "SPEED": [100, 90, 80, 70],
	"PARRY_PLUS": [false, true], "IMMORTAL": [false, true], "AUTO_F": [false, true],
	"MODE": MODES, "SHADOWS": [true, false], "STATS": [false, true],
	"SUB_BG": [100, 75, 50, 25, 0],
}
const GAIN := [100, 80, 60, 40, 20, 0]
var values := {}
var slot := 1
var path: String
var saved := true

func _init(file := "user://settings.cfg") -> void:
	path = file
	reset()

func reset() -> void:
	for key: String in CHOICES:
		values[key] = CHOICES[key][0]
	for bus in BUSES:
		values[bus] = 100
	values.MODE = "WATCH"
	values.UI_SCALE = 100
	values.FOV = 104
	values.MOUSE_X = 0.09
	values.MOUSE_Y = 0.09

func read() -> void:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) == OK:
		for key in values:
			var value: Variant = file.get_value("options", key, values[key])
			if value in CHOICES.get(key, GAIN):
				values[key] = value
		var index: Variant = file.get_value("profile", "slot", 1)
		if index is int and index in [1, 2, 3]:
			slot = index
	apply_system()

func save() -> void:
	var file := ConfigFile.new()
	for key in values:
		file.set_value("options", key, values[key])
	file.set_value("profile", "slot", slot)
	saved = file.save(path) == OK

func rotate(key: String, direction := 1) -> void:
	var list: Array = CHOICES.get(key, GAIN)
	values[key] = list[posmod(list.find(values[key]) + direction, list.size())]
	apply_system()
	save()

func assisted() -> bool:
	return values.SPEED != 100 or values.PARRY_PLUS or values.IMMORTAL or values.AUTO_F

func apply_system() -> void:
	for bus: String in BUSES:
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		var factor: float = values[bus] / 100.0
		AudioServer.set_bus_mute(index, factor == 0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.001, factor)))
	if DisplayServer.get_name() != "headless":
		var expected := DisplayServer.VSYNC_ENABLED if values.VSYNC else DisplayServer.VSYNC_DISABLED
		if expected != DisplayServer.window_get_vsync_mode():
			DisplayServer.window_set_vsync_mode(expected)
		Engine.max_fps = values.FPS_CAP

func apply(session: GameSession) -> void:
	var rules := session.rules
	rules.horizontal_fov = values.FOV
	rules.invert_x = values.INVERT_X
	rules.invert_y = values.INVERT_Y
	rules.mouse_degrees = Vector2(values.MOUSE_X, values.MOUSE_Y)
	rules.palm_ticks = rules.assist_parry if values.PARRY_PLUS else GameSession.WATCH.palm_ticks
	rules.invincible = values.IMMORTAL
	rules.auto_return = values.AUTO_F
	rules.restart_hold = 1 if values.RAPID else GameSession.WATCH.restart_hold
	session.assisted = session.assisted or assisted()
	session.speed_percent = values.SPEED
	session.hero.camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(rules.horizontal_fov * 0.5)) * 9.0 / 16.0))
	if session.arena and session.arena.free_mode:
		for node in session.arena.get_children():
			if node is DirectionalLight3D:
				node.shadow_enabled = values.SHADOWS
