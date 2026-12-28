class_name CommandFrame
extends RefCounted

var tick: int
var move := Vector2.ZERO
var look := Vector2.ZERO
var held := {}
var pressed := {}
var released := {}

func _init(time: int) -> void:
	tick = time

func down(action: StringName) -> bool:
	return held.has(action) or pressed.has(action)

func tapped(action: StringName) -> bool:
	return pressed.has(action)
