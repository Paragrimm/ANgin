@tool
class_name ANginActionGraphNode
extends ANginGraphNode
## ANgin Action Graph Node
##
## A graph node where the user can select an action that can be connected to other graph nodes

const OPTION_BUTTON_LIBRARIES_NAME: String = "Libraries"
const OPTION_BUTTON_ANIMATIONS_NAME: String = "Animations"
static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("GraphNode")
	set(value):
		return

@export var _animation_selector: ANginAnimationSelector

var _action_definition: ANginActionDefinition


func _ready() -> void:
	# Init
	_animation_selector.set_disabled(true)
	_init_node()
	super()

	# Signals
	if title_input:
		title_input.text_submitted.connect(_on_action_text_submitted)


func _init_node() -> void:
	if not definition or not definition.resource_name:
		return
	_action_definition = definition.find_definition(
		func(sub_definition): return sub_definition is ANginActionDefinition
	)
	_animation_selector.action_definition = _action_definition
	var slot_color: Color = (
		node_type_definition.color if node_type_definition.color else Color.WHITE
	)
	set_slot(0, true, 0, slot_color, true, 0, slot_color)
	add_node_to_graph_definition()
	if _action_definition:
		_animation_selector.load()
	else:
		# create new
		_action_definition = ANginActionDefinition.new()
		_action_definition.resource_name = definition.resource_name
		definition.sub_definitions = [_action_definition]
	_animation_selector.set_disabled(false)


# Listeners


func _on_action_text_submitted(new_text: String) -> void:
	if not is_valid_title():
		return
	_init_node()
