@tool
class_name ANginPreview
extends ANginMainScreenContent
## ANgin Preview
##
## Main Screen view that is shown if a location or direction has been selected in the tree

const IDENTIFIER: String = "ANginPreview"
static var instance: ANginPreview = null
static var _pending_location_definition: ANginLocationDefinition = null

@export var location_container: Control
@export var overlay_container: Control
@export var canvas: Control
@export var texture_rect: TextureRect

@export_group("Hotspot")
@export var tool_hotspot_create: Button
@export var tool_hotspot_edit: Button
@export var tool_hotspot_erase: Button
@export var tool_hotspot_clear: Button

@export_group("Cursor")
@export var tool_cursor_container: Control

var location_definition: ANginLocationDefinition
var hotspot_editor: ANginHotspotEditor
var cursor_editor: ANginCursorEditor

var _tree_item_hotspots: TreeItem
var _tree_item_overlays: TreeItem
var _selected_index: int

var _panel_container: PanelContainer


static func init_instance() -> void:
	if not instance:
		return
	instance.init()


static func navigate_to(location_def: ANginLocationDefinition) -> void:
	_pending_location_definition = location_def
	if instance:
		instance.init()


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _init() -> void:
	_panel_container = PanelContainer.new()
	add_child(_panel_container)


func _ready() -> void:
	init()

	# Signals
	ANgin.SignalBus.connect_if("editor_tree_item_removed", _on_redraw, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if(
		"editor_overlay_order_changed", _on_overlay_changed, CONNECT_DEFERRED
	)
	ANgin.SignalBus.connect_if("editor_overlay_removed", _on_overlay_changed, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if("editor_overlay_added", _on_overlay_changed, CONNECT_DEFERRED)


func activate() -> void:
	ANgin.DockManager.show_dock(ANgin.DockManager.get_state(ANginTree.IDENTIFIER))
	ANgin.DockManager.show_dock(ANgin.DockManager.get_state(ANginPreviewInspector.IDENTIFIER))


func deactivate() -> void:
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginTree.IDENTIFIER))
	ANgin.DockManager.hide_dock(ANgin.DockManager.get_state(ANginPreviewInspector.IDENTIFIER))


func get_breadcrumb_segments() -> Array[Dictionary]:
	var chapter_name: String = ANgin.ChapterManager.get_chapter_name()
	var location_name: String = (
		location_definition.resource_name if location_definition else "Preview"
	)
	return [
		{"label": "ANgin", "callable": Callable(self, "_to_project_overview")},
		{"label": chapter_name, "callable": Callable(self, "_to_graph")},
		{"label": location_name, "callable": Callable()},
	]


func _to_project_overview() -> void:
	if ANgin.main_screen and ANgin.main_screen.container:
		ANgin.main_screen.container.transition_to(ANginProjectOverview.IDENTIFIER)
	ANgin.ChapterManager.unload()


func _to_graph() -> void:
	if ANgin.main_screen and ANgin.main_screen.container:
		ANgin.main_screen.container.transition_to(ANginGraphEdit.IDENTIFIER)


func init() -> void:
	# Use pending location from navigate_to() if available, else fall back to tree selection
	if ANginPreview._pending_location_definition:
		location_definition = ANginPreview._pending_location_definition
		ANginPreview._pending_location_definition = null
		_selected_index = -1
		_tree_item_hotspots = null
		_tree_item_overlays = null
	else:
		_selected_index = ANginTreeUtilities.get_selected_index()
		_tree_item_hotspots = _get_category(ANginGameTypeDefinition.CATEGORY_HOTSPOTS)
		_tree_item_overlays = _get_category(ANginGameTypeDefinition.CATEGORY_OVERLAYS)
	_init_cursor()
	_init_location()
	_init_overlays()
	if ANginMainScreen.instance:
		ANginMainScreen.instance.update_header_for_screen(IDENTIFIER)


func _init_cursor() -> void:
	if not location_definition:
		return
	if _tree_item_hotspots:
		cursor_editor = ANginCursorEditor.new(
			tool_cursor_container, location_definition, _selected_index
		)
	else:
		cursor_editor = ANginCursorEditor.new(tool_cursor_container, location_definition)
	cursor_editor.redraw.connect(_on_redraw)


func _init_location() -> void:
	if not location_definition:
		return
	if hotspot_editor:
		hotspot_editor.cleanup()
	texture_rect.texture = location_definition.image
	var hotspot_definition: ANginHotspotDefinition = location_definition.get_hotspot(
		_selected_index
	)
	hotspot_editor = ANginHotspotEditor.new(
		tool_hotspot_create,
		tool_hotspot_edit,
		tool_hotspot_erase,
		tool_hotspot_clear,
		canvas,
		location_definition,
		hotspot_definition
	)
	hotspot_editor.redraw.connect(_on_redraw)
	# Refresh the unified preview inspector
	if ANginPreviewInspector.instance:
		ANginPreviewInspector.instance.init()


func _init_overlays() -> void:
	if not location_definition:
		return
	ANginUtilities.free_children_of(overlay_container)
	for overlay_definition: ANginOverlayDefinition2D in location_definition.overlay_definitions:
		overlay_container.add_child(
			ANginControlFactory.PreviewTextureRect(overlay_definition.image)
		)


func _get_category(category_name: String) -> TreeItem:
	if not ANginTree.instance:
		return
	var selected_tree_item: TreeItem = ANginTree.instance.get_selected()
	if not selected_tree_item:
		return
	var tree_item: TreeItem = ANginTreeUtilities.find_parent_meta(
		selected_tree_item, ANginMeta.LOCATION_DEFINITION
	)
	if not tree_item:
		return
	location_definition = tree_item.get_meta(ANginMeta.LOCATION_DEFINITION)
	return ANginTreeUtilities.find_parent(selected_tree_item, category_name)


func _on_redraw() -> void:
	canvas.queue_redraw()


func _on_overlay_changed() -> void:
	_init_overlays()


func select_hotspot_by_index(index: int) -> void:
	_selected_index = index
	if not location_definition:
		return
	var hotspot_def: ANginHotspotDefinition = location_definition.get_hotspot(index)
	if hotspot_editor:
		hotspot_editor.hotspot_definition = hotspot_def
		hotspot_editor._set_buttons_disabled(hotspot_def == null)
	cursor_editor = ANginCursorEditor.new(
		tool_cursor_container, location_definition, _selected_index
	)
	cursor_editor.redraw.connect(_on_redraw)
	if canvas:
		canvas.queue_redraw()
