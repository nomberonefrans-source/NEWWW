class_name DamageQueue
extends RefCounted
## All components for one owner resolve in order. Two hurt zones can never
## score a second kill. Shotgun pellets and reflected legs are distinct hits.

signal contact(enemy: Runner, amount: int)
signal killed(enemy: Runner, method: StringName)

var enemies: Array[Runner]
var style: StyleMeter
var tick: int
var _hits := {}
var _dedup := {}
var _attack := 0

func _init(roster: Array[Runner], meter: StyleMeter) -> void:
	enemies = roster
	style = meter

func begin(now: int) -> void:
	tick = now
	_hits.clear()
	_dedup.clear()

func new_attack() -> int:
	_attack += 1
	return _attack

func find(zone: Object) -> Runner:
	if zone is Area3D:
		for enemy in enemies:
			if enemy.hp > 0 and enemy.owns(zone):
				return enemy
	return null

func hit(enemy: Runner, amount: float, method: StringName, origin := Vector3.INF,
		weapon := 0, zone: Object = null, attack := 0, part := 0) -> bool:
	if not is_instance_valid(enemy) or enemy.hp == 0 or amount <= 0 or not enemies.has(enemy):
		return false
	if attack != 0:
		var key := Vector3i(attack, enemy.id, part)
		if _dedup.has(key):
			return false
		_dedup[key] = true
	var reduction := enemy.rules.seam_factor if enemy.guarded(tick) else 1.0
	var value := roundi(amount * reduction * enemy.damage_factor(zone, origin, weapon, tick))
	if value <= 0:
		return false
	enemy.hit_by(method, zone, tick)
	enemy.hit_part(zone, value, tick)
	if not _hits.has(enemy.id):
		_hits[enemy.id] = []
	_hits[enemy.id].append({"amount": value, "method": method, "weapon": weapon})
	return true

func resolve(airborne: bool) -> void:
	var deaths: Array[Dictionary] = []
	for enemy in enemies:
		if not _hits.has(enemy.id):
			continue
		var total := 0
		for component: Dictionary in _hits[enemy.id]:
			total += component.amount
			style.strike_weapon(component.weapon, airborne)
			if total >= enemy.hp:
				deaths.append({"enemy": enemy, "method": component.method})
				break
		enemy.hurt(total)
		contact.emit(enemy, total)
	for death in deaths:
		var enemy: Runner = death.enemy
		if death.method != &"FALL":
			style.killed(death.method, enemy.boss, enemy.heavy)
		killed.emit(enemy, death.method)
	_hits.clear()
