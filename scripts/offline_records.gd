class_name OfflineRecords
extends Node

var save_path := "user://offline_records.json"
var records := {}

static func current() -> OfflineRecords:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Records") as OfflineRecords

func _ready() -> void:
	load_records()

func load_records() -> void:
	records = {}
	var parser := JSON.new()
	if not FileAccess.file_exists(save_path) or parser.parse(FileAccess.get_file_as_string(save_path)) != OK or not parser.data is Dictionary: return
	for key in parser.data:
		var entry: Variant = parser.data[key]
		if entry is Dictionary and entry.get("best_time") is float and is_finite(entry.best_time) and entry.best_time > 0 and (entry.get("deflects") is int or entry.get("deflects") is float) and entry.deflects >= 0:
			records[key] = {"best_time": float(entry.best_time), "deflects": int(entry.deflects)}

func record_clear(id: String, seconds: float, deflects: int) -> Error:
	if id.is_empty() or not is_finite(seconds) or seconds <= 0 or deflects < 0: return ERR_INVALID_PARAMETER
	var next := records.duplicate(true)
	var old: Dictionary = next.get(id, {})
	next[id] = {"best_time": minf(seconds, float(old.get("best_time", INF))), "deflects": maxi(deflects, int(old.get("deflects", 0)))}
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(next))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK: error = DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path + ".tmp"), ProjectSettings.globalize_path(save_path))
	if error == OK: records = next
	return error
