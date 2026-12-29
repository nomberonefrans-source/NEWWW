class_name Suit
extends RefCounted

signal hurt(amount: int)
var rules: Ruleset
var hp: int
var grey := 0
var portions: Array[Dictionary] = []
var immune_until := -1
var terrain_until := -1

func _init(config: Ruleset) -> void:
	rules = config
	hp = rules.max_hp

func expire(tick: int) -> void:
	while not portions.is_empty() and tick >= portions[0].expires:
		grey -= portions.pop_front().amount

func damage(amount: int, tick: int, fall := false, terrain := false) -> int:
	if hp <= 0 or (not fall and tick < (terrain_until if terrain else immune_until)):
		return 0
	var loss := mini(hp - int(rules.invincible), amount)
	hp -= loss
	if loss > 0:
		var earned := floori(loss * rules.grey_fraction)
		if hp > 0 and earned > 0:
			portions.append({"amount": earned, "expires": tick + rules.grey_life})
			grey += earned
		if terrain or fall:
			terrain_until = tick + (rules.fall_shield if fall else rules.terrain_shield)
		if not terrain or fall:
			immune_until = tick + (rules.fall_shield if fall else rules.hurt_shield)
		hurt.emit(loss)
	return loss

func restore(amount: int) -> int:
	if hp == 0:
		return 0
	var healed := mini(amount, grey)
	var remaining := healed
	while remaining > 0:
		var used := mini(remaining, portions[0].amount)
		portions[0].amount -= used
		remaining -= used
		if portions[0].amount == 0:
			portions.pop_front()
	hp += healed
	grey -= healed
	return healed

func station() -> void:
	hp = maxi(hp, rules.exit_station)
	grey = 0
	portions.clear()

func ampoule() -> void:
	if hp <= 0:
		return
	var real := mini(rules.max_hp - hp, rules.ampoule_amount)
	var banked := restore(real)
	hp += real - banked
