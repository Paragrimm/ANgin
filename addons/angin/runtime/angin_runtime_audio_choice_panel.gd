class_name ANginRuntimeAudioChoicePanel
extends ANginRuntimePassageChoiceView
## ANgin Runtime Audio Choice Panel
##
## Lightweight runtime overlay that shows one button per passage choice.

var _choices_container: VBoxContainer


func _init() -> void:
	name = "ANginAudioChoiceView"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 24
	offset_right = -24
	offset_bottom = -24
	offset_top = -220

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	_choices_container = VBoxContainer.new()
	_choices_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choices_container.add_theme_constant_override("separation", 8)
	margin.add_child(_choices_container)


func show_choices(choice_entries: Array[ANginRuntimeChoiceEntry]) -> void:
	_clear_buttons()
	for entry: ANginRuntimeChoiceEntry in choice_entries:
		var button := ANginChoiceButton.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = entry.text
		button.disabled = entry.disabled
		button.pressed.connect(_on_choice_pressed.bind(entry.choice_index))
		_choices_container.add_child(button)
	visible = _choices_container.get_child_count() > 0


func hide_choices() -> void:
	visible = false
	_clear_buttons()


func _clear_buttons() -> void:
	if not _choices_container:
		return
	ANginUtilities.free_children_of(_choices_container)


func _on_choice_pressed(choice_index: int) -> void:
	submit_choice(choice_index)
