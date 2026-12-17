class_name ANginChoicePanel
extends PanelContainer

@export var idle_prompt: String = "AWAITING INPUT"

@export var _choices_container: Control
@export var _choices_empty_label: Label

## Emitted when the player selects a choice, so the text feed can log it.
signal choice_requested(choice_entry: ANginRuntimeChoiceEntry)

var _audio_player: ANginAudioPlayer


func _ready() -> void:
	_show_idle()
	if Engine.is_editor_hint():
		return
	ANgin.SignalBus.connect_if("runtime_text_passage_requested", _on_text_passage_requested)
	ANgin.SignalBus.connect_if("runtime_text_passage_closed", _on_text_passage_closed)
	ANgin.SignalBus.connect_if("runtime_choices_updated", _on_choices_updated)
	ANgin.SignalBus.connect_if("runtime_choices_cleared", _on_choices_cleared)
	ANgin.SignalBus.connect_if("runtime_audio_passage_requested", _on_audio_passage_requested)


func _on_audio_passage_requested(_audio_definition: ANginAudioPassageDefinition) -> void:
	_clear_choice_area()
	_choices_empty_label.visible = false

	_audio_player = ANginUtilities.scene(ANginAudioPlayer)
	_audio_player.button_skip.pressed.connect(_on_skip_pressed)
	_choices_container.add_child(_audio_player)


func _on_text_passage_requested(_text_definition: ANginTextPassageDefinition) -> void:
	_clear_choice_area()
	_choices_empty_label.visible = false
	var button := _create_action_button("CONTINUE")
	button.pressed.connect(_on_continue_pressed)
	_choices_container.add_child(button)
	button.grab_focus()


func _on_text_passage_closed() -> void:
	_show_idle()


func _on_choices_updated(choice_entries: Array[ANginRuntimeChoiceEntry]) -> void:
	_clear_choice_area()
	if choice_entries.is_empty():
		_show_idle()
		return
	_choices_empty_label.visible = false
	for entry: ANginRuntimeChoiceEntry in choice_entries:
		var button := _create_choice_button(entry.text.strip_edges())
		button.disabled = entry.disabled
		if not button.disabled:
			button.pressed.connect(_on_choice_pressed.bind(entry))
		_choices_container.add_child(button)


func _on_choices_cleared() -> void:
	_show_idle()


func _create_action_button(text_value: String) -> Button:
	return _setup_action_button(Button.new(), text_value)


func _create_choice_button(text_value: String) -> ANginChoiceButton:
	return _setup_action_button(ANginChoiceButton.new(), text_value) as ANginChoiceButton


func _setup_action_button(button: Button, text_value: String) -> Button:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, ANginTheme.SIZE_BUTTON_HEIGHT)
	button.text = text_value if not text_value.is_empty() else "CHOICE"
	button.focus_mode = Control.FOCUS_ALL
	return button


func _on_skip_pressed() -> void:
	_audio_player.queue_free()


func _show_idle() -> void:
	_clear_choice_area()
	if _choices_empty_label:
		_choices_empty_label.text = idle_prompt
		_choices_empty_label.visible = true


func _clear_choice_area() -> void:
	if not _choices_container:
		return
	ANginUtilities.free_children_of(
		_choices_container, func(child: Node) -> bool: return child != _choices_empty_label
	)
	if _choices_empty_label.get_parent() != _choices_container:
		_choices_container.add_child(_choices_empty_label)
	_choices_empty_label.visible = false


func _on_continue_pressed() -> void:
	_show_idle()
	if ANgin.RuntimeController:
		ANgin.RuntimeController.continue_current_passage()
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choice_pressed.emit()


func _on_choice_pressed(entry: ANginRuntimeChoiceEntry) -> void:
	_show_idle()
	choice_requested.emit(entry)
	if ANgin.RuntimeController:
		ANgin.RuntimeController.select_choice(entry.choice_index)
