@tool
extends EditorScript
## ANgin Export Validator
##
## Checks whether any runtime-included script references editor-only class names.
## Run via: Editor → Script Editor → File → Run
##
## A violation means: the class will cause a "Parse Error" in the exported game
## when the referenced class is not included in the .pck.

# Class names that are excluded from exports (update this list when exclude_filter changes).
# Keep in sync with export_presets.cfg → Linux preset → exclude_filter.
const EDITOR_ONLY_CLASSES: Array[String] = [
	"ANginDockManager",
	"ANginHotspotAutomationManager",
	"ANginMainScreen",
	"ANginMainScreenStateMachine",
	"ANginMainScreenContent",
	"ANginTree",
	"ANginTreeButtonFactory",
	"ANginPreview",
	"ANginPreviewInspector",
	"ANginHotspotEditor",
	"ANginHotspotTransition",
	"ANginCursorEditor",
	"ANginHotspotSequenceEditor",
	"ANginGraphInspector",
	"ANginGraphEdit",
	"ANginSettingsView",
	"ANginProjectOverview",
	"ANginHeader",
	"ANginFooter",
	"ANginDock",
	"ANginInspector",
]

# Folders/files excluded from exports — scripts here are allowed to reference editor classes.
const EXCLUDED_PATHS: Array[String] = [
	"addons/angin/plugin",
	"addons/angin/managers/angin_dock_manager",
	"addons/angin/managers/angin_hotspot_automation_manager",
	"addons/angin/factories/",
	"addons/angin/nodes/abstract/",
	"addons/angin/nodes/tree/",
	"addons/angin/nodes/preview/",
	"addons/angin/nodes/settings/",
	"addons/angin/nodes/start/",
	"addons/angin/nodes/shared/",
	"addons/angin/nodes/graph/",
	"addons/angin/nodes/workspace/",
	"addons/angin/states/",
	"addons/angin/state_machines/angin_main_screen_state_machine",
	"addons/angin/editor/",
	"addons/gdresponsive/gdresponsive_plugin",
]


func _run() -> void:
	var violations: Array[String] = []
	_scan_directory("res://addons/angin", violations)

	if violations.is_empty():
		print("✅ ANgin Export Validator: No violations found.")
	else:
		push_warning("❌ ANgin Export Validator: %d violation(s) found:" % violations.size())
		for v in violations:
			push_warning("  " + v)
		print("❌ %d violation(s). See Output panel for details." % violations.size())


func _scan_directory(path: String, violations: Array[String]) -> void:
	var dir := DirAccess.open(path)
	if not dir:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var full_path := path + "/" + name
		if dir.current_is_dir():
			_scan_directory(full_path, violations)
		elif name.ends_with(".gd"):
			_check_file(full_path, violations)
		name = dir.get_next()


func _check_file(path: String, violations: Array[String]) -> void:
	if _is_excluded(path):
		return
	var content := FileAccess.get_file_as_string(path)
	if content.is_empty():
		return
	for class_name_str in EDITOR_ONLY_CLASSES:
		# Match word-boundary: class name followed by space, dot, (, [, :, or newline
		# Simple heuristic — good enough to catch type hints and direct calls
		if _contains_class_reference(content, class_name_str):
			violations.append("%s → references editor-only class '%s'" % [path, class_name_str])


func _contains_class_reference(content: String, class_name_str: String) -> bool:
	var idx := 0
	while true:
		idx = content.find(class_name_str, idx)
		if idx == -1:
			return false
		# Skip if inside a string literal (simple check: look for surrounding quotes)
		var line_start := content.rfind("\n", idx) + 1
		var line_end := content.find("\n", idx)
		if line_end == -1:
			line_end = content.length()
		var line := content.substr(line_start, line_end - line_start).strip_edges()
		# Ignore comment lines and string-only usage like const X = "ClassName"
		if line.begins_with("#") or line.begins_with("const ") and '"' in line:
			idx += class_name_str.length()
			continue
		# Check character after the class name is not alphanumeric (word boundary)
		var after_idx := idx + class_name_str.length()
		if after_idx < content.length():
			var next_char := content[after_idx]
			if next_char.unicode_at(0) == ord("_") or next_char.to_upper() != next_char.to_lower():
				idx += class_name_str.length()
				continue
		return true
	return false


func _is_excluded(path: String) -> bool:
	for excluded in EXCLUDED_PATHS:
		if path.contains(excluded):
			return true
	return false
