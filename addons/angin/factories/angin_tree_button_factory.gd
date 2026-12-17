@tool
class_name ANginTreeButtonFactory
extends RefCounted
## ANgin Tree Button Factory
##
## Creates buttons for certain TreeItems, whereas Callables can be passed as parameters
## Callables get mapped by index (not really clean)


static func root_buttons(tree_item: TreeItem, callables: Array) -> void:
	var buttons: Dictionary = {}
	_add_button(tree_item, "Rebuild Tree", _get_callable(callables, 0), "Reload", 0, 0, buttons)
	_apply_buttons_meta(tree_item, buttons)


static func hotspots_buttons(tree_item: TreeItem, callables: Array) -> void:
	_add_buttons(tree_item, callables)


static func hotspot_buttons(tree_item: TreeItem, callables: Array) -> void:
	var buttons: Dictionary = {}
	_add_button(tree_item, "Remove", _get_callable(callables, 0), "Remove", 0, 0, buttons)
	_apply_buttons_meta(tree_item, buttons)


static func overlays_buttons(tree_item: TreeItem, callables: Array) -> void:
	_add_buttons(tree_item, callables)


static func overlay_buttons(tree_item: TreeItem, callables: Array) -> void:
	var buttons: Dictionary = {}
	_add_button(tree_item, "Move Up", _get_callable(callables, 1), "MoveUp", 0, 1, buttons)
	_add_button(tree_item, "Move Down", _get_callable(callables, 2), "MoveDown", 0, 2, buttons)
	_add_button(tree_item, "Remove", _get_callable(callables, 0), "Remove", 0, 0, buttons)
	_apply_buttons_meta(tree_item, buttons)


# Private


static func _add_buttons(tree_item: TreeItem, callables: Array) -> void:
	var buttons: Dictionary = {}
	for i: int in range(callables.size()):
		_add_button(tree_item, "Add", _get_callable(callables, i), "Add", i, i, buttons)
	_apply_buttons_meta(tree_item, buttons)


static func _add_button(
	tree_item: TreeItem,
	title: String,
	callable_pressed: Callable,
	icon_name: String,
	column: int,
	id: int,
	buttons: Dictionary
) -> void:
	if not tree_item or not callable_pressed.is_valid():
		return
	var icon: Texture2D = ANginUtilities.get_editor_icon(icon_name)
	if not icon:
		return
	var button: ANginTreeButton = ANginTreeButton.new(title, callable_pressed, icon, column, id)
	tree_item.add_button(button.column, button.icon, button.id, false, button.title)
	buttons[button.id] = button.callable_pressed


static func _apply_buttons_meta(tree_item: TreeItem, buttons: Dictionary) -> void:
	if not tree_item or buttons.is_empty():
		return
	tree_item.set_meta(ANginMeta.BUTTONS, buttons)


static func _get_callable(callables: Array, index: int) -> Callable:
	if index < 0 or index >= callables.size():
		return Callable()
	var value: Variant = callables[index]
	return value if value is Callable else Callable()
