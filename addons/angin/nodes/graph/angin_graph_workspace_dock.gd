@tool
class_name ANginGraphWorkspaceDock
extends ANginDock
## ANgin Graph Workspace Dock
##
## Context-sensitive bottom dock shown while the graph is active.
## Swaps its content to match the currently selected graph node and
## manages which companion inspector dock (Preview or Passage) is visible.

const IDENTIFIER: String = "ANginGraphWorkspaceDock"
const DOCK_SLOT: EditorPlugin.DockSlot = EditorPlugin.DOCK_SLOT_BOTTOM

static var instance: ANginGraphWorkspaceDock = null
static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("Node2D")
	set(_v):
		pass

var _scroll: ScrollContainer
var _vbox: VBoxContainer
var current_definition: ANginGraphNodeDefinition = null


func _init() -> void:
	super()
	instance = self
	set_dock_slot(DOCK_SLOT)
	state.name = IDENTIFIER


func _ready() -> void:
	_build_base_ui()
	ANgin.SignalBus.connect_if(
		"editor_graph_node_selected", _on_graph_node_selected, CONNECT_DEFERRED
	)


func _exit_tree() -> void:
	if instance == self:
		instance = null


## Resets the dock to its empty state; called when the graph is deactivated.
func clear() -> void:
	current_definition = null
	_show_placeholder()


# ── Private UI ────────────────────────────────────────────────────────────────


func _build_base_ui() -> void:
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_vbox)

	_show_placeholder()


func _show_placeholder() -> void:
	ANginUtilities.free_children_of(_vbox)
	var lbl: Label = Label.new()
	lbl.text = "Select a graph node to view its workspace."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(lbl)


# ── Selection handling ────────────────────────────────────────────────────────


func _on_graph_node_selected(graph_node: ANginGraphNode) -> void:
	var new_def: ANginGraphNodeDefinition = graph_node.definition if graph_node else null
	if new_def == current_definition:
		return
	current_definition = new_def
	_refresh_content(graph_node)


func _refresh_content(graph_node: ANginGraphNode) -> void:
	ANginUtilities.free_children_of(_vbox)

	if not graph_node:
		_show_placeholder()
		_switch_inspector()
		return

	if graph_node is ANginLocationGraphNode:
		_show_location_content(graph_node as ANginLocationGraphNode)
		_switch_inspector(ANginLocationGraphNode.IDENTIFIER)
	elif graph_node is ANginPassageGraphNode:
		_show_passage_content(graph_node as ANginPassageGraphNode)
		_switch_inspector(ANginPassageGraphNode.IDENTIFIER)
	else:
		_show_placeholder()
		_switch_inspector()


# ── Location workspace ────────────────────────────────────────────────────────


func _show_location_content(node: ANginLocationGraphNode) -> void:
	for sub_def: Resource in node.definition.sub_definitions:
		if sub_def is ANginLocationDefinition:
			_build_location_section(sub_def as ANginLocationDefinition)

	var first_loc: ANginLocationDefinition = _first_location_def(node.definition)
	if ANginPreviewInspector.instance and first_loc:
		ANginPreviewInspector.instance.init_with_location(first_loc)


func _build_location_section(location_def: ANginLocationDefinition) -> void:
	var title: String = (
		location_def.resource_name if not location_def.resource_name.is_empty() else "Location"
	)
	var section: ANginFoldableSection = ANginFoldableSection.new(title, false)
	_vbox.add_child(section)
	_add_location_bgm_row(section, location_def)
	_add_location_script_row(section, location_def)
	_add_location_auto_advance_row(section, location_def)


func _add_location_bgm_row(
	section: ANginFoldableSection, location_def: ANginLocationDefinition
) -> void:
	var bgm_sel: ANginAudioSelector = ANginAudioSelector.new()
	bgm_sel.label.text = "BGM:"
	if location_def.bgm_stream:
		bgm_sel.init(location_def.bgm_stream)
	bgm_sel.file_selected.connect(
		func(s: AudioStream):
			location_def.bgm_stream = s
			_save_location(location_def)
	)
	bgm_sel.removed.connect(
		func():
			location_def.bgm_stream = null
			_save_location(location_def)
	)
	section.add_node(bgm_sel)


func _add_location_script_row(
	section: ANginFoldableSection, location_def: ANginLocationDefinition
) -> void:
	var script_sel: ANginScriptSelector = ANginUtilities.scene(ANginScriptSelector)
	script_sel.label.text = "OnReached:"
	if location_def.on_reached_script:
		script_sel.init(location_def.on_reached_script)
	script_sel.file_selected.connect(
		func(s: GDScript):
			location_def.on_reached_script = s
			_save_location(location_def)
	)
	script_sel.removed.connect(
		func():
			location_def.on_reached_script = null
			_save_location(location_def)
	)
	section.add_node(script_sel)


func _add_location_auto_advance_row(
	section: ANginFoldableSection, location_def: ANginLocationDefinition
) -> void:
	var auto_check: CheckBox = CheckBox.new()
	auto_check.text = "Auto Advance"
	auto_check.button_pressed = location_def.auto_advance
	auto_check.toggled.connect(
		func(v: bool):
			location_def.auto_advance = v
			_save_location(location_def)
	)
	section.add_node(auto_check)


# ── Passage workspace ─────────────────────────────────────────────────────────


func _show_passage_content(node: ANginPassageGraphNode) -> void:
	var passage_definition: ANginPassageDefinition = _find_passage_def(node.definition)
	if not passage_definition:
		var lbl: Label = Label.new()
		lbl.text = "No passage definition found."
		_vbox.add_child(lbl)
		return

	_build_requirements_section(passage_definition)
	_build_details_section(passage_definition)
	_build_content_section(passage_definition, node)

	if ANginPassageInspector.instance:
		ANginPassageInspector.instance.init_with_passage(passage_definition)


func _build_audio_section(audio_def: ANginAudioPassageDefinition) -> void:
	var section: ANginFoldableSection = ANginFoldableSection.new("Audio", false)
	_vbox.add_child(section)

	var audio_sel: ANginAudioSelector = ANginAudioSelector.new()
	if audio_def.audio_stream:
		audio_sel.init(audio_def.audio_stream)
	audio_sel.file_selected.connect(
		func(s: AudioStream):
			audio_def.audio_stream = s
			_save_passage(audio_def)
	)
	audio_sel.removed.connect(
		func():
			audio_def.audio_stream = null
			_save_passage(audio_def)
	)
	section.add_node(audio_sel)


func _build_text_section(
	passage_definition: ANginPassageDefinition, graph_node_definition: ANginGraphNodeDefinition
) -> void:
	var is_audio: bool = passage_definition is ANginAudioPassageDefinition
	var section: ANginFoldableSection = ANginFoldableSection.new(
		"Transcript" if is_audio else "Text", false
	)
	section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vbox.add_child(section)

	var editor: ANginRichTextEditor = (
		ANginUtilities.scene(ANginRichTextEditor) as ANginRichTextEditor
	)
	if not editor:
		return
	editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.min_height = 150.0
	editor.placeholder_text = "Transcript (optional)..." if is_audio else "Enter passage text..."
	editor.set_text(passage_definition.text)
	editor.text_changed.connect(
		func():
			passage_definition.text = editor.get_text()
			_sync_topic_links_for_passage(passage_definition, graph_node_definition)
			_save_passage(passage_definition)
	)
	section.add_node(editor)


func _build_requirements_section(passage_definition: ANginPassageDefinition) -> void:
	var section: ANginFoldableSection = ANginFoldableSection.new("Requirements", true)
	_vbox.add_child(section)

	var req_selector: ANginRequirementsSelector = ANginUtilities.scene(ANginRequirementsSelector)
	req_selector.requirement_definitions = passage_definition.requirement_definitions
	req_selector.changed.connect(
		func():
			passage_definition.requirement_definitions = req_selector.requirement_definitions
			_save_passage(passage_definition)
	)
	section.add_node(req_selector)


func _build_details_section(passage_definition: ANginPassageDefinition) -> void:
	var section: ANginFoldableSection = ANginFoldableSection.new("Details", true)
	_vbox.add_child(section)
	_add_script_selector(section, passage_definition)
	_add_effects_selectors(section, passage_definition)
	_add_bgm_selector(section, passage_definition)


func _add_script_selector(
	section: ANginFoldableSection, passage_definition: ANginPassageDefinition
) -> void:
	var script_sel: ANginScriptSelector = ANginUtilities.scene(ANginScriptSelector)
	script_sel.label.text = "OnReached:"
	if passage_definition.on_reached_script:
		script_sel.init(passage_definition.on_reached_script)
	script_sel.file_selected.connect(
		func(s: GDScript):
			passage_definition.on_reached_script = s
			_save_passage(passage_definition)
	)
	script_sel.removed.connect(
		func():
			passage_definition.on_reached_script = null
			_save_passage(passage_definition)
	)
	section.add_node(script_sel)


func _add_effects_selectors(
	section: ANginFoldableSection, passage_definition: ANginPassageDefinition
) -> void:
	var enter_effects: ANginEffectsSelector = ANginUtilities.scene(ANginEffectsSelector)
	enter_effects.label.text = "OnEnter Effects:"
	enter_effects.effect_definitions = passage_definition.enter_effect_definitions
	enter_effects.changed.connect(
		func():
			passage_definition.enter_effect_definitions = enter_effects.effect_definitions
			_save_passage(passage_definition)
	)
	section.add_node(enter_effects)

	var finished_effects: ANginEffectsSelector = ANginUtilities.scene(ANginEffectsSelector)
	finished_effects.label.text = "OnFinished Effects:"
	finished_effects.effect_definitions = passage_definition.finished_effect_definitions
	finished_effects.changed.connect(
		func():
			passage_definition.finished_effect_definitions = finished_effects.effect_definitions
			_save_passage(passage_definition)
	)
	section.add_node(finished_effects)


func _add_bgm_selector(
	section: ANginFoldableSection, passage_definition: ANginPassageDefinition
) -> void:
	var bgm_sel: ANginAudioSelector = ANginAudioSelector.new()
	bgm_sel.label.text = "BGM:"
	if passage_definition.bgm_stream:
		bgm_sel.init(passage_definition.bgm_stream)
	bgm_sel.file_selected.connect(
		func(stream: AudioStream):
			passage_definition.bgm_stream = stream
			_save_passage(passage_definition)
	)
	bgm_sel.removed.connect(
		func():
			passage_definition.bgm_stream = null
			_save_passage(passage_definition)
	)
	section.add_node(bgm_sel)


func _build_content_section(
	passage_definition: ANginPassageDefinition, node: ANginGraphNode
) -> void:
	if passage_definition is ANginAudioPassageDefinition:
		_build_audio_section(passage_definition as ANginAudioPassageDefinition)
	_build_text_section(passage_definition, node.definition)


# ── Inspector management ──────────────────────────────────────────────────────


func _switch_inspector(mode: StringName = &"") -> void:
	if not ANgin.DockManager:
		return
	var preview_state: ANginDockState = ANgin.DockManager.get_state(
		ANginPreviewInspector.IDENTIFIER
	)
	var passage_state: ANginDockState = ANgin.DockManager.get_state(
		ANginPassageInspector.IDENTIFIER
	)
	match mode:
		ANginLocationGraphNode.IDENTIFIER:
			ANgin.DockManager.show_dock(preview_state)
			ANgin.DockManager.hide_dock(passage_state)
		ANginPassageGraphNode.IDENTIFIER:
			ANgin.DockManager.hide_dock(preview_state)
			ANgin.DockManager.show_dock(passage_state)
		_:
			ANgin.DockManager.hide_dock(preview_state)
			ANgin.DockManager.hide_dock(passage_state)


# ── Helpers ───────────────────────────────────────────────────────────────────


func _first_location_def(def: ANginGraphNodeDefinition) -> ANginLocationDefinition:
	for sub_def: Resource in def.sub_definitions:
		if sub_def is ANginLocationDefinition:
			return sub_def as ANginLocationDefinition
	return null


func _find_passage_def(def: ANginGraphNodeDefinition) -> ANginPassageDefinition:
	for sub_def: Resource in def.sub_definitions:
		if sub_def is ANginPassageDefinition:
			return sub_def as ANginPassageDefinition
	return null


func _save_location(location_def: ANginLocationDefinition) -> void:
	ANginUtilities.save(location_def)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func _save_passage(passage_def: ANginPassageDefinition) -> void:
	ANginUtilities.save(passage_def)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func _sync_topic_links_for_passage(
	passage_def: ANginPassageDefinition, graph_node_definition: ANginGraphNodeDefinition
) -> void:
	ANginTopicLinkUtilities.sync_passage_topic_links(passage_def, graph_node_definition)
