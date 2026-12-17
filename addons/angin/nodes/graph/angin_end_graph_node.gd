@tool
class_name ANginEndGraphNode
extends ANginGraphNode
## ANgin End Graph Node
##
## Is a Graph Node that represents the end of the graph (chapter switch)

static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("GraphNode")
	set(value):
		return

var _definition: ANginEndDefinition


func prepare() -> void:
	ANginLog.debug(["ANginEndGraphNode.prepare: Starting"])
	if not definition or not definition.resource_name:
		ANginLog.debug(["ANginEndGraphNode.prepare: No definition, returning early"])
		return
	ANginLog.debug(["ANginEndGraphNode.prepare: Creating label"])
	add_child(_get_chapter_dropdown())
	ANginLog.debug(["ANginEndGraphNode.prepare: Calling _init_slots"])
	_init_slots()
	ANginLog.debug(["ANginEndGraphNode.prepare: Finished, child_count: %s" % get_child_count()])


func _ready() -> void:
	# Init
	init_label()
	_init_node()
	super()

	if title_input:
		title_input.text_submitted.connect(_on_title_submitted)


func _init_node() -> void:
	ANginLog.info([definition])
	if not definition or not definition.resource_name:
		return
	# Label and slots are now initialized in prepare() before adding to scene tree
	if get_child_count() == 0:
		add_child(_get_chapter_dropdown())
		_init_slots()
	add_node_to_graph_definition()
	_definition = (
		definition.find_definition(
			func(sub_definition): return sub_definition is ANginEndDefinition
		)
		as ANginEndDefinition
	)
	if not _definition:
		_definition = ANginEndDefinition.new()
		_definition.resource_name = definition.resource_name
		definition.sub_definitions = [_definition]


func _init_slots():
	ANginLog.debug(["ANginEndGraphNode._init_slots: Starting, child_count: %s" % get_child_count()])
	for i: int in range(0, get_child_count()):
		ANginLog.debug(["ANginEndGraphNode._init_slots: set_slot(%s)" % i], 1)
		var slot_color: Color = (
			node_type_definition.color if node_type_definition.color else Color.WHITE
		)
		set_slot(i, true, 0, slot_color, false, 0, slot_color)
	ANginLog.debug(["ANginEndGraphNode._init_slots: Finished"])


func _get_chapter_dropdown() -> OptionButton:
	var chapter_selection: OptionButton = OptionButton.new()
	for chapter in ANgin.GameDefinition.chapters:
		if not chapter is ANginChapterDefinition:
			continue
		var chapter_definition: ANginChapterDefinition = chapter as ANginChapterDefinition
		chapter_selection.add_item(chapter_definition.resource_name)

	_definition = (
		definition.find_definition(
			func(sub_definition): return sub_definition is ANginEndDefinition
		)
		as ANginEndDefinition
	)
	if _definition:
		chapter_selection.selected = _definition.get_target_chapter_index()

	chapter_selection.item_selected.connect(_on_selected)

	return chapter_selection


func _on_selected(index: int) -> void:
	_definition = (
		definition.find_definition(
			func(sub_definition): return sub_definition is ANginEndDefinition
		)
		as ANginEndDefinition
	)
	ANginLog.info([_definition])

	_definition.chapter_index = index
	# Picking via the dropdown is a positional choice, so clear the name so
	# chapter_index becomes authoritative for this end node again.
	_definition.chapter_name = ""


func _on_title_submitted(_new_text: String) -> void:
	if not is_valid_title():
		return
	_definition = null
	tree_item = null
	_init_node()
