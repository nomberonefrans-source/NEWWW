extends Node
## Exercise the shipping menu, its real actions and deferred room replacement.
## A separate voyage test drives the geometry, here completion is a fixture.

const MAIN := preload("res://app/main.tscn")
const Page := PauseSheet.Page
const V := preload("res://data/voyage.tres")
var main
var body: PauseSheet
var failures := 0
var checks := 0
var sample := ""

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | flow | ", label)

func _press(key: StringName) -> void:
	for button: Button in body._buttons:
		if button.get_meta("action") == key and button.visible:
			button.pressed.emit()
			return
	_check(false, "missing button %s in %d" % [key, body.page])

func _send(key: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = key
	event.pressed = down
	get_viewport().push_input(event)

func _tap(key: StringName) -> void:
	_send(key, true)
	_send(key, false)

func _frames(n := 3) -> void:
	for i in range(n):
		await get_tree().process_frame

func _running(room: String) -> void:
	await _frames()
	_check(main.game.stage == room and not get_tree().paused and main.game.tick > 0, "active " + room)
	_check(main.slot.get_child_count() == 1 and main.game.generation == main.generation, "generation " + room)
	_check(main.game.hero.camera.current and main.hud.visible and not body.visible, "camera + HUD " + room)

func _open_test_root() -> void:
	main = MAIN.instantiate()
	main.profile.folder = sample
	main.options.path = sample + "/settings.cfg"
	add_child(main)
	body = main.sheet
	await _frames()
	_check(get_tree().paused and body.page == Page.TITLE and main.game.tick == 0, "fresh boot")

func _close_test_root() -> void:
	main.free()
	await _frames(2)

func _ready() -> void:
	sample = "user://flow_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(sample)
	await _open_test_root()
	_press(&"OPTIONS")
	_press(&"AUDIO")
	_press(&"OPTION_Music")
	_check(body.page == Page.AUDIO and main.options.values.Music == 80, "music level")
	_check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) < -1.0, "live mixer")
	_press(&"BACK")
	_press(&"VIDEO")
	_press(&"OPTION_FPS_CAP")
	_press(&"OPTION_FOV")
	_check(main.options.values.FPS_CAP == 60 and main.game.rules.horizontal_fov == 112, "video options")
	_press(&"BACK")
	_press(&"ASSISTS")
	_press(&"OPTION_SPEED")
	_press(&"OPTION_IMMORTAL")
	_press(&"BACK")
	_press(&"BACK")
	_press(&"STORY")
	await _running("L01A")
	_check(main.game.assisted and main.game.rules.invincible, "assist marks run")
	var start: int = main.game.tick
	await _frames(100)
	_check(main.game.tick - start == 90, "90% complete-tick skipping")
	_tap(&"pause")
	_press(&"OPTIONS")
	_press(&"DEFAULTS")
	_press(&"BACK")
	_check(main.game.assisted and not main.game.rules.invincible and main.game.speed_percent == 100, "sticky flag")
	_press(&"RESUME")
	main.game.meter.points = 155
	main.game.suit.hp = 74
	main.game.finish()
	await _running("L01B")
	_check(main.profile.data.opened and main.game.meter.points == 155 and main.game.suit.hp == 75, "carry points, station raises 74 to 75")
	main.game.meter.points = 465
	main.game.suit.hp = 20
	main.game.meter.wounds = 3
	main.game.suit.hp = 0
	main.game.defeated.emit()
	_check(body.page == Page.LOST and main.game.meter.deaths == 1, "defeat")
	_press(&"RETRY")
	await _running("L01B")
	_check(main.game.meter.points == 155 and main.game.suit.hp == 75, "retry rolls back HP and room points")
	_check(main.game.meter.deaths == 1 and main.game.meter.wounds == 3, "penalties persist")
	main.game.finish()
	await _running("L01C")
	main.game.finish()
	_check(body.page == Page.COMPLETE and main.profile.data.checkpoint == "L02A", "first result")
	_check(main.profile.data.records.has(main.profile.result_key("L01", "WATCH_ASSIST", main.game.rules.revision)), "assist record")
	_press(&"NEXT_MISSION")
	await _running("L02A")
	_check(not main.game.assisted and main.game.meter.points == 0, "new chapter, new attempt")
	main.game.finish()
	await _running("L02B")
	main.game.weapon.equip(1, main.game.tick)
	main.game.suit.hp = 31
	main.game.meter.points = 400
	var elapsed: int = main.game.meter.elapsed
	main.game.travel.emit("R1")
	await _running("R1")
	main.game.found.emit("R1")
	_tap(&"pause")
	_press(&"TRIAL_BACK")
	await _running("L02B")
	_check(main.game.cleared and main.game.arena.opened and main.game.suit.hp == 31, "trial exit restores parent")
	_check(main.game.meter.points == 400 and main.game.meter.elapsed <= elapsed + 4 and
			main.game.weapon.slot == 1, "trial excludes elapsed time, restores tool")
	_tap(&"arena")
	await _running("FREE")
	_check(main.game.weapon.available.size() == 6 and main.game.hero.hook != null, "arena loadout")
	for index in range(1, 7):
		_tap(StringName("slot_%d" % index))
		await _frames()
		_check(main.game.weapon.slot == index, "slot %d" % index)
	_send(&"wheel", true)
	_check(body.page == Page.WHEEL and get_tree().paused, "wheel freezes game")
	Input.action_press(&"look_up")
	_send(&"wheel", false)
	Input.action_release(&"look_up")
	_check(main.game.weapon.slot == 1 and not get_tree().paused, "wheel selected")
	_tap(&"journal")
	_press(&"LOG_NEXT")
	_press(&"LOG_NEXT")
	_check(body.journal_index == 2, "archive opens")
	_press(&"BACK")
	_tap(&"pause")
	_press(&"STORY")
	await _running("L02B")
	_check(main.game.cleared and main.game.arena.opened and main.game.suit.hp == 31, "free fight isolated")
	_tap(&"pause")
	_press(&"HOME")
	_press(&"PROFILES")
	_press(&"PROFILE_2")
	_press(&"MAP")
	_press(&"GO_L01A")
	await _running("L01A")
	_check(main.profile.data.checkpoint == "L01A" and not main.profile.data.revision, "previous world cannot write to different slot")
	_tap(&"pause")
	_press(&"HOME")
	_press(&"PROFILES")
	_press(&"PROFILE_1")
	_press(&"MAP")
	_press(&"GO_L01A")
	await _running("L01A")
	main.game.found.emit("Z01")
	main.game.finish()
	await _running("L01B")
	_check(main.profile.data.checkpoint == "L02B", "map cannot move checkpoint")
	_tap(&"pause")
	_press(&"HOME")
	await _close_test_root()
	await _open_test_root()
	_check(main.profile.data.checkpoint == "L02B" and "R1" in main.profile.data.brakes and "Z01" in main.profile.data.finds, "profile after relaunch")
	_press(&"STORY")
	await _running("L02B")
	_check(main.game.cleared and main.game.arena.opened and main.game.suit.hp == 31, "trial state survives restart")
	await _close_test_root()
	for file in DirAccess.get_files_at(sample):
		DirAccess.remove_absolute(sample.path_join(file))
	DirAccess.remove_absolute(sample)
	print("FLOW | main, options, deaths, results, trial, wheel, slots and relaunch | %d checks | %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)
