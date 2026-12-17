@tool
class_name ANginFirstPersonDefinition
extends ANginGameTypeDefinition
## ANgin First Person Definition
##
## Defines data that's used to extend the game definition by composition instead of inheritance

const IDENTIFIER: String = "ANginFirstPersonDefinition"
const TREE_CATEGORY: String = "Locations"
static var ICON: Texture2D:
	get():
		return ANginTheme.get_icon_png(ANginGameTypesConfig.GAME_TYPE_FIRST_PERSON_2D)
	set(value):
		return

# 360° / 90° = 4 -> default
@export var direction_count: int = 4:
	set(value):
		direction_count = value
		direction_labels.resize(value)
@export var direction_labels: Array[String] = ["A", "B", "C", "D"]:
	get():
		direction_labels.resize(direction_count)
		return direction_labels


func get_opposite_direction(index: int) -> int:
	if direction_count % 2 > 0:
		return -1
	return (index + (direction_count / 2)) % direction_count


func get_rows(graph_node_definition: ANginGraphNodeDefinition) -> Array:
	var rows: Array = []
	var location_row_script: GDScript = load(
		"res://addons/angin/nodes/shared/angin_location_row.gd"
	)
	for i: int in direction_count:
		if not location_row_script:
			break
		var location_row: Node = ANginUtilities.scene(location_row_script)
		location_row.definition = _get_location_definition(
			graph_node_definition, direction_labels[i]
		)
		rows.append(location_row)
	return rows


func get_hotspot_transition_target(
	connection_adapter: ANginConnectionStringAdapter,
	separator: String = "",
	graph_definition: ANginGraphDefinition = null
) -> String:
	return (
		"%s%s%s"
		% [
			connection_adapter.connection.to_node,
			separator,
			direction_labels[connection_adapter.connection.to_port]
		]
	)


func get_slot_label(slot_index: int) -> String:
	return direction_labels[slot_index]


func init_tree_branch(graph_node_definition: ANginGraphNodeDefinition, tree_item: TreeItem) -> void:
	var tree = _get_editor_tree()
	if not tree:
		return
	for i: int in direction_count:
		var location_definition: ANginLocationDefinition = _get_location_definition(
			graph_node_definition, direction_labels[i]
		)
		var tree_item_direction: TreeItem = tree.create_item(tree_item)
		tree_item_direction.set_text(0, direction_labels[i])
		tree_item_direction.set_meta(
			ANginMeta.SELECTED,
			func(): _to_preview_with_location(location_definition)
		)
		tree_item_direction.set_meta(ANginMeta.LOCATION_DEFINITION, location_definition)
