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

func valid(room: String) -> bool:
	return room in decks

func chapter(room: String) -> String:
	return room.left(3) if room.begins_with("L") else room

func next(room: String) -> String:
	return decks[room].get("next", "")

func difficulty(room: String) -> int:
	return int(decks[room].get("budget", 7))

func on_entry(room: String) -> Array:
	return decks[room].get("tools", [])

func trials(room: String) -> bool:
	return room.begins_with("R")

func objective(room: String) -> String:
	return decks[room].get("task", "")

func has_hook(room: String) -> bool:
	return decks[room].get("hook", false)

func result(room: String, meter: StyleMeter) -> Dictionary:
	var entry: Dictionary = missions[chapter(room)]
	var special := meter.triple_catch if chapter(room) == "L01" else meter.special
	return meter.finish(entry.goal, entry.seconds, special)
