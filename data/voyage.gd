class_name Voyage
extends Resource
## Room data uses (x, depth, altitude) as in the atlas. No scene paths come from saves.

@export var missions: Dictionary
@export var decks: Dictionary
@export var costs: PackedInt32Array
@export var free_seed := 417
@export var free_rest := 300
@export var free_launch := 17.0
@export var lane_speed := 2.0
@export var warning_duration := 66
@export var list_limit := 10
@export var reserve_age := 240
@export var stall_ticks := 120
@export var casing_hp := 60
@export var ladder_misses := 2
@export var step_misses := 3
@export var response_ticks := 360
@export var knock_interval := 17
@export var step_radius := 2.75

func valid(room: String) -> bool:
	return room in decks

func chapter(room: String) -> String:
	return room.left(3) if room.begins_with("L") else room

func next(room: String) -> String:
	return decks[room].get("next", "")

func difficulty(room: String) -> int:
	var index := floori((maxi(1, chapter(room).right(2).to_int()) - 1) / 3.0)
	return int(decks[room].get("budget", 7 + 3 * index))

func grant(room: String) -> int:
	return int(decks[room].get("grant", 0))

func steps(room: String) -> Array:
	return decks[room].get("steps", [])

func boss(room: String) -> bool:
	return decks[room].get("boss", false)

func trial_mission(id: String) -> String:
	for key: String in decks:
		if decks[key].get("trial", "") == id:
			return chapter(key)
	return ""

func on_entry(room: String) -> Array:
	return decks[room].get("tools", [])

func trials(room: String) -> bool:
	return decks.has(room) and room.begins_with("R")

func objective(room: String) -> String:
	return decks[room].get("task", "")

func has_hook(room: String) -> bool:
	return decks[room].get("hook", false)

func result(room: String, meter: StyleMeter) -> Dictionary:
	var entry: Dictionary = missions[chapter(room)]
	var special := meter.triple_catch if chapter(room) == "L01" else meter.special
	return meter.finish(entry.goal, entry.seconds, special)
