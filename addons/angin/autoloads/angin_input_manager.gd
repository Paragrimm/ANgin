@tool
class_name ANginInputManager
extends RefCounted
## ANgin Input
##
## Class that serves as Input Controller

signal interact
signal context
signal cancel
signal gui_interact
signal gui_context
signal gui_cancel
signal gui_drag

const CANCEL: String = "ui_cancel"

static var instance: ANginInputManager = self
# Maybe only for runtime...
static var history: Array[ANginInputEventAdapter] = []
static var default_cursor: Texture = _get_default_cursor()
static var cursor: Texture:
	set(value):
		cursor = value
		if cursor:
			Input.set_custom_mouse_cursor(cursor)
		else:
			Input.set_custom_mouse_cursor(default_cursor)

var dragging: bool = false

static func _get_default_cursor() -> Texture:
	var cursor_texture_path: String = ProjectSettings.get_setting("display/mouse_cursor/custom_image")
	if not cursor_texture_path: return null
	var cursor: Resource = load(cursor_texture_path)
	if not cursor is Texture: return null
	return cursor

static func get_mouse_position(control: Control) -> Vector2:
	return control.get_local_mouse_position()

static func get_context_position(control: Control, mouse_position: Vector2 = Vector2.ZERO) -> Vector2i:
	var _mouse_position: Vector2 = mouse_position if mouse_position else get_mouse_position(control)
	var menu_position = control.get_screen_position() + _mouse_position
	menu_position.y += control.position.y
	return Vector2i(int(menu_position.x), int(menu_position.y))

static func is_cancel_pressed() -> bool:
	return Input.is_action_pressed(CANCEL)

# For Mouse input
func unhandled_input(event: InputEvent) -> void:
	_handle_input(event)

# For Keyboard input
func unhandled_key_input(event: InputEvent) -> void:
	_handle_input(event)

# For shortcuts
func shortcut_input(event: InputEvent) -> void:
	_handle_input(event)

func gui_input(control: Control, event: InputEvent) -> void:
	if not control or not control.get_viewport(): return
	_handle_input(event)

func _handle_input(event: InputEvent) -> void:
	# Mouse Events
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	if event is InputEventMouseMotion and dragging:
		_handle_mouse_drag()
	# Key Events
	if event is InputEventKey:
		_handle_key(event as InputEventKey)

func _add_to_history(event: InputEvent) -> void:
	var angin_input_event: ANginInputEventAdapter = ANginInputEventAdapter.new(event, Time.get_ticks_msec())
	ANginLog.info([angin_input_event.event.as_text()])
	history.append(angin_input_event)

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.pressed:
		dragging = true
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				gui_interact.emit()
				_add_to_history(event)
			MOUSE_BUTTON_RIGHT:
				gui_context.emit()
				_add_to_history(event)
	elif dragging:
		dragging = false

func _handle_mouse_drag() -> void:
	gui_drag.emit()

func _handle_key(event: InputEventKey) -> void:
	if event.is_action_pressed(CANCEL):
		gui_cancel.emit(event)
