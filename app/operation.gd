class_name Operation
extends RefCounted
## Mission-only state. Changing a room destroys this instance and the whole rig.

const V := preload("res://data/voyage.tres")
const MACHINE := preload("res://actors/enemies/runner.tscn")
const SCALE := preload("res://actors/enemies/weighmaster.gd")
var game: GameSession
var deck: Deck
var director: EncounterDirector
var hero: PlayerMotor
var rules: Ruleset
var boss: Weighmaster
var focus := ""
var objective := ""
var done := {}
var used := {}
var last_safe: Vector3
var lane := 0
var volley_at := -1
var receiver: Receiver
var station_until := 0
var _last_pad := -1
var _start_wounds := 0
var _rain_at := -1
var _seed: int

func _init(session: GameSession, data: Dictionary) -> void:
	game = session
	deck = game.arena
	rules = game.rules
	hero = game.hero
	_seed = int(data.get("seed", V.free_seed))
	last_safe = deck.spawn.global_position
	objective = V.objective(deck.key)
	for number: int in V.on_entry(deck.key):
		game.weapon.grant(-rules.swap_ticks, number)
	if deck.free_mode:
		game.weapon.equip(2, -rules.swap_ticks)
	elif int(data.get("slot", 0)) in game.weapon.available:
		game.weapon.equip(int(data.slot), -rules.swap_ticks)
	if V.has_hook(deck.key):
		hero.hook = Grapple.new(rules, game.query, deck.rings, game.enemies)
		hero.hook.attached.connect(_hook)
	director = EncounterDirector.new(deck, hero, game.query, game.enemies, _seed)
	director.issued.connect(game.register)
	director.warning.connect(_port)
	director.wave_closed.connect(_wave)
	director.cleared.connect(_clear)
	_start_wounds = game.meter.wounds
	for id in data.get("finds", []):
		if id in deck.markers and id.begins_with("Z"):
			used[id] = true
	if deck.trial:
		game.cleared = true
		_set_lane()
	elif data.get("returned", "") in deck.markers:
		game.cleared = true
		director.completed = true
		deck.open()
		game.suit.hp = clampi(int(data.hp), 1, rules.max_hp)
		var back: Vector3 = V.decks[deck.key].return_at
		hero.global_position = Deck.p(back.x, back.y, back.z)
		last_safe = hero.global_position
		hero.reset_physics_interpolation()
	elif not deck.free_mode:
		var health := int(data.get("hp", rules.max_hp))
		game.suit.hp = rules.max_hp if deck.key == "L03C" else clampi(health, rules.exit_station, rules.max_hp)
		station_until = 100 if health < game.suit.hp else 0

func _hook(point: Vector3) -> void:
	game.cue.emit(&"hook", point)

func _port(point: Vector3) -> void:
	game.cue.emit(&"port", point)

func _wave(number: int) -> void:
	game.cue.emit(&"wave", hero.global_position)
	if deck.free_mode:
		game.shots.retire_hostile()
		if game.meter.wounds == _start_wounds:
			game.meter.note(&"CLEAN")
		_start_wounds = game.meter.wounds
		if number % 5 == 0:
			game.suit.station()

func _clear() -> void:
	if game.cleared:
		return
	game.cleared = true
	game.shots.retire_hostile()
	if game.meter.wounds == _start_wounds:
		game.meter.note(&"CLEAN")
	game.cue.emit(&"room_clear", hero.global_position)
	if objective == "BRAKE":
		_set_lane()

func _spawn_boss(tick: int) -> void:
	var machine := MACHINE.instantiate()
	machine.set_script(SCALE)
	boss = machine
	boss.position = Deck.p(0, 30, rules.scale_rail_height - 2.0)
	deck.actors.add_child(boss)
	boss.mount(deck, rules, hero, game.query, tick)
	boss.opened.connect(_expose)
	boss.landed.connect(_weight)
	boss.phase_changed.connect(_phase)
	game.enemies.append(boss)
	game.register(boss)

func _expose(glove: bool) -> void:
	if glove:
		game.meter.special = true
	game.cue.emit(&"reveal", boss.centre())

func _weight(point: Vector3) -> void:
	game.cue.emit(&"weight", point)

func _phase(_new_phase: int) -> void:
	game.cue.emit(&"phase", boss.centre())

func _may_start() -> bool:
	if objective == "W2" or objective == "BADGE":
		return used.has(objective)
	return true

func _set_lane() -> void:
	receiver = Receiver.new(StringName(deck.key + "_" + str(lane)), not deck.trial)
	volley_at = -1

func accept(shot: Shot, zone: Object) -> void:
	if not receiver or lane >= deck.targets.size() or deck.targets[lane] != zone:
		return
	if not receiver.accept(shot):
		game.cue.emit(&"reject", deck.targets[lane].position)
		return
	game.cue.emit(&"brake", deck.targets[lane].position)
	deck.targets[lane].collision_layer = 0
	lane += 1
	if lane == deck.targets.size():
		done[objective] = true
		if deck.trial:
			game.found.emit(deck.key)
	else:
		_set_lane()

func _project(tick: int) -> void:
	if not receiver or lane >= deck.targets.size():
		return
	if volley_at < 0:
		if deck.trial and hero.position.z > deck.pads[lane].z + 4.0:
			return
		volley_at = tick + rules.warning_ticks
	if tick >= volley_at + rules.repeat_ticks:
		volley_at += rules.repeat_ticks
	var elapsed := tick - volley_at
	if elapsed < 0 or elapsed > rules.ring_spacing * 2 or elapsed % rules.ring_spacing != 0:
		return
	var source := deck.emitters[lane]
	game.shots.spawn(Shot.Kind.RING, source, Vector3.BACK * rules.ring_speed, tick, receiver.channel)
	if elapsed == 0:
		game.cue.emit(&"project", source)

func _rain(tick: int) -> void:
	if not director.armed or director.modifier != "RAIN":
		_rain_at = -1
		return
	if tick >= _rain_at:
		_rain_at = tick + 360
		for side: int in [-1, 1]:
			var centre := hero.global_position + Vector3(side * 1.7, 1, 0)
			game.tools.deposit(centre, tick)

func plan(cmd: CommandFrame) -> void:
	var tick := cmd.tick
	hero.conveyor = deck.belt(hero.global_position)
	if hero.grounded and tick >= _last_pad:
		for pad in deck.lifts:
			if hero.global_position.distance_to(pad) <= 1.25:
				hero.impulse(Vector3.UP * V.free_launch)
				_last_pad = tick + 30
				game.cue.emit(&"launch", pad)
	_project(tick)
	if game.cleared or deck.trial:
		return
	if deck.key == "L03C":
		if not boss:
			_spawn_boss(tick)
		boss.decide(tick, hero, game.query)
		return
	if director.wave == 0 and _may_start():
		director.arm(tick)
	director.update(tick, cmd.tapped(&"use"))
	director.decide(tick)
	_rain(tick)

func _scan() -> String:
	var origin := hero.camera.global_position
	var best := 0.62
	var selected := ""
	for code: String in deck.markers:
		if used.has(code) or (code not in ["W2", "BADGE"] and not game.cleared and not code.begins_with("Z")):
			continue
		var point: Vector3 = deck.markers[code]
		if point.distance_to(origin) > rules.use_distance or not game.query.clear(origin, point):
			continue
		var cosine := origin.direction_to(point).dot(-hero.camera.global_basis.z)
		if cosine > best:
			best = cosine
			selected = code
	return selected

func _interact(code: String) -> void:
	var point: Vector3 = deck.markers[code]
	if code.begins_with("R"):
		if deck.opened:
			game.travel.emit(code)
		return
	used[code] = true
	if code.begins_with("Z"):
		game.found.emit(code)
		game.cue.emit(&"note", point)
		return
	if code == "W2":
		game.weapon.grant(game.tick, 2)
		game.cue.emit(&"pickup", point)
	else:
		game.cue.emit(&"engage", point)
	if code.begins_with("PIN"):
		if used.has("PIN_L") and used.has("PIN_R"):
			done["PIN"] = true
	else:
		done[code] = true

func update(cmd: CommandFrame) -> void:
	if hero.grounded and hero.global_position.y > -0.1:
		var pos := hero.global_position
		if not (deck.bridge and absf(pos.x) < 7.2 and pos.z < -10 and pos.z > -22):
			last_safe = pos
	if boss and boss.hp == 0:
		_clear()
	else:
		director.check_clear(game.tick)
	focus = _scan()
	if cmd.tapped(&"use") and not focus.is_empty():
		_interact(focus)
		focus = ""
	if not deck.opened and game.cleared and (objective.is_empty() or done.has(objective)):
		deck.open()
		game.cue.emit(&"clear", Deck.p(0, deck.depth, 2))
	if deck.opened and hero.position.z < -deck.depth - 0.85:
		game.finish()
