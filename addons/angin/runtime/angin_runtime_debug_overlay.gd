class_name ANginRuntimeDebugOverlay
extends PanelContainer
## ANgin Runtime Debug Overlay
##
## Small runtime overlay that shows the current ANgin state and context.

const DEBUG_TOGGLE_ACTION: StringName = &"angin_toggle_debug_overlay"
const DEBUG_TOGGLE_DEFAULT_KEYCODE: int = KEY_F3

var _content_label: Label


func _init() -> void:
	name = "ANginDebugOverlay"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 12
	offset_top = 12

	_content_label = Label.new()
	_content_label.name = "Content"
	_content_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content_label)


func ensure_toggle_action() -> void:
	if InputMap.has_action(DEBUG_TOGGLE_ACTION):
		return
	InputMap.add_action(DEBUG_TOGGLE_ACTION)
	var input_event: InputEventKey = InputEventKey.new()
	input_event.keycode = DEBUG_TOGGLE_DEFAULT_KEYCODE
	InputMap.action_add_event(DEBUG_TOGGLE_ACTION, input_event)


func handle_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(DEBUG_TOGGLE_ACTION):
		return false
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	toggle_visibility()
	if get_viewport():
		get_viewport().set_input_as_handled()

	return true


func toggle_visibility() -> void:
	visible = not visible
	if visible:
		refresh()


func refresh() -> void:
	if not _content_label:
		return

	var chapter: String = _get_runtime_value_as_text(
		ANginChapterManager.RUNTIME_STATE_KEY_CHAPTER, "<none>"
	)
	var node_name: String = _get_runtime_value_as_text(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_NODE, "<none>"
	)
	var location: String = _get_runtime_value_as_text(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_LOCATION, "<none>"
	)
	var scene_name: String = _get_runtime_value_as_text(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_SCENE, "<none>"
	)

	var context_lines: Array[String] = _build_context_lines()
	var context_text: String = "<empty>"
	if not context_lines.is_empty():
		context_text = "\n".join(context_lines)

	_content_label.text = (
		"[F3] Debug Overlay\n"
		+ "Chapter: %s\n" % chapter
		+ "Location: %s / %s\n" % [node_name, location]
		+ "Scene: %s\n\n" % scene_name
		+ "Context:\n%s" % context_text
	)


func _get_runtime_value_as_text(key: String, fallback: String) -> String:
	if not ANgin.ChapterManager:
		return fallback
	var value: Variant = ANgin.ChapterManager.get_runtime_state(key, fallback)
	if value == null:
		return fallback
	var text: String = str(value)
	if text.is_empty():
		return fallback
	return text


func _build_context_lines() -> Array[String]:
	if not ANgin.ChapterManager:
		return []
	var context: Dictionary = ANgin.ChapterManager.get_context()
	if context.is_empty():
		return []

	var lines: Array[String] = []
	_append_context_lines(context, "", lines)
	return lines


func _append_context_lines(dictionary: Dictionary, prefix: String, output: Array[String]) -> void:
	var entries: Array[Dictionary] = []
	for key: Variant in dictionary.keys():
		(
			entries
			. append(
				{
					"key": key,
					"name": str(key),
				}
			)
		)
	entries.sort_custom(func(a: Dictionary, b: Dictionary): return a["name"] < b["name"])

	for entry: Dictionary in entries:
		var key: Variant = entry["key"]
		var key_name: String = entry["name"]
		var path: String = key_name if prefix.is_empty() else "%s.%s" % [prefix, key_name]
		var value: Variant = dictionary[key]
		if value is Dictionary:
			var nested_dictionary: Dictionary = value
			if nested_dictionary.is_empty():
				output.append("%s: {}" % path)
			else:
				_append_context_lines(nested_dictionary, path, output)
			continue
		output.append("%s: %s" % [path, _format_value(value)])


func _format_value(value: Variant) -> String:
	var value_type: Variant.Type = typeof(value)
	if value_type == TYPE_STRING:
		var text: String = value
		text = text.replace("\\", "\\\\")
		text = text.replace('"', '\\"')
		return '"%s"' % text
	if value_type == TYPE_BOOL:
		return "true" if value else "false"
	if value_type == TYPE_NIL:
		return "null"
	return str(value)
