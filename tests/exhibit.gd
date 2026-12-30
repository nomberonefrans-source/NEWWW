extends Node
## Load the actual game root with sound and presentation, then check the
## connection from mission state to the model. Voyage tests the input routes.
const MAIN := preload("res://app/main.tscn")
const V := preload("res://data/voyage.tres")
var main
var failures := 0
var checks := 0

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | exhibit | ", main.game.stage, " | ", label)

func _translation(key: String) -> void:
	if key.is_empty() or key.is_valid_int():
		return
	_check(tr(key) != key, "untranslated " + key)

func _ready() -> void:
	var directory := "user://exhibit_%d" % Time.get_ticks_usec()
	main = MAIN.instantiate()
	main.profile.folder = directory
	main.options.path = directory + "/options.cfg"
	add_child(main)
	for id: String in V.decks:
		var spec: Dictionary = V.decks[id]
		main._start(id)
		var game: GameSession = main.game
		game.auto_step = false
		await get_tree().physics_frame
		for i in range(3):
			game.step(CommandFrame.new(game.tick), 1.0 / 60)
		_check(game.tick == 3 and main.hud.visible and game.hero.camera.current, "tick and camera")
		for key: String in spec.get("intro", []) + spec.get("outro", []):
			_translation(key)
		for label: Label3D in game.level.find_children("*", "Label3D", true, false):
			if "_" in label.text:
				_translation(label.text)
		_translation(main.guide.title)
		_translation(main.guide.hint)
		if game.arena:
			_examine(id, game, main.rigs)
		await get_tree().process_frame
	await _restart()
	main.free()
	await get_tree().process_frame
	print("EXHIBIT | %d rooms | %d checks | %d failed" % [V.decks.size(), checks, failures])
	get_tree().quit(1 if failures else 0)

func _examine(id: String, game: GameSession, rig: RigArt) -> void:
	var op := game.operation
	var deck := game.arena
	for key: String in deck.markers:
		_check(rig.pivots[key].get_child_count() > 0, "missing model " + key)
	if V.boss(id):
		_check(op.boss != null and main.effects.machines.has(op.boss.id), "mounted boss")
	match id:
		"FREE":
			var debris = main.effects.debris
			for i in range(14):
				game.cue.emit(&"wreck", Deck.p(0, 9, 1))
			debris.update(game.tick + 1, false)
			_check(not debris.lamp.visible, "flash reduction")
			_check(debris.scraps.batch.visible_instance_count == debris.MAX_FRAGMENTS, "bounded wreckage")
			_check(debris.embers.batch.visible_instance_count == debris.MAX_TRAILS, "bounded trails")
			var count := int(debris.scraps.parts[0].life)
			debris.update(game.tick + 1, true)
			_check(debris.lamp.visible and debris.scraps.parts[0].life == count, "one visual step per tick")
			for i in range(2, 99):
				debris.update(game.tick + i, true)
			_check(not debris.lamp.visible and debris.embers.parts.is_empty() and debris.scraps.parts.is_empty(),
					"independent decay")
		"L04A":
			_check(not rig.pivots.W3.visible, "pickup is latched")
			op._interact("AIRFLOW")
			rig.sync()
			_check(not rig.pivots.W3.visible and rig.fittings.digits.AIRFLOW.visible, "first counter")
			op._interact("HOMES")
			rig.sync()
			_check(rig.pivots.HOMES.visible and rig.pivots.W3.visible, "both counters")
			op._interact("W3")
			rig.sync()
			_check(not rig.pivots.W3.visible and game.hero.hook != null, "hook fitted")
			op.fall()
			op.fall()
			_check(deck.assistance.visible and deck.assistance.collision_layer != 0, "boarding ladder")
		"L04B":
			var zone: Area3D = deck.destructibles.CASING.zone
			op.strike(zone, V.casing_hp - 1)
			_check(zone.visible and zone.collision_layer != 0, "intact casing")
			op.strike(zone, 1)
			_check(not zone.visible and zone.collision_layer == 0 and op.done.has("CASING"), "spent casing")
		"L04C":
			_check(not op.can_use("PHOTO"), "frame disabled until verification")
			op._interact("FLOW")
			for i in range(22): rig.sync()
			_check(op.can_use("PHOTO") and absf(rig.fittings.frame.rotation.y) > 3.0, "frame facing away")
			op._interact("PHOTO")
			for i in range(22): rig.sync()
			_check(rig.pivots.PHOTO.visible and absf(rig.fittings.frame.rotation.y) < 0.01, "turn the picture back")
		"L05B":
			_check(game.tools.discharge.call(Deck.p(-8, 17, 5)).is_equal_approx(Deck.p(-4, 17, 0.26)), "drain")
			_check(game.tools.discharge.call(Vector3.ONE) == Vector3.ONE, "floor puddle")
		"L06C":
			_check(not rig.gallery.tenants.visible, "covered windows")
			deck.open()
			rig.sync()
			_check(rig.gallery.tenants.visible and rig.exit.visible, "residents in windows")
		"L07A":
			_window(game)
		"L09C":
			_rescue(game)
		"R2":
			_check(rig.gallery.lamps[0].visible and not op.receiver, "first dry step")
			op.contacts = 1
			rig.sync()
			_check(rig.gallery.lamps[1].visible and rig.gallery.markers[0].visible, "next step")

func _restart() -> void:
	main._start("L05C")
	main.game.operation._interact("VALVE_2")
	main.game.operation._interact("VALVE_3")
	main.restart()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.rigs.fittings.lights.VALVE_2.visible and main.rigs.fittings.lights.VALVE_3.visible,
			"lights survive restart")
	_check(not main.rigs.fittings.lights.VALVE_1.visible and not main.game.arena.opened, "no shortcut")

func _window(game: GameSession) -> void:
	var op := game.operation
	var hero := game.hero
	var count := []
	game.cue.connect(func(id: StringName, _at: Vector3):
		if id == &"knock": count.append(id))
	hero.warp(Deck.p(0, 10))
	for age in range(V.knock_interval * 2 + 1):
		op._doorstep(CommandFrame.new(age))
	var palm := CommandFrame.new(V.knock_interval * 2 + 1)
	palm.pressed[&"palm"] = true
	op._doorstep(palm)
	_check(count.size() == 3 and not op.used.has("WINDOW"), "three knocks, no reply from afar")
	op._interact("W5")
	_check(not op.can_use("TESTIMONY") and not op.done.has(op.objective), "weapon alone cannot open camera")
	hero.warp(Deck.p(-5.8, 10))
	hero.yaw.rotation.y = PI * 0.5
	op._doorstep(palm)
	_check(op.replied_at == palm.tick and op.can_use("TESTIMONY"), "answer through glass")
	op.used.erase("WINDOW")
	op._doorstep(CommandFrame.new(V.response_ticks - 1))
	_check(not op.used.has("WINDOW"), "wait full six seconds")
	op._doorstep(CommandFrame.new(V.response_ticks))
	op._interact("TESTIMONY")
	_check(op.replied_at == V.response_ticks and op.done.has(op.objective), "automatic reply and signature")

func _rescue(game: GameSession) -> void:
	var crane := game.operation.boss as RescueCrane
	var hero := game.hero
	var r := game.rules
	hero.warp(Deck.p(0, 15))
	crane.decide(crane.until, hero, game.query)
	var trigger := crane.until
	crane.decide(trigger - 1, hero, game.query)
	_check(not crane.caught and crane._inside(), "fixed corridor")
	crane.decide(trigger, hero, game.query)
	_check(crane.caught and hero.wind.length() > 0, "caught")
	crane.decide(crane.until - 1, hero, game.query)
	_check(hero.wind.length() <= r.crane_grab_length * 60.0 / r.crane_drag + 0.001, "bounded last tick")
	hero.hook.anchor = game.arena.rings[0]
	crane.decide(crane.until, hero, game.query)
	_check(not crane.caught and not crane.pending_hit and hero.wind.is_zero_approx(), "hook escapes")
	hero.hook.release(crane.until)
	crane._cursor = 0
	crane.decide(crane.until, hero, game.query)
	crane.decide(crane.until, hero, game.query)
	game.tick = crane.until - 1
	crane.decide(game.tick, hero, game.query)
	hero.yaw.rotation.y = hero.camera.global_position.direction_to(crane.hands[crane.selection].global_position).signed_angle_to(Vector3.FORWARD, Vector3.DOWN)
	game.palm.started = game.tick
	game._glove()
	_check(game.meter.special and not crane.caught and game.palm.counter == 1, "parry, release and K9")
	_check(crane.exposed_until == game.tick + r.crane_reveal and crane.eye.position.z < 0, "motor forward")
	var again := crane.lock_until
	crane.hit_part(crane.hands[0], 160, again - 1)
	_check(crane.lock_until == again and crane.hand_load[0] == 0, "brace cooldown")
	crane.hit_part(crane.hands[0], 120, again)
	crane.hit_part(crane.hands[1], 40, again + 1)
	crane.hit_part(crane.hands[0], 40, again + r.crane_window)
	_check(crane.hand_load[0] == 40 and crane.hand_load[1] == 40, "separate rolling windows")
	crane.hit_part(crane.hands[0], 120, again + r.crane_window + 1)
	_check(crane.lock_until > again + r.crane_window, "second brace")
	crane.wire.show_line(0, 1, Deck.p(-6, 15, 1), Deck.p(6, 15, 1), 36)
	crane.wave = 2
	crane.hurt(crane.hp)
	game._cleanup()
	game.operation.update(CommandFrame.new(game.tick))
	_check(crane.wire.expires < 0 and crane.wave < 0 and crane.hands[0].collision_layer == 0 and game.arena.opened,
			"crane retired, passage open")
