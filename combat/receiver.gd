class_name Receiver
extends RefCounted

signal activated(manual: bool)
signal rejected

var channel: StringName
var allow_live: bool
var opened := false
var bypassed := false

func _init(id: StringName, combat: bool = false) -> void:
	channel = id
	allow_live = combat

func accept(shot: Shot) -> bool:
	if opened:
		return false
	var matches := shot.channel == channel or (allow_live and shot.channel.is_empty())
	if shot.kind != Shot.Kind.RETURNED or not matches:
		rejected.emit()
		return false
	opened = true
	activated.emit(false)
	return true

func manual_release(enabled: bool) -> bool:
	if opened or not enabled:
		return false
	opened = true
	bypassed = true
	activated.emit(true)
	return true
