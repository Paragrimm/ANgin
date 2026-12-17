@tool
class_name ANginLocationGraphNode
extends ANginGraphNode
## ANgin Location Graph Node
##
## Is a Graph Node that represents a location and serves as base class for more specific game type locations

const IDENTIFIER: StringName = &"ANginLocationGraphNode"

static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("GraphNode")
	set(value):
		return


func prepare() -> void:
	ANginLog.debug(["ANginLocationGraphNode.prepare: Starting"])
	if not definition or not definition.resource_name:
		ANginLog.debug(["ANginLocationGraphNode.prepare: No definition, returning early"])
		return
	if not node_type_definition or not node_type_definition.game_type_definition:
		ANginLog.debug(["ANginLocationGraphNode.prepare: No node_type_definition, returning early"])
		return
	ANginLog.debug(["ANginLocationGraphNode.prepare: Calling _init_locations"])
	_init_locations()
	ANginLog.debug(
		["ANginLocationGraphNode.prepare: Finished, child_count: %s" % get_child_count()]
	)


func _ready() -> void:
	# Init
	size_flags_vertical = Control.SIZE_EXPAND
	_init_node()
	super()

	# Signals
	ANgin.SignalBus.editor_tree_initialized.connect(_on_tree_initialized, CONNECT_DEFERRED)
	if title_input:
		title_input.text_submitted.connect(_on_location_text_submitted)


func _init_node() -> void:
	if not definition or not definition.resource_name:
		return
	if not node_type_definition or not node_type_definition.game_type_definition:
		return
	if get_child_count() == 0:
		_init_locations()
	if ANgin.HotspotAutomation:
		ANgin.HotspotAutomation.ensure_turn_hotspots_for_node(
			definition, node_type_definition, false
		)
	_init_tree_branch()


func _init_tree_branch() -> void:
	if is_instance_valid(tree_item):
		return
	if not definition or not definition.resource_name or not node_type_definition:
		return
	if not node_type_definition.game_type_definition:
		return
	if not ANginTree.instance:
		return

	ANginTree.instance.category_create(node_type_definition.game_type_definition.TREE_CATEGORY)
	var tree_item_category = ANginTree.instance.category_read(
		node_type_definition.game_type_definition.TREE_CATEGORY
	)

	if ANginTreeUtilities.has_child(tree_item_category, definition.resource_name):
		return

	tree_item = ANginTree.instance.create_item(tree_item_category)
	tree_item.set_meta(ANginMeta.GRAPH_NODE_DEFINITION, definition)
	tree_item.set_text(0, definition.resource_name)

	node_type_definition.game_type_definition.init_tree_branch(definition, tree_item)

	ANgin.SignalBus.editor_tree_location_added.emit(tree_item)


func _init_slots():
	ANginLog.debug(
		["ANginLocationGraphNode._init_slots: Starting, child_count: %s" % get_child_count()]
	)
	for i: int in range(0, get_child_count()):
		ANginLog.debug(["ANginLocationGraphNode._init_slots: set_slot(%s)" % i], 1)
		var slot_color: Color = (
			node_type_definition.color if node_type_definition.color else Color.WHITE
		)
		var enabled: bool = true
		set_slot(i, enabled, 0, slot_color, enabled, 0, slot_color)
	ANginLog.debug(["ANginLocationGraphNode._init_slots: Finished"])


func _init_locations() -> void:
	ANginLog.debug(["ANginLocationGraphNode._init_locations: Starting"])
	if not node_type_definition or not node_type_definition.game_type_definition:
		ANginLog.warn(["ANginLocationGraphNode._init_locations: No game_type_definition, skipping"])
		return
	clear_all_slots()
	ANginUtilities.free_children_of(self)

	var rows = node_type_definition.game_type_definition.get_rows(definition)
	ANginLog.debug(["ANginLocationGraphNode._init_locations: Got %s rows" % rows.size()])
	for row: ANginLocationRow in rows:
		ANginLog.debug(["ANginLocationGraphNode._init_locations: Adding row"], 1)
		add_child(row)

	ANginLog.debug(["ANginLocationGraphNode._init_locations: Calling _init_slots"])
	_init_slots()
	ANginLog.debug(["ANginLocationGraphNode._init_locations: Finished"])


func _open_preview() -> void:
	if not node_type_definition or not node_type_definition.game_type_definition:
		return
	for sub_def in definition.sub_definitions:
		if sub_def is ANginLocationDefinition:
			ANginPreview.navigate_to(sub_def as ANginLocationDefinition)
			if ANgin.main_screen and ANgin.main_screen.container:
				ANgin.main_screen.container.transition_to(ANginPreview.IDENTIFIER)
			return


# Signal Bus listeners
func _on_tree_initialized() -> void:
	_init_tree_branch()


func _on_location_text_submitted(new_text: String) -> void:
	if not is_valid_title():
		return
	_init_node()
