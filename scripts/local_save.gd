extends RefCounted

const MAX_BYTES := 262144
const BROWSER_VERSION := 1

enum BrowserRead { EMPTY, OK, INCOMPATIBLE }

static var _browser_write_blocked := false

static func read(path: String,state) -> bool:
	var window := _browser_window()
	if window != null:
		var result := _read_browser_payload(window.GherkinSaveState,state)
		# Never replace a cloud save that this version could not load.
		_browser_write_blocked = result==BrowserRead.INCOMPATIBLE
		if _browser_write_blocked and JavaScriptBridge.eval("typeof window.gherkinIncompatible === 'function'",true)==true:
			window.gherkinIncompatible()
		return result==BrowserRead.OK
	for candidate in [path,path+".bak"]:
		var data := _decode(candidate)
		if not data.is_empty() and state.restore(data):
			return true
	return false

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

static func _browser_window() -> JavaScriptObject:
	if not OS.has_feature("web") or JavaScriptBridge.eval("typeof window.gherkinSave === 'function'",true)!=true:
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
