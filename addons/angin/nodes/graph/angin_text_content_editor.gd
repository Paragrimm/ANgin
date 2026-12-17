@tool
class_name ANginTextContentEditor
extends VBoxContainer
## ANgin Text Content Editor
##
## Dialog content used to edit the primary text content of a text passage.

signal changed

var _passage_definition: ANginTextPassageDefinition
var passage_definition: ANginTextPassageDefinition:
	get:
		return _passage_definition
	set(value):
		_passage_definition = value
		if _is_ready:
			_load()

var _is_ready: bool = false
var _text_edit: TextEdit
var _requirements_selector: ANginRequirementsSelector


func _ready() -> void:
	_build_ui()
	_connect_signals()
	_is_ready = true
	_load()


func _build_ui() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var content_section := FoldableContainer.new()
	content_section.title = "Text"
	content_section.folded = false
	content_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(content_section)

	var content_container := VBoxContainer.new()
	content_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_section.add_child(content_container)

	_text_edit = TextEdit.new()
	_text_edit.custom_minimum_size = Vector2(0, 360)
	_text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_edit.placeholder_text = "Text"
	content_container.add_child(_text_edit)

	var requirements_section := FoldableContainer.new()
	requirements_section.title = "Requirements"
	requirements_section.folded = true
	requirements_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(requirements_section)

	var requirements_container := VBoxContainer.new()
	requirements_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	requirements_section.add_child(requirements_container)

	_requirements_selector = ANginUtilities.scene(ANginRequirementsSelector)
	requirements_container.add_child(_requirements_selector)


func _connect_signals() -> void:
	if _text_edit:
		_text_edit.text_changed.connect(_on_text_changed)
	if _requirements_selector:
		if _requirements_selector.button_add:
			_requirements_selector.button_add.pressed.connect(_on_requirements_changed)
		if _requirements_selector.container:
			_requirements_selector.container.child_exiting_tree.connect(_on_requirements_changed)


func _load() -> void:
	if not _text_edit:
		return
	_text_edit.text = _passage_definition.text if _passage_definition else ""
	if _requirements_selector:
		_requirements_selector.requirement_definitions = (
			_passage_definition.requirement_definitions if _passage_definition else []
		)


func _on_text_changed() -> void:
	if not _passage_definition or not _text_edit:
		return
	_passage_definition.text = _text_edit.text
	_save()


func _on_requirements_changed(_arg: Variant = null) -> void:
	if not _passage_definition:
		return
	_save()


func _save() -> void:
	ANginUtilities.save(_passage_definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)
	changed.emit()
