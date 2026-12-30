class_name Operation
extends RefCounted
## Mission-only state. Changing a room destroys this instance and the whole rig.

const V := preload("res://data/voyage.tres")
const MACHINE := preload("res://actors/enemies/runner.tscn")
const SCALE := preload("res://actors/enemies/weighmaster.gd")
const CRANE := preload("res://actors/enemies/crane.gd")
const DOCK := preload("res://actors/enemies/drydock.gd")
signal speech(keys: Array)
var game: GameSession
var deck: Deck
var director: EncounterDirector
var hero: PlayerMotor
var rules: Ruleset
var boss: BossCore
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
var contacts := 0
var misses := 0
var spec: Dictionary
var pickup := ""
var steps: Array
var calm := false
var knock_at := -1
var replied_at := -1

func _init(session: GameSession, data: Dictionary) -> void:
	game = session
	deck = game.arena
	rules = game.rules
	hero = game.hero
	_seed = int(data.get("seed", V.free_seed))
	last_safe = deck.spawn.global_position
	objective = V.objective(deck.key)
	spec = V.decks[deck.key]
	if V.chapter(deck.key) == "L05":
		game.tools.chained.connect(_chain)
	if V.chapter(deck.key) == "L07":
		game.tools.silenced.connect(_special)
	if deck.key == "L05B":
		game.tools.discharge = AirDecks.drain
	steps = V.steps(deck.key)
	calm = not deck.free_mode and not deck.trial and spec.waves.is_empty()
	if V.grant(deck.key):
		pickup = "W%d" % V.grant(deck.key)
	for number: int in V.on_entry(deck.key):
		game.weapon.grant(-rules.swap_ticks, number)
	if data.get("issued", false) and not pickup.is_empty():
		game.weapon.grant(-rules.swap_ticks, V.grant(deck.key))
		used[pickup] = true
		if deck.key == "L04A":
			used.HOMES = true
			used.AIRFLOW = true
		if current_step().is_empty():
			done[objective] = true
	if deck.key == "L05C":
		for code in data.get("valves", []):
			if code in steps:
				used[code] = true
		if current_step().is_empty():
			done[objective] = true
	if deck.free_mode:
		game.weapon.equip(2, -rules.swap_ticks)
	elif int(data.get("slot", 0)) in game.weapon.available:
		game.weapon.equip(int(data.slot), -rules.swap_ticks)
	if V.has_hook(deck.key) or used.has("W3"):
		_install_hook()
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
		if deck.key != "R2":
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
		game.suit.hp = rules.max_hp if V.boss(deck.key) else clampi(health, rules.exit_station, rules.max_hp)
		if deck.key == "L06C":
			game.meter.special = true
		if calm:
			game.cleared = true
			director.completed = true
		station_until = 100 if health < game.suit.hp else 0

func _install_hook() -> void:
	if not hero.hook:
		hero.hook = Grapple.new(rules, game.query, deck.rings, game.enemies)
		hero.hook.attached.connect(_hook)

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
	match deck.key:
		"L06C": machine.set_script(DOCK)
		"L09C": machine.set_script(CRANE)
		_: machine.set_script(SCALE)
	boss = machine
	var at: Vector3 = spec.location
	boss.position = Deck.p(at.x, at.y, at.z)
	deck.actors.add_child(boss)
	boss.mount(deck, rules, hero, game.query, tick)
	boss.position.y -= boss.height * 0.5
	boss.reset_physics_interpolation()
	if boss is RescueCrane:
		boss.spoken.connect(speech.emit)
	boss.opened.connect(_expose)
	boss.landed.connect(_weight)
	boss.phase_changed.connect(_phase)
	boss.hazard.connect(game.hazard.bind(boss.kind))
	game.enemies.append(boss)
	game.register(boss)

func _expose(glove: bool) -> void:
	if glove and deck.key in ["L03C", "L09C"]:
		game.meter.special = true
	game.cue.emit(&"reveal", boss.centre())

func _weight(point: Vector3) -> void:
	game.cue.emit(&"weight", point)

func _phase(_new_phase: int) -> void:
	game.cue.emit(&"phase", boss.centre())

func _may_start() -> bool:
	if not pickup.is_empty():
		return used.has(pickup)
	if objective == "BADGE":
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
	hero.wind = Vector3.ZERO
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
	if V.boss(deck.key):
		if not boss:
			_spawn_boss(tick)
		boss.decide(tick, hero, game.query)
		return
	if director.wave == 0 and _may_start():
		director.arm(tick)
	director.update(tick, cmd.tapped(&"use"))
	director.decide(tick)
	_rain(tick)

func can_use(code: String) -> bool:
	if used.has(code) and code != "PHOTO":
		return false
	if code.begins_with("Z"):
		return true
	if V.trials(code):
		return deck.opened
	if code == "PHOTO":
		return done.has("FLOW")
	if code == "WINDOW":
		return false
	if code == "TESTIMONY":
		return used.has("W5") and used.has("WINDOW")
	if code == "W3":
		return used.has("HOMES") and used.has("AIRFLOW")
	return game.cleared or code == pickup or code == "BADGE"

func current_step() -> String:
	for item: String in steps:
		if not used.has(item):
			return item
	return ""

func _scan() -> String:
	var origin := hero.camera.global_position
	var best := 0.62
	var selected := ""
	for code: String in deck.markers:
		if not can_use(code):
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
	if V.trials(code):
		if deck.opened:
			game.travel.emit(code)
		return
	if code == "PHOTO":
		if used.has(code): used.erase(code)
		else: used[code] = true
		game.cue.emit(&"engage", point)
		return
	used[code] = true
	if code.begins_with("Z"):
		game.found.emit(code)
		game.cue.emit(&"note", point)
		return
	if code == pickup:
		game.weapon.grant(game.tick, V.grant(deck.key))
		if code == "W3":
			_install_hook()
		game.cue.emit(&"pickup", point)
	else:
		game.cue.emit(&"engage", point)
	if code in ["HOMES", "AIRFLOW"]:
		speech.emit(["BRAM_EMPTY" if code == "HOMES" else "BRAM_AIR"])
		if used.has("HOMES") and used.has("AIRFLOW"):
			speech.emit(["IVA_LEAK", "TIM_TEA"])
	if code == "TESTIMONY":
		speech.emit(["IVA_TESTIMONY", "IVA_SIGNED"])
	if code in steps:
		if current_step().is_empty():
			done[objective] = true
	elif code.begins_with("PIN"):
		if used.has("PIN_L") and used.has("PIN_R"):
			done["PIN"] = true
	else:
		done[code] = true

func fall() -> void:
	misses += 1
	if deck.key == "L04A" and misses >= V.ladder_misses:
		deck.deploy(true)

func _dry_steps(cmd: CommandFrame) -> void:
	if not deck.deployed and misses >= V.step_misses and cmd.tapped(&"use"):
		deck.deploy(true)
	if not hero.grounded:
		return
	if hero.position.y < 0.5 and -hero.position.z < 35.0:
		fall()
		hero.hook.release(game.tick)
		hero.warp(last_safe)
		game.cue.emit(&"fall", last_safe)
		return
	if contacts >= deck.contacts.size():
		return
	var point := deck.contacts[contacts]
	if absf(hero.position.y - point.y) <= 0.1 and hero.position.distance_to(point) < V.step_radius:
		last_safe = point
		contacts += 1
		game.cue.emit(&"engage", point)
		if contacts == deck.contacts.size():
			_set_lane()

func strike(zone: Object, amount: int) -> void:
	for enemy in game.enemies:
		if enemy.wire and enemy.wire.strike(zone, amount):
			game.cue.emit(&"lock" if enemy.wire.expires < 0 else &"hit", zone.global_position)
			return
	for id: String in deck.destructibles:
		var part: Dictionary = deck.destructibles[id]
		if part.zone != zone or not part.hp:
			continue
		part.hp = maxi(0, int(part.hp) - amount)
		game.cue.emit(&"hit", part.zone.position)
		if part.hp == 0:
			part.zone.collision_layer = 0
			part.zone.visible = false
			game.cue.emit(&"lock", part.zone.position)
			done[id] = true
		return

func _special() -> void:
	game.meter.special = true

func _chain(targets: int) -> void:
	if targets >= rules.arc_damage.size():
		game.meter.special = true

func support_impact(enemy: Runner) -> void:
	# Read this collision before the damage queue can retire the roller. Hitting
	# another machine near the column is not a valid strike against the support.
	if enemy.state != Runner.State.RECOVER or enemy.until != game.tick + rules.roller_open:
		return
	for i in range(enemy.get_slide_collision_count()):
		var impact := enemy.get_slide_collision(i)
		if impact.get_collider() != deck.geometry:
			continue
		var index := impact.get_collider_shape_index()
		var owner := deck.geometry.shape_find_owner(index)
		var shape := deck.geometry.shape_owner_get_owner(owner)
		if shape and shape.has_meta(&"pillar"):
			strike(deck.destructibles.CASING.zone, V.casing_hp)
			game.meter.special = true
			return

func by_window() -> bool:
	var camera := hero.camera
	return game.palm.in_sector(camera.global_position, -camera.global_basis.z, deck.markers.WINDOW)

func _doorstep(cmd: CommandFrame) -> void:
	if used.has("WINDOW"):
		return
	if knock_at < 0:
		if hero.global_position.z > -7:
			return
		knock_at = cmd.tick
	var age := cmd.tick - knock_at
	var pos: Vector3 = deck.markers.WINDOW
	if age <= V.knock_interval * 2 and age % V.knock_interval == 0:
		game.cue.emit(&"knock", pos)
	if age >= V.knock_interval * 2 and (age >= V.response_ticks or (cmd.tapped(&"palm") and by_window())):
		used.WINDOW = true
		replied_at = cmd.tick
		game.cue.emit(&"reply", pos)
		speech.emit(["IVA_HERE"])

func update(cmd: CommandFrame) -> void:
	if deck.key == "L07A":
		_doorstep(cmd)
	if deck.key == "R2":
		_dry_steps(cmd)
	elif hero.grounded and hero.global_position.y > -0.1:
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
		if deck.key == "L09C" and not used.has("TOKEN"):
			_interact("TOKEN")
		game.finish()
