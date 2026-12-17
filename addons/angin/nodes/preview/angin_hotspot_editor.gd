@tool
class_name ANginHotspotEditor
extends RefCounted
## ANgin Hotspot Editor
##
## Handles drawing of polygons that will be used as hotspot

const POINT_SELECT_RADIUS: float = 12.0
const POINT_DRAW_SIZE: Vector2 = Vector2(8, 8)

enum Mode {
	NONE,
	CREATE,
	EDIT,
	ERASE,
}

signal redraw

# UI
var create: Button
var edit: Button
var erase: Button
var clear: Button
var location_container: Control

# Definitions
var location_definition: ANginLocationDefinition
var hotspot_definition: ANginHotspotDefinition

# State
var current_mode: Mode = Mode.NONE
var _buttons: Array[Button] = []
var _dragged_point_index: int = -1

# Configuration
var point_color: Color = ANginTheme.COLOR_ERROR
var line_color: Color = ANginTheme.COLOR_ERROR
var polygon_fill_color: Color = Color.from_hsv(0.0, 1.0, 0.6, 0.4)


func _init(
	p_create: Button = null,
	p_edit: Button = null,
	p_erase: Button = null,
	p_clear: Button = null,
	p_location_container: Control = null,
	p_location_definition: ANginLocationDefinition = null,
	p_hotspot_definition: ANginHotspotDefinition = null
) -> void:
	self.create = p_create
	self.edit = p_edit
	self.erase = p_erase
	self.clear = p_clear
	self.location_container = p_location_container
	self.location_definition = p_location_definition
	self.hotspot_definition = p_hotspot_definition

	if create:
		_buttons.append(create)
	if edit:
		_buttons.append(edit)
	if erase:
		_buttons.append(erase)

	ANginTheme.disable_multiple(_buttons)

	var has_definitions: bool = self.location_definition and self.hotspot_definition
	_set_buttons_disabled(not has_definitions)

	_connect_signals()


func _connect_signals() -> void:
	if create:
		create.pressed.connect(_set_mode.bind(Mode.CREATE, create))
	if edit:
		edit.pressed.connect(_set_mode.bind(Mode.EDIT, edit))
	if erase:
		erase.pressed.connect(_set_mode.bind(Mode.ERASE, erase))
	if clear:
		clear.pressed.connect(_on_clear)

	if location_container:
		location_container.draw.connect(_on_draw)
		location_container.gui_input.connect(_on_gui_input)

	ANgin.InputManager.gui_interact.connect(_on_interact)
	ANgin.InputManager.gui_drag.connect(_on_drag)


## Disconnects all signal connections made during _connect_signals.
## Must be called before replacing this editor instance to prevent signal accumulation
## on the long-lived ANgin.InputManager singleton, which would cause stale editors
## to keep firing _on_interact and corrupting the polygon.
func cleanup() -> void:
	_disconnect_button_signals()
	_disconnect_canvas_signals()
	if ANgin.InputManager.gui_interact.is_connected(_on_interact):
		ANgin.InputManager.gui_interact.disconnect(_on_interact)
	if ANgin.InputManager.gui_drag.is_connected(_on_drag):
		ANgin.InputManager.gui_drag.disconnect(_on_drag)


func _disconnect_button_signals() -> void:
	if create and create.pressed.is_connected(_set_mode.bind(Mode.CREATE, create)):
		create.pressed.disconnect(_set_mode.bind(Mode.CREATE, create))
	if edit and edit.pressed.is_connected(_set_mode.bind(Mode.EDIT, edit)):
		edit.pressed.disconnect(_set_mode.bind(Mode.EDIT, edit))
	if erase and erase.pressed.is_connected(_set_mode.bind(Mode.ERASE, erase)):
		erase.pressed.disconnect(_set_mode.bind(Mode.ERASE, erase))
	if clear and clear.pressed.is_connected(_on_clear):
		clear.pressed.disconnect(_on_clear)


func _disconnect_canvas_signals() -> void:
	if not location_container:
		return
	if location_container.draw.is_connected(_on_draw):
		location_container.draw.disconnect(_on_draw)
	if location_container.gui_input.is_connected(_on_gui_input):
		location_container.gui_input.disconnect(_on_gui_input)


func _set_buttons_disabled(disabled: bool) -> void:
	for btn in _buttons:
		btn.disabled = disabled
	if clear:
		clear.disabled = disabled


func _set_mode(mode: Mode, active_button: Button) -> void:
	current_mode = mode
	ANgin.ThemeLib.disable_multiple(_buttons)
	ANgin.ThemeLib.enable(active_button)
	redraw.emit()


func _on_clear() -> void:
	if hotspot_definition and hotspot_definition.polygon:
		_mark_polygon_as_manual()
		hotspot_definition.polygon.clear()
		ANginUtilities.save(hotspot_definition)
		redraw.emit()


func _on_gui_input(event: InputEvent) -> void:
	ANgin.InputManager.gui_input(location_container, event)

	if (
		event is InputEventMouseButton
		and not event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		if _dragged_point_index != -1:
			# Persist drag result once the user releases the mouse, not on every motion event.
			ANginUtilities.save(hotspot_definition)
		_dragged_point_index = -1


func _on_interact() -> void:
	if not hotspot_definition:
		return

	var mouse_pos: Vector2 = _get_local_mouse_pos()

	match current_mode:
		Mode.CREATE:
			_mark_polygon_as_manual()
			hotspot_definition.polygon.append(mouse_pos)
			ANginUtilities.save(hotspot_definition)
		Mode.ERASE:
			var idx: int = _get_point_index(mouse_pos)
			if idx != -1:
				_mark_polygon_as_manual()
				hotspot_definition.polygon.remove_at(idx)
				ANginUtilities.save(hotspot_definition)
		Mode.EDIT:
			_dragged_point_index = _get_point_index(mouse_pos)
		_:
			pass

	redraw.emit()


func _on_drag() -> void:
	if current_mode != Mode.EDIT or not hotspot_definition:
		return

	var mouse_pos: Vector2 = _get_local_mouse_pos()

	# 1. Start of drag -> look for point
	if _dragged_point_index == -1:
		_dragged_point_index = _get_point_index(mouse_pos)

	# 2. If index -> save it
	if _dragged_point_index != -1 and _dragged_point_index < hotspot_definition.polygon.size():
		_mark_polygon_as_manual()
		hotspot_definition.polygon[_dragged_point_index] = mouse_pos
		redraw.emit()


func _on_draw() -> void:
	if hotspot_definition:
		_draw_single_hotspot(hotspot_definition)
	elif location_definition:
		for hotspot in location_definition.hotspot_definitions:
			_draw_single_hotspot(hotspot)


func _draw_single_hotspot(hotspot: ANginHotspotDefinition) -> void:
	if hotspot.polygon.is_empty():
		return

	var scale: Vector2 = _get_scale()
	var scaled_polygon: PackedVector2Array = ANginPolygonUtilities.scale(hotspot.polygon, scale)
	var size: int = scaled_polygon.size()

	for i in size:
		var p_curr: Vector2 = scaled_polygon[i]
		var p_prev: Vector2 = scaled_polygon[i - 1]  # At i=0, Godot wraps to the last element (-1), which conveniently closes the polygon.

		location_container.draw_line(p_prev, p_curr, line_color)

		var rect: Rect2 = Rect2(p_curr - POINT_DRAW_SIZE / 2, POINT_DRAW_SIZE)
		location_container.draw_rect(rect, point_color)

	if size >= 3:
		if not Geometry2D.triangulate_polygon(scaled_polygon).is_empty():
			location_container.draw_colored_polygon(scaled_polygon, polygon_fill_color)
			if hotspot.cursor:
				location_container.draw_texture(hotspot.cursor, _get_polygon_center(scaled_polygon))


# Helpers
func _get_local_mouse_pos() -> Vector2:
	var mouse_pos: Vector2 = ANgin.InputManager.get_mouse_position(location_container)
	return mouse_pos / _get_scale()


func _get_scale() -> Vector2:
	if not location_definition or not location_definition.image:
		return Vector2.ONE
	var texture_size: Vector2 = location_definition.image.get_size()
	var draw_size: Vector2 = ANginPolygonUtilities.get_draw_size(location_container.size, texture_size)
	return ANginPolygonUtilities.get_scale(draw_size, texture_size)


func _get_polygon_center(polygon: PackedVector2Array) -> Vector2:
	var center: Vector2 = Vector2.ZERO
	for p: Vector2 in polygon:
		center += p
	return center / polygon.size()


func _get_point_index(mouse_position: Vector2) -> int:
	if not hotspot_definition.polygon:
		return -1

	for i in range(hotspot_definition.polygon.size()):
		if mouse_position.distance_to(hotspot_definition.polygon[i]) < POINT_SELECT_RADIUS:
			return i
	return -1


func _mark_polygon_as_manual() -> void:
	if not hotspot_definition or not ANgin.HotspotAutomation:
		return
	ANgin.HotspotAutomation.mark_polygon_as_manual(hotspot_definition)
