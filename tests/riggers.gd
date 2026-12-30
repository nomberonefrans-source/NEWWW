extends Node3D
## Deterministic attack fixtures use the shipping director, actor and damage
## methods. Movement routes and full fights are tested separately by Voyage.
const K := Runner.Kind
const S := Runner.State
var game: GameSession
var director: EncounterDirector
var hero: PlayerMotor
var r: Ruleset
var checks := 0
var failures := 0

func _check(ok: bool, name_: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | machinery | ", name_)

func _ready() -> void:
	game = GameSession.new()
	game.auto_step = false
	add_child(game)
	game.setup(self, 1, false, "FREE", {})
	director = game.operation.director
	hero = game.hero
	r = game.rules
	director.budget = 16
	await get_tree().physics_frame
	_wire()
	_basket()
	_magnet()
	_pipes()
	_seam()
	await get_tree().process_frame
	print("RIGGING | %d checks | %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _spawn(kind: int, point: Vector3) -> Runner:
	director.warnings.append({"kind": kind, "point": point, "until": 0, "retry": null})
	director._deploy(director.warnings.size() - 1, 0)
	var unit := game.enemies.back() as Runner
	_check(unit and unit.kind == kind, "deployment E%d" % kind)
	if unit:
		unit.until = 0
		unit.decide(0, hero, game.query)
	return unit

func _retire() -> void:
	for unit in game.enemies:
		unit.hurt(10000)
	game._cleanup()
	director.requests.clear()
	director.warnings.clear()

func _wire() -> void:
	var unit := _spawn(K.COMPASS, Deck.p(0, 16)) as RigSpecialist
	var line := unit.wire
	var motion := PlayerMotor.Motion.new()
	motion.start = Deck.p(0, 11)
	motion.finish = Deck.p(0, 13)
	_check(line.charged_at == r.compass_windup and line.cross(50, motion, 1.8) == 0, "no damage before warning")
	_check(line.cross(51, motion, 1.8) == r.compass_damage, "cross")
	_check(line.cross(110, motion, 1.8) == 0, "cooldown")
	motion.start.y = 1.4
	motion.finish.y = 1.4
	_check(line.cross(111, motion, 1.8) == 0, "jump over")
	motion.start.y = 0
	motion.finish.y = 0
	_check(line.cross(111, motion, 1.8) == r.compass_damage, "repeated cross")
	game.operation.strike(line.pins[0], 23)
	_check(line.pins[0].visible, "last hit point")
	game.operation.strike(line.pins[0], 1)
	_check(line.expires < 0 and line.pins[1].collision_layer == 0, "destroy one end")
	line.show_line(190, 1, line.a, line.b, 24)
	unit.hurt(1000)
	_check(line.expires < 0, "died")
	_retire()

func _basket() -> void:
	var unit := _spawn(K.NEST, Deck.p(0, 17, 3.7)) as RigSpecialist
	_check(unit.charges == 2 and unit.eye.collision_layer == Layers.HURT, "open tray")
	unit.hit_part(unit.eye, 48, 1)
	_check(unit.charges == 1 and unit.state == S.STUN and director.warnings.is_empty(), "interrupted release")
	unit.decide(unit.ready_at, hero, game.query)
	unit.decide(unit.until, hero, game.query)
	_check(unit.charges == 0 and director.warnings.size() == 2, "two reserved")
	if not director.warnings.is_empty():
		director._deploy(0, 530)
		_check(game.enemies.size() == 2 and game.enemies[1].owner_id == unit.id, "brood identity")
	unit.hurt(1000)
	_check(director.warnings.is_empty() and game.enemies.size() == 2, "cancel unborn only")
	_retire()

func _magnet() -> void:
	var unit := _spawn(K.COLLECTOR, Deck.p(0, 14)) as RigSpecialist
	unit.decide(60, hero, game.query)
	_check(unit.pulling and is_equal_approx(hero.wind.length(), r.magnet_drag), "pull strength")
	hero.hook.anchor = game.arena.rings[0]
	hero.wind = Vector3.ZERO
	unit.decide(61, hero, game.query)
	_check(not unit.pulling and hero.wind == Vector3.ZERO, "heavy attachment wins")
	hero.hook.release(62)
	unit.decide(300, hero, game.query)
	unit.hit_part(unit.eye, 50, 303)
	_check(unit.state == S.STUN and not unit.pulling, "magnet interruption")
	unit.decide(600, hero, game.query)
	hero.warp(Deck.p(0, 12))
	unit.decide(660, hero, game.query)
	unit.decide(699, hero, game.query)
	_check(unit.pending_hit and unit.parryable, "strike window")
	game.tick = 699
	game.palm.started = 699
	game._glove()
	_check(not unit.pending_hit and unit.state == S.STUN and game.palm.counter == 1, "cancel with palm")
	hero.warp(Deck.p(0, 6))
	_retire()

func _pipes() -> void:
	var unit := _spawn(K.ORGAN, Deck.p(0, 19)) as RigSpecialist
	unit.decide(54, hero, game.query)
	_check(unit.state == S.SALVO and game.shots.shots.size() == 5, "five shots")
	unit.hit_by(&"BEAD", unit.eye, 55)
	_check(unit.state == S.STUN and unit.eye.collision_layer and unit.until == 139, "cancel organ beam")
	unit.decide(288, hero, game.query)
	unit.decide(342, hero, game.query)
	unit.decide(396, hero, game.query)
	_check(unit.pending_hit and unit.power == 28, "uninterrupted beam")
	_retire()

func _seam() -> void:
	var ward := _spawn(K.SIGNAL, Deck.p(0, 16))
	var seam := _spawn(K.SEAM, Deck.p(2, 16)) as Specialist
	seam.decide(seam.until, hero, game.query)
	_check(ward.guarded(60), "beam up")
	game.tools.resonator = Deck.p(1.1, 16, 0.07)
	game.tools._detonate(60)
	_check(not ward.guarded(60) and seam.connected_until < 0, "wave breaks the link immediately")
	_retire()
