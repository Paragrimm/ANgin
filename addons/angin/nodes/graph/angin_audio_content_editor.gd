@tool
class_name ANginAudioContentEditor
extends VBoxContainer
## ANgin Audio Content Editor
##
## Dialog content used to edit the primary audio asset and optional transcript.

signal changed

var _passage_definition: ANginAudioPassageDefinition
var passage_definition: ANginAudioPassageDefinition:
	get:
		return _passage_definition
	set(value):
		_passage_definition = value
		if _is_ready:
			_load()

var _is_ready: bool = false
var _audio_selector: ANginAudioSelector
var _transcript_edit: TextEdit
var _requirements_selector: ANginRequirementsSelector


func _ready() -> void:
	_build_ui()
	_connect_signals()
	_is_ready = true
	_load()


func _build_ui() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var audio_section := FoldableContainer.new()
	audio_section.title = "Audio"
	audio_section.folded = false
	audio_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(audio_section)

	var audio_container := VBoxContainer.new()
	audio_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_section.add_child(audio_container)

	_audio_selector = ANginAudioSelector.new()
	audio_container.add_child(_audio_selector)

	var transcript_section := FoldableContainer.new()
	transcript_section.title = "Transcript"
	transcript_section.folded = false
	transcript_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	transcript_section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(transcript_section)

	var transcript_container := VBoxContainer.new()
	transcript_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	transcript_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript_section.add_child(transcript_container)

	_transcript_edit = TextEdit.new()
	_transcript_edit.custom_minimum_size = Vector2(0, 320)
	_transcript_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transcript_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_transcript_edit.placeholder_text = "Transcript"
	transcript_container.add_child(_transcript_edit)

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
	if _audio_selector:
		_audio_selector.file_selected.connect(_on_audio_selected)
		_audio_selector.removed.connect(_on_audio_removed)
	if _transcript_edit:
		_transcript_edit.text_changed.connect(_on_transcript_changed)
	if _requirements_selector:
		if _requirements_selector.button_add:
			_requirements_selector.button_add.pressed.connect(_on_requirements_changed)
		if _requirements_selector.container:
			_requirements_selector.container.child_exiting_tree.connect(_on_requirements_changed)


func _load() -> void:
	if not passage_definition:
		if _audio_selector:
			_audio_selector.reset()
		if _transcript_edit:
			_transcript_edit.text = ""
		if _requirements_selector:
			_requirements_selector.requirement_definitions = []
		return

	if _audio_selector:
		_audio_selector.reset()
		if _passage_definition.audio_stream:
			_audio_selector.init(_passage_definition.audio_stream)

	if _transcript_edit:
		_transcript_edit.text = _passage_definition.text

	if _requirements_selector:
		_requirements_selector.requirement_definitions = _passage_definition.requirement_definitions


func _on_audio_selected(stream: AudioStream) -> void:
	if not _passage_definition:
		return
	_passage_definition.audio_stream = stream
	_save()


func _on_audio_removed() -> void:
	if not _passage_definition:
		return
	_passage_definition.audio_stream = null
	_save()


func _on_transcript_changed() -> void:
	if not _passage_definition or not _transcript_edit:
		return
	_passage_definition.text = _transcript_edit.text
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
