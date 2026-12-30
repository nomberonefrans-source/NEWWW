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
