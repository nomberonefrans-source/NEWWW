extends SceneTree
## Isolated even when launched under a real user's home.
const Store := preload("res://app/progress/profile_store.gd")
var failures := 0
var checks := 0

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | ", label)

func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _initialize() -> void:
	var folder := "user://tests_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var book := Store.new(folder)
	_check(book.open(2), "open second slot")
	_check(book.checkpoint("L02C", {"hp": 82, "meter": {"deaths": 1}}), "save second slot")
	var foreign := FileAccess.get_file_as_string(book._path(2))
	_check(book.open(1), "open new")
	_check(book.data.checkpoint == "L01A", "start")
	_check(book.checkpoint("L01B", {"hp": 41}), "write revision 1")
	_check(book.remember("Z01"), "write revision 2")
	_check(book.remember("R1"), "write revision 3")
	var path := book._path(1)
	var live := Store.new(folder)
	_check(live.open(1) and live.data.checkpoint == "L01B" and "R1" in live.data.brakes, "resume")
	_put(path, '{"schema":1,"checkpoint":')
	_check(live.open(1) and live.status == "PROFILE_BACKUP", "T12 backup")
	_check(live.data.revision == 2 and "Z01" in live.data.finds and live.data.brakes.is_empty(), "contents of backup")
	_check(live.remember("R1") and live.data.revision == 3, "can save after recovery")
	_check(live.open(1) and live.status.is_empty(), "valid primary restored")
	var snapshot: Dictionary = live.data.duplicate(true)
	snapshot.checkpoint = "res://bad.tscn"
	_put(path, JSON.stringify(snapshot))
	_check(live.open(1) and live.status == "PROFILE_BACKUP" and live.data.checkpoint == "L01B", "no paths or unknown rooms")
	_put(path, '{"schema":94}')
	_check(not live.open(1) and live.read_only and not live.commit(), "future profile protected")
	_check(FileAccess.get_file_as_string(path) == '{"schema":94}', "future intact")
	_put(path, "oops")
	_put(path + ".bak", "oops2")
	_check(not live.open(1) and not live.commit(), "two damaged files read-only")
	_check(FileAccess.get_file_as_string(path) == "oops" and FileAccess.get_file_as_string(path + ".bak") == "oops2", "quarantine")
	_check(live.open(3), "empty slot still available")
	var grade := StyleMeter.new().finish(2000, 190, false)
	_check(live.finish("L01C", grade, "WATCH", 1), "commit grade")
	_check(live.open(3) and live.data.checkpoint == "L02A" and live.data.records.size() == 1, "unlocked chapter")
	_check(live.wave(9, 1200, 417, 1) and live.open(3) and live.data.checkpoint == "L02A", "separate arena record")
	_check(foreign == FileAccess.get_file_as_string(book._path(2)), "no cross-slot writes")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("T12 | isolated slots | ", checks, " checks | ", failures, " failed")
	quit(1 if failures else 0)
