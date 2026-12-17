@tool
class_name ANginAudioPassageEditor
extends VBoxContainer
## ANgin Audio Passage Editor
##
## Dialog content used to edit passage-level script and effect data.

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
var _script_selector: ANginScriptSelector
var _enter_effects_selector: ANginEffectsSelector
var _finished_effects_selector: ANginEffectsSelector


func _ready() -> void:
	_build_ui()
	_connect_signals()
	_is_ready = true
	_load()


func _build_ui() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var script_section := FoldableContainer.new()
	script_section.title = "Script"
	script_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(script_section)

	var script_container := VBoxContainer.new()
	script_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	script_section.add_child(script_container)

	_script_selector = ANginUtilities.scene(ANginScriptSelector)
	script_container.add_child(_script_selector)

	var enter_section := FoldableContainer.new()
	enter_section.title = "Effects On Enter"
	enter_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(enter_section)

	var enter_container := VBoxContainer.new()
	enter_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enter_section.add_child(enter_container)

	_enter_effects_selector = ANginUtilities.scene(ANginEffectsSelector)
	enter_container.add_child(_enter_effects_selector)

	var finished_section := FoldableContainer.new()
	finished_section.title = "Effects On Finished"
	finished_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(finished_section)

	var finished_container := VBoxContainer.new()
	finished_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	finished_section.add_child(finished_container)

	_finished_effects_selector = ANginUtilities.scene(ANginEffectsSelector)
	finished_container.add_child(_finished_effects_selector)


func _connect_signals() -> void:
	if _script_selector:
		_script_selector.file_selected.connect(_on_script_selected)
		_script_selector.removed.connect(_on_script_removed)

	_connect_selector_change_signals(_enter_effects_selector)
	_connect_selector_change_signals(_finished_effects_selector)


func _connect_selector_change_signals(selector: ANginEffectsSelector) -> void:
	if not selector:
		return
	if selector.button_add:
		selector.button_add.pressed.connect(_on_effects_changed)
	if selector.container:
		selector.container.child_exiting_tree.connect(_on_effects_changed)


func _load() -> void:
	if not passage_definition:
		if _script_selector:
			_script_selector.reset()
		if _enter_effects_selector:
			_enter_effects_selector.effect_definitions = []
		if _finished_effects_selector:
			_finished_effects_selector.effect_definitions = []
		return

	if _script_selector:
		_script_selector.reset()
		if _passage_definition.on_reached_script:
			_script_selector.init(_passage_definition.on_reached_script)

	if _enter_effects_selector:
		_enter_effects_selector.effect_definitions = _passage_definition.enter_effect_definitions
	if _finished_effects_selector:
		_finished_effects_selector.effect_definitions = (
			_passage_definition.finished_effect_definitions
		)


func _on_script_selected(script: GDScript) -> void:
	if not _passage_definition:
		return
	_passage_definition.on_reached_script = script
	_save()


func _on_script_removed() -> void:
	if not _passage_definition:
		return
	_passage_definition.on_reached_script = null
	_save()


func _on_effects_changed(_arg: Variant = null) -> void:
	if not _passage_definition:
		return
	_save()


func _save() -> void:
	ANginUtilities.save(_passage_definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)
	changed.emit()
