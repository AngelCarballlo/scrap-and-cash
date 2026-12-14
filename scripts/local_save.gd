extends RefCounted

const MAX_BYTES := 262144

static func read(path: String,state) -> bool:
	for candidate in [path,path+".bak"]:
		var data := _decode(candidate)
		if not data.is_empty() and state.restore(data):
			return true
	return false

static func write(path: String,state) -> bool:
	var pending := path+".tmp"
	var payload := JSON.stringify(state.snapshot())
	if payload.to_utf8_buffer().size()>MAX_BYTES or not _write_text(pending,payload):
		return false
	var previous := _decode(path)
	var validator: RefCounted = state.get_script().new()
	if not previous.is_empty() and validator.restore(previous):
		var pending_backup := path+".bak.tmp"
		if not _write_text(pending_backup,JSON.stringify(previous)):
			return false
		if _move(pending_backup,path+".bak") != OK:
			return false
	return _move(pending,path) == OK

static func _decode(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var input := FileAccess.open(path,FileAccess.READ)
	if input == null or input.get_length() > MAX_BYTES:
		return {}
	var parser := JSON.new()
	if parser.parse(input.get_as_text()) == OK and parser.data is Dictionary:
		return parser.data
	return {}

static func _write_text(path: String,value: String) -> bool:
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(value)
	f.flush()
	var error := f.get_error()
	f.close()
	return error == OK

static func _move(src: String,dst: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(dst))
