extends RefCounted

const DEFAULT_SAVE_PATH := "user://lojikal_save.json"


static func save_game(simulation: Node, path: String = DEFAULT_SAVE_PATH) -> bool:
	if simulation == null or not simulation.has_method("to_save_dict"):
		return false
	var payload: Dictionary = simulation.to_save_dict()
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


static func load_game(simulation: Node, path: String = DEFAULT_SAVE_PATH) -> bool:
	if simulation == null or not simulation.has_method("load_save_dict"):
		return false
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var content := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(content)
	if not (parsed is Dictionary):
		return false
	return simulation.load_save_dict(parsed)


static func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return true
	var abs_path := ProjectSettings.globalize_path(path)
	return DirAccess.remove_absolute(abs_path) == OK
