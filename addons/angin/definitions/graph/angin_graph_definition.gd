@tool
class_name ANginGraphDefinition
extends ANginDefinition
## ANgin Graph Definition
##
## Defines data that is used to save/load a graph

const IDENTIFIER: String = "ANginGraphDefinition"

@export var node_types_definition: ANginGraphNodeTypesDefinition = null

## Graph connections between nodes
@export var connections: Array[ANginGraphConnection] = []

## All nodes grouped by Type-ID
@export var nodes: Dictionary[StringName, Array] = {}

## Cached definition reference
var _types_definition: ANginGraphNodeTypesDefinition


func get_node_types_definition() -> ANginGraphNodeTypesDefinition:
	return _ensure_node_types_definition()


## Gets the GDScript class for a node type
func get_node_type_class(node_type_id: StringName) -> GDScript:
	var definition_source: ANginGraphNodeTypesDefinition = _ensure_node_types_definition()
	if not definition_source:
		return null
	var definition_index: int = definition_source.types.find_custom(
		func(definition: ANginGraphNodeTypeDefinition): return definition.id == node_type_id
	)
	if definition_index < 0:
		return null
	return definition_source.types[definition_index].node_script


## Gets the definition for a node type
## Ensures game_type_definition is loaded for location types
func get_node_type(node_type_id: StringName) -> ANginGraphNodeTypeDefinition:
	var definition_source: ANginGraphNodeTypesDefinition = _ensure_node_types_definition()
	if not definition_source:
		return null
	var definition_index: int = definition_source.types.find_custom(
		func(definition: ANginGraphNodeTypeDefinition): return definition.id == node_type_id
	)
	if definition_index < 0:
		return null
	var type_def: ANginGraphNodeTypeDefinition = definition_source.types[definition_index]

	# Ensure game_type_definition is loaded for location types
	if not type_def.game_type_definition:
		if node_type_id == ANginGraphNodeTypesDefinition.NODE_TYPE_FIRST_PERSON_2D:
			type_def.game_type_definition = ANginUtilities.definition_get_or_create(
				ANginFirstPersonDefinition.IDENTIFIER, ANginFirstPersonDefinition
			)
		elif node_type_id == ANginGraphNodeTypesDefinition.NODE_TYPE_VISUAL_NOVEL_2D:
			type_def.game_type_definition = ANginUtilities.definition_get_or_create(
				ANginVisualNovelDefinition.IDENTIFIER, ANginVisualNovelDefinition
			)

	return type_def


## Gets all node definitions of a specific type
func get_node_types(node_type_id: StringName) -> Array:
	if not nodes.has(node_type_id):
		return []
	return nodes[node_type_id]


## Adds a new node type category (if not existing)
func add_node_type(node_type_id: StringName) -> void:
	if nodes.has(node_type_id):
		return
	nodes[node_type_id] = []
	ANgin.SignalBus.editor_graph_node_changed.emit(nodes)


## Checks if a node definition already exists in the list
func has_node_definition(definitions: Array, new_definition: ANginGraphNodeDefinition) -> bool:
	for definition in definitions:
		if not definition is ANginGraphNodeDefinition:
			continue
		if definition.resource_name == new_definition.resource_name:
			return true
	return false


## Adds a node definition to a specific type category
func add_node_definition(node_type_id: StringName, definition: ANginGraphNodeDefinition) -> void:
	if not nodes.has(node_type_id):
		return
	if has_node_definition(nodes[node_type_id], definition):
		return
	nodes[node_type_id].append(definition)
	ANgin.SignalBus.editor_graph_node_changed.emit(nodes)


## Adds multiple node definitions to a specific type category
func add_node_definitions(
	node_type_id: StringName, definitions: Array[ANginGraphNodeDefinition]
) -> void:
	if not nodes.has(node_type_id):
		return
	nodes[node_type_id].append_array(definitions)
	ANgin.SignalBus.editor_graph_node_changed.emit(nodes)


## Removes a node type category
func remove_node_type(node_type_id: StringName) -> void:
	if not nodes.has(node_type_id):
		return
	nodes.erase(node_type_id)
	ANgin.SignalBus.editor_graph_node_changed.emit(nodes)


## Removes a single node definition from a type category
func remove_node_definition(node_type_id: StringName, definition: ANginGraphNodeDefinition) -> void:
	if not nodes.has(node_type_id):
		return
	nodes[node_type_id].erase(definition)
	ANgin.SignalBus.editor_graph_node_changed.emit(nodes)


## Removes multiple node definitions from a type category
func remove_node_definitions(
	node_type_id: StringName, definitions: Array[ANginGraphNodeDefinition]
) -> void:
	if not nodes.has(node_type_id):
		return
	for definition: ANginGraphNodeDefinition in definitions:
		nodes[node_type_id].erase(definition)
	ANgin.SignalBus.editor_graph_node_changed.emit(nodes)


## Updates all StringName references to a node across connections and hotspots
func rename_node(old_name: StringName, new_name: StringName) -> void:
	for connection: ANginGraphConnection in connections:
		if connection.from_node == old_name:
			connection.from_node = new_name
		if connection.to_node == old_name:
			connection.to_node = new_name
	for node_type_id: StringName in nodes:
		for node_definition: ANginGraphNodeDefinition in nodes[node_type_id]:
			for sub_definition: Resource in node_definition.sub_definitions:
				if sub_definition is ANginLocationDefinition:
					_rename_node_in_location(sub_definition as ANginLocationDefinition, old_name, new_name)


func _rename_node_in_location(
	location: ANginLocationDefinition, old_name: StringName, new_name: StringName
) -> void:
	for hotspot: Resource in location.hotspot_definitions:
		if not hotspot is ANginHotspotDefinition:
			continue
		var hotspot_def := hotspot as ANginHotspotDefinition
		if hotspot_def.target_connection:
			if hotspot_def.target_connection.from_node == old_name:
				hotspot_def.target_connection.from_node = new_name
			if hotspot_def.target_connection.to_node == old_name:
				hotspot_def.target_connection.to_node = new_name
		if hotspot_def.custom_definitions.has(ANginAutoHotspotMeta.CUSTOM_KEY):
			var meta: Resource = hotspot_def.custom_definitions[ANginAutoHotspotMeta.CUSTOM_KEY]
			if meta is ANginAutoHotspotMeta:
				var auto_meta := meta as ANginAutoHotspotMeta
				if auto_meta.source_from_node == old_name:
					auto_meta.source_from_node = new_name
				if auto_meta.source_to_node == old_name:
					auto_meta.source_to_node = new_name


# Connections


## Validates all connections against existing nodes and logs warnings for any that are invalid.
## Does NOT modify or remove connections — only reports issues for the user to investigate.
func validate_connections() -> void:
	if connections.is_empty():
		return
	var valid_names: Array[StringName] = _collect_node_names()
	var invalid_count: int = 0
	for i: int in range(connections.size()):
		var connection: ANginGraphConnection = connections[i]
		var issues: PackedStringArray = []
		if not valid_names.has(connection.from_node):
			issues.append("from_node '%s' does not exist" % connection.from_node)
		if not valid_names.has(connection.to_node):
			issues.append("to_node '%s' does not exist" % connection.to_node)
		if issues.is_empty():
			continue
		invalid_count += 1
		ANginLog.warn(
			[
				(
					"[ANginGraphDefinition] validate_connections: Connection[%d] invalid — %s  (%s:%d -> %s:%d)"
					% [
						i,
						", ".join(issues),
						connection.from_node,
						connection.from_port,
						connection.to_node,
						connection.to_port
					]
				)
			]
		)
	if invalid_count > 0:
		ANginLog.warn(
			[
				(
					"[ANginGraphDefinition] validate_connections: %d/%d connections are invalid and may cause incorrect hotspot behaviour. Please review and clean up the connections listed above."
					% [invalid_count, connections.size()]
				)
			]
		)


func _collect_node_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for node_type_id: StringName in nodes:
		for node_definition: ANginGraphNodeDefinition in nodes[node_type_id]:
			names.append(node_definition.resource_name)
	return names


func clear_connections() -> void:
	connections.clear()


func add_connection(connection: ANginGraphConnection) -> void:
	if has_connection(connection):
		return
	connections.append(connection)


func remove_connection(connection: ANginGraphConnection) -> void:
	var existing_connection: ANginGraphConnection = get_connection(connection)
	if not existing_connection:
		return
	connections.erase(existing_connection)


func has_connection(connection: ANginGraphConnection) -> bool:
	for existing_connection: ANginGraphConnection in connections:
		if existing_connection.equals(connection):
			return true
	return false


func get_connection(connection: ANginGraphConnection) -> ANginGraphConnection:
	for existing_connection: ANginGraphConnection in connections:
		if existing_connection.equals(connection):
			return existing_connection
	return null


func get_enter_connections(node_name: String, slot_index: int) -> Array[ANginGraphConnection]:
	return connections.filter(
		func(connection: ANginGraphConnection):
			return _from_connections(connection, node_name, slot_index)
	)


func get_exit_connections(node_name: String, slot_index: int) -> Array[ANginGraphConnection]:
	return connections.filter(
		func(connection: ANginGraphConnection):
			return _to_connections(connection, node_name, slot_index)
	)


func get_first_exit_connection(node_name: StringName, slot_index: int) -> ANginGraphConnection:
	var exit_connections: Array[ANginGraphConnection] = get_exit_connections(node_name, slot_index)
	if exit_connections.is_empty():
		return null
	return exit_connections[0]


# Location


func get_start() -> ANginGraphNodeDefinition:
	return _for_each_node_definition(
		func(node_definition: ANginGraphNodeDefinition):
			var start_definition: ANginStartDefinition = node_definition.find_definition(
				func(sub_definition: ANginDefinition): return sub_definition is ANginStartDefinition
			)
			return node_definition if start_definition else null
	)


func get_actions_between(
	connection_a: ANginGraphConnection, connection_b: ANginGraphConnection
) -> Array[ANginActionDefinition]:
	return []


func get_enter_actions(connection: ANginGraphConnection) -> Array[ANginActionDefinition]:
	return []


func get_exit_actions(
	connection: ANginGraphConnection, exit_actions: Array[ANginActionDefinition] = []
) -> Array[ANginActionDefinition]:
	return []


func get_next(connection: ANginGraphConnection) -> ANginGraphNodeDefinition:
	return _for_each_node_definition(
		func(node_definition: ANginGraphNodeDefinition):
			if not _is_next_to(connection, node_definition.resource_name):
				return null
			return node_definition
	)


func get_next_by_definition(
	definition: ANginGraphNodeDefinition, connection: ANginGraphConnection = null
) -> ANginGraphNodeDefinition:
	return _for_each_node_definition(
		func(node_definition: ANginGraphNodeDefinition):
			if not connection:
				var found_connections: Array[ANginGraphConnection] = _find_connection_next(
					definition.resource_name
				)
				if found_connections.size() <= 0:
					return null
				connection = found_connections[0]
			if connection.to_node != node_definition.resource_name:
				return null
			return node_definition
	)


## Gets the ANginGraphNodeDefinition for a given node name
func get_node_definition(node_name: StringName) -> ANginGraphNodeDefinition:
	for node_type_id: StringName in nodes:
		var node_definitions: Array = get_node_types(node_type_id)
		for node_definition: ANginGraphNodeDefinition in node_definitions:
			if node_definition.resource_name == node_name:
				return node_definition
	return null


## Finds the ANginGraphNodeDefinition that contains the given location definition
func find_node_for_location(location_definition: ANginLocationDefinition) -> ANginGraphNodeDefinition:
	if not location_definition:
		return null
	for node_type_id: StringName in nodes:
		for node_definition: ANginGraphNodeDefinition in get_node_types(node_type_id):
			for loc in node_definition.get_locations():
				if loc == location_definition:
					return node_definition
	return null


## Gets Sub Definition by passing a connection to/from node and to/from slot
func get_sub_definition(node_name: StringName, slot_index: int) -> ANginDefinition:
	if node_name.is_empty() and slot_index < 0:
		return null
	for node_type_id: StringName in nodes:
		var node_definitions: Array = get_node_types(node_type_id)
		for node_definition: ANginGraphNodeDefinition in node_definitions:
			if node_definition.resource_name != node_name:
				continue
			if ANginUtilities.is_out_of_bounds(node_definition.sub_definitions, slot_index):
				continue
			return node_definition.sub_definitions[slot_index]
	return null


# Private


func _find_connection_next(node_name: StringName) -> Array[ANginGraphConnection]:
	return connections.filter(
		func(connection: ANginGraphConnection): return connection.from_node == node_name
	)


func _ensure_node_types_definition() -> ANginGraphNodeTypesDefinition:
	if node_types_definition:
		return node_types_definition
	if _types_definition:
		return _types_definition
	if not Engine.is_editor_hint():
		return null
	_types_definition = ANginProjectSettings.get_graph_node_types_definition()
	return _types_definition


func _find_connection_previous(node_name: StringName) -> Array[ANginGraphConnection]:
	return connections.filter(
		func(connection: ANginGraphConnection): return connection.to_node == node_name
	)


func _is_next_to(connection: ANginGraphConnection, node_name: StringName) -> bool:
	ANginLog.info(["Is [%s] Next To [%s]" % [node_name, connection.to_node]])
	return connection.to_node == node_name


func _is_previous_to(connection: ANginGraphConnection, node_name: StringName) -> bool:
	return connection.from_node == node_name


func _for_each_node_definition(callable: Callable) -> Variant:
	for node_type_id: StringName in nodes:
		var node_definitions: Array = get_node_types(node_type_id)
		for node_definition: ANginGraphNodeDefinition in node_definitions:
			var result: Variant = callable.call(node_definition)
			if not result:
				continue
			return result
	return null


func _from_connections(
	connection: ANginGraphConnection, node_name: StringName, slot_index: int
) -> bool:
	return connection.to_node == node_name and connection.to_port == slot_index


func _to_connections(
	connection: ANginGraphConnection, node_name: StringName, slot_index: int
) -> bool:
	return connection.from_node == node_name and connection.from_port == slot_index
