@tool
class_name ANginHotspotTransition
extends VBoxContainer
## ANgin Hotspot Transition
##
## Container with a heading and controls to configure the transition for the selected hotspot

const SEPARATOR: String = " - "
const OPTION_NO_CONNECTION: String = "<NO CONNECTION>"

var _header_label: Label
var _grid_container: GridContainer
var _target_label: Label
var _target_option: OptionButton
var _animation_selector: ANginAnimationSelector = ANginUtilities.scene(ANginAnimationSelector)

var _current_hotspot_definition: ANginHotspotDefinition
var _connection_adapters: Array[ANginConnectionStringAdapter] = []


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_build_ui()


func set_text(text: String) -> void:
	if _header_label:
		_header_label.text = text
	name = text


func init_tree(graph_definition: ANginGraphDefinition) -> void:
	if not graph_definition or not ANginPreview.instance or not ANginTree.instance:
		return

	_build_ui()

	_current_hotspot_definition = _get_hotspot_definition()

	_refresh_targets(graph_definition)
	_init_animation_selector()

	if _current_hotspot_definition:
		ANgin.SignalBus.editor_hotspot_inspector_initialized.emit(_current_hotspot_definition)


func init_with_hotspot(
	hotspot_definition: ANginHotspotDefinition, graph_definition: ANginGraphDefinition
) -> void:
	if not graph_definition or not ANginPreview.instance:
		return

	_build_ui()

	_current_hotspot_definition = hotspot_definition

	_refresh_targets(graph_definition)
	_init_animation_selector()

	if _current_hotspot_definition:
		ANgin.SignalBus.editor_hotspot_inspector_initialized.emit(_current_hotspot_definition)


func add_custom_row(label_text: String, control: Control) -> void:
	if not _grid_container or not control:
		return

	var parent: Node = control.get_parent()
	if parent:
		if parent == _grid_container:
			var index: int = control.get_index()
			if index > 0:
				var previous_child: Node = _grid_container.get_child(index - 1)
				if previous_child is Label:
					_grid_container.remove_child(previous_child)
					previous_child.queue_free()
		parent.remove_child(control)

	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var label: Label = Label.new()
	label.text = label_text
	_grid_container.add_child(label)
	_grid_container.add_child(control)


# Private


func _build_ui() -> void:
	# Clean up existing children if any
	for child in get_children():
		remove_child(child)
		child.queue_free()

	# Header
	_header_label = Label.new()
	add_child(_header_label)

	# Grid for form
	_grid_container = GridContainer.new()
	_grid_container.columns = 2
	add_child(_grid_container)

	# Target Row
	_target_label = Label.new()
	_target_label.text = "Target"
	_grid_container.add_child(_target_label)

	_target_option = OptionButton.new()
	_target_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_option.item_selected.connect(_on_target_selected)
	_grid_container.add_child(_target_option)


func _refresh_targets(graph_definition: ANginGraphDefinition) -> void:
	_target_option.clear()
	_connection_adapters.clear()

	var location_definition: ANginLocationDefinition = ANginPreview.instance.location_definition if ANginPreview.instance else null
	var graph_node_definition: ANginGraphNodeDefinition = graph_definition.find_node_for_location(location_definition)
	if not graph_node_definition or not location_definition:
		_set_no_connection_state()
		return

	var slot_index: int = graph_node_definition.get_locations().find_custom(
		func(loc): return loc == location_definition
	)
	if slot_index < 0:
		_set_no_connection_state()
		return

	var connections: Array[ANginGraphConnection] = graph_definition.get_exit_connections(
		graph_node_definition.resource_name, slot_index
	)
	var adjacent_connections: Array[ANginGraphConnection] = _get_adjacent_connections(
		graph_definition, graph_node_definition, slot_index
	)

	var all_connections: Array[ANginGraphConnection] = []
	var used_connection_strings: Dictionary = {}

	for connection in connections:
		_append_unique_connection(connection, all_connections, used_connection_strings)
	for connection in adjacent_connections:
		_append_unique_connection(connection, all_connections, used_connection_strings)

	if all_connections.is_empty():
		_set_no_connection_state()
		return

	_target_option.disabled = false

	# Add None option
	_target_option.add_item("None")

	var game_type_definition: ANginGameTypeDefinition = _get_game_type_definition(
		graph_definition, graph_node_definition
	)

	# Populate
	for connection in all_connections:
		var connection_string: String = ANginConnectionStringAdapter.to_connection_string(
			connection.to_node, SEPARATOR, connection.to_port
		)
		var adapter = ANginConnectionStringAdapter.new(connection, connection_string)
		_connection_adapters.append(adapter)
		_target_option.add_item(_get_target_display_name(adapter, game_type_definition, graph_definition))

	# Select current
	if _current_hotspot_definition and _current_hotspot_definition.target_connection:
		var current_conn_string: String = ANginConnectionStringAdapter.to_connection_string(
			_current_hotspot_definition.target_connection.to_node,
			SEPARATOR,
			_current_hotspot_definition.target_connection.to_port
		)

		var found_index: int = -1
		for i in range(_connection_adapters.size()):
			if _connection_adapters[i].connection_string == current_conn_string:
				found_index = i
				break

		if found_index != -1:
			_target_option.select(found_index + 1)
		else:
			_target_option.select(0)
	else:
		_target_option.select(0)


func _init_animation_selector() -> void:
	if not _current_hotspot_definition:
		return
	if not is_instance_valid(_animation_selector):
		_animation_selector = ANginUtilities.scene(ANginAnimationSelector)
	if not _animation_selector.action_changed.is_connected(_on_action_changed):
		_animation_selector.action_changed.connect(_on_action_changed)
	_animation_selector.action_definition = _current_hotspot_definition.transition_action_definition
	_animation_selector.label.hide()
	_animation_selector.load()
	add_custom_row("Animation", _animation_selector)


func _set_no_connection_state() -> void:
	_target_option.add_item(OPTION_NO_CONNECTION)
	_target_option.disabled = true


func _append_unique_connection(
	connection: ANginGraphConnection,
	target: Array[ANginGraphConnection],
	used_connection_strings: Dictionary
) -> void:
	if not connection:
		return
	var connection_string: String = ANginConnectionStringAdapter.to_connection_string(
		connection.to_node, SEPARATOR, connection.to_port
	)
	if used_connection_strings.has(connection_string):
		return
	used_connection_strings[connection_string] = true
	target.append(connection)


func _get_game_type_definition(
	graph_definition: ANginGraphDefinition, graph_node_definition: ANginGraphNodeDefinition
) -> ANginGameTypeDefinition:
	if not graph_definition or not graph_node_definition:
		return null
	for node_type_id: StringName in graph_definition.nodes:
		var node_definitions: Array = graph_definition.get_node_types(node_type_id)
		if node_definitions.has(graph_node_definition):
			var node_type_definition: ANginGraphNodeTypeDefinition = graph_definition.get_node_type(
				node_type_id
			)
			if node_type_definition:
				return node_type_definition.game_type_definition
	return null


func _get_adjacent_connections(
	graph_definition: ANginGraphDefinition,
	graph_node_definition: ANginGraphNodeDefinition,
	slot_index: int
) -> Array[ANginGraphConnection]:
	var results: Array[ANginGraphConnection] = []
	if slot_index < 0:
		return results

	var game_type_definition: ANginGameTypeDefinition = _get_game_type_definition(
		graph_definition, graph_node_definition
	)

	var node_name: StringName = graph_node_definition.resource_name

	if game_type_definition is ANginFirstPersonDefinition:
		var first_person_definition := game_type_definition as ANginFirstPersonDefinition
		var count: int = first_person_definition.direction_count
		if count <= 1:
			return results

		var left_index: int = (slot_index - 1 + count) % count
		var right_index: int = (slot_index + 1) % count

		results.append(ANginGraphConnection.new(node_name, slot_index, node_name, left_index))
		if right_index != left_index:
			results.append(ANginGraphConnection.new(node_name, slot_index, node_name, right_index))

		var opposite_index: int = first_person_definition.get_opposite_direction(slot_index)
		if opposite_index >= 0:
			for connection: ANginGraphConnection in graph_definition.connections:
				if connection.to_node != node_name:
					continue
				if connection.to_port != opposite_index:
					continue
				var source_node: ANginGraphNodeDefinition = graph_definition.get_node_definition(
					connection.from_node
				)
				if not source_node:
					continue
				var source_game_type: ANginGameTypeDefinition = _get_game_type_definition(
					graph_definition, source_node
				)
				if not source_game_type is ANginFirstPersonDefinition:
					continue
				var source_fp_def := source_game_type as ANginFirstPersonDefinition
				var opposite_from_port: int = source_fp_def.get_opposite_direction(
					connection.from_port
				)
				if opposite_from_port < 0:
					continue
				if source_node.get_locations().size() <= opposite_from_port:
					continue
				results.append(
					ANginGraphConnection.new(
						node_name, slot_index, connection.from_node, opposite_from_port
					)
				)
	else:
		# General: allow reverse travel back through any incoming connection
		for connection: ANginGraphConnection in graph_definition.connections:
			if connection.to_node != node_name:
				continue
			if connection.to_port != slot_index:
				continue
			results.append(
				ANginGraphConnection.new(
					node_name, slot_index, connection.from_node, connection.from_port
				)
			)

	return results


func _get_target_display_name(
	adapter: ANginConnectionStringAdapter,
	game_type_definition: ANginGameTypeDefinition = null,
	graph_definition: ANginGraphDefinition = null
) -> String:
	if game_type_definition:
		var label: String = game_type_definition.get_hotspot_transition_target(
			adapter, SEPARATOR, graph_definition
		)
		if not label.is_empty():
			return label
	return str(adapter.connection.to_node)


func _get_hotspot_definition() -> ANginHotspotDefinition:
	var projects_tree_item_selected: TreeItem = ANginTree.instance.get_selected()
	if (
		projects_tree_item_selected
		and projects_tree_item_selected.has_meta(ANginMeta.HOTSPOT_DEFINITION)
	):
		return projects_tree_item_selected.get_meta(ANginMeta.HOTSPOT_DEFINITION)
	return null


# Listeners


func _on_target_selected(index: int) -> void:
	if not _current_hotspot_definition:
		return

	if index == 0:
		_current_hotspot_definition.target_connection = null
		ANgin.SignalBus.editor_hotspot_inspector_item_edited.emit(_current_hotspot_definition)
		return

	var adapter_index: int = index - 1
	if adapter_index < 0 or adapter_index >= _connection_adapters.size():
		return

	var adapter: ANginConnectionStringAdapter = _connection_adapters[adapter_index]
	_current_hotspot_definition.target_connection = adapter.connection

	ANgin.SignalBus.editor_hotspot_inspector_item_edited.emit(_current_hotspot_definition)


func _on_action_changed() -> void:
	if not _current_hotspot_definition or not _animation_selector:
		return
	_current_hotspot_definition.transition_action_definition = _animation_selector.action_definition
	ANginUtilities.save(_current_hotspot_definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)
	ANgin.SignalBus.editor_hotspot_inspector_item_edited.emit(_current_hotspot_definition)
