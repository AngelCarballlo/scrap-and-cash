extends RefCounted

const MAX_BYTES := 262144
const BROWSER_VERSION := 1

enum BrowserRead { EMPTY, OK, INCOMPATIBLE }

enum DiskSlot { NORMAL, RECOVERED_BACKUP, PROTECTED }

static var _browser_write_blocked := false
static var _disk_slots := {}

static func read(path: String,state) -> bool:
	var window := _browser_window()
	if window != null:
		var result := _read_browser_payload(window.GherkinSaveState,state)
		# Never replace a cloud save that this version could not load.
		_browser_write_blocked = result==BrowserRead.INCOMPATIBLE
		if _browser_write_blocked and JavaScriptBridge.eval("typeof window.gherkinIncompatible",true)=="function":
			window.gherkinIncompatible()
		return result==BrowserRead.OK
	return _read_disk(path,state)

# Distinguish an empty slot from one whose files exist but cannot be read.
# Retain a damaged primary and its valid backup byte-for-byte; subsequent
# recovered progress has a separate, atomically replaced file of its own.
static func _read_disk(path: String,state) -> bool:
	var primary := _decode(path)
	var backup := _decode(path+".bak")
	var recovered := _decode(path+".recovered")
	var version: Variant = state.get_script().get_script_constant_map().get("VERSION")
	var future := false
	for data: Dictionary in [primary,backup,recovered]:
		var theirs: Variant = data.get("version")
		if (version is int or version is float) and (theirs is int or theirs is float) and theirs>version:
			future = true
	var backup_exists := FileAccess.file_exists(path+".bak")
	var recovery_exists := FileAccess.file_exists(path+".recovered")
	var inspector: RefCounted = state.get_script().new()
	var backup_ok: bool = not backup.is_empty() and inspector.restore(backup)
	var mode := DiskSlot.NORMAL
	# The recovered file is created only after successfully saving later
	# gameplay. It stays authoritative even if an update learns to read
	# the original primary which preceded that recovery session.
	var loaded: bool = not recovered.is_empty() and state.restore(recovered)
	if loaded:
		mode = DiskSlot.RECOVERED_BACKUP
	elif not primary.is_empty() and state.restore(primary):
		loaded = true
		if recovery_exists:
			mode = DiskSlot.PROTECTED # An unknown recovery may contain more recent progress.
		elif backup_exists and not backup_ok:
			mode = DiskSlot.RECOVERED_BACKUP
	elif backup_ok:
		loaded = state.restore(backup)
		if FileAccess.file_exists(path) or recovery_exists:
			mode = DiskSlot.PROTECTED if recovery_exists else DiskSlot.RECOVERED_BACKUP
	elif FileAccess.file_exists(path) or backup_exists or recovery_exists:
		mode = DiskSlot.PROTECTED
	if future:
		mode = DiskSlot.PROTECTED
	_disk_slots[path] = mode
	return loaded

static func write(path: String,state) -> bool:
	var window := _browser_window()
	if window != null:
		if _browser_write_blocked:
			return false
		var envelope := _encode_browser_snapshot(state)
		if envelope.is_empty():
			return false
		var accepted: Variant = window.gherkinSave(envelope)
		return accepted!=false
	if not _disk_slots.has(path):
		_read_disk(path,state.get_script().new())
	var mode: int = _disk_slots[path]
	if mode==DiskSlot.PROTECTED:
		return false
	var pending := path+".recovered.tmp" if mode==DiskSlot.RECOVERED_BACKUP else path+".tmp"
	var payload := JSON.stringify(state.snapshot())
	if payload.to_utf8_buffer().size()>MAX_BYTES or not _write_text(pending,payload):
		return false
	if mode==DiskSlot.RECOVERED_BACKUP:
		var candidate := _decode(pending)
		var recovery_validator: RefCounted = state.get_script().new()
		if candidate.is_empty() or not recovery_validator.restore(candidate):
			return false
		return _move(pending,path+".recovered")==OK
	var previous := _decode(path)
	var validator: RefCounted = state.get_script().new()
	if not previous.is_empty() and validator.restore(previous):
		var pending_backup := path+".bak.tmp"
		if not _write_text(pending_backup,JSON.stringify(previous)):
			return false
		if _move(pending_backup,path+".bak") != OK:
			return false
	return _move(pending,path) == OK

static func _browser_window() -> JavaScriptObject:
	if not OS.has_feature("web") or JavaScriptBridge.eval("typeof window.gherkinSave",true)!="function":
		return null
	return JavaScriptBridge.get_interface("window")

static func _read_browser_payload(payload: Variant,state) -> BrowserRead:
	if payload==null or (payload is String and payload.is_empty()):
		return BrowserRead.EMPTY
	if not payload is String or payload.to_utf8_buffer().size()>MAX_BYTES:
		return BrowserRead.INCOMPATIBLE
	var parser := JSON.new()
	if parser.parse(payload)!=OK or not parser.data is Dictionary:
		return BrowserRead.INCOMPATIBLE
	var envelope: Dictionary = parser.data
	var version: Variant = envelope.get("version")
	var data: Variant = envelope.get("data")
	if not (version is float or version is int) or version!=BROWSER_VERSION or not data is Dictionary:
		return BrowserRead.INCOMPATIBLE
	return BrowserRead.OK if state.restore(data) else BrowserRead.INCOMPATIBLE

static func _encode_browser_snapshot(state) -> String:
	var payload := JSON.stringify({"version":BROWSER_VERSION,"data":state.snapshot()})
	return payload if payload.to_utf8_buffer().size()<=MAX_BYTES else ""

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
