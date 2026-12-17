@tool
class_name ANginDialogicIntegration
extends ANginIntegration
## ANgin Dialogic Integration
##
## Integration script that allows interaction with the Dialogic Addon

const INTEGRATION_NAME: StringName = &"Dialogic"
const DEFINITION_NAME: StringName = &"DialogicTimelineDefinition"
const OPTION_DEFAULT: String = "No Timeline"
const NODE_NAME: StringName = &"Dialogic_Timeline"
const GRAPH_EDIT_SCRIPT_PATH: String = "res://addons/angin/nodes/graph/angin_graph_edit.gd"
const LOCATION_ROW_SCRIPT_PATH: String = "res://addons/angin/nodes/shared/angin_location_row.gd"
const PREVIEW_INSPECTOR_SCRIPT_PATH: String = "res://addons/angin/nodes/preview/angin_preview_inspector.gd"

var dialogic: Node

var _dialogic_directory_path: String = "res://Dialogic/"
var _all_timelines: Dictionary[String, Resource] = {}
var _choices: String
var _nodes: Array[Node] = []
var _hotspot_timeline_option: OptionButton
var _timeline_selected_callable: Callable


func _init() -> void:
	dialogic = get_addon_object(INTEGRATION_NAME)
	if not ANginIntegration.is_available(INTEGRATION_NAME):
		return
	ANgin.IntegrationRegistry.register(INTEGRATION_NAME, self)


func editor_init() -> void:
	_choices = _get_timelines()
	var signal_bus = _get_signal_bus()
	if not signal_bus:
		return
	signal_bus.connect_if(
		"editor_hotspot_inspector_initialized",
		_on_editor_hotspot_inspector_initialized,
		CONNECT_DEFERRED
	)
	signal_bus.connect_if("editor_dock_added", _on_editor_dock_added, CONNECT_DEFERRED)
	signal_bus.connect_if("editor_graph_node_added", _on_editor_graph_node_added, CONNECT_DEFERRED)
	signal_bus.connect_if("editor_graph_activated", _on_editor_graph_activated, CONNECT_DEFERRED)


func runtime_init(location: ANginLocation) -> void:
	if (
		not location
		or not dialogic
		or dialogic.current_timeline
		or not _has_location_timeline(location.definition)
	):
		is_initialized(location)
		return
	dialogic.start(_get_location_timeline(location.definition))
	dialogic.timeline_ended.connect(func(): _on_timeline_ended(location), CONNECT_ONE_SHOT)


func runtime_do(hotspot_definition: ANginHotspotDefinition) -> void:
	if not dialogic or dialogic.current_timeline or not _has_hotspot_timeline(hotspot_definition):
		return
	dialogic.start(_get_hotspot_timeline(hotspot_definition))
	dialogic.timeline_ended.connect(
		func(): _on_timeline_ended(hotspot_definition), CONNECT_ONE_SHOT
	)


func is_initialized(data: Variant = null) -> void:
	ANgin.SignalBus.integration_initialized.emit(data, &"timeline_ended")


func cleanup() -> void:
	var signal_bus = _get_signal_bus()
	if signal_bus:
		signal_bus.disconnect_if(
			"editor_hotspot_inspector_initialized", _on_editor_hotspot_inspector_initialized
		)
		signal_bus.disconnect_if("editor_dock_added", _on_editor_dock_added)
		signal_bus.disconnect_if("editor_graph_node_added", _on_editor_graph_node_added)
		signal_bus.disconnect_if("editor_graph_activated", _on_editor_graph_activated)
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.name = "FREED"
			node.queue_free()
	_nodes.clear()
	if is_instance_valid(_hotspot_timeline_option):
		_hotspot_timeline_option.queue_free()
	_hotspot_timeline_option = null
	_timeline_selected_callable = Callable()


func _get_timelines() -> String:
	_all_timelines.clear()
	var choices: String = "%s%s" % [OPTION_DEFAULT, ANginTreeUtilities.OPTION_SEPARATOR]
	ANginUtilities.get_all_files(_dialogic_directory_path, "dtl").map(
		func(timeline_path: String):
			var resource: Resource = load(timeline_path)
			if not resource:
				return
			resource.resource_name = ANginUtilities.get_file_name(timeline_path)
			_all_timelines[resource.resource_name] = resource
	)

	choices += ANginTreeUtilities.OPTION_SEPARATOR.join(_get_sorted_timeline_names())
	return choices


func _has_location_timeline(definition: ANginLocationDefinition) -> bool:
	return definition != null and definition.custom_definitions.has(DEFINITION_NAME)


func _get_location_timeline(definition: ANginLocationDefinition) -> Resource:
	return definition.custom_definitions[DEFINITION_NAME]


func _has_hotspot_timeline(definition: ANginHotspotDefinition) -> bool:
	return definition != null and definition.custom_definitions.has(DEFINITION_NAME)


func _get_hotspot_timeline(definition: ANginHotspotDefinition) -> Resource:
	return (
		definition.custom_definitions[DEFINITION_NAME]
		if _has_hotspot_timeline(definition)
		else null
	)


func _get_selected_option(hotspot_definition: ANginHotspotDefinition) -> int:
	if not hotspot_definition:
		return 0
	if _all_timelines.is_empty() or not _has_hotspot_timeline(hotspot_definition):
		return 0
	var timeline: Resource = _get_hotspot_timeline(hotspot_definition)
	if not timeline:
		return 0
	return _get_sorted_timeline_names().find(timeline.resource_name) + 1


func _get_sorted_timeline_names() -> Array[String]:
	var timeline_names: Array[String] = _all_timelines.keys()
	timeline_names.sort()
	return timeline_names


func _get_graph_edit_instance():
	return _get_editor_singleton(GRAPH_EDIT_SCRIPT_PATH)


func _get_editor_singleton(script_path: String):
	var script: Variant = _load_editor_script(script_path)
	if not script:
		return null
	return script.get("instance")


func _get_signal_bus():
	var main_loop: MainLoop = Engine.get_main_loop()
	if not (main_loop is SceneTree):
		return null
	var root: Window = (main_loop as SceneTree).root
	if not root:
		return null
	var angin_node: Node = root.get_node_or_null("ANgin")
	if not angin_node:
		return null
	return angin_node.get("SignalBus")


func _load_editor_script(path: String):
	if not Engine.is_editor_hint():
		return null
	if not ResourceLoader.exists(path):
		return null
	var script := load(path)
	return script if script is GDScript else null


func _is_location_row(node: Node) -> bool:
	if not node:
		return false
	var script: Variant = node.get_script()
	return script != null and script.resource_path == LOCATION_ROW_SCRIPT_PATH


func _get_location_definition_from_row(location_row: Node) -> ANginLocationDefinition:
	if not location_row:
		return null
	var definition: Variant = location_row.get("definition")
	return definition if definition is ANginLocationDefinition else null


func _persist_custom_definition_change(definition: Resource) -> void:
	if not definition:
		return
	ANginUtilities.save(definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func _get_location_button_text(location_row: Node) -> String:
	var location_definition: ANginLocationDefinition = _get_location_definition_from_row(
		location_row
	)
	if location_definition and _has_location_timeline(location_definition):
		var timeline: Resource = _get_location_timeline(location_definition)
		if timeline and not timeline.resource_name.is_empty():
			return timeline.resource_name
	return "Select Timeline ..."


func _ensure_location_row_buttons(location_row: Node) -> void:
	if not location_row or not _is_location_row(location_row):
		return
	var location_definition: ANginLocationDefinition = _get_location_definition_from_row(
		location_row
	)
	if not location_definition:
		return

	var existing: Node = location_row.get_node_or_null(str(NODE_NAME))
	if existing:
		_nodes.erase(existing)
		existing.free()

	var container := HBoxContainer.new()
	container.name = str(NODE_NAME)

	var select_timeline_button := Button.new()
	select_timeline_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	select_timeline_button.text = _get_location_button_text(location_row)
	select_timeline_button.pressed.connect(
		func(): _on_select_timeline_pressed(select_timeline_button, location_row)
	)
	container.add_child(select_timeline_button)

	var clear_timeline_button := Button.new()
	clear_timeline_button.icon = ANginUtilities.get_editor_icon("Remove")
	clear_timeline_button.pressed.connect(
		func(): _on_clear_timeline_pressed(select_timeline_button, location_row)
	)
	container.add_child(clear_timeline_button)

	location_row.add_child(container)
	_nodes.append(container)


func _on_editor_dock_added(dock_state: Variant) -> void:
	if dock_state == null or str(dock_state.get("name")) != "ANginPreviewInspector":
		return
	var preview_inspector_script = _load_editor_script(PREVIEW_INSPECTOR_SCRIPT_PATH)
	var inspector_instance = (
		preview_inspector_script.get("instance") if preview_inspector_script else null
	)
	if inspector_instance:
		inspector_instance.init()


func _on_editor_hotspot_inspector_initialized(hotspot_definition: ANginHotspotDefinition) -> void:
	_choices = _get_timelines()
	var preview_inspector_script = _load_editor_script(PREVIEW_INSPECTOR_SCRIPT_PATH)
	var inspector = preview_inspector_script.get("instance") if preview_inspector_script else null
	if not inspector:
		return
	var hotspot_transition = inspector.current_hotspot_transition
	if not is_instance_valid(hotspot_transition):
		return

	if not is_instance_valid(_hotspot_timeline_option):
		_hotspot_timeline_option = OptionButton.new()
	_hotspot_timeline_option.clear()
	_hotspot_timeline_option.add_item(OPTION_DEFAULT)
	for timeline_name: String in _get_sorted_timeline_names():
		_hotspot_timeline_option.add_item(timeline_name)

	_hotspot_timeline_option.select(_get_selected_option(hotspot_definition))
	if (
		_timeline_selected_callable
		and _hotspot_timeline_option.item_selected.is_connected(_timeline_selected_callable)
	):
		_hotspot_timeline_option.item_selected.disconnect(_timeline_selected_callable)
	_timeline_selected_callable = func(index: int):
		_on_timeline_selected(index, hotspot_definition, _hotspot_timeline_option)
	_hotspot_timeline_option.item_selected.connect(_timeline_selected_callable)

	hotspot_transition.add_custom_row("Dialogic Timeline", _hotspot_timeline_option)


func _on_timeline_selected(
	index: int, hotspot_definition: ANginHotspotDefinition, option_button: OptionButton
) -> void:
	if not hotspot_definition:
		return
	if index == 0:
		hotspot_definition.custom_definitions.erase(DEFINITION_NAME)
		_persist_custom_definition_change(hotspot_definition)
		return

	var timeline_name: String = option_button.get_item_text(index)
	if not _all_timelines.has(timeline_name):
		return
	hotspot_definition.custom_definitions[DEFINITION_NAME] = _all_timelines[timeline_name]
	_persist_custom_definition_change(hotspot_definition)


func _on_editor_graph_activated() -> void:
	var graph_edit = _get_graph_edit_instance()
	if not graph_edit:
		return
	var graph_control: Variant = graph_edit.get("_graph_edit")
	if not graph_control:
		return
	for child: Node in graph_control.get_children():
		_on_editor_graph_node_added(child)


func _on_editor_graph_node_added(graph_node: Variant) -> void:
	if not graph_node or not (graph_node is Node):
		return
	for child: Node in graph_node.get_children():
		_ensure_location_row_buttons(child)


func _on_clear_timeline_pressed(button: Button, location_row: Node) -> void:
	var location_definition: ANginLocationDefinition = _get_location_definition_from_row(
		location_row
	)
	if not location_definition:
		return
	button.text = "Select Timeline ..."
	location_definition.custom_definitions.erase(DEFINITION_NAME)
	_persist_custom_definition_change(location_definition)


func _on_select_timeline_pressed(button: Button, location_row: Node) -> void:
	ANginUtilities.open_file_dialog(
		"Select Dialogic Timeline",
		FileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		func(path: String): _on_file_selected(button, location_row, path),
		["*.dtl"]
	)


func _on_file_selected(button: Button, location_row: Node, path: String) -> void:
	var location_definition: ANginLocationDefinition = _get_location_definition_from_row(
		location_row
	)
	if not location_definition:
		return
	var resource: Resource = load(path)
	if not resource:
		return
	resource.resource_name = ANginUtilities.get_file_name(path)
	button.text = resource.resource_name
	location_definition.custom_definitions[DEFINITION_NAME] = resource
	_persist_custom_definition_change(location_definition)


func _on_timeline_ended(data: Variant) -> void:
	is_initialized(data)
