@tool
class_name ANginTreeUtilities
extends RefCounted
## ANgin Tree Utilities
##
## Static utility functions for the Tree control node

const OPTION_SEPARATOR: String = ","
const OPTION_DEFAULT: String = "No Target"
const TREE_SCRIPT_PATH: String = "res://addons/angin/nodes/tree/angin_tree.gd"


static func has_child(tree_item: TreeItem, title: String) -> bool:
	if not tree_item:
		return false
	if tree_item.get_child_count() <= 0:
		return false
	var child_item: TreeItem = tree_item.get_first_child()
	while child_item:
		if child_item.get_text(0) == title:
			return true
		child_item = child_item.get_next()
	return false


static func find_child(tree_item: TreeItem, title: String) -> TreeItem:
	if tree_item.get_child_count() <= 0:
		return null
	var child_item: TreeItem = tree_item.get_first_child()
	while child_item:
		if child_item.get_text(0) == title:
			return child_item
		child_item = child_item.get_next()
	return null


static func find_parent(tree_item: TreeItem, title: String) -> TreeItem:
	if tree_item.get_text(0) == title:
		return null
	var parent: TreeItem = tree_item.get_parent()
	if not parent:
		return null
	while parent:
		if parent.get_text(0) == title:
			return parent
		parent = parent.get_parent()
	return null


static func find_parent_meta(tree_item: TreeItem, meta: StringName) -> TreeItem:
	if not tree_item:
		return
	if tree_item.has_meta(meta):
		return tree_item
	var parent: TreeItem = tree_item.get_parent()
	if not parent:
		return null
	while parent:
		if parent.has_meta(meta):
			return parent
		parent = parent.get_parent()
	return null


static func get_selected_index() -> int:
	var tree = _get_tree_instance()
	if not tree:
		return -1
	var selected_tree_item: TreeItem = tree.get_selected()
	if not selected_tree_item:
		return -1
	return selected_tree_item.get_index()


static func get_selected_option(
	tree_item: TreeItem, column_selected: int, separator: String = ","
) -> String:
	var text_options: PackedStringArray = tree_item.get_text(column_selected).split(separator)
	var selected_index: int = int(tree_item.get_range(column_selected))
	return text_options[selected_index]


static func _get_tree_instance():
	if not Engine.is_editor_hint():
		return null
	if not ResourceLoader.exists(TREE_SCRIPT_PATH):
		return null
	var tree_script := load(TREE_SCRIPT_PATH)
	if not tree_script:
		return null
	return tree_script.get("instance")
