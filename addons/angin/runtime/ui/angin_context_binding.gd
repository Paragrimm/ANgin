@tool
class_name ANginContextBinding
extends RefCounted
## Shared binding logic for Control-based runtime UI that mirrors ANgin context values.

var _owner: Control
var _value_changed: Callable
var _missing_value: Callable
var _context_path_text: String = ""
var _context_path: Array[String] = []
var _last_value: Variant = null
var _has_last_value: bool = false
var _connected: bool = false


func _init(owner: Control, value_changed: Callable, missing_value: Callable = Callable()) -> void:
	_owner = owner
	_value_changed = value_changed
	_missing_value = missing_value


func enter_tree() -> void:
	if _connected or not _has_signal_bus():
		return

	ANgin.SignalBus.connect_if("runtime_context_changed", _on_runtime_context_changed)
	ANgin.SignalBus.connect_if(
		"editor_game_definition_initialized", _on_editor_context_changed, CONNECT_DEFERRED
	)
	ANgin.SignalBus.connect_if(
		"editor_game_definition_context_changed", _on_editor_context_changed, CONNECT_DEFERRED
	)
	_connected = true


func exit_tree() -> void:
	if not _connected or not _has_signal_bus():
		return

	ANgin.SignalBus.disconnect_if("runtime_context_changed", _on_runtime_context_changed)
	ANgin.SignalBus.disconnect_if("editor_game_definition_initialized", _on_editor_context_changed)
	ANgin.SignalBus.disconnect_if(
		"editor_game_definition_context_changed", _on_editor_context_changed
	)
	_connected = false


func set_context_path_text(value: String) -> void:
	_context_path_text = value.strip_edges()
	_context_path = ANginContextPath.parse(_context_path_text)
	_has_last_value = false
	_last_value = null
	if _is_owner_active():
		refresh()


func get_context_path_text() -> String:
	return _context_path_text


func get_context_path() -> Array[String]:
	return _context_path.duplicate()


func refresh() -> void:
	if not _is_owner_active():
		return

	var access: Dictionary = get_current_access()
	if not access.get("valid", false):
		_has_last_value = false
		_last_value = null
		_emit_missing()
		return

	var current_value: Variant = snapshot_value(access.get("value"))
	var previous_value: Variant = current_value
	var is_initial: bool = not _has_last_value
	if _has_last_value:
		previous_value = snapshot_value(_last_value)

	_last_value = snapshot_value(current_value)
	_has_last_value = true
	_emit_value(previous_value, current_value, is_initial)


func get_current_access() -> Dictionary:
	return ANginUtilities.get_path_access(_get_context_root(), _context_path)


func get_current_value(fallback: Variant = null) -> Variant:
	var access: Dictionary = get_current_access()
	if not access.get("valid", false):
		return fallback
	return snapshot_value(access.get("value"))


func get_baseline_access() -> Dictionary:
	return ANginUtilities.get_path_access(_get_baseline_context_root(), _context_path)


func get_baseline_value(fallback: Variant = null) -> Variant:
	var access: Dictionary = get_baseline_access()
	if not access.get("valid", false):
		return fallback
	return snapshot_value(access.get("value"))


static func snapshot_value(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return value.duplicate(true)
	return value


static func format_value(value: Variant) -> String:
	match typeof(value):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if value else "false"
		TYPE_ARRAY, TYPE_DICTIONARY:
			var json_text: String = JSON.stringify(value)
			return json_text if not json_text.is_empty() else str(value)
		_:
			return str(value)


static func is_numeric(value: Variant) -> bool:
	match typeof(value):
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
			return true
		TYPE_STRING:
			var text: String = String(value).strip_edges()
			return text.is_valid_int() or text.is_valid_float()
		_:
			return false


static func to_float(value: Variant, fallback: float = 0.0) -> float:
	match typeof(value):
		TYPE_INT, TYPE_FLOAT:
			return float(value)
		TYPE_BOOL:
			return 1.0 if value else 0.0
		TYPE_STRING:
			var text: String = String(value).strip_edges()
			if text.is_valid_int() or text.is_valid_float():
				return text.to_float()
	return fallback


func _on_editor_context_changed() -> void:
	if not Engine.is_editor_hint():
		return
	refresh()


func _on_runtime_context_changed(
	path: Array[String], old_value: Variant, new_value: Variant
) -> void:
	if not ANginContextPath.is_related(path, _context_path):
		return

	if path == _context_path:
		var previous_value: Variant = snapshot_value(old_value)
		var current_value: Variant = snapshot_value(new_value)
		_last_value = snapshot_value(current_value)
		_has_last_value = true
		_emit_value(previous_value, current_value, false)
		return

	refresh()


func _get_context_root() -> Variant:
	if not ANgin.ChapterManager:
		return {}
	return ANgin.ChapterManager.get_context()


func _get_baseline_context_root() -> Variant:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.context
	return _get_context_root()


func _emit_value(old_value: Variant, new_value: Variant, is_initial: bool) -> void:
	if _value_changed.is_null() or not _value_changed.is_valid():
		return
	_value_changed.call(old_value, new_value, is_initial)


func _emit_missing() -> void:
	if _missing_value.is_null() or not _missing_value.is_valid():
		return
	_missing_value.call()


func _has_signal_bus() -> bool:
	return ANgin != null and ANgin.SignalBus != null


func _is_owner_active() -> bool:
	return _owner != null and is_instance_valid(_owner) and _owner.is_inside_tree()
