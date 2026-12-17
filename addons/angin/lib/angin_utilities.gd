@tool
class_name ANginUtilities
extends RefCounted
## ANgin Utilities
##
## Library of static functions and variables that are relevant for the whole project


static func is_name_unique(definitions: Dictionary, name: String) -> bool:
	return not definitions.has(name)


static func get_definition_names(definitions: Dictionary) -> Array[String]:
	return definitions.keys()


## Pending saves keyed by resource_path. Flushed at end of frame via ANgin._flush_save_queue().
static var _save_queue: Dictionary = {}
static var _save_flush_pending: bool = false
static var _editor_icon_provider: ANginEditorIconProvider = null
static var _fallback_editor_icon: Texture2D

const FILE_MODE_OPEN_FILE: int = FileDialog.FILE_MODE_OPEN_FILE
const FILE_MODE_OPEN_FILES: int = FileDialog.FILE_MODE_OPEN_FILES
const FILE_MODE_SAVE_FILE: int = FileDialog.FILE_MODE_SAVE_FILE


## Queues a resource for saving at end of the current frame.
## Multiple calls within the same frame collapse into a single disk write per resource.
static func save(resource: Resource) -> void:
	# Resolve which resource to actually write to disk.
	var target: Resource
	if resource.resource_path:
		target = resource
	elif ANgin.ChapterManager and ANgin.ChapterManager.current:
		target = ANgin.ChapterManager.current
	elif ANgin.GameDefinition:
		target = ANgin.GameDefinition
	else:
		return

	_save_queue[target.resource_path] = target
	if not _save_flush_pending:
		_save_flush_pending = true
		ANgin.call_deferred("_flush_save_queue")


## Immediately writes all queued resources to disk. Called by ANgin at end of frame.
static func flush_saves() -> void:
	for res: Resource in _save_queue.values():
		ResourceSaver.save(res)
	_save_queue.clear()
	_save_flush_pending = false


static func get_editor_icon(icon: String) -> Texture2D:
	if _editor_icon_provider:
		var provider_icon: Variant = _editor_icon_provider.get_icon(icon)
		if provider_icon is Texture2D:
			return provider_icon
	return _get_fallback_editor_icon()


static func set_editor_icon_provider(provider: ANginEditorIconProvider) -> void:
	_editor_icon_provider = provider


static func _get_fallback_editor_icon() -> Texture2D:
	if _fallback_editor_icon:
		return _fallback_editor_icon
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color8(255, 194, 71, 255))
	_fallback_editor_icon = ImageTexture.create_from_image(image)
	return _fallback_editor_icon


static func is_out_of_bounds(array: Array, index: int) -> bool:
	return index < 0 or index >= array.size()


static func move_array_item(array: Array, index: int, direction: int = 1) -> void:
	var target_index: int = index + direction
	if is_out_of_bounds(array, target_index):
		target_index = 0 if direction > 0 else array.size() - 1
	var temp: Variant = array[target_index]
	array[target_index] = array[index]
	array[index] = temp


static func check_requirements(
	array: Array[ANginRequirementDefinition], context: Dictionary = {}
) -> bool:
	if context.is_empty() and ANgin.ChapterManager:
		context = ANgin.ChapterManager.get_context()
	if array.is_empty():
		return true
	return array.all(
		func(requirement: ANginRequirementDefinition): return requirement.check(context)
	)


## Returns the value at the given path in a dictionary or array root.
## Returns null if the path does not exist or is invalid.
static func get_value_at_path(root: Variant, path: Array[String]) -> Variant:
	var access: Dictionary = get_path_access(root, path)
	return access["value"] if access["valid"] else null


static func path_exists(root: Variant, path: Array[String]) -> bool:
	return get_path_access(root, path)["valid"]


static func get_path_access(root: Variant, path: Array[String]) -> Dictionary:
	var current: Variant = root
	var container: Variant = null
	var segment: String = ""
	if path.is_empty():
		return {
			"valid": true,
			"value": current,
			"container": null,
			"segment": "",
		}
	for next_segment: String in path:
		container = current
		segment = next_segment
		if current is Dictionary:
			if not current.has(segment):
				return {
					"valid": false,
					"value": null,
					"container": container,
					"segment": segment,
				}
			current = current[segment]
			continue
		if current is Array:
			var index: int = ANginContextPath.decode_array_index(segment)
			if index < 0 or index >= current.size():
				return {
					"valid": false,
					"value": null,
					"container": container,
					"segment": segment,
				}
			current = current[index]
			continue
		return {
			"valid": false,
			"value": null,
			"container": container,
			"segment": segment,
		}
	return {
		"valid": true,
		"value": current,
		"container": container,
		"segment": segment,
	}


## Generic helper: read existing definition (identifier used also as resource_name) or create & register a new one.
## - identifier: static identifier string of the definition class
## - definition_class: the GDScript class reference (must provide .new())
## Returns the typed definition resource (caller may cast).
static func definition_get_or_create(identifier: String, definition_class: GDScript) -> Resource:
	if not ANgin.ChapterManager or not ANgin.ChapterManager.current:
		return null
	var existing = ANgin.ChapterManager.current.read(identifier, identifier)
	if existing:
		return existing
	var created: Resource = definition_class.new()
	created.resource_name = identifier
	return ANgin.ChapterManager.current.create_or_get(identifier, created)


## Update (persist) a definition via the ChapterManager if available.
## resource_name will be ensured (fallback to identifier if empty).
static func definition_update(identifier: String, definition: Resource) -> void:
	if not ANgin.ChapterManager or not ANgin.ChapterManager.current or not definition:
		return
	if definition.resource_name.is_empty():
		definition.resource_name = identifier
	ANgin.ChapterManager.current.update(identifier, definition.resource_name, definition)


static func get_scene_root() -> Node:
	var scene_tree := Engine.get_main_loop()
	if scene_tree and scene_tree is SceneTree:
		return (scene_tree as SceneTree).root
	return null


## Source: https://gist.github.com/gruebite/114a7d5c9d5878e5a996294d83649857
## Instantiates a scene based on [param clss_name]. Scene must be located next
## to the associated class.
static func scene(clss_name: GDScript) -> Node:
	if not clss_name:
		return null
	var scn_path := scene_path(clss_name)
	if scn_path.is_empty():
		if not clss_name.can_instantiate():
			return null
		return clss_name.new()
	var scn: PackedScene = ResourceLoader.load(scn_path)
	if not scn:
		return null
	var node: Node = scn.instantiate()
	node.name = clss_name.to_string()
	return node


## Source: https://gist.github.com/gruebite/114a7d5c9d5878e5a996294d83649857
static func scene_path(clss_name: GDScript) -> String:
	if not clss_name:
		return ""
	var clss_path := clss_name.resource_path
	if clss_path.is_empty() or not clss_path.ends_with(".gd"):
		return ""
	var scn_path := clss_path.get_basename() + ".tscn"
	return scn_path if ResourceLoader.exists(scn_path) else ""


static func open_file_dialog(
	title: String,
	file_mode: int,
	signal_name: StringName,
	callable: Callable,
	filters: Array[String] = [],
	current_dir: String = ""
) -> void:
	if not callable.is_valid():
		return

	var dialog := FileDialog.new()
	dialog.file_mode = file_mode
	dialog.filters = PackedStringArray(filters)
	dialog.title = title
	dialog.size = ANginTheme.SIZE_DIALOG
	dialog.access = FileDialog.ACCESS_RESOURCES

	# Determine starting directory: explicit arg → GameDefinition.root_folder → default
	var effective_dir := current_dir
	if effective_dir.is_empty() and ANgin.GameDefinition and not ANgin.GameDefinition.root_folder.is_empty():
		effective_dir = ANgin.GameDefinition.root_folder
	if not effective_dir.is_empty():
		dialog.current_dir = effective_dir

	var parent: Node = get_scene_root()
	if not parent:
		return
	parent.add_child(dialog)

	# Connect the user's callback and ensure dialog is freed after use
	var cleanup_dialog := func() -> void:
		if is_instance_valid(dialog):
			dialog.queue_free()
	dialog.connect(signal_name, callable)
	dialog.connect(signal_name, cleanup_dialog.unbind(1), CONNECT_ONE_SHOT)

	# Also free the dialog when canceled or closed
	dialog.canceled.connect(func() -> void: dialog.queue_free())
	dialog.close_requested.connect(func() -> void: dialog.queue_free())

	dialog.popup_centered(dialog.size)


static func get_sanitized_path(path: String, file_extension: String = ".tres") -> String:
	if not file_extension.is_empty() and not file_extension.begins_with("."):
		file_extension = "." + file_extension
	if not file_extension.is_empty() and not path.ends_with(file_extension):
		path += file_extension
	path = path.replacen("..", ".")
	return path


static func get_file_name(path: String) -> String:
	var path_splitted: PackedStringArray = path.split("/")
	var full_file_name: String = path_splitted[path_splitted.size() - 1]
	return full_file_name.split(".")[0]


## Safely queue_free a node if it still exists
static func safe_free_node(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()


static func free_children_of(node: Node, callable: Callable = func(node): return true) -> void:
	for child: Node in node.get_children():
		if not callable.call(child):
			continue
		child.name = "FREED"
		node.remove_child(child)
		safe_free_node(child)


## Set visible on CanvasItem if it exists
static func set_visible_if(node: CanvasItem, visible: bool) -> void:
	if is_instance_valid(node):
		node.visible = visible


static func call_if(callable: Callable) -> void:
	if callable.is_valid():
		callable.call()


## OptionButton
static func find_option_index(option_button: OptionButton, text: String) -> int:
	for i: int in range(option_button.item_count):
		if option_button.get_item_text(i) == text:
			return i
	return -1


## Fast editor-side recursive file discovery using the cached EditorFileSystem.
## - file_ext: optional extension filter (with or without dot), e.g. "tres" or ".tres".
## - resource_class: optional resource type name to filter by, e.g. &"ANginGameDefinition".
## Returns an array of resource paths (res://...).
static func editor_get_all_files(
	file_ext: String = "", resource_class: StringName = &""
) -> Array[String]:
	var normalized_ext := file_ext
	if not normalized_ext.is_empty() and normalized_ext.begins_with("."):
		normalized_ext = normalized_ext.substr(1)

	var scan_root := "res://"
	if ANgin.GameDefinition and not ANgin.GameDefinition.root_folder.is_empty():
		scan_root = ANgin.GameDefinition.root_folder
	var paths: Array[String] = get_all_files(scan_root, normalized_ext)
	if resource_class.is_empty():
		return paths

	var results: Array[String] = []
	var script_class_cache: Dictionary = {}
	for path: String in paths:
		if _tres_might_be_of_class(path, resource_class, script_class_cache):
			results.append(path)
	return results


## Recursively traverses the EditorFileSystemDirectory tree and collects matching files.
## Find and load resources of a given class asynchronously without blocking the editor.
## Uses EditorFileSystem for fast listing, then loads resources in batches and yields to the next frame.
static func editor_find_resources_async(
	file_ext: String = "tres",
	resource_class: StringName = &"",
	concurrency: int = 8,
	prefilter_slice_ms: float = 6.0
) -> Array[Resource]:
	var found: Array[Resource] = []
	if not Engine.is_editor_hint():
		return found

	# Fast listing from editor cache (non-blocking)
	var paths := editor_get_all_files(file_ext, &"")
	if paths.is_empty():
		return found

	# Phase 1: very fast prefilter via .tres text + referenced script headers to avoid loading everything.
	var candidates: Array[String] = []
	var script_class_cache: Dictionary = {}
	var started_usec := Time.get_ticks_usec()
	for p in paths:
		if (
			resource_class.is_empty()
			or _tres_might_be_of_class(p, resource_class, script_class_cache)
		):
			candidates.append(p)
		# yield in slices to keep UI responsive
		if (Time.get_ticks_usec() - started_usec) / 1000.0 >= prefilter_slice_ms:
			await _await_frame()
			started_usec = Time.get_ticks_usec()

	if candidates.is_empty():
		return found

	# Phase 2: threaded load only for candidates, with limited concurrency.
	var inflight: Dictionary = {}  # path -> true
	var idx := 0
	while idx < candidates.size() or inflight.size() > 0:
		# queue new requests up to concurrency
		while inflight.size() < concurrency and idx < candidates.size():
			var path: String = candidates[idx]
			idx += 1
			if ResourceLoader.exists(path):
				ResourceLoader.load_threaded_request(path)
				inflight[path] = true

		# poll existing requests
		var done: Array[String] = []
		for path in inflight.keys():
			var status := ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				var res := ResourceLoader.load_threaded_get(path)
				if res != null:
					var matches := resource_class.is_empty()
					if not matches:
						# First try native/builtin classes
						if res.is_class(resource_class):
							matches = true
						else:
							# Fallback for script classes: compare script's global class_name
							var scr := res.get_script()
							if scr is GDScript:
								var cls := (scr as GDScript).get_global_name()
								if cls == String(resource_class):
									matches = true
					if matches:
						found.append(res)
				done.append(path)
			elif status == ResourceLoader.THREAD_LOAD_FAILED:
				done.append(path)
		# cleanup
		for d in done:
			inflight.erase(d)

		# yield each poll cycle
		await _await_frame()

	return found


## Quick heuristic to decide whether a .tres could be of target class without loading it.
static func _tres_might_be_of_class(
	tres_path: String, target_class: StringName, script_class_cache: Dictionary
) -> bool:
	var text := _read_file_text_prefix(tres_path, 24576)
	if text.is_empty():
		return false
	# Direct type hint (rare for custom script classes but cheap to check)
	if text.find('type="' + String(target_class) + '"') != -1:
		return true
	# Parse referenced scripts and see if they declare/extend target class
	var script_paths := _extract_script_paths_from_tres_text(text)
	for sp in script_paths:
		if not script_class_cache.has(sp):
			var stext := _read_file_text_prefix(sp, 8192)
			script_class_cache[sp] = _script_has_class_or_extends(stext, target_class)
		if script_class_cache.get(sp, false):
			return true
	return false


static func _read_file_text_prefix(path: String, max_bytes: int) -> String:
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return ""
	var len := int(fa.get_length())
	var to_read := len if len < max_bytes else max_bytes
	var buf := fa.get_buffer(to_read)
	return buf.get_string_from_utf8()


static func _extract_script_paths_from_tres_text(text: String) -> Array[String]:
	var paths: Array[String] = []
	var pos := 0
	while true:
		var idx := text.find("ext_resource", pos)
		if idx == -1:
			break
		var line_end := text.find("\n", idx)
		if line_end == -1:
			line_end = text.length()
		var line := text.substr(idx, line_end - idx)
		if line.find('type="Script"') != -1:
			var p_start := line.find('path="')
			if p_start != -1:
				p_start += 6
				var p_end := line.find('"', p_start)
				if p_end != -1:
					var p := line.substr(p_start, p_end - p_start)
					if p.begins_with("res://") and p.get_extension() == "gd":
						paths.append(p)
		pos = line_end + 1
	return paths


static func _script_has_class_or_extends(script_text: String, target_class: StringName) -> bool:
	if script_text.is_empty():
		return false
	var t := String(target_class)
	return script_text.find("class_name " + t) != -1 or script_text.find("extends " + t) != -1


## Await next process frame without Node context.
static func _await_frame() -> void:
	var main_loop := Engine.get_main_loop()
	if main_loop is SceneTree:
		await (main_loop as SceneTree).process_frame


## returns list of files at given path recursively
## [br]taken from - https://gist.github.com/hiulit/772b8784436898fd7f942750ad99e33e
static func get_all_files(path: String, file_ext := "", files: Array[String] = []) -> Array[String]:
	var dir := DirAccess.open(path)
	if file_ext.begins_with("."):  # get rid of starting dot if we used, for example ".tscn" instead of "tscn"
		file_ext = file_ext.substr(1, file_ext.length() - 1)

	if DirAccess.get_open_error() == OK:
		dir.list_dir_begin()

		var file_name = dir.get_next()

		while file_name != "":
			if dir.current_is_dir():
				# recursion
				files = get_all_files(dir.get_current_dir() + "/" + file_name, file_ext, files)
			else:
				if file_ext and file_name.get_extension() != file_ext:
					file_name = dir.get_next()
					continue

				files.append(dir.get_current_dir() + "/" + file_name)

			file_name = dir.get_next()
	return files
