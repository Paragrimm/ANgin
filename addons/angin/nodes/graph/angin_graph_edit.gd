@tool
class_name ANginGraphEdit
extends ANginMainScreenContent
## ANgin Graph Edit
##
## A GraphEdit derived class that provides functionality for the graph

const IDENTIFIER: String = "ANginGraphEdit"
static var instance: ANginGraphEdit

@export var _menu_context: PopupMenu
@export var _graph_edit: GraphEdit

var definition: ANginGraphDefinition:
	get():
		return (
			ANginUtilities.definition_get_or_create(
				ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition
			)
			as ANginGraphDefinition
		)
	set(value):
		ANginUtilities.definition_update(ANginGraphDefinition.IDENTIFIER, value)

## Maps menu item index to node type ID
var _menu_type_id_map: Array[StringName] = []


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	ANginLog.debug([get_parent().get_children()], 3)
	# Init
	_menu_context.visible = false

	# Signals
	_menu_context.id_pressed.connect(_on_menu_context_id_pressed)
	_graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	_graph_edit.connection_request.connect(_on_connection_request)
	_graph_edit.disconnection_request.connect(_on_disconnection_request)
	_graph_edit.node_selected.connect(_on_graph_node_selected)
	_graph_edit.node_deselected.connect(_on_graph_node_deselected)
	ANgin.InputManager.gui_context.connect(_on_gui_context)

	ANgin.SignalBus.connect_if("editor_chapter_loaded", _on_chapter_loaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _on_chapter_unloaded, CONNECT_DEFERRED)

	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		_on_chapter_loaded()


func _gui_input(event: InputEvent) -> void:
	ANgin.InputManager.gui_input(self, event)


func activate() -> void:
	ANgin.DockManager.show_dock(ANgin.DockManager.get_state(ANginGraphInspector.IDENTIFIER))
	ANgin.DockManager.show_dock(ANgin.DockManager.get_state(ANginTree.IDENTIFIER))
	ANgin.DockManager.show_dock(ANgin.DockManager.get_state(ANginGraphWorkspaceDock.IDENTIFIER))
	ANgin.SignalBus.editor_graph_activated.emit()


func deactivate() -> void:
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginGraphInspector.IDENTIFIER))
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginTree.IDENTIFIER))
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginGraphWorkspaceDock.IDENTIFIER))
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginPreviewInspector.IDENTIFIER))
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginPassageInspector.IDENTIFIER))
	if ANginGraphWorkspaceDock.instance:
		ANginGraphWorkspaceDock.instance.clear()


func get_breadcrumb_segments() -> Array[Dictionary]:
	var chapter_name := ANgin.ChapterManager.get_chapter_name()
	return [
		{"label": "ANgin", "callable": Callable(self, "_to_project_overview")},
		{"label": chapter_name, "callable": Callable()},
	]


func _to_project_overview() -> void:
	if ANgin.main_screen and ANgin.main_screen.container:
		ANgin.main_screen.container.transition_to(ANginProjectOverview.IDENTIFIER)
	ANgin.ChapterManager.unload()


func set_menu_item_disabled(id: StringName, disabled: bool = true) -> void:
	if not _menu_type_id_map.has(id):
		return
	_menu_context.set_item_disabled(_menu_type_id_map.find(id), disabled)


func get_graph_node_by_definition(
	graph_node_definition: ANginGraphNodeDefinition
) -> ANginGraphNode:
	if not graph_node_definition:
		return null
	for child: Node in _graph_edit.get_children():
		if not child is ANginGraphNode:
			continue
		var graph_node := child as ANginGraphNode
		if (
			graph_node.definition
			and graph_node.definition.get_instance_id() == graph_node_definition.get_instance_id()
		):
			return graph_node
	return null


func select_graph_node_by_definition(graph_node_definition: ANginGraphNodeDefinition) -> bool:
	var graph_node: ANginGraphNode = get_graph_node_by_definition(graph_node_definition)
	if not graph_node:
		return false
	_focus_graph_node(graph_node)
	return true


func focus_usage(usage: Dictionary) -> bool:
	var graph_node_definition: ANginGraphNodeDefinition = usage.get("graph_node_definition")
	var graph_node: ANginGraphNode = get_graph_node_by_definition(graph_node_definition)
	if not graph_node:
		return false
	_focus_graph_node(graph_node)
	if not graph_node is ANginPassageGraphNode:
		return true
	var result: Variant = (graph_node as ANginPassageGraphNode).open_context_usage(usage)
	return result if typeof(result) == TYPE_BOOL else true


func _focus_graph_node(graph_node: ANginGraphNode) -> void:
	if not graph_node:
		return
	for child: Node in _graph_edit.get_children():
		if child is ANginGraphNode:
			(child as ANginGraphNode).selected = child == graph_node
	var visible_size: Vector2 = _graph_edit.size / maxf(_graph_edit.zoom, 0.001)
	_graph_edit.scroll_offset = graph_node.position_offset - (visible_size * 0.5)


func _load_nodes() -> void:
	ANginLog.debug(["_load_nodes: Starting, nodes count: %s" % definition.nodes.size()])
	_cleanup_start_nodes()
	for node_type_id: StringName in definition.nodes:
		ANginLog.debug(["_load_nodes: Processing node_type: %s" % node_type_id], 1)
		for node_definition: ANginGraphNodeDefinition in definition.get_node_types(node_type_id):
			ANginLog.debug(["_load_nodes: Creating node: %s" % node_definition.resource_name], 2)
			var script: GDScript = definition.get_node_type_class(node_type_id)
			if not script:
				ANginLog.warn(
					[
						(
							"_load_nodes: Missing script for node type '%s', skipping '%s'"
							% [node_type_id, node_definition.resource_name]
						)
					]
				)
				continue
			var graph_node: ANginGraphNode = ANginUtilities.scene(script)
			if not graph_node:
				ANginLog.warn(
					[
						(
							"_load_nodes: Could not instantiate graph node '%s' for type '%s'"
							% [node_definition.resource_name, node_type_id]
						)
					]
				)
				continue
			graph_node.position_offset = node_definition.offset
			graph_node.name = node_definition.resource_name
			graph_node.definition = node_definition
			graph_node.node_type_definition = definition.get_node_type(node_type_id)
			ANginLog.debug(
				["_load_nodes: Calling prepare() for: %s" % node_definition.resource_name], 2
			)
			graph_node.prepare()
			ANginLog.debug(["_load_nodes: Adding to graph: %s" % node_definition.resource_name], 2)
			_graph_edit.add_child(graph_node)
	ANginLog.debug(["_load_nodes: Finished"])


## Technical Debt: special case for the ANginStartGraphNode
func _cleanup_start_nodes() -> void:
	if (
		not definition
		or not definition.nodes.has(ANginStartGraphNode.TYPE_ID)
		or definition.nodes[ANginStartGraphNode.TYPE_ID].size() <= 1
	):
		return
	definition.nodes[ANginStartGraphNode.TYPE_ID] = [
		definition.nodes[ANginStartGraphNode.TYPE_ID][0]
	]
	set_menu_item_disabled(ANginStartGraphNode.TYPE_ID)


func refresh_connections() -> void:
	_graph_edit.clear_connections()
	_load_connections()


func _load_connections() -> void:
	ANginLog.debug(
		["_load_connections: Starting, connections count: %s" % definition.connections.size()]
	)
	for connection: ANginGraphConnection in definition.connections:
		ANginLog.debug(
			[
				(
					"_load_connections: Connecting %s:%s -> %s:%s"
					% [
						connection.from_node,
						connection.from_port,
						connection.to_node,
						connection.to_port
					]
				)
			],
			1
		)
		_graph_edit.connect_node(
			connection.from_node,
			connection.from_port if connection.from_port > -1 else 0,
			connection.to_node,
			connection.to_port if connection.to_port > -1 else 0
		)
	ANginLog.debug(["_load_connections: Finished"])


func _remove_unused_connections(node_names: Array[StringName]) -> void:
	var removed_connection: bool = false
	for node_name: StringName in node_names:
		var remove_connections: Array[ANginGraphConnection] = []
		for connection: ANginGraphConnection in definition.connections:
			if connection.from_node != node_name and connection.to_node != node_name:
				continue
			remove_connections.append(connection)
		for connection: ANginGraphConnection in remove_connections:
			_remove_connection(connection, false)
			removed_connection = true
	if removed_connection and ANgin.HotspotAutomation:
		ANgin.HotspotAutomation.reconcile_all(definition)


func _init_nodes() -> void:
	ANginLog.debug(["_init_nodes: Starting"])
	if not definition or not definition.nodes:
		ANginLog.debug(["_init_nodes: No definition or nodes, returning early"])
		return
	_load_nodes()
	definition.validate_connections()
	_load_connections()
	ANginLog.debug(["_init_nodes: Finished"])


func init_menu_context() -> void:
	ANginLog.debug(["init_menu_context: Starting"])
	_menu_context.clear(true)
	_menu_type_id_map.clear()
	if not definition:
		ANginLog.debug(
			["init_menu_context: No definition or node_types_definition, returning early"]
		)
		return
	var node_types_definition: ANginGraphNodeTypesDefinition = (
		definition.get_node_types_definition()
	)
	if not node_types_definition:
		ANginLog.debug(
			["init_menu_context: No definition or node_types_definition, returning early"]
		)
		return
	ANginLog.debug(
		["init_menu_context: Processing %s node types" % node_types_definition.types.size()]
	)
	var index: int = 0
	for node_type_def: ANginGraphNodeTypeDefinition in node_types_definition.types:
		ANginLog.debug(["init_menu_context: Adding item: %s" % node_type_def.display_name], 1)
		_menu_context.add_item(node_type_def.display_name)
		_menu_context.set_item_metadata(index, node_type_def.node_script)
		_menu_type_id_map.append(node_type_def.id)
		index += 1
	ANginLog.debug(["init_menu_context: Finished"])


func _open_context_menu(position: Vector2i) -> void:
	_menu_context.position = position
	_menu_context.reset_size()
	_menu_context.popup()


func _disconnect_node(connection: ANginGraphConnection) -> void:
	_remove_connection(connection)


func _add_connection(connection: ANginGraphConnection, refresh_hotspots: bool = true) -> bool:
	if not connection or definition.has_connection(connection):
		return false
	_graph_edit.connect_node(
		connection.from_node, connection.from_port, connection.to_node, connection.to_port
	)
	definition.add_connection(connection)
	if ANgin.HotspotAutomation:
		ANgin.HotspotAutomation.on_connection_added(connection, definition, refresh_hotspots)
	_persist_active_chapter()
	return true


func _remove_connection(connection: ANginGraphConnection, refresh_hotspots: bool = true) -> bool:
	if not connection:
		return false
	_graph_edit.disconnect_node(
		connection.from_node, connection.from_port, connection.to_node, connection.to_port
	)
	definition.remove_connection(connection)
	if ANgin.HotspotAutomation:
		ANgin.HotspotAutomation.on_connection_removed(connection, definition, refresh_hotspots)
	_persist_active_chapter()
	return true


## Saves the currently loaded chapter to disk.
##
## ANginHotspotAutomationManager._persist_and_refresh only fires when the
## connection actually triggered an automation change (e.g. first-person ↔
## first-person connections that add forward/backward hotspots). For all
## other connections — START → Pos, Pos → END, etc. — we must persist
## ourselves so the new state survives an editor restart and is visible to
## the runtime.
func _persist_active_chapter() -> void:
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func remove_connections_from_output_port_range(node_name: StringName, port_from: int) -> void:
	var remove_connections: Array[ANginGraphConnection] = []
	for connection: ANginGraphConnection in definition.connections:
		if connection.from_node != node_name:
			continue
		if connection.from_port < port_from:
			continue
		remove_connections.append(connection)

	for connection: ANginGraphConnection in remove_connections:
		_remove_connection(connection, false)


func remap_connections_after_output_port_removal(
	node_name: StringName, first_removed_port: int, last_removed_port: int, port_shift: int
) -> void:
	var remove_connections: Array[ANginGraphConnection] = []
	var add_connections: Array[ANginGraphConnection] = []

	for connection: ANginGraphConnection in definition.connections:
		if connection.from_node != node_name:
			continue
		if connection.from_port < first_removed_port:
			continue

		remove_connections.append(connection)
		if connection.from_port > last_removed_port:
			add_connections.append(
				ANginGraphConnection.new(
					connection.from_node,
					connection.from_port - port_shift,
					connection.to_node,
					connection.to_port
				)
			)

	for connection: ANginGraphConnection in remove_connections:
		_remove_connection(connection, false)
	for connection: ANginGraphConnection in add_connections:
		_add_connection(connection, false)

	if (
		(not remove_connections.is_empty() or not add_connections.is_empty())
		and ANgin.HotspotAutomation
	):
		ANgin.HotspotAutomation.reconcile_all(definition)


func _on_gui_context() -> void:
	if not is_visible_in_tree():
		return
	if not self.get_viewport():
		return
	var position: Vector2i = ANgin.InputManager.get_mouse_position(self)

	var closest_connection: ANginGraphConnection = ANginGraphConnection.from(
		_graph_edit.get_closest_connection_at_point(position, 16.0)
	)
	if closest_connection:
		_disconnect_node(closest_connection)
	else:
		_open_context_menu(ANgin.InputManager.get_context_position(self, position))


func _on_menu_context_id_pressed(id: int) -> void:
	var node_position: Vector2 = (
		(_graph_edit.get_local_mouse_position() + _graph_edit.scroll_offset) / _graph_edit.zoom
	)
	var graph_node: ANginGraphNode = ANginUtilities.scene(_menu_context.get_item_metadata(id))
	# Get the node type ID from the mapping
	if id >= 0 and id < _menu_type_id_map.size():
		var node_type_id: StringName = _menu_type_id_map[id]
		graph_node.node_type_definition = definition.get_node_type(node_type_id)
	graph_node.prepare()
	_graph_edit.add_child(graph_node)
	# Assign the offset only after the node is inside the GraphEdit tree so the
	# position_offset_changed signal (connected in _ready) fires and persists it
	# to the definition. Setting it before add_child never reaches that path,
	# leaving definition.offset at its default until the node is moved manually.
	graph_node.position_offset = node_position


func _on_delete_nodes_request(node_names: Array[StringName]) -> void:
	var delete_types: Array[StringName] = []
	for node_type_id: StringName in definition.nodes:
		var delete_definitions: Array[ANginGraphNodeDefinition] = []
		for node_definition: ANginGraphNodeDefinition in definition.get_node_types(node_type_id):
			if not node_names.has(node_definition.resource_name):
				continue
			delete_definitions.append(node_definition)
			var node: ANginGraphNode = (
				_graph_edit.get_node(str(node_definition.resource_name)) as ANginGraphNode
			)
			# Technical Debt: architecture refactoring needed as the START Node now has a special delete behaviour
			# it would be ideal if the graphnode has a func like `.delete()` and cleans up itself and the START Node can independently manage it
			# The GraphNode could also get a reference to the context menu and control disabled for itself or provide additional information like the count of currently placed graphnodes of this specific type or a tooltip with further information etc.
			if node is ANginStartGraphNode:
				set_menu_item_disabled(node_type_id, false)
			node.free_all()
		definition.remove_node_definitions(node_type_id, delete_definitions)
		if definition.nodes[node_type_id].is_empty():
			delete_types.append(node_type_id)
	for type_id: StringName in delete_types:
		definition.remove_node_type(type_id)
	_remove_unused_connections(node_names)


func _on_connection_request(
	from_node: StringName, from_port: int, to_node: StringName, to_port: int
) -> void:
	var connection: ANginGraphConnection = ANginGraphConnection.new(
		from_node, from_port, to_node, to_port
	)
	_add_connection(connection)


func _on_disconnection_request(
	from_node: StringName, from_port: int, to_node: StringName, to_port: int
) -> void:
	var connection: ANginGraphConnection = ANginGraphConnection.new(
		from_node, from_port, to_node, to_port
	)
	_remove_connection(connection)


func _on_chapter_loaded() -> void:
	ANginLog.debug(["ANginGraphEdit._on_chapter_loaded: Starting"])
	_clear_graph()
	ANginLog.debug(["ANginGraphEdit._on_chapter_loaded: After _clear_graph"])
	init_menu_context()
	ANginLog.debug(["ANginGraphEdit._on_chapter_loaded: After init_menu_context"])
	_init_nodes()
	if ANgin.HotspotAutomation:
		ANgin.HotspotAutomation.reconcile_all(definition)
		ANginMainScreen.instance.container.transition_to(ANginGraphEdit.IDENTIFIER)
	ANginLog.debug(["ANginGraphEdit._on_chapter_loaded: Finished"])


func _on_chapter_unloaded() -> void:
	ANginLog.debug(["ANginGraphEdit._on_chapter_unloaded: Starting"])
	_clear_graph()
	ANginLog.debug(["ANginGraphEdit._on_chapter_unloaded: Finished"])


func _on_graph_node_selected(node: Node) -> void:
	if node is ANginGraphNode:
		ANgin.SignalBus.editor_graph_node_selected.emit(node as ANginGraphNode)


func _on_graph_node_deselected(_node: Node) -> void:
	_emit_deselected_if_empty.call_deferred()


func _emit_deselected_if_empty() -> void:
	for child: Node in _graph_edit.get_children():
		if child is ANginGraphNode and (child as ANginGraphNode).selected:
			return
	ANgin.SignalBus.editor_graph_node_selected.emit(null)


func _clear_graph() -> void:
	ANginLog.debug(["_clear_graph: Starting"])
	_graph_edit.clear_connections()
	var removed_count: int = 0
	for child in _graph_edit.get_children():
		if child is ANginGraphNode:
			_graph_edit.remove_child(child)
			child.queue_free()
			removed_count += 1
	ANginLog.debug(["_clear_graph: Removed %s nodes" % removed_count])
