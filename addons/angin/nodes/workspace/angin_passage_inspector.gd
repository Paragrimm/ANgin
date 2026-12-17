@tool
class_name ANginPassageInspector
extends VBoxContainer
## ANgin Passage Inspector
##
## Dock showing choices for the passage currently open in the workspace.

const IDENTIFIER: String = "ANginPassageInspector"

static var instance: ANginPassageInspector = null

var inspector: ANginInspector

var _passage_definition: ANginPassageDefinition
var _choices_vbox: VBoxContainer


func _init() -> void:
	instance = self

	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	inspector = ANginInspector.new()
	inspector.state.name = IDENTIFIER
	inspector.add_child(self)


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	ANginUtilities.free_children_of(self)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_choices_vbox = VBoxContainer.new()
	_choices_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_choices_vbox)


func init(focus_choice_index: int = -1) -> void:
	_refresh_choices(focus_choice_index)


## Initialises the inspector directly from a passage definition
func init_with_passage(passage_def: ANginPassageDefinition) -> void:
	_passage_definition = passage_def
	_refresh_choices()


func _refresh_choices(focus_index: int = -1) -> void:
	if not _choices_vbox:
		return
	ANginUtilities.free_children_of(_choices_vbox)

	if not _passage_definition:
		var lbl := Label.new()
		lbl.text = "No passage selected."
		_choices_vbox.add_child(lbl)
		return

	for i: int in range(_passage_definition.choice_definitions.size()):
		var choice_def: ANginChoiceDefinition = _passage_definition.get_choice(i)
		if not choice_def:
			continue
		_add_choice_fold(i, choice_def, focus_index == i)

	var add_btn := Button.new()
	add_btn.text = "Add Choice"
	add_btn.icon = ANginUtilities.get_editor_icon("Add")
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(_on_add_choice_pressed)
	_choices_vbox.add_child(add_btn)


func _add_choice_fold(index: int, choice_def: ANginChoiceDefinition, expanded: bool) -> void:
	var label_text: String = (
		"Choice: %s" % choice_def.choice_text
		if not choice_def.choice_text.is_empty()
		else "Choice %d" % (index + 1)
	)
	var fold := FoldableContainer.new()
	fold.title = label_text
	fold.folded = not expanded
	_choices_vbox.add_child(fold)

	var inner := VBoxContainer.new()
	fold.add_child(inner)

	# Requirements
	var req_sel: ANginRequirementsSelector = ANginUtilities.scene(ANginRequirementsSelector)
	req_sel.requirement_definitions = choice_def.requirement_definitions
	req_sel.changed.connect(
		func():
			choice_def.requirement_definitions = req_sel.requirement_definitions
			_save()
	)
	inner.add_child(req_sel)

	# Blocked behavior
	var blocked_label := Label.new()
	blocked_label.text = "When requirements are not met:"
	inner.add_child(blocked_label)

	var show_check := CheckBox.new()
	show_check.text = "Keep choice visible"
	show_check.button_pressed = choice_def.show_when_requirements_not_met
	inner.add_child(show_check)

	var disable_check := CheckBox.new()
	disable_check.text = "Disable choice"
	disable_check.button_pressed = choice_def.disable_when_requirements_not_met
	disable_check.disabled = not choice_def.show_when_requirements_not_met
	inner.add_child(disable_check)

	show_check.toggled.connect(
		func(pressed: bool) -> void:
			choice_def.show_when_requirements_not_met = pressed
			disable_check.disabled = not pressed
			if not pressed:
				disable_check.button_pressed = false
				choice_def.disable_when_requirements_not_met = false
			_save()
	)
	disable_check.toggled.connect(
		func(pressed: bool) -> void:
			choice_def.disable_when_requirements_not_met = pressed
			_save()
	)

	# Success effects
	var succ_sel: ANginEffectsSelector = ANginUtilities.scene(ANginEffectsSelector)
	var succ_header_label: Label = succ_sel.get_node_or_null("HBoxContainer/Label")
	if succ_header_label:
		succ_header_label.text = "Success Effects:"
		succ_header_label.add_theme_color_override("font_color", ANginTheme.COLOR_SUCCESS)
	succ_sel.effect_definitions = choice_def.success_effect_definitions
	succ_sel.changed.connect(
		func():
			choice_def.success_effect_definitions = succ_sel.effect_definitions
			_save()
	)
	inner.add_child(succ_sel)

	# Fail effects
	var fail_sel: ANginEffectsSelector = ANginUtilities.scene(ANginEffectsSelector)
	var fail_header_label: Label = fail_sel.get_node_or_null("HBoxContainer/Label")
	if fail_header_label:
		fail_header_label.text = "Fail Effects:"
		fail_header_label.add_theme_color_override("font_color", ANginTheme.COLOR_ERROR)
	fail_sel.effect_definitions = choice_def.fail_effect_definitions
	fail_sel.changed.connect(
		func():
			choice_def.fail_effect_definitions = fail_sel.effect_definitions
			_save()
	)
	inner.add_child(fail_sel)

	# Remove button at bottom
	var remove_btn := Button.new()
	remove_btn.text = "Remove Choice"
	remove_btn.icon = ANginUtilities.get_editor_icon("Remove")
	remove_btn.flat = false
	remove_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remove_btn.pressed.connect(_on_remove_choice_pressed.bind(index))
	inner.add_child(remove_btn)


func _find_passage_graph_node() -> ANginPassageGraphNode:
	if not ANginGraphEdit.instance:
		return null
	var node: ANginGraphNode = ANginGraphEdit.instance.get_graph_node_by_definition(
		ANginGraphWorkspaceDock.instance.current_definition
	)
	if not node is ANginPassageGraphNode:
		return null
	return node as ANginPassageGraphNode


func _on_add_choice_pressed() -> void:
	var graph_node := _find_passage_graph_node()
	if graph_node:
		graph_node._on_add_choice_pressed()
	elif _passage_definition:
		_passage_definition.add_choice()
		_save()
	_refresh_choices()


func _on_remove_choice_pressed(choice_index: int) -> void:
	var graph_node := _find_passage_graph_node()
	if graph_node:
		graph_node._on_choice_remove_pressed(choice_index)
	elif _passage_definition:
		_passage_definition.remove_choice(choice_index)
		_save()
	_refresh_choices()


func _save() -> void:
	if _passage_definition:
		ANginUtilities.save(_passage_definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)
