extends Node3D
const Pilot := preload("res://tests/deck_pilot.gd")
const V := preload("res://data/voyage.tres")
var stages := PackedStringArray()
var game: GameSession
var pilot: Pilot
var pending := true
var failures := 0
var current := 0
var previous := {}
var notes := []
var kills := 0
var witness := []

func _ready() -> void:
	stages = OS.get_cmdline_user_args()
	if stages.is_empty():
		stages = PackedStringArray(V.decks.keys())

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL | ", stages[current], " | ", message)
		failures += 1

func _start() -> void:
	pending = false
	game = GameSession.new()
	game.auto_step = false
	add_child(game)
	pilot = Pilot.new(Pilot.Route.DIRECT)
	var stage := stages[current]
	if stage.ends_with("A") or stage == "FREE" or V.trials(stage):
		previous = {}
	game.setup(self, current + 1, false, stage, previous)
	game.found.connect(_found)
	game.machine_created.connect(_spawn)
	kills = game.meter.kills
	witness = []
	if game.arena:
		_check(game.arena.gate.collision_layer == 1, "gate begins closed")
		if not game.arena.trial:
			_check(game.operation.director.paths.graph.get_point_count() > 100, "navigation baked")

func _found(id: String) -> void:
	notes.append(id)

func _spawn(machine: Runner) -> void:
	if not machine.boss:
		_check(machine.global_position.distance_to(game.hero.global_position) >= game.rules.spawn_distance, "unsafe spawn")
	witness.append(machine.kind)

func _abort() -> void:
	var info := []
	for enemy in game.enemies:
		info.append([enemy.kind, enemy.hp, enemy.state, enemy.position, enemy.waypoint])
	printerr("POSITION | pos=", game.hero.position, " hp=", game.suit.hp, " phase=", pilot.phase, " inputs=", pilot._seen, " live=", info)
	if game.arena:
		printerr("MISSION | used=", game.operation.used, " done=", game.operation.done, " lane=", game.operation.lane, " outstanding=", game.operation.director.requests)

func _finish() -> void:
	var key := stages[current]
	var spec: Dictionary = V.decks[key]
	if key != "FREE":
		_check(game.finished and game.cleared and game.suit.hp > 0, "did not reach exit alive")
		if not game.finished:
			_abort()
		var expected := 0
		for wave: Array in spec.waves:
			expected += wave.size()
		_check(witness.size() >= expected and game.meter.kills == kills + witness.size(), "machine count including children")
		if key == "L07A":
			_check(game.operation.replied_at - game.operation.knock_at < V.response_ticks and game.operation.done.has("TESTIMONY"), "response and lens")
		if key == "L09C":
			_check(game.operation.used.has("TOKEN"), "automatic key on exit")
		if spec.has("note"):
			_check(spec.note in notes, "archive unavailable")
		if key == "R2":
			_check(key in notes and game.operation.contacts == 3 and game.operation.lane == 1, "three contacts before reward")
		if key == "R1":
			_check(key in notes and game.operation.lane == 3 and game.meter.points == 0, "R1 fields")
	else:
		_check(game.weapon.available.size() == 6 and game.hero.hook != null, "all tools and hook")
		_check(game.meter.kills >= 3, "free fight")
	print("VOYAGE | ", key, " ticks=", game.tick, " HP=", game.suit.hp, " kills=", game.meter.kills - kills,
			" score=", game.meter.points, " doors=", game.finished, " spawn=", witness)
	previous = {"meter": game.meter.snapshot(), "hp": game.suit.hp}
	game.level.queue_free()
	game.queue_free()
	current += 1
	pending = true
	if current == stages.size():
		print("VOYAGE | ", stages.size(), " stages | ", notes, " | ", failures, " failed")
		set_physics_process(false)
		get_tree().quit(1 if failures else 0)

func _physics_process(dt: float) -> void:
	if pending:
		_start()
		return
	var cmd: CommandFrame = pilot.command(game)
	game.step(cmd, dt)
	if game.arena and not game.arena.trial:
		var service := game.operation.director
		_check(service.threat() <= service.budget, "threat exceeded")
	if game.finished or game.suit.hp == 0 or game.tick > (1200 if game.stage == "FREE" else 4400):
		_finish()
