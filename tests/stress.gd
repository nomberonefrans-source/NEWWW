extends Node
## T15. Run the real director, damage queue, visible actor rigs, particles,
## pickups and signal subscriptions. Lethal fixture damage speeds up the test.
const MAIN := preload("res://app/main.tscn")
const V := preload("res://data/voyage.tres")
var main
var game: GameSession
var failures := 0
var count := 0
var initial := -1
var subscriptions := -1
var peak := 0
var seen: Dictionary = {}
var expected := 0
var budget := 0
var settling := -1
var spawned := 0

func _check(ok: bool, description: String) -> void:
	count += 1
	if not ok:
		failures += 1
		if failures <= 20:
			printerr("FAIL | stress | ", description)

func _ready() -> void:
	main = MAIN.instantiate()
	main.options.path = "user://stress_test_empty.cfg"
	main.profile.folder = "user://stress_test"
	add_child(main)
	main._request("FREE")

func _subscribers() -> int:
	var total := 0
	for channel: Signal in [game.cue, game.updated, game.machine_created, game.weapon.fired,
			game.field.charge_changed, game.hits.killed, game.operation.director.issued, game.suit.hurt]:
		total += channel.get_connections().size()
	return total

func _spawn(enemy: Runner) -> void:
	_check(not seen.has(enemy.id), "unique life")
	seen[enemy.id] = weakref(enemy)
	spawned += 1
	if not enemy.owner_id:
		budget += V.costs[enemy.kind]

func _close(number: int) -> void:
	expected += 1
	_check(number == expected, "single clear per wave")
	_check(budget == 8 + 3 * number, "wave budget %d -> %d" % [number, budget])
	_check(game.enemies.is_empty(), "empty after clear")
	_check(game.shots.shots.is_empty(), "no stale attacks")
	_check(_subscribers() == subscriptions, "stable subscriptions")
	budget = 0
	if number == 20:
		settling = game.tick + game.rules.ampoule_life + 10

func _finish() -> void:
	_check(initial == get_tree().get_node_count(), "node count %d -> %d" % [initial, get_tree().get_node_count()])
	_check(game.meter.kills == spawned, "one reward per kill")
	for ref: WeakRef in seen.values():
		_check(not ref.get_ref(), "retired machine released")
	_check(main.effects.machines.is_empty() and main.effects.sparks.is_empty() and
			game.ampoules.is_empty(), "no live effects")
	print("STRESS | %d waves | %d machines | nodes=%d->%d peak=%d | connections=%d->%d | %d checks | %d failed" % [
			expected, spawned, initial, get_tree().get_node_count(), peak, subscriptions, _subscribers(), count, failures])
	set_physics_process(false)
	get_tree().quit(1 if failures else 0)

func _physics_process(dt: float) -> void:
	if not game:
		if main.game.stage != "FREE":
			return
		game = main.game
		game.auto_step = false
		game.machine_created.connect(_spawn)
		game.operation.director.wave_closed.connect(_close)
		subscriptions = _subscribers()
		initial = get_tree().get_node_count()
		return
	peak = maxi(peak, get_tree().get_node_count())
	var director := game.operation.director
	if settling >= 0:
		director.next_wave = -1
		if game.tick >= settling:
			_finish()
			return
	if game.tick > 40000:
		_check(false, "progress stalled")
		_finish()
		return
	var cmd := CommandFrame.new(game.tick)
	if settling < 0 and director.next_wave >= 0:
		cmd.pressed[&"use"] = true
	if not game.enemies.is_empty():
		game.hits.begin(game.tick)
		for target in game.enemies:
			game.hits.hit(target, 10000, &"RIVET", game.hero.camera.global_position)
		game.hits.resolve(false)
		game._cleanup()
	game.step(cmd, dt)
	_check(director.threat() <= director.budget, "threat")
	_check(game.enemies.size() + director.warnings.size() <= V.list_limit, "population limit")
