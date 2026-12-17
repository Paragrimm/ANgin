@tool
class_name ANginHotspotAutomationManager
extends RefCounted
## ANgin Hotspot Automation Manager
##
## Handles core automation for first-person hotspot creation, synchronization, and cleanup.

const HOTSPOT_NAME_TURN_LEFT: String = "Turn Left"
const HOTSPOT_NAME_TURN_RIGHT: String = "Turn Right"
const HOTSPOT_NAME_MOVE_FORWARD: String = "Move Forward"
const HOTSPOT_NAME_MOVE_BACKWARD: String = "Move Backward"

const HOTSPOT_TYPE_TURN_LEFT: StringName = &"turn_left"
const HOTSPOT_TYPE_TURN_RIGHT: StringName = &"turn_right"
const HOTSPOT_TYPE_MOVE_FORWARD: StringName = &"move_forward"
const HOTSPOT_TYPE_MOVE_BACKWARD: StringName = &"move_backward"

const TRANSITION_LIBRARY_NAME: StringName = &"Transition"
const TRANSITION_ANIMATION_TURN_LEFT: StringName = &"Slide_Left"
const TRANSITION_ANIMATION_TURN_RIGHT: StringName = &"Slide_Right"
const TRANSITION_ANIMATION_CROSSFADE: StringName = &"Crossfade"


func ensure_turn_hotspots_for_node(
	node_definition: ANginGraphNodeDefinition,
	node_type_definition: ANginGraphNodeTypeDefinition,
	refresh: bool = true
) -> bool:
	if not _is_enabled() or not _is_turn_hotspots_enabled():
		return false
	if not node_definition or not _is_first_person_node_type(node_type_definition):
		return false

	var first_person_definition: ANginFirstPersonDefinition = _get_first_person_definition(
		null, node_type_definition
	)
	if not first_person_definition:
		return false

	var changed: bool = false
	var direction_count: int = first_person_definition.direction_count
	if direction_count <= 1:
		return false

	for slot_index: int in range(direction_count):
		var location_definition: ANginLocationDefinition = node_definition.get_location(slot_index)
		if not location_definition:
			continue

		var left_index: int = (slot_index - 1 + direction_count) % direction_count
		var right_index: int = (slot_index + 1) % direction_count

		var left_connection := ANginGraphConnection.new(
			node_definition.resource_name, slot_index, node_definition.resource_name, left_index
		)
		var right_connection := ANginGraphConnection.new(
			node_definition.resource_name, slot_index, node_definition.resource_name, right_index
		)

		changed = (
			_ensure_auto_hotspot(
				location_definition,
				HOTSPOT_NAME_TURN_LEFT,
				HOTSPOT_TYPE_TURN_LEFT,
				left_connection,
				left_connection
			)
			or changed
		)
		changed = (
			_ensure_auto_hotspot(
				location_definition,
				HOTSPOT_NAME_TURN_RIGHT,
				HOTSPOT_TYPE_TURN_RIGHT,
				right_connection,
				right_connection
			)
			or changed
		)

	if changed:
		_persist_and_refresh(refresh)
	return changed


func on_connection_added(
	connection: ANginGraphConnection, graph_definition: ANginGraphDefinition, refresh: bool = true
) -> bool:
	if not _is_enabled() or not _is_forward_backward_hotspots_enabled():
		return false
	if not _is_first_person_navigation_connection(connection, graph_definition):
		return false

	var from_node_definition: ANginGraphNodeDefinition = _get_first_person_node_definition(
		graph_definition, connection.from_node
	)
	var to_node_definition: ANginGraphNodeDefinition = _get_first_person_node_definition(
		graph_definition, connection.to_node
	)
	if not from_node_definition or not to_node_definition:
		return false

	var changed: bool = false

	# Forward hotspot on origin view.
	var from_location_definition: ANginLocationDefinition = from_node_definition.get_location(
		connection.from_port
	)
	if from_location_definition:
		changed = (
			_ensure_auto_hotspot(
				from_location_definition,
				HOTSPOT_NAME_MOVE_FORWARD,
				HOTSPOT_TYPE_MOVE_FORWARD,
				connection,
				connection
			)
			or changed
		)

	# Backward hotspot on opposite view of the destination node.
	var first_person_definition: ANginFirstPersonDefinition = _get_first_person_definition(
		graph_definition
	)
	if first_person_definition:
		var opposite_to_port: int = first_person_definition.get_opposite_direction(
			connection.to_port
		)
		var opposite_from_port: int = first_person_definition.get_opposite_direction(
			connection.from_port
		)
		if opposite_to_port >= 0 and opposite_from_port >= 0:
			var backward_target := ANginGraphConnection.new(
				connection.to_node, opposite_to_port, connection.from_node, opposite_from_port
			)
			var backward_location_definition: ANginLocationDefinition = (
				to_node_definition.get_location(opposite_to_port)
			)
			if backward_location_definition:
				changed = (
					_ensure_auto_hotspot(
						backward_location_definition,
						HOTSPOT_NAME_MOVE_BACKWARD,
						HOTSPOT_TYPE_MOVE_BACKWARD,
						backward_target,
						connection
					)
					or changed
				)

	if changed:
		_persist_and_refresh(refresh)
	return changed


func on_connection_removed(
	connection: ANginGraphConnection, graph_definition: ANginGraphDefinition, refresh: bool = true
) -> bool:
	if not _is_enabled() or not _is_forward_backward_hotspots_enabled():
		return false
	if not connection or not graph_definition:
		return false

	var changed: bool = _remove_navigation_hotspots_by_source(graph_definition, connection)
	if changed:
		_persist_and_refresh(refresh)
	return changed


func reconcile_all(graph_definition: ANginGraphDefinition, refresh: bool = true) -> bool:
	if not _is_enabled() or not graph_definition:
		return false

	var changed: bool = false
	var node_type_definition: ANginGraphNodeTypeDefinition = graph_definition.get_node_type(
		ANginGraphNodeTypesDefinition.NODE_TYPE_FIRST_PERSON_2D
	)

	if _is_turn_hotspots_enabled() and node_type_definition:
		for node_definition in _get_first_person_nodes(graph_definition):
			changed = (
				ensure_turn_hotspots_for_node(node_definition, node_type_definition, false)
				or changed
			)

	if _is_forward_backward_hotspots_enabled():
		changed = _remove_stale_navigation_hotspots(graph_definition) or changed
		for connection: ANginGraphConnection in graph_definition.connections:
			changed = on_connection_added(connection, graph_definition, false) or changed

	if changed:
		_persist_and_refresh(refresh)
	return changed


func mark_polygon_as_manual(hotspot_definition: ANginHotspotDefinition) -> void:
	if not hotspot_definition:
		return
	var meta: ANginAutoHotspotMeta = _get_auto_meta(hotspot_definition)
	if not meta or not meta.polygon_auto:
		return
	meta.polygon_auto = false
	hotspot_definition.custom_definitions[ANginAutoHotspotMeta.CUSTOM_KEY] = meta
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func mark_cursor_as_manual(hotspot_definition: ANginHotspotDefinition) -> void:
	if not hotspot_definition:
		return
	var meta: ANginAutoHotspotMeta = _get_auto_meta(hotspot_definition)
	if not meta or not meta.cursor_auto:
		return
	meta.cursor_auto = false
	hotspot_definition.custom_definitions[ANginAutoHotspotMeta.CUSTOM_KEY] = meta
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


# Private


func _is_enabled() -> bool:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_enabled
	return true


func _is_turn_hotspots_enabled() -> bool:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_create_turn_hotspots
	return true


func _is_forward_backward_hotspots_enabled() -> bool:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_create_forward_backward_hotspots
	return true


func _is_auto_polygon_enabled() -> bool:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_polygon_enabled
	return true


func _is_auto_transition_assignment_enabled() -> bool:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_assign_transition_animations
	return true


func _is_first_person_node_type(node_type_definition: ANginGraphNodeTypeDefinition) -> bool:
	return (
		node_type_definition
		and node_type_definition.id == ANginGraphNodeTypesDefinition.NODE_TYPE_FIRST_PERSON_2D
		and node_type_definition.game_type_definition is ANginFirstPersonDefinition
	)


func _is_first_person_navigation_connection(
	connection: ANginGraphConnection, graph_definition: ANginGraphDefinition
) -> bool:
	if not connection or not graph_definition:
		return false
	if connection.from_node == connection.to_node:
		return false

	var from_node_definition: ANginGraphNodeDefinition = _get_first_person_node_definition(
		graph_definition, connection.from_node
	)
	var to_node_definition: ANginGraphNodeDefinition = _get_first_person_node_definition(
		graph_definition, connection.to_node
	)
	if not from_node_definition or not to_node_definition:
		return false

	if connection.from_port < 0 or connection.to_port < 0:
		return false

	return (
		from_node_definition.get_location(connection.from_port) != null
		and to_node_definition.get_location(connection.to_port) != null
	)


func _get_first_person_definition(
	graph_definition: ANginGraphDefinition = null,
	node_type_definition: ANginGraphNodeTypeDefinition = null
) -> ANginFirstPersonDefinition:
	if (
		node_type_definition
		and node_type_definition.game_type_definition is ANginFirstPersonDefinition
	):
		return node_type_definition.game_type_definition as ANginFirstPersonDefinition

	if graph_definition:
		var first_person_type_definition: ANginGraphNodeTypeDefinition = (
			graph_definition.get_node_type(ANginGraphNodeTypesDefinition.NODE_TYPE_FIRST_PERSON_2D)
		)
		if (
			first_person_type_definition
			and first_person_type_definition.game_type_definition is ANginFirstPersonDefinition
		):
			return first_person_type_definition.game_type_definition as ANginFirstPersonDefinition

	return (
		ANginUtilities.definition_get_or_create(
			ANginFirstPersonDefinition.IDENTIFIER, ANginFirstPersonDefinition
		)
		as ANginFirstPersonDefinition
	)


func _get_first_person_node_definition(
	graph_definition: ANginGraphDefinition, node_name: StringName
) -> ANginGraphNodeDefinition:
	if not graph_definition or node_name.is_empty():
		return null
	var node_definitions: Array = graph_definition.get_node_types(
		ANginGraphNodeTypesDefinition.NODE_TYPE_FIRST_PERSON_2D
	)
	var found_index: int = node_definitions.find_custom(
		func(node_definition: ANginGraphNodeDefinition):
			return node_definition.resource_name == node_name
	)
	if found_index < 0:
		return null
	return node_definitions[found_index]


func _get_first_person_nodes(
	graph_definition: ANginGraphDefinition
) -> Array[ANginGraphNodeDefinition]:
	var results: Array[ANginGraphNodeDefinition] = []
	if not graph_definition:
		return results

	var node_definitions: Array = graph_definition.get_node_types(
		ANginGraphNodeTypesDefinition.NODE_TYPE_FIRST_PERSON_2D
	)
	for node_definition in node_definitions:
		if not node_definition is ANginGraphNodeDefinition:
			continue
		results.append(node_definition)
	return results


func _ensure_auto_hotspot(
	location_definition: ANginLocationDefinition,
	base_name: String,
	hotspot_type: StringName,
	target_connection: ANginGraphConnection,
	source_connection: ANginGraphConnection
) -> bool:
	if not location_definition or not target_connection or not source_connection:
		return false

	var hotspot_definition: ANginHotspotDefinition = _find_auto_hotspot(
		location_definition, hotspot_type, source_connection
	)
	var changed: bool = false

	if not hotspot_definition:
		hotspot_definition = ANginHotspotDefinition.new()
		hotspot_definition.resource_name = _create_unique_hotspot_name(
			location_definition, base_name
		)
		location_definition.hotspot_definitions.append(hotspot_definition)
		changed = true

	if not _connections_equal(hotspot_definition.target_connection, target_connection):
		hotspot_definition.target_connection = target_connection
		changed = true

	var meta: ANginAutoHotspotMeta = _get_or_create_auto_meta(hotspot_definition)
	changed = _sync_meta(meta, hotspot_type, source_connection) or changed
	hotspot_definition.custom_definitions[ANginAutoHotspotMeta.CUSTOM_KEY] = meta

	changed = (
		_ensure_auto_polygon(location_definition, hotspot_definition, hotspot_type, meta) or changed
	)
	changed = _ensure_auto_transition_action(hotspot_definition, hotspot_type) or changed
	changed = _ensure_auto_cursor(hotspot_definition, hotspot_type, meta) or changed
	return changed


func _sync_meta(
	meta: ANginAutoHotspotMeta, hotspot_type: StringName, source_connection: ANginGraphConnection
) -> bool:
	var changed: bool = false

	if meta.hotspot_type != hotspot_type:
		meta.hotspot_type = hotspot_type
		changed = true
	if meta.source_from_node != source_connection.from_node:
		meta.source_from_node = source_connection.from_node
		changed = true
	if meta.source_from_port != source_connection.from_port:
		meta.source_from_port = source_connection.from_port
		changed = true
	if meta.source_to_node != source_connection.to_node:
		meta.source_to_node = source_connection.to_node
		changed = true
	if meta.source_to_port != source_connection.to_port:
		meta.source_to_port = source_connection.to_port
		changed = true

	return changed


func _remove_navigation_hotspots_by_source(
	graph_definition: ANginGraphDefinition, source_connection: ANginGraphConnection
) -> bool:
	var changed: bool = false
	for node_definition in _get_first_person_nodes(graph_definition):
		for location_definition: ANginLocationDefinition in node_definition.get_locations():
			for index: int in range(location_definition.hotspot_definitions.size() - 1, -1, -1):
				var hotspot_definition: ANginHotspotDefinition = (
					location_definition.hotspot_definitions[index]
				)
				var meta: ANginAutoHotspotMeta = _get_auto_meta(hotspot_definition)
				if not meta or not meta.matches_source(source_connection):
					continue
				if (
					meta.hotspot_type != HOTSPOT_TYPE_MOVE_FORWARD
					and meta.hotspot_type != HOTSPOT_TYPE_MOVE_BACKWARD
				):
					continue
				location_definition.hotspot_definitions.remove_at(index)
				changed = true
	return changed


func _remove_stale_navigation_hotspots(graph_definition: ANginGraphDefinition) -> bool:
	var changed: bool = false
	for node_definition in _get_first_person_nodes(graph_definition):
		for location_definition: ANginLocationDefinition in node_definition.get_locations():
			for index: int in range(location_definition.hotspot_definitions.size() - 1, -1, -1):
				var hotspot_definition: ANginHotspotDefinition = (
					location_definition.hotspot_definitions[index]
				)
				var meta: ANginAutoHotspotMeta = _get_auto_meta(hotspot_definition)
				if not meta:
					continue
				if (
					meta.hotspot_type != HOTSPOT_TYPE_MOVE_FORWARD
					and meta.hotspot_type != HOTSPOT_TYPE_MOVE_BACKWARD
				):
					continue
				var source_connection := ANginGraphConnection.new(
					meta.source_from_node,
					meta.source_from_port,
					meta.source_to_node,
					meta.source_to_port
				)
				if graph_definition.has_connection(source_connection):
					continue
				location_definition.hotspot_definitions.remove_at(index)
				changed = true
	return changed


func _find_auto_hotspot(
	location_definition: ANginLocationDefinition,
	hotspot_type: StringName,
	source_connection: ANginGraphConnection
) -> ANginHotspotDefinition:
	for hotspot_definition: ANginHotspotDefinition in location_definition.hotspot_definitions:
		var meta: ANginAutoHotspotMeta = _get_auto_meta(hotspot_definition)
		if not meta:
			continue
		if meta.hotspot_type != hotspot_type:
			continue
		if not meta.matches_source(source_connection):
			continue
		return hotspot_definition
	return null


func _get_auto_meta(hotspot_definition: ANginHotspotDefinition) -> ANginAutoHotspotMeta:
	if not hotspot_definition:
		return null
	if not hotspot_definition.custom_definitions.has(ANginAutoHotspotMeta.CUSTOM_KEY):
		return null
	var value: Resource = hotspot_definition.custom_definitions[ANginAutoHotspotMeta.CUSTOM_KEY]
	if not value is ANginAutoHotspotMeta:
		return null
	return value


func _get_or_create_auto_meta(hotspot_definition: ANginHotspotDefinition) -> ANginAutoHotspotMeta:
	var meta: ANginAutoHotspotMeta = _get_auto_meta(hotspot_definition)
	if meta:
		return meta
	meta = ANginAutoHotspotMeta.new()
	hotspot_definition.custom_definitions[ANginAutoHotspotMeta.CUSTOM_KEY] = meta
	return meta


func _ensure_auto_polygon(
	location_definition: ANginLocationDefinition,
	hotspot_definition: ANginHotspotDefinition,
	hotspot_type: StringName,
	meta: ANginAutoHotspotMeta
) -> bool:
	if not _is_auto_polygon_enabled():
		return false
	if not location_definition or not location_definition.image:
		return false

	var can_apply_auto_polygon: bool = hotspot_definition.polygon.is_empty() or meta.polygon_auto
	if not can_apply_auto_polygon:
		return false

	var image_size: Vector2 = location_definition.image.get_size()
	if image_size.x <= 0.0 or image_size.y <= 0.0:
		return false

	var target_polygon: PackedVector2Array
	match hotspot_type:
		HOTSPOT_TYPE_TURN_LEFT:
			target_polygon = _build_turn_left_polygon(image_size)
		HOTSPOT_TYPE_TURN_RIGHT:
			target_polygon = _build_turn_right_polygon(image_size)
		HOTSPOT_TYPE_MOVE_FORWARD, HOTSPOT_TYPE_MOVE_BACKWARD:
			target_polygon = _build_move_forward_polygon(image_size)
		_:
			return false

	var changed: bool = false
	if not _polygons_equal(hotspot_definition.polygon, target_polygon):
		hotspot_definition.polygon = target_polygon
		changed = true
	if not meta.polygon_auto:
		meta.polygon_auto = true
		changed = true

	return changed


func _build_turn_left_polygon(image_size: Vector2) -> PackedVector2Array:
	var width_ratio: float = clampf(_get_side_width_ratio(), 0.05, 0.45)
	var width: float = maxf(1.0, image_size.x * width_ratio)
	return _build_rect_polygon(0.0, 0.0, width, image_size.y)


func _build_turn_right_polygon(image_size: Vector2) -> PackedVector2Array:
	var width_ratio: float = clampf(_get_side_width_ratio(), 0.05, 0.45)
	var width: float = maxf(1.0, image_size.x * width_ratio)
	var x: float = maxf(0.0, image_size.x - width)
	return _build_rect_polygon(x, 0.0, width, image_size.y)


func _build_move_forward_polygon(image_size: Vector2) -> PackedVector2Array:
	var width_ratio: float = clampf(_get_forward_width_ratio(), 0.05, 0.95)
	var height_ratio: float = clampf(_get_forward_height_ratio(), 0.05, 0.95)
	var width: float = maxf(1.0, image_size.x * width_ratio)
	var height: float = maxf(1.0, image_size.y * height_ratio)
	var x: float = (image_size.x - width) * 0.5
	var y: float = 0.0
	return _build_rect_polygon(x, y, width, height)


func _build_rect_polygon(x: float, y: float, width: float, height: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(x, y),
			Vector2(x + width, y),
			Vector2(x + width, y + height),
			Vector2(x, y + height),
		]
	)


func _ensure_auto_transition_action(
	hotspot_definition: ANginHotspotDefinition, hotspot_type: StringName
) -> bool:
	if not hotspot_definition or not _is_auto_transition_assignment_enabled():
		return false

	# Respect manual transition setup if one exists.
	if (
		hotspot_definition.transition_action_definition
		and hotspot_definition.transition_action_definition.is_defined()
	):
		return false

	var desired_animation: StringName = _get_desired_transition_animation(hotspot_type)
	if desired_animation.is_empty():
		return false
	var resolved_animation: StringName = _resolve_transition_animation_name(desired_animation)

	var action_definition: ANginActionDefinition = hotspot_definition.transition_action_definition
	var changed: bool = false
	if not action_definition:
		action_definition = ANginActionDefinition.new()
		hotspot_definition.transition_action_definition = action_definition
		changed = true

	if action_definition.library_name != TRANSITION_LIBRARY_NAME:
		action_definition.library_name = TRANSITION_LIBRARY_NAME
		changed = true
	if action_definition.animation_name != resolved_animation:
		action_definition.animation_name = resolved_animation
		changed = true

	return changed


func _ensure_auto_cursor(
	hotspot_definition: ANginHotspotDefinition,
	hotspot_type: StringName,
	meta: ANginAutoHotspotMeta
) -> bool:
	if not meta.cursor_auto:
		return false
	if not ANgin.GameDefinition:
		return false

	var target_cursor: Texture = _get_cursor_for_hotspot_type(hotspot_type)
	if not target_cursor:
		return false
	if hotspot_definition.cursor == target_cursor:
		return false

	hotspot_definition.cursor = target_cursor
	return true


func _get_cursor_for_hotspot_type(hotspot_type: StringName) -> Texture:
	if not ANgin.GameDefinition:
		return null
	match hotspot_type:
		HOTSPOT_TYPE_TURN_LEFT:
			return ANgin.GameDefinition.cursor_left
		HOTSPOT_TYPE_TURN_RIGHT:
			return ANgin.GameDefinition.cursor_right
		HOTSPOT_TYPE_MOVE_FORWARD, HOTSPOT_TYPE_MOVE_BACKWARD:
			return ANgin.GameDefinition.cursor_forward
		_:
			return null


func _get_desired_transition_animation(hotspot_type: StringName) -> StringName:
	match hotspot_type:
		HOTSPOT_TYPE_TURN_LEFT:
			return TRANSITION_ANIMATION_TURN_LEFT
		HOTSPOT_TYPE_TURN_RIGHT:
			return TRANSITION_ANIMATION_TURN_RIGHT
		HOTSPOT_TYPE_MOVE_FORWARD, HOTSPOT_TYPE_MOVE_BACKWARD:
			return TRANSITION_ANIMATION_CROSSFADE
		_:
			return &""


func _resolve_transition_animation_name(preferred_animation: StringName) -> StringName:
	var animation_libraries: Dictionary[StringName, AnimationLibrary] = (
		ANginAction.animation_library_map
	)
	if not animation_libraries.has(TRANSITION_LIBRARY_NAME):
		return preferred_animation

	var transition_library: AnimationLibrary = animation_libraries[TRANSITION_LIBRARY_NAME]
	if not transition_library:
		return preferred_animation

	var available_animations: PackedStringArray = transition_library.get_animation_list()
	if available_animations.has(preferred_animation):
		return preferred_animation

	var preferred_text: String = str(preferred_animation).to_lower()
	for available_animation: StringName in available_animations:
		if str(available_animation).to_lower() == preferred_text:
			return available_animation

	var aliases: Array[StringName] = _get_transition_animation_aliases(preferred_animation)
	for alias_animation: StringName in aliases:
		if available_animations.has(alias_animation):
			return alias_animation
		var alias_text: String = str(alias_animation).to_lower()
		for available_animation: StringName in available_animations:
			if str(available_animation).to_lower() == alias_text:
				return available_animation

	# Heuristic fallback for naming variants.
	for available_animation: StringName in available_animations:
		var available_text: String = str(available_animation).to_lower()
		match preferred_animation:
			TRANSITION_ANIMATION_TURN_LEFT:
				if available_text.contains("slide") and available_text.contains("left"):
					return available_animation
			TRANSITION_ANIMATION_TURN_RIGHT:
				if available_text.contains("slide") and available_text.contains("right"):
					return available_animation
			TRANSITION_ANIMATION_CROSSFADE:
				if available_text.contains("cross"):
					return available_animation

	ANginLog.warn(
		[
			(
				"ANginHotspotAutomationManager: Transition animation [%s] not found in library [%s]"
				% [preferred_animation, TRANSITION_LIBRARY_NAME]
			)
		]
	)
	return preferred_animation


func _get_transition_animation_aliases(preferred_animation: StringName) -> Array[StringName]:
	match preferred_animation:
		TRANSITION_ANIMATION_TURN_LEFT:
			return [&"SlideLeft", &"slide_left", &"slideleft"]
		TRANSITION_ANIMATION_TURN_RIGHT:
			return [&"SlideRight", &"slide_right", &"slideright"]
		TRANSITION_ANIMATION_CROSSFADE:
			return [&"Cross_Fade", &"cross_fade", &"CrossFade", &"crossfade"]
		_:
			return []


func _get_side_width_ratio() -> float:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_side_width_ratio
	return 0.20


func _get_forward_width_ratio() -> float:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_forward_width_ratio
	return 0.30


func _get_forward_height_ratio() -> float:
	if ANgin.GameDefinition:
		return ANgin.GameDefinition.hotspot_auto_forward_height_ratio
	return 0.35


func _create_unique_hotspot_name(
	location_definition: ANginLocationDefinition, base_name: String
) -> String:
	if not _has_hotspot_name(location_definition, base_name):
		return base_name

	var index: int = 2
	var candidate: String = "%s (%s)" % [base_name, index]
	while _has_hotspot_name(location_definition, candidate):
		index += 1
		candidate = "%s (%s)" % [base_name, index]
	return candidate


func _has_hotspot_name(location_definition: ANginLocationDefinition, hotspot_name: String) -> bool:
	var callable: Callable = func(hotspot_definition: ANginHotspotDefinition):
		return hotspot_definition.resource_name == hotspot_name
	return location_definition.hotspot_definitions.find_custom(callable) >= 0


func _connections_equal(a: ANginGraphConnection, b: ANginGraphConnection) -> bool:
	if not a and not b:
		return true
	if not a or not b:
		return false
	return a.equals(b)


func _polygons_equal(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size():
		return false
	for i: int in range(a.size()):
		if a[i] != b[i]:
			return false
	return true


func _persist_and_refresh(refresh: bool) -> void:
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)

	if not refresh:
		return

	if ANginTree.instance:
		ANginTree.instance._init_tree.call_deferred()

	ANginPreview.init_instance()
