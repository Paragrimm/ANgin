@tool
class_name ANginGameTypeDefinition
extends ANginDefinition
## ANgin Game Type Definition
##
## Base class for specific game type definitions

const CATEGORY_HOTSPOTS: String = "Hotspots"
const CATEGORY_OVERLAYS: String = "Overlays"
const TREE_ITEM_DEFAULT_TEXT: String = "<SET NAME>"
const PREVIEW_IDENTIFIER: String = "ANginPreview"
const PREVIEW_SCRIPT_PATH: String = "res://addons/angin/nodes/preview/angin_preview.gd"
const TREE_SCRIPT_PATH: String = "res://addons/angin/nodes/tree/angin_tree.gd"
const TREE_BUTTON_FACTORY_PATH: String = "res://addons/angin/factories/angin_tree_button_factory.gd"


func get_rows(graph_node_definition: ANginGraphNodeDefinition) -> Array:
	return []


func get_hotspot_transition_target(
	connection_adapter: ANginConnectionStringAdapter,
	separator: String = "",
	graph_definition: ANginGraphDefinition = null
) -> String:
	return ""


func get_slot_label(slot_index: int) -> String:
	return ""


func init_tree_branch(graph_node_definition: ANginGraphNodeDefinition, tree_item: TreeItem) -> void:
	pass


func _get_location_definition(
	graph_node_definition: ANginGraphNodeDefinition, look_for: String
) -> ANginLocationDefinition:
	var location_definition: ANginLocationDefinition
	var found_definition_index: int = graph_node_definition.sub_definitions.find_custom(
		func(sub_definition: ANginDefinition): return sub_definition.resource_name == look_for
	)
	if found_definition_index > -1:
		location_definition = graph_node_definition.sub_definitions[found_definition_index]
	else:
		location_definition = ANginLocationDefinition.new()
		graph_node_definition.sub_definitions.append(location_definition)
	location_definition.resource_name = look_for
	return location_definition


func _to_preview_with_location(location_definition: ANginLocationDefinition) -> void:
	ANginLog.info(["_to_preview_with_location"])
	if not Engine.is_editor_hint():
		return
	_load_editor_script(PREVIEW_SCRIPT_PATH).navigate_to(location_definition)
	if ANgin.main_screen and ANgin.main_screen.container:
		ANgin.main_screen.container.transition_to(PREVIEW_IDENTIFIER)


# Hotspots


func _on_hotspot_add(tree_item: TreeItem) -> void:
	var tree = _get_editor_tree()
	if not tree:
		return
	var tree_item_hotspot: TreeItem = tree.create_item(tree_item)
	tree_item_hotspot.set_text(0, TREE_ITEM_DEFAULT_TEXT)
	tree_item_hotspot.set_editable(0, true)
	tree_item_hotspot.select(0)
	tree_item_hotspot.set_meta(ANginMeta.EDITED, _on_hotspot_added)


func _on_hotspot_added() -> void:
	var tree = _get_editor_tree()
	if not tree:
		return
	var selected_tree_item: TreeItem = tree.get_selected()
	if not _validate_tree_item_text(selected_tree_item):
		return
	selected_tree_item.set_editable(0, false)
	var tree_item_location: TreeItem = ANginTreeUtilities.find_parent_meta(
		selected_tree_item, ANginMeta.LOCATION_DEFINITION
	)
	if not tree_item_location:
		return
	var location_definition: ANginLocationDefinition = tree_item_location.get_meta(
		ANginMeta.LOCATION_DEFINITION
	)
	var hotspot_definition = location_definition.add_hotspot(selected_tree_item.get_text(0))
	selected_tree_item.set_meta(ANginMeta.HOTSPOT_DEFINITION, hotspot_definition)
	var tree_button_factory = _get_tree_button_factory()
	if tree_button_factory:
		tree_button_factory.hotspot_buttons(
			selected_tree_item,
			[func(): _on_hotspot_remove(selected_tree_item, location_definition)]
		)
	_refresh_preview()


func _on_hotspot_remove(tree_item: TreeItem, location_definition: ANginLocationDefinition) -> void:
	location_definition.remove_hotspot(tree_item.get_index())
	tree_item.free()
	_refresh_preview()
	ANgin.SignalBus.editor_tree_item_removed.emit()


# Overlays


func _on_overlay_add(tree_item: TreeItem) -> void:
	ANginUtilities.open_file_dialog(
		"Select Overlays",
		FileDialog.FILE_MODE_OPEN_FILES,
		"files_selected",
		func(paths: PackedStringArray): _on_overlays_selected(tree_item, paths),
		["*.png", "*.tres", "*.res"]
	)


func _on_overlays_selected(tree_item: TreeItem, paths: PackedStringArray) -> void:
	var tree_item_location: TreeItem = ANginTreeUtilities.find_parent_meta(
		tree_item, ANginMeta.LOCATION_DEFINITION
	)
	if not tree_item_location:
		return
	var location_definition: ANginLocationDefinition = tree_item_location.get_meta(
		ANginMeta.LOCATION_DEFINITION
	)
	for path: String in paths:
		var resource: Resource = load(path)
		if not resource is Texture:
			continue
		var texture: Texture = resource
		var file_name: String = ANginUtilities.get_file_name(path)
		var tree = _get_editor_tree()
		if not tree:
			return
		var tree_item_overlay: TreeItem = tree.create_item(tree_item)
		tree_item_overlay.set_text(0, file_name)
		var overlay_definition = location_definition.add_overlay(file_name, texture)
		tree_item_overlay.set_meta(ANginMeta.OVERLAY_DEFINITION, overlay_definition)
		var tree_button_factory = _get_tree_button_factory()
		if tree_button_factory:
			tree_button_factory.overlay_buttons(
				tree_item_overlay,
				_get_overlay_buttons_callables(tree_item_overlay, location_definition)
			)
	_refresh_preview()
	ANgin.SignalBus.editor_overlay_added.emit()


func _get_overlay_buttons_callables(tree_item, location_definition) -> Array[Callable]:
	return [
		func(): _on_overlay_remove(tree_item, location_definition),
		func(): _on_overlay_move_up(tree_item, location_definition),
		func(): _on_overlay_move_down(tree_item, location_definition),
	]


func _on_overlay_remove(tree_item: TreeItem, location_definition: ANginLocationDefinition) -> void:
	location_definition.remove_overlay(tree_item.get_index())
	tree_item.free()
	_refresh_preview()
	ANgin.SignalBus.editor_tree_item_removed.emit()
	ANgin.SignalBus.editor_overlay_removed.emit()


func _on_overlay_move_up(tree_item: TreeItem, location_definition: ANginLocationDefinition) -> void:
	var tree_item_previous: TreeItem = tree_item.get_prev()
	if not tree_item_previous:
		return
	tree_item.move_before(tree_item_previous)
	ANginUtilities.move_array_item(location_definition.overlay_definitions, -1)
	ANgin.SignalBus.editor_overlay_order_changed.emit()


func _on_overlay_move_down(
	tree_item: TreeItem, location_definition: ANginLocationDefinition
) -> void:
	var tree_item_next: TreeItem = tree_item.get_next()
	tree_item.move_after(tree_item_next)
	ANginUtilities.move_array_item(location_definition.overlay_definitions, 1)
	ANgin.SignalBus.editor_overlay_order_changed.emit()


# Private


func _validate_tree_item_text(selected_tree_item: TreeItem) -> bool:
	var text: String = selected_tree_item.get_text(0)
	if text == TREE_ITEM_DEFAULT_TEXT or text.is_empty():
		selected_tree_item.set_text(0, TREE_ITEM_DEFAULT_TEXT)
		return false
	return true


func _get_editor_tree():
	var tree_script = _load_editor_script(TREE_SCRIPT_PATH)
	if not tree_script:
		return null
	return tree_script.get("instance")


func _get_preview_instance():
	var preview_script = _load_editor_script(PREVIEW_SCRIPT_PATH)
	if not preview_script:
		return null
	return preview_script.get("instance")


func _get_tree_button_factory():
	return _load_editor_script(TREE_BUTTON_FACTORY_PATH)


func _refresh_preview() -> void:
	var preview = _get_preview_instance()
	if preview:
		preview.init()


func _load_editor_script(path: String):
	if not Engine.is_editor_hint():
		return null
	if not ResourceLoader.exists(path):
		return null
	var script := load(path)
	return script if script is GDScript else null
