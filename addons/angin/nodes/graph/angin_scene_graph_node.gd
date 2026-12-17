@tool
class_name ANginSceneGraphNode
extends ANginGraphNode
## ANgin Scene Graph Node
##
## Allows the user to specify a scene that will be loaded

@export var _scene_selector: ANginSceneSelector


func _ready() -> void:
	# Init
	_init_node()
	super()

	# Signals
	if title_input:
		title_input.text_submitted.connect(_on_title_text_submitted)


func _init_node() -> void:
	if not definition or not definition.resource_name:
		return

	_scene_selector.scene_definition = definition.find_definition(
		func(sub_definition): return sub_definition is ANginSceneDefinition
	)
	var slot_color: Color = (
		node_type_definition.color if node_type_definition.color else Color.WHITE
	)
	set_slot(0, true, 0, slot_color, true, 0, slot_color)
	add_node_to_graph_definition()
	if not _scene_selector.scene_definition:
		_scene_selector.scene_definition = ANginSceneDefinition.new()
		_scene_selector.scene_definition.resource_name = definition.resource_name
		definition.sub_definitions = [_scene_selector.scene_definition]
	_scene_selector.init()


func _on_title_text_submitted(new_text: String) -> void:
	if not is_valid_title():
		return
	_init_node()
