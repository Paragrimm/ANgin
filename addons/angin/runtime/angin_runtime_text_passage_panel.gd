class_name ANginRuntimeTextPassagePanel
extends ANginRuntimePassageView
## ANgin Runtime Text Passage Panel
##
## Default runtime overlay that shows text content and a continue button.

signal topic_selected(link_target: String)

var _text_label: RichTextLabel
var _continue_button: Button
var _topic_entries: Array[ANginRuntimeTopicEntry] = []
var _current_definition: ANginTextPassageDefinition = null


func _init() -> void:
	name = "ANginTextPassageView"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 24
	offset_right = -24
	offset_bottom = -24
	offset_top = -340

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	_text_label = RichTextLabel.new()
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.bbcode_enabled = true
	_text_label.scroll_active = true
	_text_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_text_label.meta_clicked.connect(_on_meta_clicked)
	content.add_child(_text_label)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(footer)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_continue_button = Button.new()
	_continue_button.text = "Continue"
	_continue_button.pressed.connect(_on_continue_pressed)
	footer.add_child(_continue_button)


func show_passage(text_definition: Variant) -> void:
	if not text_definition or not text_definition is ANginTextPassageDefinition:
		hide_passage()
		return
	_current_definition = text_definition as ANginTextPassageDefinition
	_render_passage()
	visible = true
	if _continue_button:
		_continue_button.grab_focus()


func hide_passage() -> void:
	visible = false
	_current_definition = null
	_topic_entries = []
	if _text_label:
		_text_label.clear()


func set_topic_entries(topic_entries: Array[ANginRuntimeTopicEntry]) -> void:
	_topic_entries = topic_entries.duplicate()
	if visible:
		_render_passage()


func _on_continue_pressed() -> void:
	submit_continue()


func _on_meta_clicked(meta: Variant) -> void:
	var link_target: String = ANginTopicLinkUtilities.parse_topic_meta(meta)
	if not link_target.is_empty():
		topic_selected.emit(link_target)


func _render_passage() -> void:
	if not _text_label or not _current_definition:
		return
	_text_label.clear()
	_text_label.append_text(
		ANginTopicLinkUtilities.render_topic_text(_current_definition.text, _topic_entries)
	)
