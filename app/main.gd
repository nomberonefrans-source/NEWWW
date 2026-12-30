extends Node
## Owns one world generation. Every transition freezes inputs immediately and
## replaces the level, including its effects and connections, on the deferred call.

const V := preload("res://data/voyage.tres")
const Page := PauseSheet.Page
@export var boot_to_menu := true
@onready var game: GameSession = $GameSession
@onready var slot: Node3D = $WorldSlot
@onready var lens: ColorRect = $Interface/Lens
@onready var hud: Visor = $Interface/Visor
@onready var sheet: PauseSheet = $Transition/PauseSheet
@onready var sounds: Foley = $Foley

var profile := ProfileStore.new()
var options := GameOptions.new()
var guide: LessonGuide
var machines: Machinery
var rigs: RigArt
var instruments: Instruments
var effects: CombatView
var helm: Helm
var generation := 0
var checkpoint := {}
var trial_origin := {}
var _pending := false
var _parent := Page.GAME
var _return_page := Page.GAME
var _active := false
var _death_counted := false
var _replay := false
var _remember_trial := false

func _ready() -> void:
	Input.use_accumulated_input = false
	sheet.choice.connect(_menu)
	get_window().focus_exited.connect(_focus_lost)
	get_window().min_size = Vector2i(800, 450)
	options.read()
	profile.open(options.slot)
	sheet.profile = profile
	sheet.options = options
	hud.options = options
	_start("L01A", {}, Page.TITLE if boot_to_menu else Page.GAME)

func _start(id := "L01A", entry: Dictionary = {}, page := Page.GAME) -> void:
	if generation > 0:
		game.level.free()
		game.free()
		game = GameSession.new()
		game.name = "GameSession"
		game.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(game)
	generation += 1
	_pending = false
	_active = page == Page.GAME
	_death_counted = false
	checkpoint = entry.duplicate(true)
	checkpoint["finds"] = profile.data.finds.duplicate()
	if not checkpoint.has("mode") or not checkpoint.has("meter") or checkpoint.meter.is_empty():
		checkpoint["mode"] = options.values.MODE
	if not checkpoint.has("meter"):
		checkpoint["meter"] = {}
	game.setup(slot, generation, profile.data.opened, id, checkpoint)
	machines = null
	rigs = null
	if game.room:
		DockArt.new().build(game.room)
		machines = Machinery.new()
		machines.build(game.room)
	else:
		DeckArt.new().build(game.arena)
		rigs = RigArt.new()
		rigs.build(game)
	options.apply(game)
	instruments = Instruments.new()
	instruments.build(game.hero)
	helm = Helm.new()
	helm.build(game)
	effects = CombatView.new()
	effects.build(game)
	guide = LessonGuide.new()
	guide.attach(game)
	lens.attach(game, options)
	hud.attach(game, guide)
	sounds.attach(game)
	game.updated.connect(_present)
	game.cue.connect(_cue)
	game.weapon.fired.connect(_fire)
	game.restart_requested.connect(restart)
	game.completed.connect(_complete)
	game.defeated.connect(_defeat)
	game.travel.connect(_visit)
	game.found.connect(_found)
	_open(page)
	_present()
	game.level.reset_physics_interpolation()

func _request(id: String, entry: Dictionary = {}, page := Page.GAME) -> void:
	if _pending or not V.valid(id):
		return
	_pending = true
	game.auto_step = false
	game.input.clear()
	_start.call_deferred(id, entry, page)

func _present() -> void:
	instruments.sync(game, options.values.SWAY, options.values.FLASH)
	if machines:
		machines.sync(game)
	if rigs:
		rigs.sync()
	effects.sync(options.values.FLASH)
	guide.advance()
	lens.sync(guide)
	helm.sync(options)
	hud.issue = profile.status if options.saved else "SETTINGS_IO"
	hud.queue_redraw()
	var hero := game.hero
	sounds.advance(game.tick, hero.grounded and hero.velocity.length() > 3.0 and hero.dash_left == 0, game.tick < guide.subtitle_until)

func _cue(event: StringName, _at: Vector3) -> void:
	if event == &"dash":
		instruments.dash(game.tick)

func _fire(_point: Vector3, _normal: Vector3) -> void:
	instruments.kick(game.tick)

func _open(page: PauseSheet.Page) -> void:
	var blocked := page != Page.GAME
	game.input.clear()
	game.held_restart = 0
	if not blocked:
		get_viewport().gui_release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if blocked else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = blocked
	hud.visible = not blocked
	lens.visible = not blocked and options.values.POST
	hud.issue = profile.status if options.saved else "SETTINGS_IO"
	sheet.display(page, game, guide)

func _focus_lost() -> void:
	if sheet.page in [Page.GAME, Page.WHEEL] and not _pending:
		_open(Page.PAUSE)

func _story_state(include_progress: bool) -> Dictionary:
	var snapshot: Dictionary = game.meter.snapshot() if include_progress else checkpoint.meter.duplicate(true)
	snapshot["elapsed"] = game.meter.elapsed
	snapshot["wounds"] = game.meter.wounds
	snapshot["deaths"] = game.meter.deaths
	var hp: int = game.suit.hp if include_progress else int(checkpoint.get("hp", game.rules.max_hp))
	var valves: Array[String] = []
	if not include_progress and game.stage == "L05C":
		for code: String in game.operation.steps:
			if game.operation.used.has(code):
				valves.append(code)
	return {"valves": valves, "meter": snapshot, "hp": hp, "assisted": game.assisted, "mode": game.difficulty,
		"returned": "" if include_progress else checkpoint.get("returned", ""), "slot": game.weapon.slot,
		"issued": not include_progress and V.grant(game.stage) in game.weapon.available}

func _stash() -> void:
	if not _active or _pending or game.finished or _replay or game.tick == 0:
		return
	if game.stage == "FREE":
		_free_result()
	elif game.stage.begins_with("L"):
		profile.heard(guide.history)
		profile.checkpoint(game.stage, _story_state(false))

func _free_result() -> void:
	var wave := game.operation.director
	profile.wave(wave.finished_waves, game.score, wave.seed_value, game.rules.revision)

func _found(id: String) -> void:
	profile.remember(id)

func _visit(id: String) -> void:
	if _pending:
		return
	trial_origin = _story_state(true)
	trial_origin["returned"] = id
	profile.heard(guide.history)
	if not _replay:
		profile.checkpoint(game.stage, trial_origin)
	trial_origin["stage"] = game.stage
	_remember_trial = true
	_request(id)

func _leave_trial() -> void:
	if _remember_trial:
		_remember_trial = false
		_request(trial_origin.stage, trial_origin)
	else:
		_open(Page.TITLE)

func _complete() -> void:
	if game.arena and game.arena.trial:
		_leave_trial()
		return
	profile.heard(guide.history)
	var next := V.next(game.stage)
	if not next.is_empty():
		var state := _story_state(true)
		if not _replay:
			profile.checkpoint(next, state)
		_request(next, state)
		return
	sheet.grade = V.result(game.stage, game.meter)
	var category := game.difficulty + ("_ASSIST" if game.assisted else "")
	if not _replay:
		profile.finish(game.stage, sheet.grade, category, game.rules.revision)
	else:
		# Record a map replay without replacing the ongoing campaign checkpoint.
		profile.record(game.stage, sheet.grade, category, game.rules.revision)
		profile.commit()
	_open(Page.COMPLETE)

func _defeat() -> void:
	if _death_counted:
		return
	_death_counted = true
	game.meter.deaths += 1
	_stash()
	_open(Page.LOST)

func restart() -> void:
	if _pending:
		return
	var state := checkpoint.duplicate(true)
	if game.stage.begins_with("L"):
		profile.heard(guide.history)
		state.merge(_story_state(false), true)
	_request(game.stage, state)

func _resume_story() -> void:
	if _active and game.stage == "FREE":
		_stash()
	_replay = false
	_remember_trial = false
	_request(profile.data.checkpoint, profile.data.run)

func _arena() -> void:
	_stash()
	_replay = false
	_remember_trial = false
	_request("FREE", {"seed": V.free_seed})

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_stash()

func _home() -> void:
	_stash()
	_active = false
	_remember_trial = false
	_open(Page.TITLE)

func _go_map(id: String) -> void:
	if not V.valid(id):
		return
	if id.begins_with("L") and V.chapter(id) not in profile.data.unlocked:
		return
	if V.trials(id) and not profile.trial_available(id):
		return
	_stash()
	_remember_trial = false
	_replay = true
	_request(id)

func _journal() -> void:
	if sheet.page == Page.JOURNAL:
		_open(_parent)
	elif sheet.page in [Page.GAME, Page.PAUSE, Page.TITLE, Page.LOST, Page.COMPLETE]:
		_parent = sheet.page
		sheet.journal_index = 0
		_open(Page.JOURNAL)

func _settings() -> void:
	options.apply(game)
	lens.configure()
	instruments.sync(game, options.values.SWAY, options.values.FLASH)
	helm.sync(options)
	hud.queue_redraw()
	sheet.refresh()

func _menu(action: StringName) -> void:
	if _pending:
		return
	var code := String(action)
	if code.begins_with("GO_"):
		_go_map(code.substr(3))
		return
	if code.begins_with("OPTION_"):
		options.rotate(code.substr(7))
		_settings()
		return
	if code.begins_with("PROFILE_"):
		var index := code.right(1).to_int()
		if index in [1, 2, 3]:
			profile.open(index)
			options.slot = index
			options.save()
			_open(Page.TITLE)
		return
	match action:
		&"RESUME": _open(Page.GAME)
		&"HOME": _home()
		&"STORY": _resume_story()
		&"ARENA": _arena()
		&"JOURNAL_TOGGLE": _journal()
		&"TRIAL_BACK": _leave_trial()
		&"RETRY": restart()
		&"REPLAY": _go_map(V.chapter(game.stage) + "A")
		&"NEXT_MISSION": _resume_story()
		&"MAP", &"OPTIONS", &"PROFILES", &"CREDITS":
			_return_page = sheet.page
			_open(Page[action])
		&"AUDIO", &"ASSISTS", &"VIDEO": _open(Page[action])
		&"BACK":
			if sheet.page == Page.JOURNAL:
				_open(_parent)
			elif sheet.page in [Page.AUDIO, Page.ASSISTS, Page.VIDEO]:
				_open(Page.OPTIONS)
			else:
				_open(_return_page)
		&"SAVE_RETRY":
			profile.commit()
			sheet.refresh()
		&"DEFAULTS":
			options.reset()
			options.apply_system()
			options.save()
			_settings()
		&"EXIT":
			_stash()
			get_tree().quit()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or event.is_echo() or _pending:
		return
	if event.is_action_pressed(&"pause") or (event.is_action_pressed(&"ui_cancel") and sheet.page != Page.GAME):
		match sheet.page:
			Page.GAME: _open(Page.PAUSE)
			Page.PAUSE, Page.WHEEL: _open(Page.GAME)
			Page.COMPLETE, Page.LOST: _home()
			Page.TITLE: pass
			_: _menu(&"BACK")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"journal"):
		_journal()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"arena") and sheet.page in [Page.GAME, Page.PAUSE, Page.TITLE]:
		if game.stage != "FREE" or sheet.page == Page.TITLE:
			_arena()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and sheet.page in [Page.LOST, Page.COMPLETE]:
		restart()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"wheel") and sheet.page == Page.GAME and game.weapon.available.size() > 1:
		_open(Page.WHEEL)
		get_viewport().set_input_as_handled()
	elif event.is_action_released(&"wheel") and sheet.page == Page.WHEEL:
		var choice := sheet.wheel_slot()
		game.weapon.equip(choice, game.tick)
		_open(Page.GAME)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if _pending or sheet.page != Page.GAME:
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	game.input.collect(event)
