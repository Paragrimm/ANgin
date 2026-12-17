@tool
class_name ANginPassageGraphNode
extends ANginGraphNode
## ANgin Passage Graph Node
##
## Shared graph node implementation for passages with content, details, and choices.

const IDENTIFIER: StringName = &"ANginPassageGraphNode"
const EMPTY_CONTENT_BUTTON_TEXT: String = "Set Content..."
const CHOICE_PLACEHOLDER_TEXT: String = "Choice text"

var _passage_definition: ANginPassageDefinition
var _content_button: Button


func prepare() -> void:
	if not definition or not definition.resource_name:
		return
	_ensure_passage_definition()
	_rebuild_ui()


func _ready() -> void:
	_init_visuals()
	_init_node()
	super()

	if title_input:
		title_input.text_submitted.connect(_on_passage_title_submitted)
	if ANgin.SignalBus:
		ANgin.SignalBus.connect_if(
			"editor_passage_node_ui_invalidated", _on_passage_node_ui_invalidated
		)


func _exit_tree() -> void:
	if ANgin.SignalBus:
		ANgin.SignalBus.disconnect_if(
			"editor_passage_node_ui_invalidated", _on_passage_node_ui_invalidated
		)


func _init_visuals() -> void:
	pass


func _init_node() -> void:
	if not definition or not definition.resource_name:
		return
	_ensure_passage_definition()
	add_node_to_graph_definition()
	_init_tree_item()
	if get_child_count() == 0:
		_rebuild_ui()


func _init_tree_item() -> void:
	if is_instance_valid(tree_item):
		return
	if not ANginTree.instance:
		return
	if not definition or not definition.resource_name or not node_type_definition:
		return
	var category_name: String = (
		node_type_definition.display_name if node_type_definition else "Passages"
	)
	ANginTree.instance.category_create(str(category_name))
	var tree_item_category: TreeItem = ANginTree.instance.category_read(str(category_name))
	if not tree_item_category:
		return
	tree_item = ANginTree.instance.create_item(tree_item_category)
	tree_item.set_text(0, definition.resource_name)
	tree_item.set_meta(ANginMeta.GRAPH_NODE_DEFINITION, definition)


func _ensure_passage_definition() -> ANginPassageDefinition:
	if _passage_definition:
		return _passage_definition

	var passage_definition_script: GDScript = _get_passage_definition_script()
	if not passage_definition_script:
		return null

	_passage_definition = _find_passage_definition(passage_definition_script)
	if _passage_definition:
		_prepend_passage_definition()
		_passage_definition.resource_name = definition.resource_name
		_after_passage_definition_loaded()
		return _passage_definition

	_passage_definition = passage_definition_script.new()
	if not _passage_definition:
		return null
	_passage_definition.resource_name = definition.resource_name
	_configure_new_passage_definition()
	_prepend_passage_definition()
	return _passage_definition


func _find_passage_definition(passage_definition_script: GDScript) -> ANginPassageDefinition:
	if not definition:
		return null
	for sub_definition: Resource in definition.sub_definitions:
		if not sub_definition:
			continue
		if sub_definition.get_script() == passage_definition_script:
			return sub_definition
	return null


func _prepend_passage_definition() -> void:
	if not definition or not _passage_definition:
		return
	var sub_definitions: Array[Resource] = [_passage_definition]
	for sub_definition: Resource in definition.sub_definitions:
		if not sub_definition or sub_definition == _passage_definition:
			continue
		sub_definitions.append(sub_definition)
	definition.sub_definitions = sub_definitions


func _rebuild_ui() -> void:
	clear_all_slots()
	ANginUtilities.free_children_of(self)
	_content_button = null
	_build_content_row()
	if _passage_definition:
		for choice_index: int in range(_passage_definition.choice_definitions.size()):
			var choice_definition: ANginChoiceDefinition = _passage_definition.get_choice(
				choice_index
			)
			if not choice_definition:
				continue
			_build_choice_header_row(choice_index, choice_definition)
			_build_choice_result_row("Success", ANginTheme.COLOR_SUCCESS)
			_build_choice_result_row("Fail", ANginTheme.COLOR_ERROR)
	_build_add_choice_row()
	_init_slots()
	_build_topic_links_footer()
	_refresh_primary_buttons()


func _build_content_row() -> void:
	pass


func _create_primary_button() -> Button:
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 34)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	return button


func _refresh_primary_buttons() -> void:
	_refresh_content_button()


func _refresh_content_button() -> void:
	if not _content_button:
		return
	_content_button.text = "Workspace"
	_content_button.icon = ANginUtilities.get_editor_icon("ExternalLink")


func _get_content_icon(has_content: bool) -> Texture2D:
	var icon_name: String = _get_content_icon_name(has_content)
	if icon_name.is_empty():
		return null
	return ANginUtilities.get_editor_icon(icon_name)


func _build_choice_header_row(choice_index: int, choice_definition: ANginChoiceDefinition) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var choice_input: LineEdit = LineEdit.new()
	choice_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_input.placeholder_text = CHOICE_PLACEHOLDER_TEXT
	choice_input.text = choice_definition.choice_text
	choice_input.text_changed.connect(_on_choice_text_changed.bind(choice_index))
	row.add_child(choice_input)

	var button_remove: Button = Button.new()
	button_remove.flat = true
	button_remove.icon = ANginUtilities.get_editor_icon("Remove")
	button_remove.tooltip_text = "Remove choice"
	button_remove.pressed.connect(_on_choice_remove_pressed.bind(choice_index))
	row.add_child(button_remove)

	add_child(row)


func _build_choice_result_row(text: String, color: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	row.add_child(label)

	add_child(row)


func _build_add_choice_row() -> void:
	var button: Button = Button.new()
	button.text = "Add Choice"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.icon = ANginUtilities.get_editor_icon("Add")
	button.pressed.connect(_on_add_choice_pressed)
	add_child(button)


## Shows a "LinkButton" footer badge when the passage has topic links.
## Green = all valid, Red = at least one dead link. Tooltip lists all links.
func _build_topic_links_footer() -> void:
	if not _passage_definition or _passage_definition.topic_link_definitions.is_empty():
		return
	var dead_count: int = _passage_definition.get_dead_topic_link_count()
	var badge_color: Color = ANginTheme.COLOR_ERROR if dead_count > 0 else ANginTheme.COLOR_SUCCESS
	_build_footer()
	add_footer_badge("LinkButton", badge_color, _build_topic_links_tooltip())


func _build_topic_links_tooltip() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for topic: ANginTopicLinkDefinition in _passage_definition.topic_link_definitions:
		if not topic:
			continue
		var status: String = "✓" if topic.valid_target else "✗"
		var label_text: String = topic.display_text.strip_edges()
		if label_text.is_empty():
			label_text = "(no label)"
		lines.append("%s %s → %s" % [status, label_text, topic.link_target])
	return "\n".join(lines)


func _init_slots() -> void:
	# Row 0 = content/workspace button (input slot on left, optional direct-output on right)
	# Rows 1+ = choice rows (header, success, fail), add-choice button
	const CHOICE_ROW_START: int = 1
	var choice_rows_count: int = (
		_passage_definition.choice_definitions.size() * ANginPassageDefinition.ROWS_PER_CHOICE
		if _passage_definition
		else 0
	)
	for row_index: int in range(get_child_count()):
		var cfg: Dictionary = _slot_config_for_row(row_index, CHOICE_ROW_START, choice_rows_count)
		set_slot(row_index, cfg["left"], 0, cfg["color"], cfg["right"], 0, cfg["color"])


func _slot_config_for_row(
	row_index: int, choice_row_start: int, choice_rows_count: int
) -> Dictionary:
	var slot_color: Color = node_type_definition.color if node_type_definition else Color.WHITE
	var is_input_slot: bool = row_index == ANginPassageDefinition.INPUT_SLOT_INDEX
	var right_enabled: bool = (
		is_input_slot and _passage_definition != null and _passage_definition.has_direct_output_port
	)
	var choice_row_end: int = choice_row_start + choice_rows_count
	if row_index >= choice_row_start and row_index < choice_row_end:
		var row_mod: int = (row_index - choice_row_start) % ANginPassageDefinition.ROWS_PER_CHOICE
		if row_mod == ANginPassageDefinition.CHOICE_SUCCESS_ROW_OFFSET:
			return {"color": ANginTheme.COLOR_SUCCESS, "left": is_input_slot, "right": true}
		if row_mod == ANginPassageDefinition.CHOICE_FAIL_ROW_OFFSET:
			return {"color": ANginTheme.COLOR_ERROR, "left": is_input_slot, "right": true}
	return {"color": slot_color, "left": is_input_slot, "right": right_enabled}


func _on_choice_text_changed(new_text: String, choice_index: int) -> void:
	if not _passage_definition:
		return
	var choice_definition: ANginChoiceDefinition = _passage_definition.get_choice(choice_index)
	if not choice_definition:
		return
	choice_definition.choice_text = new_text
	choice_definition.resource_name = (
		new_text if not new_text.is_empty() else "Choice %d" % [choice_index + 1]
	)
	_save_passage_data()


func _on_choice_remove_pressed(choice_index: int) -> void:
	if not _passage_definition:
		return
	_remap_choice_routes(choice_index)
	_passage_definition.remove_choice(choice_index)
	_save_passage_data()
	_rebuild_ui()


func _on_add_choice_pressed() -> void:
	if not _passage_definition:
		return
	_passage_definition.add_choice()
	_save_passage_data()
	_rebuild_ui()


func _on_passage_title_submitted(_new_text: String) -> void:
	if not is_valid_title():
		return
	_init_node()


## Rebuilds the UI when the signal bus notifies that this node's topic links changed.
## Emitted by ANginTopicLinkUtilities after a sync_passage_topic_links call.
func _on_passage_node_ui_invalidated(node_definition: ANginGraphNodeDefinition) -> void:
	if node_definition != definition:
		return
	_rebuild_ui()


func _remap_choice_routes(choice_index: int) -> void:
	if not ANginGraphEdit.instance or not definition or not _passage_definition:
		return
	var success_port: int = ANginPassageDefinition.get_choice_success_port(
		choice_index, _passage_definition.has_direct_output_port
	)
	var fail_port: int = ANginPassageDefinition.get_choice_fail_port(
		choice_index, _passage_definition.has_direct_output_port
	)
	ANginGraphEdit.instance.remap_connections_after_output_port_removal(
		definition.resource_name, success_port, fail_port, ANginPassageDefinition.PORTS_PER_CHOICE
	)


func _save_passage_data() -> void:
	ANginUtilities.save(_passage_definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func open_context_usage(usage: Dictionary) -> bool:
	_ensure_passage_definition()
	var choice_definition: ANginChoiceDefinition = usage.get("choice_definition")
	var choice_index: int = -1
	if choice_definition and _passage_definition:
		choice_index = _passage_definition.choice_definitions.find(choice_definition)
	return true


func _get_passage_definition_script() -> GDScript:
	return null


func _get_content_editor_script() -> GDScript:
	return null


func _get_content_dialog_title() -> String:
	return "Content"


func _get_details_dialog_title() -> String:
	return "Details"


func _get_choice_dialog_title() -> String:
	return "Choice Details"


func _get_content_icon_name(_has_content: bool) -> String:
	return ""


func _after_passage_definition_loaded() -> void:
	pass


func _configure_new_passage_definition() -> void:
	pass
