class_name ProfileStore
extends RefCounted
## Only IDs from Voyage are accepted. No deserialization of objects or file
## paths from user data. Failed commits leave a playable in-memory revision.

const V := preload("res://data/voyage.tres")
const SCHEMA := 1
const LIMIT := 1048576
const SLOTS := 3
var folder: String
var slot := 1
var data: Dictionary
var status := ""
var read_only := false
var dirty := false

func _init(directory := "user://profiles") -> void:
	folder = directory
	data = _blank()

func _blank() -> Dictionary:
	return {"schema": SCHEMA, "revision": 0, "unlocked": ["L01"], "checkpoint": "L01A",
		"run": {}, "finds": [], "brakes": [], "endings": [], "records": {}, "console": false,
		"heard": [], "finished": [], "wave": {}, "opened": false}

func _path(index: int) -> String:
	return folder.path_join("slot_%d.json" % index)

func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var stream := FileAccess.open(path, FileAccess.READ)
	if not stream or stream.get_length() > LIMIT:
		return {}
	var json := JSON.new()
	if json.parse(stream.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	return json.data

func _number(value: Variant, maximum := 2147483647) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0 and value <= maximum and floor(value) == value

func _valid(candidate: Dictionary) -> bool:
	for key: String in _blank():
		if not candidate.has(key):
			return false
	if candidate.schema != SCHEMA or not _number(candidate.revision):
		return false
	if not candidate.checkpoint is String or not V.valid(candidate.checkpoint) or not candidate.checkpoint.begins_with("L"):
		return false
	for key in ["unlocked", "finds", "brakes", "endings", "finished", "heard"]:
		if not candidate[key] is Array or candidate[key].size() > 800:
			return false
		for item in candidate[key]:
			if not item is String or item.length() > 72:
				return false
			if key in ["unlocked", "finished"] and not V.missions.has(item):
				return false
			if key == "brakes" and item not in ["R1", "R2", "R3"]:
				return false
			if key == "finds" and (item.length() != 3 or not item.begins_with("Z") or not V.missions.has("L" + item.right(2))):
				return false
	if V.chapter(candidate.checkpoint) not in candidate.unlocked or "L01" not in candidate.unlocked:
		return false
	if not candidate.opened is bool or not candidate.console is bool:
		return false
	for key in ["records", "wave", "run"]:
		if not candidate[key] is Dictionary:
			return false
	var run: Dictionary = candidate.run
	if not _number(run.get("hp", 100), 100) or not run.get("meter", {}) is Dictionary:
		return false
	if not run.get("assisted", false) is bool or run.get("mode", "WATCH") not in ["RAID", "WATCH", "STORM"]:
		return false
	var returned: Variant = run.get("returned", "")
	if returned != "" and (not returned is String or returned != V.decks[candidate.checkpoint].get("trial", "")):
		return false
	if not _number(run.get("slot", 0), 6) or not run.get("issued", false) is bool:
		return false
	var valves: Variant = run.get("valves", [])
	if not valves is Array or valves.size() > V.steps(candidate.checkpoint).size():
		return false
	for item in valves:
		if candidate.checkpoint != "L05C" or item not in V.steps("L05C") or valves.count(item) > 1:
			return false
	var values: Dictionary = run.get("meter", {})
	for key in ["elapsed", "wounds", "deaths", "kills", "points"]:
		if not _number(values.get(key, 0)):
			return false
	for key in ["special", "triple"]:
		if not values.get(key, false) is bool:
			return false
	for record in candidate.records.values():
		if not record is Dictionary or record.get("rank") not in StyleMeter.RANKS:
			return false
		for key in ["points", "total", "elapsed"]:
			if not _number(record.get(key)):
				return false
	for key in ["seed", "cleared", "points", "revision"]:
		if not _number(candidate.wave.get(key, 0)):
			return false
	return true

func open(index: int) -> bool:
	if index < 1 or index > SLOTS:
		return false
	slot = index
	status = ""
	dirty = false
	read_only = false
	data = _blank()
	var path := _path(slot)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		return true
	for suffix in ["", ".bak"]:
		var candidate := _parse(path + suffix)
		if _number(candidate.get("schema")) and candidate.schema > SCHEMA:
			status = "PROFILE_NEWER"
			read_only = true
			return false
		if _valid(candidate):
			data = candidate
			if not suffix.is_empty():
				status = "PROFILE_BACKUP"
			return true
	status = "PROFILE_INVALID"
	read_only = true
	return false

func _write(path: String, revision: Dictionary) -> bool:
	var temp := path + ".tmp"
	var handle := FileAccess.open(temp, FileAccess.WRITE)
	if not handle:
		return false
	var serialized := JSON.stringify(revision)
	handle.store_string(serialized)
	handle.flush()
	var error := handle.get_error()
	handle.close()
	var result := _parse(temp)
	if error != OK or not _valid(result) or FileAccess.get_file_as_string(temp) != serialized:
		return false
	var old := _parse(path)
	if _valid(old):
		var backup := path + ".bak"
		if DirAccess.copy_absolute(path, backup + ".tmp") != OK:
			return false
		if not _valid(_parse(backup + ".tmp")) or DirAccess.rename_absolute(backup + ".tmp", backup) != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK

func commit() -> bool:
	dirty = true
	if read_only:
		return false
	var next := data.duplicate(true)
	next.revision = int(data.revision) + 1
	if DirAccess.make_dir_recursive_absolute(folder) == OK and _valid(next) and _write(_path(slot), next):
		data = next
		dirty = false
		status = ""
		return true
	status = "PROFILE_IO"
	return false

func checkpoint(id: String, snapshot: Dictionary) -> bool:
	if not id.begins_with("L") or not V.valid(id):
		return false
	var chapter := V.chapter(id)
	if not chapter in data.unlocked:
		data.unlocked.append(chapter)
	data.checkpoint = id
	data.run = {"meter": snapshot.get("meter", {}).duplicate(true), "hp": snapshot.get("hp", 100),
		"assisted": snapshot.get("assisted", false), "mode": snapshot.get("mode", "WATCH"),
		"returned": snapshot.get("returned", ""), "slot": snapshot.get("slot", 0), "issued": snapshot.get("issued", false)}
	if id == "L01B":
		data.opened = true
	return commit()

func trial_available(id: String) -> bool:
	return id in data.brakes or V.trial_mission(id) in data.finished

func remember(id: String) -> bool:
	var list: Array = data.brakes if id.begins_with("R") else data.finds
	if not ((id.begins_with("R") and V.valid(id)) or (id.length() == 3 and id.begins_with("Z") and
			V.missions.has("L" + id.right(2)))):
		return false
	if id in list:
		return true
	list.append(id)
	return commit()

func heard(lines: Array) -> void:
	for line in lines:
		if String(line) not in data.heard:
			data.heard.append(String(line))

func result_key(mission: String, category: String, revision: int) -> String:
	return "%s/%s/%d" % [mission, category, revision]

func record(id: String, grade: Dictionary, category: String, revision: int) -> void:
	var chapter := V.chapter(id)
	var key := result_key(chapter, category, revision)
	var old: Dictionary = data.records.get(key, {})
	var improve := old.is_empty()
	if not improve:
		var order := StyleMeter.RANKS.find(grade.rank) - StyleMeter.RANKS.find(old.rank)
		improve = order > 0 or (order == 0 and (grade.points > old.points or
				(grade.points == old.points and grade.elapsed < old.elapsed)))
	if improve:
		data.records[key] = grade.duplicate(true)
	if chapter not in data.finished:
		data.finished.append(chapter)

func finish(id: String, grade: Dictionary, category: String, revision: int) -> bool:
	record(id, grade, category, revision)
	var chapter := V.chapter(id)
	var next: String = V.missions[chapter].after
	if not next.is_empty():
		return checkpoint(next, {})
	return checkpoint(chapter + "A", {})

func wave(cleared: int, points: int, rng_seed: int, revision: int) -> bool:
	var best: Dictionary = data.wave
	if cleared > best.get("cleared", -1) or (cleared == best.get("cleared", -1) and points > best.get("points", -1)):
		data.wave = {"cleared": cleared, "points": points, "seed": rng_seed, "revision": revision}
		return commit()
	return true
