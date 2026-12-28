extends Node
## Boot directly into L01 A. There is no campaign profile in M0–M1.

@onready var game: GameSession = $GameSession
@onready var slot: Node3D = $WorldSlot
@onready var hud: Visor = $Interface/Visor
@onready var sheet: PauseSheet = $Transition/PauseSheet
@onready var sounds: Foley = $Foley

var guide: LessonGuide
var machines: Machinery
var tools: Instruments
var effects: CombatView
var generation := 0
var _pending := false
var _completed_once := false
var _journal_parent := PauseSheet.Page.GAME

func _ready() -> void:
	# Route every mouse packet. The router consumes their sum exactly once per physics tick.
	Input.use_accumulated_input = false
	sheet.choice.connect(_menu)
	get_window().focus_exited.connect(_focus_lost)
	get_window().min_size = Vector2i(800, 450)
	_start()

func _start() -> void:
	if generation > 0:
		game.room.free()
		game.free()
		game = GameSession.new()
		game.name = "GameSession"
		game.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(game)
	generation += 1
	_pending = false
	game.setup(slot, generation, _completed_once)
	DockArt.new().build(game.room)
	machines = Machinery.new()
	machines.build(game.room)
	tools = Instruments.new()
	tools.build(game.hero)
	effects = CombatView.new()
	effects.build(game)
	guide = LessonGuide.new()
	guide.attach(game)
	hud.attach(game, guide)
	sounds.attach(game)
	game.updated.connect(_present)
	game.cue.connect(_cue)
	game.weapon.fired.connect(_fire)
	game.restart_requested.connect(restart)
	game.completed.connect(_complete)
	game.defeated.connect(_defeat)
	_open(PauseSheet.Page.GAME)
	_present()
	game.room.reset_physics_interpolation()

func _present() -> void:
	tools.sync(game)
	machines.sync(game)
	effects.sync()
	guide.advance()
	hud.queue_redraw()
	var hero := game.hero
	sounds.advance(game.tick, hero.grounded and hero.velocity.length() > 3.0 and hero.dash_left == 0)

func _cue(event: StringName, _at: Vector3) -> void:
	if event == &"dash":
		tools.dash(game.tick)

func _fire(_point: Vector3, _normal: Vector3) -> void:
	tools.kick(game.tick)

func _open(page: PauseSheet.Page) -> void:
	var blocked := page != PauseSheet.Page.GAME
	game.input.clear()
	game.held_restart = 0
	if not blocked:
		get_viewport().gui_release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if blocked else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = blocked
	hud.visible = not blocked
	sheet.display(page, game, guide)

func _focus_lost() -> void:
	if sheet.page == PauseSheet.Page.GAME and not _pending:
		_open(PauseSheet.Page.PAUSE)

func _complete() -> void:
	_completed_once = true
	_open(PauseSheet.Page.COMPLETE)

func _defeat() -> void:
	_open(PauseSheet.Page.LOST)

func restart() -> void:
	if not _pending:
		_pending = true
		game.auto_step = false
		_start.call_deferred()

func _menu(action: StringName) -> void:
	match action:
		&"RESUME": _open(PauseSheet.Page.GAME)
		&"BACK": _open(_journal_parent)
		&"JOURNAL_TOGGLE":
			_journal_parent = sheet.page
			_open(PauseSheet.Page.JOURNAL)
		&"RETRY": restart()
		&"EXIT": get_tree().quit()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or event.is_echo() or _pending:
		return
	if event.is_action_pressed(&"pause"):
		match sheet.page:
			PauseSheet.Page.GAME: _open(PauseSheet.Page.PAUSE)
			PauseSheet.Page.PAUSE: _open(PauseSheet.Page.GAME)
			PauseSheet.Page.JOURNAL: _open(_journal_parent)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"journal"):
		if sheet.page == PauseSheet.Page.JOURNAL:
			_open(_journal_parent)
		elif sheet.page in [PauseSheet.Page.PAUSE, PauseSheet.Page.GAME]:
			_menu(&"JOURNAL_TOGGLE")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"restart") and sheet.page in [PauseSheet.Page.LOST, PauseSheet.Page.COMPLETE]:
		restart()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if _pending or sheet.page != PauseSheet.Page.GAME:
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	game.input.collect(event)
