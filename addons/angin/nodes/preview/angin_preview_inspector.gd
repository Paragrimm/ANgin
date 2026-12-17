@tool
class_name ANginPreviewInspector
extends VBoxContainer
## ANgin Preview Inspector
##
## Unified dock for the Preview workspace that shows Hotspots and Overlays.
## Replaces the separate ANginHotspotInspector and ANginOverlayInspector docks.

const IDENTIFIER: String = "ANginPreviewInspector"
const DOCK_SLOT: EditorPlugin.DockSlot = EditorPlugin.DOCK_SLOT_RIGHT_UL

static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("Control")
	set(value):
		return

static var instance: ANginPreviewInspector = null

var inspector: ANginInspector

## The most recently built ANginHotspotTransition, used by integrations (e.g. Dialogic).
var current_hotspot_transition: ANginHotspotTransition = null

var _location_definition: ANginLocationDefinition
var _selected_hotspot_def: ANginHotspotDefinition
var _selected_overlay_def: ANginOverlayDefinition
var _showing_all_hotspots: bool = true
var _hotspot_container: VBoxContainer
var _overlay_container: VBoxContainer
var _hotspot_section: FoldableContainer
var _overlay_section: FoldableContainer
var _details_section: FoldableContainer
var _details_container: VBoxContainer
var _sequence_editor: ANginHotspotSequenceEditor
var _sequence_dialog: AcceptDialog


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

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)

	# Hotspots section
	_hotspot_section = FoldableContainer.new()
	_hotspot_section.title = "Hotspots"
	_hotspot_section.folded = false
	vbox.add_child(_hotspot_section)

	_hotspot_container = VBoxContainer.new()
	_hotspot_section.add_child(_hotspot_container)

	# Overlays section
	_overlay_section = FoldableContainer.new()
	_overlay_section.title = "Overlays"
	_overlay_section.folded = false
	vbox.add_child(_overlay_section)

	_overlay_container = VBoxContainer.new()
	_overlay_section.add_child(_overlay_container)

	# Details section
	_details_section = FoldableContainer.new()
	_details_section.title = "Details"
	_details_section.folded = false
	vbox.add_child(_details_section)

	_details_container = VBoxContainer.new()
	_details_section.add_child(_details_container)

	_init_sequence_dialog()


func init() -> void:
	if not ANginPreview.instance:
		return
	_location_definition = ANginPreview.instance.location_definition
	_selected_hotspot_def = null
	_selected_overlay_def = null
	_showing_all_hotspots = true
	_refresh_hotspots()
	_refresh_overlays()
	_refresh_details()


## Initialises the inspector directly from a location definition without
## requiring ANginPreview to be the active main screen.
func init_with_location(location_def: ANginLocationDefinition) -> void:
	_location_definition = location_def
	_selected_hotspot_def = null
	_selected_overlay_def = null
	_showing_all_hotspots = true
	_refresh_hotspots()
	_refresh_overlays()
	_refresh_details()


# Hotspots


func _refresh_hotspots() -> void:
	if not _hotspot_container:
		return
	ANginUtilities.free_children_of(_hotspot_container)

	if _location_definition:
		var btn_all := Button.new()
		btn_all.text = "All"
		btn_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_all.flat = not _showing_all_hotspots
		btn_all.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn_all.pressed.connect(_on_select_all_hotspots)
		_hotspot_container.add_child(btn_all)

		for hotspot_def: ANginHotspotDefinition in _location_definition.hotspot_definitions:
			_add_hotspot_row(hotspot_def)

	var add_btn := Button.new()
	add_btn.text = "Add Hotspot"
	add_btn.icon = ANginUtilities.get_editor_icon("Add")
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(_on_add_hotspot)
	_hotspot_container.add_child(add_btn)


func _add_hotspot_row(hotspot_def: ANginHotspotDefinition) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var btn_select := Button.new()
	btn_select.text = hotspot_def.resource_name
	btn_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_select.flat = hotspot_def != _selected_hotspot_def
	btn_select.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_select.pressed.connect(func(): _on_select_hotspot(hotspot_def))
	row.add_child(btn_select)

	var btn_remove := Button.new()
	btn_remove.flat = true
	btn_remove.icon = ANginUtilities.get_editor_icon("Remove")
	btn_remove.tooltip_text = "Remove Hotspot"
	btn_remove.pressed.connect(func(): _on_remove_hotspot(hotspot_def))
	row.add_child(btn_remove)

	_hotspot_container.add_child(row)


func _on_select_all_hotspots() -> void:
	_showing_all_hotspots = true
	_selected_hotspot_def = null
	_selected_overlay_def = null
	_refresh_hotspots()
	_refresh_overlays()
	_refresh_details()
	if ANginPreview.instance:
		ANginPreview.instance.select_hotspot_by_index(-1)


func _on_select_hotspot(hotspot_def: ANginHotspotDefinition) -> void:
	_showing_all_hotspots = false
	_selected_hotspot_def = hotspot_def
	_selected_overlay_def = null
	_refresh_hotspots()
	_refresh_overlays()
	_refresh_details()
	if not ANginPreview.instance or not ANginPreview.instance.location_definition:
		return
	var index := ANginPreview.instance.location_definition.hotspot_definitions.find(hotspot_def)
	if index >= 0:
		ANginPreview.instance.select_hotspot_by_index(index)


# Overlays


func _refresh_overlays() -> void:
	if not _overlay_container:
		return
	ANginUtilities.free_children_of(_overlay_container)

	if _location_definition:
		for i: int in range(_location_definition.overlay_definitions.size()):
			var overlay_def: ANginOverlayDefinition = _location_definition.overlay_definitions[i]
			_add_overlay_row(overlay_def, i)

	var add_btn := Button.new()
	add_btn.text = "Add Overlay"
	add_btn.icon = ANginUtilities.get_editor_icon("Add")
	add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_btn.pressed.connect(_on_add_overlay)
	_overlay_container.add_child(add_btn)


func _add_overlay_row(overlay_def: ANginOverlayDefinition, index: int) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var btn_select := Button.new()
	btn_select.text = overlay_def.resource_name
	btn_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_select.flat = overlay_def != _selected_overlay_def
	btn_select.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_select.pressed.connect(func(): _on_select_overlay(overlay_def))
	row.add_child(btn_select)

	var btn_up := Button.new()
	btn_up.flat = true
	btn_up.icon = ANginUtilities.get_editor_icon("MoveUp")
	btn_up.tooltip_text = "Move Up"
	btn_up.pressed.connect(func(): _on_move_overlay(index, -1))
	row.add_child(btn_up)

	var btn_down := Button.new()
	btn_down.flat = true
	btn_down.icon = ANginUtilities.get_editor_icon("MoveDown")
	btn_down.tooltip_text = "Move Down"
	btn_down.pressed.connect(func(): _on_move_overlay(index, 1))
	row.add_child(btn_down)

	var btn_remove := Button.new()
	btn_remove.flat = true
	btn_remove.icon = ANginUtilities.get_editor_icon("Remove")
	btn_remove.tooltip_text = "Remove Overlay"
	btn_remove.pressed.connect(func(): _on_remove_overlay(index))
	row.add_child(btn_remove)

	_overlay_container.add_child(row)


func _on_select_overlay(overlay_def: ANginOverlayDefinition) -> void:
	_selected_overlay_def = overlay_def
	_selected_hotspot_def = null
	_refresh_hotspots()
	_refresh_overlays()
	_refresh_details()


# Details


func _refresh_details() -> void:
	if not _details_container:
		return
	current_hotspot_transition = null
	ANginUtilities.free_children_of(_details_container)
	if _selected_hotspot_def:
		_build_hotspot_details(_selected_hotspot_def)
	elif _selected_overlay_def:
		_build_overlay_details(_selected_overlay_def)
	else:
		var placeholder := Label.new()
		placeholder.text = "Select a hotspot or overlay to see details."
		placeholder.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		_details_container.add_child(placeholder)


func _build_hotspot_details(hotspot_def: ANginHotspotDefinition) -> void:
	var req_sel: ANginRequirementsSelector = ANginUtilities.scene(ANginRequirementsSelector)
	_details_container.add_child(req_sel)
	req_sel.requirement_definitions = hotspot_def.requirement_definitions

	var eff_sel: ANginEffectsSelector = ANginUtilities.scene(ANginEffectsSelector)
	_details_container.add_child(eff_sel)
	eff_sel.effect_definitions = hotspot_def.effect_definitions

	var hotspot_transition: ANginHotspotTransition = ANginUtilities.scene(ANginHotspotTransition)
	hotspot_transition.set_text("Transition")
	_details_container.add_child(hotspot_transition)
	current_hotspot_transition = hotspot_transition
	var graph_def := (
		ANginUtilities.definition_get_or_create(
			ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition
		)
		as ANginGraphDefinition
	)
	hotspot_transition.init_with_hotspot(hotspot_def, graph_def)

	var sequence_btn := Button.new()
	sequence_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hotspot_def.sequence_definition and hotspot_def.sequence_definition.steps.size() > 0:
		sequence_btn.text = "Edit Steps... (%d)" % hotspot_def.sequence_definition.steps.size()
	else:
		sequence_btn.text = "Edit Steps..."
	sequence_btn.pressed.connect(func(): _on_edit_sequence_pressed(hotspot_def))
	hotspot_transition.add_custom_row("Steps", sequence_btn)

	_add_hotspot_audio_selector(
		hotspot_transition,
		"SFX Mouse Entered",
		hotspot_def.sfx_mouse_entered,
		func(stream: AudioStream): _on_hotspot_audio_selected(hotspot_def, stream, &"entered"),
		func(): _on_hotspot_audio_removed(hotspot_def, &"entered")
	)
	_add_hotspot_audio_selector(
		hotspot_transition,
		"SFX Mouse Exited",
		hotspot_def.sfx_mouse_exited,
		func(stream: AudioStream): _on_hotspot_audio_selected(hotspot_def, stream, &"exited"),
		func(): _on_hotspot_audio_removed(hotspot_def, &"exited")
	)
	_add_hotspot_audio_selector(
		hotspot_transition,
		"SFX Interact",
		hotspot_def.sfx_interact,
		func(stream: AudioStream): _on_hotspot_audio_selected(hotspot_def, stream, &"interact"),
		func(): _on_hotspot_audio_removed(hotspot_def, &"interact")
	)


func _build_overlay_details(overlay_def: ANginOverlayDefinition) -> void:
	var anim_sel: ANginAnimationSelector = ANginUtilities.scene(ANginAnimationSelector)
	_details_container.add_child(anim_sel)
	anim_sel.action_definition = overlay_def.action_definition
	anim_sel.action_changed.connect(
		func():
			overlay_def.action_definition = anim_sel.action_definition
			ANginUtilities.save(overlay_def)
			if ANgin.ChapterManager and ANgin.ChapterManager.current:
				ANginUtilities.save(ANgin.ChapterManager.current)
	)
	anim_sel.load()

	var script_sel: ANginScriptSelector = ANginUtilities.scene(ANginScriptSelector)
	_details_container.add_child(script_sel)
	script_sel.init(overlay_def.custom_script)
	script_sel.file_selected.connect(
		func(s: GDScript):
			overlay_def.custom_script = s
			ANginUtilities.save(overlay_def)
			if ANgin.ChapterManager and ANgin.ChapterManager.current:
				ANginUtilities.save(ANgin.ChapterManager.current)
	)
	script_sel.removed.connect(
		func():
			overlay_def.custom_script = null
			ANginUtilities.save(overlay_def)
			if ANgin.ChapterManager and ANgin.ChapterManager.current:
				ANginUtilities.save(ANgin.ChapterManager.current)
	)

	var req_sel: ANginRequirementsSelector = ANginUtilities.scene(ANginRequirementsSelector)
	_details_container.add_child(req_sel)
	req_sel.requirement_definitions = overlay_def.requirement_definitions


func _add_hotspot_audio_selector(
	hotspot_transition: ANginHotspotTransition,
	label_text: String,
	stream: AudioStream,
	file_selected_callable: Callable,
	removed_callable: Callable
) -> void:
	var selector := ANginAudioSelector.new()
	selector.file_selected.connect(file_selected_callable)
	selector.removed.connect(removed_callable)
	if stream:
		selector.init(stream)
	hotspot_transition.add_custom_row(label_text, selector)


func _on_hotspot_audio_selected(
	hotspot_def: ANginHotspotDefinition, stream: AudioStream, mode: StringName
) -> void:
	if not hotspot_def:
		return
	match mode:
		&"entered":
			hotspot_def.sfx_mouse_entered = stream
		&"exited":
			hotspot_def.sfx_mouse_exited = stream
		&"interact":
			hotspot_def.sfx_interact = stream
		_:
			return
	ANginUtilities.save(hotspot_def)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func _on_hotspot_audio_removed(hotspot_def: ANginHotspotDefinition, mode: StringName) -> void:
	if not hotspot_def:
		return
	match mode:
		&"entered":
			hotspot_def.sfx_mouse_entered = null
		&"exited":
			hotspot_def.sfx_mouse_exited = null
		&"interact":
			hotspot_def.sfx_interact = null
		_:
			return
	ANginUtilities.save(hotspot_def)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)


func _init_sequence_dialog() -> void:
	if is_instance_valid(_sequence_dialog):
		return
	_sequence_editor = ANginUtilities.scene(ANginHotspotSequenceEditor)
	_sequence_dialog = AcceptDialog.new()
	_sequence_dialog.title = "Hotspot Steps"
	_sequence_dialog.size = Vector2i(880, 640)
	_sequence_dialog.min_size = Vector2i(680, 420)
	_sequence_dialog.unresizable = false
	_sequence_dialog.ok_button_text = "Close"
	_sequence_dialog.confirmed.connect(_on_sequence_dialog_closed)
	_sequence_dialog.close_requested.connect(_on_sequence_dialog_closed)
	add_child(_sequence_dialog)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_sequence_dialog.add_child(margin)

	_sequence_editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sequence_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(_sequence_editor)


func _on_edit_sequence_pressed(hotspot_def: ANginHotspotDefinition) -> void:
	if not hotspot_def or not is_instance_valid(_sequence_dialog):
		return
	_sequence_editor.hotspot_definition = hotspot_def
	_sequence_dialog.popup_centered_clamped(Vector2i(960, 720))


func _on_sequence_dialog_closed() -> void:
	if is_instance_valid(_sequence_dialog):
		_sequence_dialog.hide()
	_refresh_details()


# Hotspot CRUD


func _on_add_hotspot() -> void:
	if not _location_definition:
		return
	var dialog := AcceptDialog.new()
	dialog.title = "Add Hotspot"
	dialog.ok_button_text = "Add"
	add_child(dialog)

	var vbox := VBoxContainer.new()
	dialog.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "Name:"
	vbox.add_child(lbl)

	var line_edit := LineEdit.new()
	line_edit.placeholder_text = "Hotspot Name"
	vbox.add_child(line_edit)

	dialog.confirmed.connect(func(): _on_hotspot_name_confirmed(dialog, line_edit))
	dialog.close_requested.connect(dialog.queue_free)

	dialog.popup_centered(Vector2i(320, 120))


func _on_hotspot_name_confirmed(dialog: AcceptDialog, line_edit: LineEdit) -> void:
	var hotspot_name := line_edit.text.strip_edges()
	if hotspot_name.is_empty():
		dialog.queue_free()
		return
	_location_definition.add_hotspot(hotspot_name)
	ANginUtilities.save(_location_definition)
	dialog.queue_free()
	_refresh_hotspots()
	if ANginPreview.instance:
		ANginPreview.instance.init()


func _on_remove_hotspot(hotspot_def: ANginHotspotDefinition) -> void:
	if not _location_definition:
		return
	var index := _location_definition.hotspot_definitions.find(hotspot_def)
	if index >= 0:
		_location_definition.remove_hotspot(index)
		ANginUtilities.save(_location_definition)
		ANgin.SignalBus.editor_tree_item_removed.emit()
	_refresh_hotspots()
	if ANginPreview.instance:
		ANginPreview.instance.init()


# Overlay CRUD


func _on_add_overlay() -> void:
	if not _location_definition:
		return
	ANginUtilities.open_file_dialog(
		"Overlay auswählen",
		FileDialog.FILE_MODE_OPEN_FILES,
		"files_selected",
		func(paths: PackedStringArray): _on_overlay_files_selected(paths),
		["*.png", "*.tres", "*.res"]
	)


func _on_overlay_files_selected(paths: PackedStringArray) -> void:
	for path: String in paths:
		var resource: Resource = load(path)
		if not resource is Texture:
			continue
		var file_name := ANginUtilities.get_file_name(path)
		_location_definition.add_overlay(file_name, resource as Texture)
	ANginUtilities.save(_location_definition)
	ANgin.SignalBus.editor_overlay_added.emit()
	_refresh_overlays()
	if ANginPreview.instance:
		ANginPreview.instance.init()


func _on_remove_overlay(index: int) -> void:
	if not _location_definition:
		return
	_location_definition.remove_overlay(index)
	ANginUtilities.save(_location_definition)
	ANgin.SignalBus.editor_overlay_removed.emit()
	_refresh_overlays()
	if ANginPreview.instance:
		ANginPreview.instance.init()


func _on_move_overlay(index: int, direction: int) -> void:
	if not _location_definition:
		return
	ANginUtilities.move_array_item(_location_definition.overlay_definitions, direction, index)
	ANginUtilities.save(_location_definition)
	ANgin.SignalBus.editor_overlay_order_changed.emit()
	_refresh_overlays()
	if ANginPreview.instance:
		ANginPreview.instance.init()
