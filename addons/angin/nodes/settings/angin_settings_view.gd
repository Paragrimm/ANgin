@tool
class_name ANginSettingsView
extends ANginMainScreenContent
## ANgin Settings View
##
## Central settings view accessible from the Project Overview.
## Manages all ANgin ProjectSettings and GameDefinition-level settings (cursors).

const IDENTIFIER: String = "ANginSettingsView"
static var instance: ANginSettingsView = null

@export var content_container: VBoxContainer

# Named cursor config: display label → typed getter/setter on GameDefinition
var _named_cursors: Array[Dictionary]:
	get:
		return [
			{
				"label": "Default",
				"key": &"cursor_default",
				"get": func() -> Texture2D: return ANgin.GameDefinition.cursor_default,
				"set": func(t: Texture2D) -> void: ANgin.GameDefinition.cursor_default = t,
			},
			{
				"label": "Left",
				"key": &"cursor_left",
				"get": func() -> Texture2D: return ANgin.GameDefinition.cursor_left,
				"set": func(t: Texture2D) -> void: ANgin.GameDefinition.cursor_left = t,
			},
			{
				"label": "Right",
				"key": &"cursor_right",
				"get": func() -> Texture2D: return ANgin.GameDefinition.cursor_right,
				"set": func(t: Texture2D) -> void: ANgin.GameDefinition.cursor_right = t,
			},
			{
				"label": "Forward",
				"key": &"cursor_forward",
				"get": func() -> Texture2D: return ANgin.GameDefinition.cursor_forward,
				"set": func(t: Texture2D) -> void: ANgin.GameDefinition.cursor_forward = t,
			},
			{
				"label": "Interact",
				"key": &"cursor_interact",
				"get": func() -> Texture2D: return ANgin.GameDefinition.cursor_interact,
				"set": func(t: Texture2D) -> void: ANgin.GameDefinition.cursor_interact = t,
			},
		]

const _LABEL_MIN_WIDTH: int = 210

# Map property name → TextureRect so we can refresh previews
var _cursor_previews: Dictionary = {}


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	ANgin.SignalBus.connect_if(
		"editor_game_definition_initialized", _on_game_definition_changed, CONNECT_DEFERRED
	)


func activate() -> void:
	ANgin.DockManager.hide_all_docks()
	_rebuild()


func deactivate() -> void:
	ANgin.DockManager.hide_all_docks()


func get_breadcrumb_segments() -> Array[Dictionary]:
	return [
		{
			"label": "ANgin",
			"callable": Callable(self, "_to_project_overview"),
		},
		{"label": "Settings", "callable": Callable()},
	]


func _to_project_overview() -> void:
	ANgin.main_screen.container.transition_to(ANginProjectOverview.IDENTIFIER)


func _rebuild() -> void:
	ANginUtilities.free_children_of(content_container)
	_cursor_previews.clear()
	_build_general_section()
	_build_context_section()
	_build_cursor_section()
	_build_audio_section()
	_build_hotspot_auto_section()
	_build_stage_section()
	_build_credits_section()


# region Section builders


func _build_general_section() -> void:
	var rows := _make_section("General", false)

	_add_file_setting_row(
		rows, "GameDefinition", ANginProjectSettings.SETTING_GAME_DEFINITION_PATH, "*.tres"
	)
	_add_file_setting_row(
		rows, "GameTypes Config", ANginProjectSettings.SETTING_GAME_TYPES_PATH, "*.tres"
	)
	_add_file_setting_row(
		rows, "Graph NodeTypes Config", ANginProjectSettings.SETTING_GRAPH_NODE_TYPES_PATH, "*.tres"
	)
	_add_bool_setting_row(
		rows, "Hide welcome screen", ANginProjectSettings.SETTING_EDITOR_HIDE_WELCOME_SCREEN
	)
	_add_enum_setting_row(
		rows,
		"Log-Level",
		ANginProjectSettings.SETTING_LOG_MIN_LEVEL,
		["DEBUG", "INFO", "WARNING", "ERROR"]
	)

	if ANgin.GameDefinition:
		_add_gd_folder_row(
			rows,
			"Root Folder",
			func() -> String: return ANgin.GameDefinition.root_folder,
			func(v: String) -> void: ANgin.GameDefinition.root_folder = v
		)
		_add_gd_bool_row(
			rows,
			"Create folder per chapter",
			func() -> bool: return ANgin.GameDefinition.chapter_create_folder,
			func(v: bool) -> void: ANgin.GameDefinition.chapter_create_folder = v
		)


func _build_cursor_section() -> void:
	if not ANgin.GameDefinition:
		return
	var rows := _make_section("Cursor", false)

	for entry: Dictionary in _named_cursors:
		_add_named_cursor_row(rows, entry["label"], entry["key"], entry["get"], entry["set"])

	_add_additional_cursor_rows(rows)


func _build_context_section() -> void:
	if not ANgin.GameDefinition:
		return

	var section_rows := _make_section("Context", false)

	var context_section := FoldableContainer.new()
	context_section.title = "Context"
	context_section.folded = false
	section_rows.add_child(context_section)

	var context_inner := VBoxContainer.new()
	context_section.add_child(context_inner)

	var context_editor := ANginContextEditor.new()
	context_editor.configure(ANginContextEditor.ROOT_CONTEXT, "Context", true, true, true)
	context_inner.add_child(context_editor)

	var internal_section := FoldableContainer.new()
	internal_section.title = "Internal Context"
	internal_section.folded = true
	section_rows.add_child(internal_section)

	var internal_inner := VBoxContainer.new()
	internal_section.add_child(internal_inner)

	var internal_hint := Label.new()
	internal_hint.text = "Readonly runtime structure. Values are mainly useful while previewing."
	internal_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	internal_inner.add_child(internal_hint)

	var internal_editor := ANginContextEditor.new()
	internal_editor.configure(
		ANginContextEditor.ROOT_INTERNAL_CONTEXT, "Internal Context", false, false, false
	)
	internal_inner.add_child(internal_editor)


func _build_audio_section() -> void:
	if not ANgin.GameDefinition:
		return
	var rows := _make_section("Audio", true)

	_add_gd_audio_bus_row(
		rows,
		"BGM - Audio Bus",
		func() -> StringName: return ANgin.GameDefinition.audio_bgm_bus,
		func(v: StringName) -> void: ANgin.GameDefinition.audio_bgm_bus = v
	)
	_add_gd_audio_bus_row(
		rows,
		"SFX - Audio Bus",
		func() -> StringName: return ANgin.GameDefinition.audio_sfx_bus,
		func(v: StringName) -> void: ANgin.GameDefinition.audio_sfx_bus = v
	)
	_add_gd_audio_row(
		rows,
		"BGM - Default",
		func() -> AudioStream: return ANgin.GameDefinition.audio_default_bgm,
		func(v: AudioStream) -> void: ANgin.GameDefinition.audio_default_bgm = v
	)
	_add_gd_audio_row(
		rows,
		"SFX - Hotspot Hover Enter",
		func() -> AudioStream: return ANgin.GameDefinition.audio_default_hotspot_enter_sfx,
		func(v: AudioStream) -> void: ANgin.GameDefinition.audio_default_hotspot_enter_sfx = v
	)
	_add_gd_audio_row(
		rows,
		"SFX - Hotspot Hover Exit",
		func() -> AudioStream: return ANgin.GameDefinition.audio_default_hotspot_exit_sfx,
		func(v: AudioStream) -> void: ANgin.GameDefinition.audio_default_hotspot_exit_sfx = v
	)
	_add_gd_audio_row(
		rows,
		"SFX - Hotspot Interact",
		func() -> AudioStream: return ANgin.GameDefinition.audio_default_hotspot_interact_sfx,
		func(v: AudioStream) -> void: ANgin.GameDefinition.audio_default_hotspot_interact_sfx = v
	)
	_add_gd_audio_row(
		rows,
		"SFX - No Hotspot click",
		func() -> AudioStream: return ANgin.GameDefinition.audio_empty_click_sfx,
		func(v: AudioStream) -> void: ANgin.GameDefinition.audio_empty_click_sfx = v
	)
	_add_gd_int_row(
		rows,
		"Max. simultaneous SFX",
		func() -> int: return ANgin.GameDefinition.audio_max_concurrent_sfx,
		func(v: int) -> void: ANgin.GameDefinition.audio_max_concurrent_sfx = v,
		1,
		32,
		1
	)
	_add_gd_float_row(
		rows,
		"BGM - Crossfade duration (sec)",
		func() -> float: return ANgin.GameDefinition.audio_bgm_crossfade_duration,
		func(v: float) -> void: ANgin.GameDefinition.audio_bgm_crossfade_duration = v,
		0.0,
		10.0,
		0.05
	)


func _build_hotspot_auto_section() -> void:
	if not ANgin.GameDefinition:
		return
	var rows := _make_section("Automatic Hotspots", true)

	_add_gd_bool_row(
		rows,
		"Active",
		func() -> bool: return ANgin.GameDefinition.hotspot_auto_enabled,
		func(v: bool) -> void: ANgin.GameDefinition.hotspot_auto_enabled = v
	)
	_add_gd_bool_row(
		rows,
		"Create turn hotspots",
		func() -> bool: return ANgin.GameDefinition.hotspot_auto_create_turn_hotspots,
		func(v: bool) -> void: ANgin.GameDefinition.hotspot_auto_create_turn_hotspots = v
	)
	_add_gd_bool_row(
		rows,
		"Create forward/backward hotspots",
		func() -> bool: return ANgin.GameDefinition.hotspot_auto_create_forward_backward_hotspots,
		func(v: bool) -> void:
			ANgin.GameDefinition.hotspot_auto_create_forward_backward_hotspots = v
	)
	_add_gd_bool_row(
		rows,
		"Generate hotspot-polygons",
		func() -> bool: return ANgin.GameDefinition.hotspot_auto_polygon_enabled,
		func(v: bool) -> void: ANgin.GameDefinition.hotspot_auto_polygon_enabled = v
	)
	_add_gd_bool_row(
		rows,
		"Assign transition animations",
		func() -> bool: return ANgin.GameDefinition.hotspot_auto_assign_transition_animations,
		func(v: bool) -> void: ANgin.GameDefinition.hotspot_auto_assign_transition_animations = v
	)
	_add_gd_float_row(
		rows,
		"Turn Hotspot width (ratio)",
		func() -> float: return ANgin.GameDefinition.hotspot_auto_side_width_ratio,
		func(v: float) -> void: ANgin.GameDefinition.hotspot_auto_side_width_ratio = v,
		0.05,
		0.45,
		0.01
	)
	_add_gd_float_row(
		rows,
		"Forward Hotspot width (ratio)",
		func() -> float: return ANgin.GameDefinition.hotspot_auto_forward_width_ratio,
		func(v: float) -> void: ANgin.GameDefinition.hotspot_auto_forward_width_ratio = v,
		0.05,
		0.95,
		0.01
	)
	_add_gd_float_row(
		rows,
		"Forward/Backward Hotspot height (ratio)",
		func() -> float: return ANgin.GameDefinition.hotspot_auto_forward_height_ratio,
		func(v: float) -> void: ANgin.GameDefinition.hotspot_auto_forward_height_ratio = v,
		0.05,
		0.95,
		0.01
	)


func _build_stage_section() -> void:
	if not ANgin.GameDefinition:
		return
	var rows := _make_section("Stage", true)

	_add_gd_string_row(
		rows,
		"Current BG Node",
		func() -> StringName: return ANgin.GameDefinition.stage_background_current_name,
		func(v: StringName) -> void: ANgin.GameDefinition.stage_background_current_name = v
	)
	_add_gd_string_row(
		rows,
		"Previous BG Node",
		func() -> StringName: return ANgin.GameDefinition.stage_background_previous_name,
		func(v: StringName) -> void: ANgin.GameDefinition.stage_background_previous_name = v
	)

	var selector: ANginAnimationSelector = ANginUtilities.scene(ANginAnimationSelector)
	selector.label.text = "Default Transition:"
	var action_def := ANginActionDefinition.new()
	action_def.library_name = ANgin.GameDefinition.stage_default_transition_library
	action_def.animation_name = ANgin.GameDefinition.stage_default_transition_animation
	selector.action_definition = action_def
	rows.add_child(selector)
	selector.load()
	selector.action_changed.connect(
		func():
			var def: ANginActionDefinition = selector.action_definition
			if def:
				ANgin.GameDefinition.stage_default_transition_library = def.library_name
				ANgin.GameDefinition.stage_default_transition_animation = def.animation_name
			else:
				ANgin.GameDefinition.stage_default_transition_library = &""
				ANgin.GameDefinition.stage_default_transition_animation = &""
	)


func _build_credits_section() -> void:
	var rows: VBoxContainer = _make_section("Credits", false)
	var credits: RichTextLabel = RichTextLabel.new()
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits.fit_content = true
	credits.bbcode_enabled = true
	credits.text = (
		"[b][url=https://github.com/cashew-olddew/Universal-Transition-Shader]Universal Transition Shader[/url][/b] by Cashew OldDew (CC0)\n\n"
		+ "[b][url=https://fonts.google.com/specimen/Germania+One]Germania One[/url][/b] by Robert Leuschke / TypeSETit (SIL OFL 1.1)\n\n"
		+ "[b][url=https://github.com/vhoyer]Export Rules[/url][/b] by vhoyer (MIT)\n\n"
		+ "Optional (ANgin ships only a Dialogic integration): [b][url=https://dialogic.pro]Dialogic[/url][/b] by Jowan Spooner, Emi, Cake & Contributors (MIT)"
	)

	credits.meta_clicked.connect(func(meta): OS.shell_open(str(meta)))
	rows.add_child(credits)


# endregion

# region Reusable row/widget builders


func _make_section(title: String, collapsed: bool) -> VBoxContainer:
	var section := ANginFoldableSection.new(title, collapsed)
	content_container.add_child(section)
	return section.inner


func _make_row(parent: Control, label_text: String) -> HBoxContainer:
	var row := ANginPropertyRow.new(label_text, _LABEL_MIN_WIDTH)
	parent.add_child(row)
	return row


func _add_bool_setting_row(parent: Control, label_text: String, setting_path: String) -> void:
	var row := _make_row(parent, label_text)
	var check := CheckBox.new()
	check.button_pressed = ANginProjectSettings.get_setting(setting_path, false)
	check.toggled.connect(func(value: bool): _save_setting(setting_path, value))
	row.add_child(check)


func _add_enum_setting_row(
	parent: Control, label_text: String, setting_path: String, options: Array
) -> void:
	var row := _make_row(parent, label_text)
	var option_btn := OptionButton.new()
	for opt: String in options:
		option_btn.add_item(opt)
	option_btn.selected = ANginProjectSettings.get_setting(setting_path, 0)
	option_btn.item_selected.connect(func(index: int): _save_setting(setting_path, index))
	row.add_child(option_btn)


func _add_int_setting_row(
	parent: Control, label_text: String, setting_path: String, min_val: int, max_val: int, step: int
) -> void:
	var row := _make_row(parent, label_text)
	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step
	spin.value = ANginProjectSettings.get_setting(setting_path, min_val)
	spin.value_changed.connect(func(value: float): _save_setting(setting_path, int(value)))
	row.add_child(spin)


func _add_float_setting_row(
	parent: Control,
	label_text: String,
	setting_path: String,
	min_val: float,
	max_val: float,
	step: float
) -> void:
	var row := _make_row(parent, label_text)
	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step
	spin.value = ANginProjectSettings.get_setting(setting_path, min_val)
	spin.value_changed.connect(func(value: float): _save_setting(setting_path, value))
	row.add_child(spin)


func _add_file_setting_row(
	parent: Control, label_text: String, setting_path: String, filter_hint: String
) -> void:
	var row := _make_row(parent, label_text)

	var line_edit := LineEdit.new()
	line_edit.text = ANginProjectSettings.get_setting(setting_path, "")
	line_edit.editable = false
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit.placeholder_text = "(not set)"
	row.add_child(line_edit)

	var select_btn := Button.new()
	select_btn.text = "Select"
	select_btn.pressed.connect(
		func(): _on_select_file_setting(setting_path, filter_hint, line_edit)
	)
	row.add_child(select_btn)

	var clear_btn := Button.new()
	clear_btn.icon = ANginUtilities.get_editor_icon("Remove")
	clear_btn.flat = true
	clear_btn.pressed.connect(func(): _on_clear_file_setting(setting_path, line_edit))
	row.add_child(clear_btn)


# endregion

# region GameDefinition row helpers


func _add_gd_bool_row(
	parent: Control, label_text: String, getter: Callable, setter: Callable
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)
	var check := CheckBox.new()
	check.button_pressed = getter.call()
	check.toggled.connect(func(value: bool): setter.call(value))
	row.add_child(check)


func _add_gd_int_row(
	parent: Control,
	label_text: String,
	getter: Callable,
	setter: Callable,
	min_val: int,
	max_val: int,
	step: int
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)
	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step
	spin.value = getter.call()
	spin.value_changed.connect(func(value: float): setter.call(int(value)))
	row.add_child(spin)


func _add_gd_float_row(
	parent: Control,
	label_text: String,
	getter: Callable,
	setter: Callable,
	min_val: float,
	max_val: float,
	step: float
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)
	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.step = step
	spin.value = getter.call()
	spin.value_changed.connect(func(value: float): setter.call(value))
	row.add_child(spin)


func _add_gd_string_row(
	parent: Control, label_text: String, getter: Callable, setter: Callable
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)
	var line_edit := LineEdit.new()
	line_edit.text = str(getter.call())
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit.text_submitted.connect(func(value: String): setter.call(StringName(value)))
	line_edit.focus_exited.connect(func(): setter.call(StringName(line_edit.text)))
	row.add_child(line_edit)


func _add_gd_audio_bus_row(
	parent: Control, label_text: String, getter: Callable, setter: Callable
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)
	var option_btn := OptionButton.new()
	var current_bus: String = str(getter.call())
	var selected_idx: int = 0
	for i: int in range(AudioServer.bus_count):
		var bus_name: String = AudioServer.get_bus_name(i)
		option_btn.add_item(bus_name)
		if bus_name == current_bus:
			selected_idx = i
	option_btn.selected = selected_idx
	option_btn.item_selected.connect(
		func(index: int): setter.call(StringName(option_btn.get_item_text(index)))
	)
	row.add_child(option_btn)


func _add_gd_folder_row(
	parent: Control, label_text: String, getter: Callable, setter: Callable
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)

	var line_edit := LineEdit.new()
	line_edit.text = str(getter.call())
	line_edit.editable = false
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit.placeholder_text = "res://"
	row.add_child(line_edit)

	var select_btn := Button.new()
	select_btn.text = "Select"
	select_btn.pressed.connect(func(): _on_select_gd_folder(setter, line_edit))
	row.add_child(select_btn)

	var clear_btn := Button.new()
	clear_btn.icon = ANginUtilities.get_editor_icon("Remove")
	clear_btn.flat = true
	clear_btn.pressed.connect(func(): _on_clear_gd_folder(setter, line_edit))
	row.add_child(clear_btn)


func _add_gd_audio_row(
	parent: Control, label_text: String, getter: Callable, setter: Callable
) -> void:
	if not ANgin.GameDefinition:
		return
	var row := _make_row(parent, label_text)

	var stream: AudioStream = getter.call()
	var line_edit := LineEdit.new()
	line_edit.text = stream.resource_path if stream else ""
	line_edit.editable = false
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit.placeholder_text = "(not set)"
	row.add_child(line_edit)

	var select_btn := Button.new()
	select_btn.text = "Select"
	select_btn.pressed.connect(func(): _on_select_gd_audio(setter, line_edit))
	row.add_child(select_btn)

	var clear_btn := Button.new()
	clear_btn.icon = ANginUtilities.get_editor_icon("Remove")
	clear_btn.flat = true
	clear_btn.pressed.connect(func(): _on_clear_gd_audio(setter, line_edit))
	row.add_child(clear_btn)


# endregion

# region ProjectSettings helpers


func _save_setting(path: String, value: Variant) -> void:
	ANginProjectSettings.set_setting(path, value)
	ANginProjectSettings.save()
	if path == ANginProjectSettings.SETTING_GAME_DEFINITION_PATH:
		ANgin.reload_game_definition()


# endregion

# region File setting callbacks


func _on_select_file_setting(
	setting_path: String, filter_hint: String, line_edit: LineEdit
) -> void:
	var filters: Array[String] = []
	for f: String in filter_hint.split(","):
		var trimmed := f.strip_edges()
		if not trimmed.is_empty():
			filters.append(trimmed)
	ANginUtilities.open_file_dialog(
		"Select file",
		EditorFileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		func(path: String):
			_save_setting(setting_path, path)
			line_edit.text = path,
		filters
	)


func _on_clear_file_setting(setting_path: String, line_edit: LineEdit) -> void:
	_save_setting(setting_path, "")
	line_edit.text = ""


# endregion

# region Cursor section (GameDefinition-level, not ProjectSettings)


func _add_named_cursor_row(
	parent: Control, label_text: String, preview_key: StringName, getter: Callable, setter: Callable
) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(90, 0)
	row.add_child(label)

	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(24, 24)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture = getter.call()
	_cursor_previews[preview_key] = preview
	row.add_child(preview)

	var select_btn := Button.new()
	select_btn.text = "Select"
	select_btn.pressed.connect(func(): _on_select_named_cursor(preview_key, setter))
	row.add_child(select_btn)

	var clear_btn := Button.new()
	clear_btn.icon = ANginUtilities.get_editor_icon("Remove")
	clear_btn.flat = true
	clear_btn.pressed.connect(func(): _on_clear_named_cursor(preview_key, setter))
	row.add_child(clear_btn)


func _add_additional_cursor_rows(parent: Control) -> void:
	var header_row := HBoxContainer.new()
	parent.add_child(header_row)

	var header_label := Label.new()
	header_label.text = "Additional"
	header_label.custom_minimum_size = Vector2(90, 0)
	header_row.add_child(header_label)

	var add_btn := Button.new()
	add_btn.icon = ANginUtilities.get_editor_icon("Add")
	add_btn.flat = true
	add_btn.pressed.connect(_on_add_additional_cursor)
	header_row.add_child(add_btn)

	for cursor: Texture in ANgin.GameDefinition.cursor_additional:
		if not cursor:
			continue
		_add_additional_cursor_row(parent, cursor)


func _add_additional_cursor_row(parent: Control, cursor: Texture) -> void:
	var row := HBoxContainer.new()
	row.name = "AdditionalRow_%s" % cursor.resource_name
	parent.add_child(row)

	var label := Label.new()
	label.text = cursor.resource_name if not cursor.resource_name.is_empty() else "(no name)"
	label.custom_minimum_size = Vector2(90, 0)
	row.add_child(label)

	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(24, 24)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture = cursor
	row.add_child(preview)

	var remove_btn := Button.new()
	remove_btn.icon = ANginUtilities.get_editor_icon("Remove")
	remove_btn.flat = true
	remove_btn.pressed.connect(func(): _on_remove_additional_cursor(cursor))
	row.add_child(remove_btn)


# endregion

# region Cursor callbacks


func _on_select_named_cursor(preview_key: StringName, setter: Callable) -> void:
	ANginUtilities.open_file_dialog(
		"Select cursor",
		EditorFileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		func(path: String): _on_named_cursor_file_selected(preview_key, setter, path),
		["*.png"]
	)


func _on_named_cursor_file_selected(
	preview_key: StringName, setter: Callable, path: String
) -> void:
	var texture: Resource = load(path)
	if not texture is Texture:
		return
	texture.resource_name = ANginUtilities.get_file_name(path)
	setter.call(texture)
	if _cursor_previews.has(preview_key):
		_cursor_previews[preview_key].texture = texture


func _on_clear_named_cursor(preview_key: StringName, setter: Callable) -> void:
	setter.call(null)
	if _cursor_previews.has(preview_key):
		_cursor_previews[preview_key].texture = null


func _on_add_additional_cursor() -> void:
	ANginUtilities.open_file_dialog(
		"Add additional cursor",
		EditorFileDialog.FILE_MODE_OPEN_FILES,
		"files_selected",
		_on_additional_cursor_files_selected,
		["*.png"]
	)


func _on_additional_cursor_files_selected(paths: PackedStringArray) -> void:
	for path: String in paths:
		var texture: Resource = load(path)
		if not texture is Texture:
			continue
		ANgin.GameDefinition.add_additional_cursor(texture, ANginUtilities.get_file_name(path))
	_rebuild()


func _on_remove_additional_cursor(cursor: Texture) -> void:
	ANgin.GameDefinition.remove_additional_cursor(cursor)
	_rebuild()


# endregion

# region GameDefinition audio callbacks


func _on_select_gd_audio(setter: Callable, line_edit: LineEdit) -> void:
	ANginUtilities.open_file_dialog(
		"Select audio",
		EditorFileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		func(path: String): _on_gd_audio_file_selected(setter, path, line_edit),
		ANginAudio.FILE_FILTERS
	)


func _on_gd_audio_file_selected(setter: Callable, path: String, line_edit: LineEdit) -> void:
	var resource := load(path)
	if not resource is AudioStream:
		return
	setter.call(resource)
	line_edit.text = path


func _on_clear_gd_audio(setter: Callable, line_edit: LineEdit) -> void:
	setter.call(null)
	line_edit.text = ""


func _on_select_gd_folder(setter: Callable, line_edit: LineEdit) -> void:
	ANginUtilities.open_file_dialog(
		"Root-Ordner auswählen",
		FileDialog.FILE_MODE_OPEN_DIR,
		"dir_selected",
		func(path: String):
			setter.call(path)
			line_edit.text = path,
		[],
		"res://"
	)


func _on_clear_gd_folder(setter: Callable, line_edit: LineEdit) -> void:
	setter.call("")
	line_edit.text = ""


func _on_game_definition_changed() -> void:
	if visible:
		_rebuild()
