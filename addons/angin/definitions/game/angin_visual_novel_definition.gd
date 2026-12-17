@tool
class_name ANginVisualNovelDefinition
extends ANginGameTypeDefinition
## ANgin Visual Novel Definition
##
## Defines data that's used to extend the game definition by composition instead of inheritance

const IDENTIFIER: String = "ANginVisualNovelDefinition"
const TREE_CATEGORY: String = "Locations"
const START_LABEL: String = "START"
static var ICON: Texture2D:
	get():
		return ANginTheme.get_icon_png(ANginGameTypesConfig.GAME_TYPE_VISUAL_NOVEL_2D)
	set(value):
		return


func get_rows(graph_node_definition: ANginGraphNodeDefinition) -> Array:
	var location_row_script: GDScript = load(
		"res://addons/angin/nodes/shared/angin_location_row.gd"
	)
	if not location_row_script:
		return []
	var location_row: Node = ANginUtilities.scene(location_row_script)
	location_row.definition = _get_location_definition(graph_node_definition, START_LABEL)
	return [location_row]


func get_hotspot_transition_target(
	connection_adapter: ANginConnectionStringAdapter,
	separator: String = "",
	graph_definition: ANginGraphDefinition = null
) -> String:
	var node_name: String = str(connection_adapter.connection.to_node)
	if graph_definition:
		var target_node_def: ANginGraphNodeDefinition = graph_definition.get_node_definition(
			connection_adapter.connection.to_node
		)
		if target_node_def and target_node_def.get_locations().size() > 1:
			var sub_def: ANginDefinition = graph_definition.get_sub_definition(
				connection_adapter.connection.to_node, connection_adapter.connection.to_port
			)
			if sub_def and not sub_def.resource_name.is_empty():
				return "%s%s%s" % [node_name, separator, sub_def.resource_name]
	return node_name


func init_tree_branch(graph_node_definition: ANginGraphNodeDefinition, tree_item: TreeItem) -> void:
	var location_definition: ANginLocationDefinition = _get_location_definition(
		graph_node_definition, START_LABEL
	)
	var tree = _get_editor_tree()
	if not tree:
		return
	var tree_item_location: TreeItem = tree.create_item(tree_item)
	tree_item_location.set_text(0, START_LABEL)
	tree_item_location.set_meta(
		ANginMeta.SELECTED,
		func(): _to_preview_with_location(location_definition)
	)
	tree_item_location.set_meta(ANginMeta.LOCATION_DEFINITION, location_definition)
