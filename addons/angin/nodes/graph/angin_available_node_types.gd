@tool
class_name ANginAvailableNodeTypes
extends VBoxContainer
## ANgin Available Node Types
##
## UI Component that represents the UI for the available node type configuration
## is used in the Graph Inspector

@export var h2: Label
@export var tree: Tree

var root: TreeItem


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Signals
	tree.item_edited.connect(_on_item_edited)


func set_text(text: String) -> void:
	h2.text = text
	name = text


func init_tree(graph_definition: ANginGraphDefinition) -> void:
	if not graph_definition:
		(
			ANginLog
			. warn(
				[
					"ANginAvailableNodeTypes.init_tree: graph_definition or node_types_definition is null, skipping"
				]
			)
		)
		return
	var node_types_definition: ANginGraphNodeTypesDefinition = (
		graph_definition.get_node_types_definition()
	)
	if not node_types_definition:
		(
			ANginLog
			. warn(
				[
					"ANginAvailableNodeTypes.init_tree: graph_definition or node_types_definition is null, skipping"
				]
			)
		)
		return
	ANginLog.debug(["ANginAvailableNodeTypes.init_tree: Starting"])
	ANginLog.debug(["ANginAvailableNodeTypes.init_tree: Calling tree.clear()"])
	tree.clear()
	ANginLog.debug(["ANginAvailableNodeTypes.init_tree: Creating root item"])
	root = tree.create_item()
	tree.set_column_title(0, "Color")
	tree.set_column_title(1, "Name")
	tree.set_column_title(2, "Default Title")

	tree.set_column_expand(0, false)
	tree.set_column_expand(1, true)
	tree.set_column_expand(2, true)
	ANginLog.debug(
		[
			(
				"ANginAvailableNodeTypes.init_tree: Processing %s node types"
				% node_types_definition.types.size()
			)
		]
	)
	for node_type_def: ANginGraphNodeTypeDefinition in node_types_definition.types:
		ANginLog.debug(
			[
				(
					"ANginAvailableNodeTypes.init_tree: Adding node type: %s"
					% node_type_def.display_name
				)
			],
			1
		)
		var child_item: TreeItem = tree.create_item(root)
		child_item.set_meta(ANginMeta.DEFINITION, node_type_def)
		child_item.set_cell_mode(0, child_item.CELL_MODE_CUSTOM)
		child_item.set_custom_as_button(0, true)
		child_item.set_custom_stylebox(
			0, _get_stylebox(node_type_def.color if node_type_def.color else Color.BLACK)
		)

		child_item.set_text(1, node_type_def.display_name)

		child_item.set_cell_mode(2, child_item.CELL_MODE_STRING)
		child_item.set_text(2, node_type_def.default_title)
		child_item.set_editable(2, true)

	ANginLog.debug(["ANginAvailableNodeTypes.init_tree: Finished"])


func _get_stylebox(color: Color) -> StyleBoxFlat:
	var style_box: StyleBoxFlat = StyleBoxFlat.new()
	style_box.bg_color = color
	style_box.border_color = Color.TRANSPARENT
	style_box.set_border_width_all(ANginTheme.SPACING_05)
	return style_box


func _on_item_edited() -> void:
	var tree_item_selected: TreeItem = tree.get_selected()
	var column_selected: int = tree.get_selected_column()
	if tree_item_selected.has_meta(ANginMeta.DEFINITION):
		var type_def: ANginGraphNodeTypeDefinition = tree_item_selected.get_meta(
			ANginMeta.DEFINITION
		)
		type_def.default_title = tree_item_selected.get_text(1)
		ANginGraphEdit.instance.init_menu_context()
