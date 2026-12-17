@tool
class_name ANginTree
extends Tree
## ANgin Tree
##
## Intended as part of a dock that allows easy navigation

const IDENTIFIER: String = "ANginTree"
const ROOT_NAME: String = "ANgin Projects"
static var instance: ANginTree = null

var tree_item_root: TreeItem
var tree_item_game: TreeItem
var dock: ANginDock
var _syncing_graph_selection: bool = false


func _init() -> void:
	# Always update instance - old one may be freed on plugin reload
	instance = self

	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	dock = ANginDock.new()
	dock.state.name = IDENTIFIER
	dock.set_dock_slot(EditorPlugin.DOCK_SLOT_LEFT_UR)
	dock.add_child(self)


func _enter_tree() -> void:
	instance = self


func _ready() -> void:
	# Init
	_init_tree()

	# Signals
	ANgin.SignalBus.connect_if("editor_chapter_loaded", _on_chapter_loaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _on_chapter_unloaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if(
		"editor_graph_node_selected", _on_graph_node_selected, CONNECT_DEFERRED
	)

	item_selected.connect(_on_item_selected)
	item_edited.connect(_on_item_edited)
	button_clicked.connect(_on_button_clicked)


func _exit_tree() -> void:
	if instance == self:
		instance = null


# Public Functions
func category_create(title: String) -> bool:
	if not tree_item_game:
		_init_tree()
	if ANginTreeUtilities.has_child(tree_item_game, title):
		return false
	var tree_item_category = create_item(tree_item_game)
	tree_item_category.set_text(0, title)
	return true


func category_read(title: String) -> TreeItem:
	return ANginTreeUtilities.find_child(tree_item_game, title)


func category_delete(title: String) -> bool:
	var tree_item: TreeItem = ANginTreeUtilities.find_child(tree_item_game, title)
	if not tree_item:
		return false
	tree_item.free()
	return true


func find_item_by_meta(meta_name: StringName, lookup_value: Variant) -> TreeItem:
	return _find_item_by_meta_recursive(tree_item_root, meta_name, lookup_value)


func select_item(tree_item: TreeItem, column: int = 0, invoke: bool = true) -> void:
	if not tree_item:
		return
	tree_item.select(column)
	if invoke:
		_on_item_selected()


# Private Functions
func _clear() -> void:
	ANginLog.debug(["ANginTree._clear: Starting"])
	clear()
	ANginLog.debug(["ANginTree._clear: Finished"])


func _init_tree() -> void:
	ANginLog.debug(["ANginTree._init_tree: Starting"])
	_clear()
	ANginLog.debug(["ANginTree._init_tree: After _clear"])
	if _init_root():
		_init_game()
	ANginLog.debug(["ANginTree._init_tree: Emitting editor_tree_initialized"])
	ANgin.SignalBus.editor_tree_initialized.emit()
	ANginLog.debug(["ANginTree._init_tree: Finished"])


func _init_root() -> bool:
	if is_instance_valid(tree_item_root):
		return false
	tree_item_root = create_item()
	tree_item_root.set_text(0, ANginTree.ROOT_NAME)
	ANginTreeButtonFactory.root_buttons(tree_item_root, [_init_tree])
	tree_item_root.set_meta(ANginMeta.SELECTED, _to_project_overview)
	return true


func _init_game() -> bool:
	var chapter_name: String = (
		ANgin.ChapterManager.get_chapter_name() if ANgin.ChapterManager else ""
	)
	if chapter_name.is_empty() or ANginTreeUtilities.has_child(tree_item_root, chapter_name):
		return false
	tree_item_game = create_item(tree_item_root)
	tree_item_game.set_text(0, chapter_name)
	tree_item_game.set_meta(ANginMeta.SELECTED, _to_graph_view)
	return true


func _to_project_overview() -> void:
	ANginMainScreen.instance.container.transition_to(ANginProjectOverview.IDENTIFIER)
	ANgin.ChapterManager.unload()


func _to_graph_view() -> void:
	ANginMainScreen.instance.container.transition_to(ANginGraphEdit.IDENTIFIER)


# UI signal handlers
func _on_item_selected() -> void:
	if _syncing_graph_selection:
		return
	var selected_tree_item: TreeItem = get_selected()
	if selected_tree_item and selected_tree_item.has_meta(ANginMeta.GRAPH_NODE_DEFINITION):
		_sync_graph_selection_from_tree(selected_tree_item)
		return
	while selected_tree_item and not selected_tree_item.has_meta(ANginMeta.SELECTED):
		selected_tree_item = selected_tree_item.get_parent()
	if not selected_tree_item:
		return
	var selected_callable: Callable = selected_tree_item.get_meta(ANginMeta.SELECTED) as Callable
	selected_callable.call()


func _on_item_edited() -> void:
	var selected_tree_item: TreeItem = get_selected()
	if not selected_tree_item.has_meta(ANginMeta.EDITED):
		return
	var edited_callable: Callable = selected_tree_item.get_meta(ANginMeta.EDITED) as Callable
	edited_callable.call()


func _on_button_clicked(tree_item: TreeItem, column: int, id: int, mouse_button_index: int) -> void:
	if not tree_item.has_meta(ANginMeta.BUTTONS):
		return
	var button_map: Dictionary = tree_item.get_meta(ANginMeta.BUTTONS) as Dictionary
	button_map[id].call()


func _find_item_by_meta_recursive(
	tree_item: TreeItem, meta_name: StringName, lookup_value: Variant
) -> TreeItem:
	if not tree_item:
		return null
	if tree_item.has_meta(meta_name) and _meta_matches(tree_item.get_meta(meta_name), lookup_value):
		return tree_item
	var child: TreeItem = tree_item.get_first_child()
	while child:
		var result: TreeItem = _find_item_by_meta_recursive(child, meta_name, lookup_value)
		if result:
			return result
		child = child.get_next()
	return null


func _meta_matches(left: Variant, right: Variant) -> bool:
	if left is Object and right is Object:
		return left.get_instance_id() == right.get_instance_id()
	return left == right


func _sync_graph_selection_from_tree(tree_item: TreeItem) -> void:
	if not tree_item or not ANginGraphEdit.instance:
		return
	var graph_node_definition: ANginGraphNodeDefinition = tree_item.get_meta(
		ANginMeta.GRAPH_NODE_DEFINITION
	)
	ANginGraphEdit.instance.select_graph_node_by_definition(graph_node_definition)


func _on_graph_node_selected(graph_node: ANginGraphNode) -> void:
	_syncing_graph_selection = true
	if graph_node and graph_node.definition:
		var tree_item: TreeItem = find_item_by_meta(
			ANginMeta.GRAPH_NODE_DEFINITION, graph_node.definition
		)
		if tree_item:
			select_item(tree_item, 0, false)
			scroll_to_item(tree_item)
	elif get_selected() and get_selected().has_meta(ANginMeta.GRAPH_NODE_DEFINITION):
		deselect_all()
	_syncing_graph_selection = false


# Signal Bus listener
func _on_chapter_loaded() -> void:
	ANginLog.debug(["ANginTree._on_chapter_loaded: Starting"])
	_init_tree()
	ANginLog.debug(["ANginTree._on_chapter_loaded: Finished"])


func _on_chapter_unloaded() -> void:
	ANginLog.debug(["ANginTree._on_chapter_unloaded: Starting"])
	_clear()
	ANginLog.debug(["ANginTree._on_chapter_unloaded: Finished"])
