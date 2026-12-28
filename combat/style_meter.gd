class_name StyleMeter
extends RefCounted
## Multipliers affect score alone. Integer 240ths avoid accumulating rounding drift.

const BASE := {
	&"HEAVY": 180, &"KILL": 100, &"BOSS": 600, &"RETURN": 75, &"CATCH": 60, &"CROSS": 110,
	&"CRUSH": 90, &"AERIAL": 80, &"PARRY": 55, &"NET": 100, &"CLEAN": 150,
}
const RANKS := ["D", "C", "B", "A", "S", "K"]

var points := 0
var multiplier := 1.0
var last: Array[Dictionary] = []
var chain := 0
var kills := 0
var wounds := 0
var deaths := 0
var elapsed := 0
var triple_catch := false
var special := false
var _recent: StringName
var _same := 0
var _idle := 0
var _in_air := {}
var _meter_steps := 240

func start_room() -> void:
	_in_air.clear()
	_idle = 0
	_recent = &""
	_same = 0
	last.clear()
	chain = 0
	_meter_steps = 240
	multiplier = 1.0

func advance(in_combat: bool, on_floor: bool) -> void:
	elapsed += 1
	if on_floor:
		_in_air.clear()
	if not in_combat:
		return
	_idle += 1
	if _idle > 180:
		_meter_steps = maxi(240, _meter_steps - 1)
		multiplier = _meter_steps / 240.0
		if _meter_steps == 240:
			chain = 0

func _award(key: StringName, kind: StringName) -> int:
	var different := _recent != key
	_same = 1 if different else _same + 1
	var amount := roundi(BASE[kind] * (0.4 if _same >= 3 else 1.0) * multiplier)
	points += amount
	if different:
		_meter_steps = mini(720, _meter_steps + 36)
		multiplier = _meter_steps / 240.0
	_recent = key
	_idle = 0
	chain += 1
	for i in range(last.size() - 1, -1, -1):
		if last[i].key == key:
			last.remove_at(i)
	last.push_front({"key": key, "kind": kind, "points": amount, "at": elapsed})
	last.resize(mini(last.size(), 3))
	return amount

func note(kind: StringName) -> int:
	return _award(kind, kind)

func hurt() -> void:
	wounds += 1
	_meter_steps = maxi(240, _meter_steps - 120)
	multiplier = _meter_steps / 240.0
	chain = 0

func killed(method: StringName, boss := false, heavy := false) -> void:
	kills += 1
	if method == &"BEAD":
		note(&"RETURN")
	if method == &"CRUSH":
		note(&"CRUSH")
		special = true
	var kind := &"HEAVY" if heavy else &"KILL"
	_award(StringName("KILL_" + String(method)), &"BOSS" if boss else kind)

func strike_weapon(slot: int, airborne: bool) -> void:
	if not airborne or slot == 0:
		return
	_in_air[slot] = elapsed
	for id in _in_air.keys():
		if elapsed - _in_air[id] >= 180:
			_in_air.erase(id)
	if _in_air.size() >= 3:
		note(&"AERIAL")
		_in_air.clear()

func rank() -> String:
	return RANKS[clampi(floori((multiplier - 1.0) * 2.5 + 0.00001), 0, 5)]

func finish(target_points: int, par_seconds: int, k_goal: bool) -> Dictionary:
	var total := roundi(70 * minf(1, float(points) / target_points)
			+ 20 * minf(1, par_seconds * 60.0 / maxi(1, elapsed))
			+ maxf(0, 10 - 2 * wounds - 4 * deaths))
	var stamp := "D"
	if total >= 50: stamp = "C"
	if total >= 65: stamp = "B"
	if total >= 80: stamp = "A"
	if total >= 92: stamp = "S"
	if total == 100 and deaths == 0 and k_goal: stamp = "K"
	return {"rank": stamp, "total": total, "points": points, "elapsed": elapsed,
			"wounds": wounds, "deaths": deaths, "kills": kills, "special": k_goal}

func snapshot() -> Dictionary:
	return {"points": points, "elapsed": elapsed, "kills": kills, "wounds": wounds,
		"deaths": deaths, "triple": triple_catch, "special": special}

func restore(data: Dictionary) -> void:
	start_room()
	points = int(data.get("points", 0))
	elapsed = int(data.get("elapsed", 0))
	kills = int(data.get("kills", 0))
	wounds = int(data.get("wounds", 0))
	deaths = int(data.get("deaths", 0))
	triple_catch = data.get("triple", false)
	special = data.get("special", false)
