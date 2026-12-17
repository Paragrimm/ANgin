@tool
@abstract class_name ANginGraphNode
extends GraphNode
## ANgin Graph Node
##
## Base class for all ANgin Graph Nodes

var definition: ANginGraphNodeDefinition = ANginGraphNodeDefinition.new()
var graph_definition: ANginGraphDefinition:
	get():
		return (
			ANginUtilities.definition_get_or_create(
				ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition
			)
			as ANginGraphDefinition
		)
	set(value):
		ANginUtilities.definition_update(ANginGraphDefinition.IDENTIFIER, value)

var node_type_definition: ANginGraphNodeTypeDefinition
var tree_item: TreeItem

var titlebar: HBoxContainer
var title_label: Label
var title_input: LineEdit
var rename_button: Button

## The shared footer bar appended after all content rows.
## Call add_footer_badge() to add icon badges to it.
var _footer: HBoxContainer = null

var _is_renaming: bool = false
var _rename_original_name: String = ""

var _parent: Node


## Called before adding the node to the scene tree to prepare slots.
## Override this in subclasses to initialize children and slots early.
func prepare() -> void:
	pass


func _ready() -> void:
	# Init
	init_label()
	if definition and definition.resource_name:
		# Load existing
		title_label.text = definition.resource_name
		title_label.visible = true
		_add_rename_button()
		ANgin.SignalBus.editor_graph_node_added.emit(self)
	else:
		# New node
		init_name()
		definition.offset = position_offset
	definition.resource_name = name

	_init_style()

	_parent = get_parent()
	# Signals
	self.position_offset_changed.connect(_on_position_offset_changed)


func init_label() -> void:
	titlebar = get_titlebar_hbox()
	for child: Node in titlebar.get_children():
		if not child is Control:
			continue
		var control: Control = child as Control
		control.visible = false
		if control is Label:
			title_label = control
	if title_label:
		var font: Font = load(ANginTheme.FONT_HEADING)
		title_label.add_theme_font_override("font", font)
		title_label.add_theme_font_size_override("font_size", ANginTheme.FONT_SIZE_H1)
		title_label.call_deferred("add_theme_font_override", "font", font)
		title_label.call_deferred(
			"add_theme_font_size_override", "font_size", ANginTheme.FONT_SIZE_H1
		)
	if titlebar:
		titlebar.custom_minimum_size.y = 36


func init_name() -> void:
	title_input = ANginControlFactory.GraphNodeLineEdit(get_default_title())
	title_input.text_submitted.connect(_on_text_submitted)
	title_input.text_changed.connect(_on_text_changed)
	title_input.editing_toggled.connect(_on_editing_toggled)
	titlebar.add_child(title_input)
	title_input.grab_focus()


func _add_rename_button() -> void:
	rename_button = Button.new()
	rename_button.icon = ANginUtilities.get_editor_icon("Edit")
	rename_button.flat = true
	rename_button.focus_mode = Control.FOCUS_NONE
	rename_button.tooltip_text = "Rename"
	titlebar.add_child(rename_button)
	rename_button.pressed.connect(_on_rename_button_pressed)


## Appends the shared footer bar to the node.
## Call this at the end of any subclass _rebuild_ui / prepare.
## Subsequent add_footer_badge() calls add icon badges to the right side.
func _build_footer() -> void:
	_footer = HBoxContainer.new()
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style: StyleBoxFlat = StyleBoxFlat.new()
	var base_color: Color = (
		node_type_definition.color
		if node_type_definition and node_type_definition.color
		else Color(0.15, 0.15, 0.15)
	)
	style.bg_color = base_color.darkened(ANginTheme.COLOR_GRAPH_NODE_FOOTER_DARKENED_AMOUNT)
	style.border_color = base_color.darkened(ANginTheme.COLOR_GRAPH_NODE_TITLEBAR_DARKENED_AMOUNT)
	style.border_width_top = ANginTheme.SPACING_025
	style.content_margin_top = ANginTheme.SPACING_05
	style.content_margin_bottom = ANginTheme.SPACING_05
	style.content_margin_left = ANginTheme.SPACING_05
	style.content_margin_right = ANginTheme.SPACING_05

	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(&"panel", style)
	panel.add_child(_footer)
	add_child(panel)


## Adds an icon badge to the right side of the footer.
## [icon_name]: Godot editor icon name (e.g. "LinkButton")
## [color]: modulate color (e.g. ANginTheme.COLOR_SUCCESS or COLOR_ERROR)
## [tooltip]: text shown on hover
func add_footer_badge(icon_name: String, color: Color, tooltip: String) -> void:
	if not _footer:
		_build_footer()
	var icon: TextureRect = TextureRect.new()
	icon.texture = ANginUtilities.get_editor_icon(icon_name)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = ANginTheme.SIZE_ICON
	icon.modulate = color
	icon.tooltip_text = tooltip
	_footer.add_child(icon)


func _on_rename_button_pressed() -> void:
	_is_renaming = true
	_rename_original_name = definition.resource_name
	title_label.visible = false
	rename_button.visible = false
	if title_input == null or not is_instance_valid(title_input):
		title_input = ANginControlFactory.GraphNodeLineEdit(_rename_original_name)
		title_input.text_submitted.connect(_on_text_submitted)
		title_input.text_changed.connect(_on_text_changed)
		title_input.editing_toggled.connect(_on_editing_toggled)
		titlebar.add_child(title_input)
		# Keep settings_button rightmost: move title_input before it
		titlebar.move_child(title_input, titlebar.get_child_count() - 2)
	else:
		title_input.text = _rename_original_name
		title_input.visible = true
	title_input.grab_focus()
	title_input.select_all()


func _cancel_rename() -> void:
	title_input.visible = false
	title_label.visible = true
	rename_button.visible = true
	_is_renaming = false
	_rename_original_name = ""


func free_all() -> void:
	self.name = "FREED"
	if is_instance_valid(tree_item):
		tree_item.free()
	queue_free()


func get_default_title() -> String:
	if (
		graph_definition
		and node_type_definition
		and not node_type_definition.default_title.is_empty()
	):
		if graph_definition.nodes.has(node_type_definition.id):
			return node_type_definition.get_title(
				graph_definition.nodes[node_type_definition.id].size() + 1
			)
		else:
			return node_type_definition.get_title(1)
	return ""


func add_node_to_graph_definition() -> void:
	if graph_definition.nodes.is_read_only():
		ANginLog.error(["Dictionary (ANginGraphDefinition.nodes) is in read-only state!"])
		free_all()
		return
	graph_definition.add_node_type(node_type_definition.id)
	graph_definition.add_node_definition(node_type_definition.id, definition)


func is_valid_title() -> bool:
	if title_input.text.is_empty():
		return false
	if title_input.has_theme_color_override("font_color"):
		return false
	return true


func _init_style() -> void:
	custom_minimum_size.x = ANginTheme.SIZE_GRAPH_NODE_WIDTH
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	var panel_selected: StyleBoxFlat = StyleBoxFlat.new()
	var titlebar_selected: StyleBoxFlat = StyleBoxFlat.new()
	if node_type_definition and node_type_definition.color:
		panel.border_color = node_type_definition.color
		panel.set_border_width_all(ANginTheme.SPACING_025)
		panel.bg_color = ANginTheme.COLOR_GRAPH_NODE_BG
		panel.set_corner_radius_all(0)
		panel.content_margin_top = ANginTheme.SPACING_DEFAULT
		panel.content_margin_bottom = ANginTheme.SPACING_2
		add_theme_stylebox_override(&"panel", panel)

		panel_selected.set_corner_radius_all(0)
		panel_selected.set_border_width_all(ANginTheme.SPACING_025)
		panel_selected.border_color = ANginTheme.COLOR_BORDER_DEFAULT
		panel_selected.bg_color = ANginTheme.COLOR_GRAPH_NODE_BG_SELECTED
		panel_selected.content_margin_top = ANginTheme.SPACING_05
		panel_selected.content_margin_bottom = ANginTheme.SPACING_05
		add_theme_stylebox_override(&"panel_selected", panel_selected)

		titlebar_selected.bg_color = node_type_definition.color.darkened(
			ANginTheme.COLOR_GRAPH_NODE_TITLEBAR_DARKENED_AMOUNT
		)
		titlebar_selected.set_corner_radius_all(0)
		titlebar_selected.border_color = ANginTheme.COLOR_BORDER_DEFAULT
		titlebar_selected.set_border_width_all(ANginTheme.SPACING_025)
		titlebar_selected.border_width_bottom = 0
		add_theme_stylebox_override(&"titlebar_selected", titlebar_selected)


# Listeners


func _on_position_offset_changed() -> void:
	definition.offset = position_offset


func _on_text_submitted(new_text: String) -> void:
	if not is_valid_title():
		return
	title = new_text
	name = new_text
	definition.resource_name = new_text
	title_input.visible = false
	title_label.text = new_text
	title_label.visible = true
	if _is_renaming:
		var old_name: String = _rename_original_name
		_is_renaming = false
		_rename_original_name = ""
		rename_button.visible = true
		if is_instance_valid(tree_item):
			tree_item.set_text(0, new_text)
		graph_definition.rename_node(old_name, new_text)
		ANginUtilities.save(graph_definition)
		if ANginGraphEdit.instance:
			ANginGraphEdit.instance.refresh_connections()
	else:
		add_node_to_graph_definition()
		_add_rename_button()
		ANgin.SignalBus.call_deferred("emit_signal", "editor_graph_node_added", self)
		ANgin.SignalBus.editor_graph_node_added.emit(self)


func _on_text_changed(text: String) -> void:
	if text.is_empty():
		return
	var is_own_name: bool = _is_renaming and text == _rename_original_name
	var child_already_exists: bool = _parent.has_node(text)
	if not is_own_name and child_already_exists:
		title_input.add_theme_color_override("font_color", Color.RED)
	elif title_input.has_theme_color_override("font_color"):
		title_input.remove_theme_color_override("font_color")


func _on_editing_toggled(toggled_on: bool) -> void:
	if toggled_on:
		return
	if not ANgin.InputManager.is_cancel_pressed():
		return
	if _is_renaming:
		_cancel_rename()
	else:
		free_all()
