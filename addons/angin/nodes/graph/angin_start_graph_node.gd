@tool
class_name ANginStartGraphNode
extends ANginGraphNode
## ANgin Start Graph Node
##
## Is a Graph Node that represents the start of the graph

const TITLE: String = "START"
const TYPE_ID: StringName = &"start"
static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("GraphNode")
	set(value):
		return


func _init() -> void:
	title = TITLE
	definition.resource_name = TITLE
	name = TITLE


func prepare() -> void:
	ANginLog.debug(["ANginStartGraphNode.prepare: Starting"])
	if not definition or not definition.resource_name:
		ANginLog.debug(["ANginStartGraphNode.prepare: No definition, returning early"])
		return
	node_type_definition.id = TYPE_ID
	ANginLog.debug(["ANginStartGraphNode.prepare: Creating label"])
	var label: Label = Label.new()
	label.text = "In the beginning..."
	add_child(label)
	ANginLog.debug(["ANginStartGraphNode.prepare: Calling _init_slots"])
	_init_slots()
	ANginLog.debug(["ANginStartGraphNode.prepare: Finished, child_count: %s" % get_child_count()])


func _ready() -> void:
	# Init
	init_label()
	if title_label:
		title_label.text = TITLE
		title_label.visible = true
	_init_node()
	_init_style()
	ANginGraphEdit.instance.set_menu_item_disabled(node_type_definition.id)
	ANginLog.debug(["Offset:", definition.offset], 3)

	# Signals
	self.position_offset_changed.connect(_on_position_offset_changed)
	if title_input:
		title_input.editing_toggled.connect(_on_editing_toggled)


func _init_node() -> void:
	if not definition or not definition.resource_name:
		return
	# Label and slots are now initialized in prepare() before adding to scene tree
	if get_child_count() == 0:
		var label: Label = Label.new()
		label.text = "In the beginning..."
		add_child(label)
		_init_slots()
	add_node_to_graph_definition()
	var start_definition: ANginStartDefinition = definition.find_definition(
		func(sub_definition): return sub_definition is ANginStartDefinition
	) as ANginStartDefinition
	if not start_definition:
		start_definition = ANginStartDefinition.new()
		start_definition.resource_name = definition.resource_name
		definition.sub_definitions = [start_definition]


func _init_slots():
	ANginLog.debug(
		["ANginStartGraphNode._init_slots: Starting, child_count: %s" % get_child_count()]
	)
	for i: int in range(0, get_child_count()):
		ANginLog.debug(["ANginStartGraphNode._init_slots: set_slot(%s)" % i], 1)
		var slot_color: Color = (
			node_type_definition.color if node_type_definition.color else Color.WHITE
		)
		set_slot(i, false, 0, slot_color, true, 0, slot_color)
	ANginLog.debug(["ANginStartGraphNode._init_slots: Finished"])


func _on_editing_toggled(toggled_on: bool) -> void:
	ANginGraphEdit.instance.set_menu_item_disabled(node_type_definition.id, false)
	super._on_editing_toggled(toggled_on)
