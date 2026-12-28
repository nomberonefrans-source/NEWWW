extends Node
## Smoke-test the shipped root, InputMap, pausable processing and restart ownership.

const MAIN := preload("res://app/main.tscn")
const EMPTY := preload("res://tests/empty.tscn")
var failures := 0
var checks := 0
var main
var frames := 0

func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | ", note)

func _process(_dt: float) -> void:
	frames += 1
	if frames >= 1200:
		printerr("FAIL | boot timeout")
		get_tree().quit(1)

func _button(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	get_viewport().push_input(event)

func _tap(key: Key) -> void:
	_button(key, true)
	_button(key, false)

func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame

func _ready() -> void:
	var version := Engine.get_version_info()
	_check(version.major == 4 and version.minor == 6 and version.patch == 3, "Godot 4.6.3")
	_check(Engine.physics_ticks_per_second == 60, "60 Hz")
	_check(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics", "Jolt")
	_check(tr("DO_SEND") == "Сорви нить", "Russian translation")
	for i in range(2):
		var blank := EMPTY.instantiate()
		add_child(blank)
		await _frames(2)
		blank.free()
	main = MAIN.instantiate()
	main.boot_to_menu = false
	main.options.path = "user://boot_test_empty.cfg"
	main.profile.folder = "user://boot_test"
	add_child(main)
	await _frames(4)
	var initial := get_tree().get_node_count()
	var initial_cues: int = main.game.cue.get_connections().size()
	_check(main.game.tick > 0 and main.game.hero.camera.current, "main scene running")
	_check(main.sounds.clips.size() >= 12, "effects loaded")
	for clip: AudioStreamWAV in main.sounds.clips.values():
		_check(clip.data.size() > 0 and clip.get_length() > 0.01, "valid WAV")
	for bus in ["Music", "Machinery", "Weapon", "Threat", "Voice", "UI", "Ambience"]:
		_check(AudioServer.get_bus_index(bus) >= 1, bus)
	_check(AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "master limiter")
	_button(KEY_SHIFT, true)
	await _frames(2)
	_check(main.game.hero.stock == 1, "dash action reaches motor")
	_tap(KEY_ESCAPE)
	var pause_at: int = main.game.tick
	var position: Vector3 = main.game.hero.global_position
	await _frames(12)
	_check(get_tree().paused and main.game.tick == pause_at and main.game.hero.global_position == position, "pause freezes dash")
	_button(KEY_SHIFT, false)
	_tap(KEY_TAB)
	_check(main.sheet.page == PauseSheet.Page.JOURNAL and main.game.tick == pause_at, "journal while paused")
	_tap(KEY_TAB)
	_check(main.sheet.page == PauseSheet.Page.PAUSE, "journal returns to pause")
	_tap(KEY_ESCAPE)
	await _frames(14)
	_check(not get_tree().paused and main.game.hero.stock == 1 and main.game.field.active.size() == 1, "no stale dash")
	_tap(KEY_TAB)
	var frozen_tick: int = main.game.tick
	await _frames(10)
	_check(get_tree().paused and main.game.tick == frozen_tick, "journal freezes simulation")
	_tap(KEY_TAB)
	_button(KEY_SHIFT, true)
	main.get_window().focus_exited.emit()
	_button(KEY_SHIFT, false)
	_check(get_tree().paused and main.sheet.page == PauseSheet.Page.PAUSE, "focus loss pauses")
	_tap(KEY_ESCAPE)
	await _frames(3)
	_check(main.game.hero.stock == 1, "lost focus clears edges")
	_button(KEY_T, true)
	await _frames(19)
	_check(main.generation == 1, "short restart hold")
	await _frames(14)
	_button(KEY_T, false)
	_check(main.generation == 2 and main.game.hero.stock == 2, "hold T reloads once")
	_check(main.game.field.active.is_empty() and main.game.shots.shots.is_empty(), "no stale objects")
	for i in range(30):
		var old: WeakRef = weakref(main.game)
		main.restart()
		await _frames(3)
		_check(not old.get_ref(), "old run released: %d" % i)
		_check(initial == get_tree().get_node_count(), "node count: %d" % i)
		_check(initial_cues == main.game.cue.get_connections().size(), "subscriptions: %d" % i)
	_check(main.generation == 32, "one generation per restart")
	print("M0 + T15 (scene only) | 30 reloads | nodes=%d | cue listeners=%d | %d checks | %d failed" % [
			initial, initial_cues, checks, failures])
	get_tree().quit(1 if failures else 0)
