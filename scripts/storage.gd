extends RefCounted

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var input := FileAccess.open(path, FileAccess.READ)
	if input == null or input.get_length() > 32768:
		return {}
	var json := JSON.new()
	if json.parse(input.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	return json.data

static func write(path: String, data: Dictionary) -> bool:
	var temp := path + ".tmp"
	var output := FileAccess.open(temp, FileAccess.WRITE)
	if output == null:
		return false
	output.store_string(JSON.stringify(data))
	var status := output.get_error()
	output.close()
	if status != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) == OK
