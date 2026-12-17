@tool
class_name ANginCursorEditor
extends RefCounted
## ANgin Cursor Editor
##
## Renders available cursors from the GameDefinition as selectable buttons
## and assigns the selected cursor to a hotspot.

signal selected(cursor: Texture)
signal redraw

var container: Control
var location_definition: ANginLocationDefinition
var selected_index: int


func _init(
	container: Control = null,
	location_definition: ANginLocationDefinition = null,
	selected_index: int = -1
) -> void:
	self.container = container
	self.location_definition = location_definition
	self.selected_index = selected_index

	_init_buttons()


func _on_cursor_button_pressed(selected_button: Button) -> void:
	ANginTheme.disable_multiple(container.get_children())
	ANginTheme.enable(selected_button as Button)
	if location_definition:
		var hotspot_definition: ANginHotspotDefinition = location_definition.get_hotspot(
			selected_index
		)
		location_definition.set_cursor(selected_index, selected_button.icon)
		ANgin.HotspotAutomation.mark_cursor_as_manual(hotspot_definition)
	selected.emit(selected_button.icon)
	redraw.emit()


func _init_buttons() -> void:
	if not ANgin.GameDefinition:
		return
	ANginUtilities.free_children_of(container)
	var hotspot_definition: ANginHotspotDefinition = null
	if location_definition:
		hotspot_definition = location_definition.get_hotspot(selected_index)
	for cursor: Texture in ANgin.GameDefinition.get_all_cursors():
		if not cursor:
			continue
		var button: Button = Button.new()
		button.icon = cursor
		button.flat = true
		button.add_theme_constant_override("icon_max_width", 16)
		button.add_theme_constant_override("h_separation", 0)
		if not cursor.resource_name.is_empty():
			button.name = cursor.resource_name
		var is_selected: bool = (
			hotspot_definition != null
			and hotspot_definition.cursor != null
			and (
				cursor == hotspot_definition.cursor
				or (
					not cursor.resource_name.is_empty()
					and cursor.resource_name == hotspot_definition.cursor.resource_name
				)
			)
		)
		if is_selected:
			ANgin.ThemeLib.enable(button)
		else:
			ANgin.ThemeLib.disable(button)
		button.pressed.connect(func(): _on_cursor_button_pressed(button))
		container.add_child(button)
	if not hotspot_definition:
		_disable_buttons()


func _disable_buttons(disabled: bool = true) -> void:
	for node: Node in container.get_children():
		if not node is Button:
			continue
		var button: Button = node
		button.disabled = disabled
