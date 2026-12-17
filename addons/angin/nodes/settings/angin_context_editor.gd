@tool
class_name ANginContextEditor
extends VBoxContainer

signal context_changed

const ROOT_CONTEXT: StringName = &"context"
const ROOT_INTERNAL_CONTEXT: StringName = &"internal_context"

const MENU_ADD_ROOT: int = 1
const MENU_ADD_CHILD: int = 2
const MENU_DELETE: int = 3
const MENU_REFRESH: int = 4

const COL_NAME: int = 0
const COL_VALUE: int = 1
const COL_USAGE: int = 2
const META_ITEM: StringName = &"context_item"

const SUPPORTED_TYPES: Array[Variant.Type] = [
	TYPE_BOOL,
	TYPE_INT,
	TYPE_FLOAT,
	TYPE_STRING,
	TYPE_ARRAY,
	TYPE_DICTIONARY,
]

var _root_kind: StringName = ROOT_CONTEXT
var _title: String = "Context"
var _editable: bool = true
var _show_values: bool = true
var _show_usage: bool = true
var _is_ready: bool = false

var _toolbar: HBoxContainer
var _button_add_root: Button
var _button_expand_all: Button
var _button_collapse_all: Button
var _button_refresh: Button
var _label_problems: Label
var _split: HSplitContainer
var _tree: Tree
var _popup_menu: PopupMenu

var _detail_path: Label
var _detail_usage: Label
var _detail_info: Label
var _detail_key: LineEdit
var _detail_type: OptionButton
var _detail_value: ANginDynamicInput
var _detail_apply: Button
var _detail_add_child: Button
var _detail_delete: Button
var _usage_title: Label
var _usage_scroll: ScrollContainer
var _usage_container: VBoxContainer

var _info_dialog: AcceptDialog
var _entry_dialog: AcceptDialog
var _entry_name: LineEdit
var _entry_type: OptionButton
var _entry_value: ANginDynamicInput
var _entry_name_label: Label
var _entry_value_label: Label

var _selected_item: TreeItem
var _selected_path: Array[String] = []
var _selected_value: Variant = null
var _usage_index: Dictionary = {}
var _dialog_parent_path: Array[String] = []
var _dialog_parent_is_array: bool = false


func configure(
	root_kind: StringName,
	title: String,
	editable: bool = true,
	show_values: bool = true,
	show_usage: bool = true
) -> void:
	_root_kind = root_kind
	_title = title
	_editable = editable
	_show_values = show_values
	_show_usage = show_usage
	if _is_ready:
		refresh()


func _ready() -> void:
	_build_ui()
	_connect_signals()
	_is_ready = true
	refresh()


func refresh() -> void:
	if not _is_ready:
		return
	_button_add_root.visible = _editable
	_usage_index = (
		ANginContextUsageIndex.build(ANgin.GameDefinition)
		if _show_usage and _root_kind == ROOT_CONTEXT and ANgin.GameDefinition
		else {"exact": {}, "unresolved": []}
	)
	_refresh_problem_label()
	_rebuild_tree()
	_refresh_detail_panel()


func _build_ui() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	_toolbar = HBoxContainer.new()
	add_child(_toolbar)

	_button_add_root = Button.new()
	_button_add_root.text = "Add Root"
	_button_add_root.icon = ANginUtilities.get_editor_icon("Add")
	_toolbar.add_child(_button_add_root)

	_button_expand_all = Button.new()
	_button_expand_all.text = "Expand"
	_button_expand_all.icon = ANginUtilities.get_editor_icon("GuiTreeArrowDown")
	_toolbar.add_child(_button_expand_all)

	_button_collapse_all = Button.new()
	_button_collapse_all.text = "Collapse"
	_button_collapse_all.icon = ANginUtilities.get_editor_icon("GuiTreeArrowRight")
	_toolbar.add_child(_button_collapse_all)

	_button_refresh = Button.new()
	_button_refresh.text = "Refresh"
	_button_refresh.icon = ANginUtilities.get_editor_icon("Reload")
	_toolbar.add_child(_button_refresh)

	_label_problems = Label.new()
	_label_problems.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label_problems.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toolbar.add_child(_label_problems)

	_split = HSplitContainer.new()
	_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.custom_minimum_size = Vector2(0, 360)
	add_child(_split)

	_tree = Tree.new()
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = false
	_tree.column_titles_visible = true
	_tree.columns = _get_tree_column_count()
	_tree.select_mode = Tree.SELECT_SINGLE
	_split.add_child(_tree)

	_popup_menu = PopupMenu.new()
	add_child(_popup_menu)
	_popup_menu.add_item("Add Root Entry", MENU_ADD_ROOT)
	_popup_menu.add_item("Add Child", MENU_ADD_CHILD)
	_popup_menu.add_separator()
	_popup_menu.add_item("Delete", MENU_DELETE)
	_popup_menu.add_separator()
	_popup_menu.add_item("Refresh", MENU_REFRESH)

	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(300, 0)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_child(detail)

	_detail_path = Label.new()
	_detail_path.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_path)

	_detail_usage = Label.new()
	_detail_usage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_usage)

	_detail_info = Label.new()
	_detail_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_info)

	var editor_row := HBoxContainer.new()
	editor_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(editor_row)

	_detail_type = OptionButton.new()
	_detail_type.custom_minimum_size = Vector2(120, 0)
	_populate_type_option(_detail_type)
	editor_row.add_child(_detail_type)

	_detail_key = LineEdit.new()
	_detail_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_key.placeholder_text = "Name"
	editor_row.add_child(_detail_key)

	_detail_value = ANginUtilities.scene(ANginDynamicInput)
	_detail_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_row.add_child(_detail_value)

	var action_row := HBoxContainer.new()
	detail.add_child(action_row)

	_detail_apply = Button.new()
	_detail_apply.text = "Apply"
	action_row.add_child(_detail_apply)

	_detail_add_child = Button.new()
	_detail_add_child.text = "Add Child"
	_detail_add_child.icon = ANginUtilities.get_editor_icon("Add")
	action_row.add_child(_detail_add_child)

	_detail_delete = Button.new()
	_detail_delete.text = "Delete"
	_detail_delete.icon = ANginUtilities.get_editor_icon("Remove")
	action_row.add_child(_detail_delete)

	_usage_title = Label.new()
	_usage_title.text = "Usages"
	detail.add_child(_usage_title)

	_usage_scroll = ScrollContainer.new()
	_usage_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_usage_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(_usage_scroll)

	_usage_container = VBoxContainer.new()
	_usage_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_usage_scroll.add_child(_usage_container)

	_info_dialog = AcceptDialog.new()
	_info_dialog.ok_button_text = "Close"
	add_child(_info_dialog)

	_entry_dialog = AcceptDialog.new()
	_entry_dialog.title = "Add Context Entry"
	_entry_dialog.ok_button_text = "Create"
	add_child(_entry_dialog)

	var dialog_content := VBoxContainer.new()
	dialog_content.custom_minimum_size = Vector2(320, 0)
	_entry_dialog.add_child(dialog_content)

	_entry_name_label = Label.new()
	_entry_name_label.text = "Name"
	dialog_content.add_child(_entry_name_label)

	_entry_name = LineEdit.new()
	dialog_content.add_child(_entry_name)

	_entry_type = OptionButton.new()
	_populate_type_option(_entry_type)
	dialog_content.add_child(_entry_type)

	_entry_value_label = Label.new()
	_entry_value_label.text = "Value"
	dialog_content.add_child(_entry_value_label)

	_entry_value = ANginUtilities.scene(ANginDynamicInput)
	dialog_content.add_child(_entry_value)


func _connect_signals() -> void:
	_button_add_root.pressed.connect(_on_add_root_pressed)
	_button_expand_all.pressed.connect(func() -> void: _expand_tree())
	_button_collapse_all.pressed.connect(func() -> void: _collapse_tree())
	_button_refresh.pressed.connect(refresh)
	_tree.item_selected.connect(_on_tree_item_selected)
	_tree.gui_input.connect(_on_tree_gui_input)
	_popup_menu.id_pressed.connect(_on_context_menu_id_pressed)
	_detail_apply.pressed.connect(_on_detail_apply_pressed)
	_detail_add_child.pressed.connect(_on_add_child_pressed)
	_detail_delete.pressed.connect(_on_delete_pressed)
	_entry_type.item_selected.connect(_on_entry_type_selected)
	_entry_dialog.confirmed.connect(_on_entry_dialog_confirmed)
	if _root_kind == ROOT_CONTEXT:
		ANgin.SignalBus.connect_if(
			"editor_game_definition_context_changed", refresh, CONNECT_DEFERRED
		)
	else:
		ANgin.SignalBus.connect_if(
			"editor_game_definition_internal_context_changed", refresh, CONNECT_DEFERRED
		)
	ANgin.SignalBus.connect_if("editor_game_definition_initialized", refresh, CONNECT_DEFERRED)


func _get_tree_column_count() -> int:
	var count: int = 1
	if _show_values:
		count += 1
	if _show_usage:
		count += 1
	return count


func _populate_type_option(option_button: OptionButton) -> void:
	option_button.clear()
	for value_type: Variant.Type in SUPPORTED_TYPES:
		option_button.add_item(_get_type_label(value_type))
		option_button.set_item_metadata(option_button.item_count - 1, value_type)


func _refresh_problem_label() -> void:
	if not _show_usage:
		_label_problems.text = ""
		return
	var unresolved_count: int = _usage_index.get("unresolved", []).size()
	_label_problems.text = (
		"%d unresolved reference(s)" % unresolved_count if unresolved_count > 0 else ""
	)


func _rebuild_tree() -> void:
	var preserve_path: Array[String] = _selected_path.duplicate()
	_tree.clear()
	_tree.columns = _get_tree_column_count()
	_tree.set_column_title(COL_NAME, "Name")
	if _show_values:
		_tree.set_column_title(_get_value_column(), "Value")
	if _show_usage:
		_tree.set_column_title(_get_usage_column(), "Usage")

	var root_item: TreeItem = _tree.create_item()
	root_item.set_text(COL_NAME, _title)
	root_item.set_icon(COL_NAME, _get_type_icon(typeof(_get_root_value())))
	root_item.set_meta(
		META_ITEM, {"path": [], "value": _get_root_value(), "parent_is_array": false}
	)

	var root_value: Variant = _get_root_value()
	if root_value is Dictionary:
		var keys: Array = root_value.keys()
		keys.sort_custom(
			func(a: Variant, b: Variant) -> bool: return str(a).to_lower() < str(b).to_lower()
		)
		for key: Variant in keys:
			_add_tree_item(root_item, [str(key)], root_value[key], false)
	elif root_value is Array:
		for index: int in range(root_value.size()):
			_add_tree_item(
				root_item, [ANginContextPath.encode_array_index(index)], root_value[index], true
			)

	_selected_item = (
		root_item if preserve_path.is_empty() else _find_tree_item_by_path(preserve_path, root_item)
	)
	if _selected_item:
		_tree.scroll_to_item(_selected_item)
		_selected_item.select(COL_NAME)
		_on_tree_item_selected()


func _add_tree_item(
	parent: TreeItem, path: Array[String], value: Variant, parent_is_array: bool
) -> void:
	var item: TreeItem = _tree.create_item(parent)
	var display_name: String = path[path.size() - 1]
	var value_type: Variant.Type = typeof(value)
	item.set_text(COL_NAME, display_name)
	item.set_icon(COL_NAME, _get_type_icon(value_type))
	if _show_values:
		item.set_text(_get_value_column(), _format_value(value))
	if _show_usage:
		item.set_text(_get_usage_column(), _format_usage(path))
	(
		item
		. set_meta(
			META_ITEM,
			{
				"path": path.duplicate(),
				"value": value,
				"parent_is_array": parent_is_array,
			}
		)
	)

	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort_custom(
			func(a: Variant, b: Variant) -> bool: return str(a).to_lower() < str(b).to_lower()
		)
		for key: Variant in keys:
			_add_tree_item(item, _append_path(path, str(key)), value[key], false)
	elif value is Array:
		for index: int in range(value.size()):
			_add_tree_item(
				item,
				_append_path(path, ANginContextPath.encode_array_index(index)),
				value[index],
				true
			)


func _refresh_detail_panel() -> void:
	var has_selection: bool = _selected_item != null and _selected_item.has_meta(META_ITEM)
	if not has_selection:
		_detail_path.text = "No selection"
		_detail_usage.text = ""
		_detail_info.text = ""
		_detail_key.visible = _editable
		_detail_key.editable = false
		_detail_type.visible = _editable
		_detail_type.disabled = true
		_detail_value.input_enabled = false
		_detail_value.visible = false
		_detail_apply.visible = _editable
		_detail_add_child.visible = _editable
		_detail_delete.visible = _editable
		_detail_apply.disabled = true
		_detail_add_child.disabled = true
		_detail_delete.disabled = true
		ANginUtilities.free_children_of(_usage_container)
		return

	var meta: Dictionary = _selected_item.get_meta(META_ITEM)
	_selected_path = _to_string_array(meta.get("path", []))
	_selected_value = meta.get("value")
	var parent_is_array: bool = meta.get("parent_is_array", false) == true

	var current_type: Variant.Type = typeof(_selected_value)
	var direct_usage_count: int = (
		ANginContextUsageIndex.get_direct_usage_count(_usage_index, _selected_path)
		if _show_usage
		else 0
	)
	var descendant_usage_count: int = (
		ANginContextUsageIndex.get_descendant_usage_count(_usage_index, _selected_path)
		if _show_usage
		else 0
	)
	var has_usage: bool = _editable and _show_usage and _path_has_any_usage(_selected_path)
	var is_container: bool = _selected_value is Dictionary or _selected_value is Array
	var can_edit_scalar_value: bool = _editable and not is_container
	var can_edit_structure: bool = _editable and not has_usage
	_detail_path.text = "Path: %s" % ANginContextPath.format(_selected_path)
	_detail_usage.text = (
		"Direct usages: %d | Nested usages: %d" % [direct_usage_count, descendant_usage_count]
		if _show_usage
		else ""
	)
	_detail_info.text = (
		"Readonly runtime structure"
		if not _editable
		else (
			(
				"This entry is in use. You can still update its value, but structural changes stay locked."
				if not is_container
				else "This entry is in use. Structural changes stay locked."
			)
			if has_usage
			else "Edit values directly here."
		)
	)
	_detail_key.visible = _editable
	_detail_key.text = (
		_selected_path[_selected_path.size() - 1] if not _selected_path.is_empty() else _title
	)
	_detail_key.editable = (
		can_edit_structure and not _selected_path.is_empty() and not parent_is_array
	)
	_detail_type.visible = _editable
	_select_type_option(_detail_type, current_type)
	_detail_type.disabled = not can_edit_structure or _selected_path.is_empty()
	_detail_value.input_type = current_type
	_detail_value.value = _selected_value
	_detail_value.input_enabled = can_edit_scalar_value
	_detail_value.visible = _editable and _show_values and not is_container
	_detail_apply.visible = _editable
	_detail_add_child.visible = _editable
	_detail_delete.visible = _editable
	_detail_apply.disabled = (
		not _editable or _selected_path.is_empty() or (has_usage and is_container)
	)
	_detail_add_child.disabled = not can_edit_structure or _selected_path.is_empty()
	_detail_delete.disabled = not can_edit_structure or _selected_path.is_empty()
	_build_usage_list()


func _build_usage_list() -> void:
	ANginUtilities.free_children_of(_usage_container)
	_usage_title.visible = _show_usage
	_usage_scroll.visible = _show_usage
	if not _show_usage:
		return
	var usages: Array[Dictionary] = ANginContextUsageIndex.get_direct_usages(
		_usage_index, _selected_path
	)
	if usages.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No direct usages"
		_usage_container.add_child(empty_label)
		return
	for usage: Dictionary in usages:
		var row := HBoxContainer.new()
		_usage_container.add_child(row)

		var label := Label.new()
		label.text = usage.get("label", "")
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var button := Button.new()
		button.text = "Open Preview" if _usage_has_preview_target(usage) else "Open Graph"
		button.pressed.connect(_open_usage.bind(usage))
		row.add_child(button)


func _usage_has_preview_target(usage: Dictionary) -> bool:
	return (
		usage.get("location_definition") != null
		or usage.get("hotspot_definition") != null
		or usage.get("overlay_definition") != null
	)


func _open_usage(usage: Dictionary) -> void:
	var target_chapter: ANginChapterDefinition = usage.get("chapter")
	if target_chapter and ANgin.ChapterManager.current != target_chapter:
		ANgin.ChapterManager.load_chapter(target_chapter)
		await get_tree().process_frame
		await get_tree().process_frame

	# Hotspot/Overlay: Navigate to Preview with the parent LocationDefinition
	if usage.get("hotspot_definition") or usage.get("overlay_definition"):
		var location_def: ANginLocationDefinition = usage.get("location_definition")
		if location_def:
			var location_item := _find_location_tree_item(location_def)
			if location_item and ANginTree.instance:
				ANginTree.instance.select_item(location_item)
			ANginPreview.navigate_to(location_def)
			if ANgin.main_screen and ANgin.main_screen.container:
				ANgin.main_screen.container.transition_to(ANginPreview.IDENTIFIER)
		return

	# Location: Navigate to Preview
	if usage.get("location_definition"):
		var location_def: ANginLocationDefinition = usage.get("location_definition")
		var location_item := _find_location_tree_item(location_def)
		if location_item and ANginTree.instance:
			ANginTree.instance.select_item(location_item)
		ANginPreview.navigate_to(location_def)
		if ANgin.main_screen and ANgin.main_screen.container:
			ANgin.main_screen.container.transition_to(ANginPreview.IDENTIFIER)
		return

	# Passage/GraphNode: Navigate to graph or workspace
	if usage.get("graph_node_definition"):
		var graph_node_def: ANginGraphNodeDefinition = usage.get("graph_node_definition")
		var target_item: TreeItem = ANginTree.instance.find_item_by_meta(
			ANginMeta.GRAPH_NODE_DEFINITION, graph_node_def
		) if ANginTree.instance else null
		if target_item and ANginTree.instance:
			ANginTree.instance.select_item(target_item, COL_NAME, false)
		if ANgin.main_screen and ANgin.main_screen.container:
			ANgin.main_screen.container.transition_to(ANginGraphEdit.IDENTIFIER)
		await get_tree().process_frame
		if ANginGraphEdit.instance and not ANginGraphEdit.instance.focus_usage(usage):
			await get_tree().process_frame
			if ANginGraphEdit.instance:
				ANginGraphEdit.instance.focus_usage(usage)
		return

	# Fallback: Open Graph
	if ANgin.main_screen and ANgin.main_screen.container:
		ANgin.main_screen.container.transition_to(ANginGraphEdit.IDENTIFIER)


func _find_location_tree_item(location_def: ANginLocationDefinition) -> TreeItem:
	if not ANginTree.instance:
		return null
	return ANginTree.instance.find_item_by_meta(ANginMeta.LOCATION_DEFINITION, location_def)


func _find_usage_target_item(usage: Dictionary) -> TreeItem:
	if not ANginTree.instance:
		return null
	if usage.get("location_definition"):
		return ANginTree.instance.find_item_by_meta(
			ANginMeta.LOCATION_DEFINITION, usage["location_definition"]
		)
	if usage.get("graph_node_definition"):
		return ANginTree.instance.find_item_by_meta(
			ANginMeta.GRAPH_NODE_DEFINITION, usage["graph_node_definition"]
		)
	return null


func _find_tree_item_by_path(path: Array[String], root_item: TreeItem) -> TreeItem:
	if path.is_empty():
		return root_item
	var child: TreeItem = root_item.get_first_child()
	while child:
		var child_meta: Dictionary = child.get_meta(META_ITEM)
		if child_meta.get("path", []) == path:
			return child
		var nested: TreeItem = _find_tree_item_by_path(path, child)
		if nested:
			return nested
		child = child.get_next()
	return null


func _get_root_value() -> Variant:
	if not ANgin.GameDefinition:
		return {}
	return (
		ANgin.GameDefinition.context
		if _root_kind == ROOT_CONTEXT
		else ANgin.GameDefinition.internal_context
	)


func _write_root_value(root_value: Variant) -> void:
	if not ANgin.GameDefinition or not _editable:
		return
	if _root_kind == ROOT_CONTEXT:
		ANgin.GameDefinition.context = root_value
	else:
		ANgin.GameDefinition.internal_context = root_value
	context_changed.emit()


func _show_info(text: String) -> void:
	_info_dialog.dialog_text = text
	_info_dialog.popup_centered()


func _path_has_any_usage(path: Array[String]) -> bool:
	return not ANginContextUsageIndex.get_all_affected_usages(_usage_index, path).is_empty()


func _format_usage(path: Array[String]) -> String:
	if not _show_usage:
		return ""
	var direct_count: int = ANginContextUsageIndex.get_direct_usage_count(_usage_index, path)
	var nested_count: int = ANginContextUsageIndex.get_descendant_usage_count(_usage_index, path)
	if direct_count <= 0 and nested_count <= 0:
		return ""
	if nested_count <= 0:
		return "%d direct" % direct_count
	if direct_count <= 0:
		return "%d nested" % nested_count
	return "%d direct / %d nested" % [direct_count, nested_count]


func _format_value(value: Variant) -> String:
	if value is Dictionary:
		return "Dictionary (%d)" % value.size()
	if value is Array:
		return "Array (%d)" % value.size()
	if typeof(value) == TYPE_STRING:
		return '"%s"' % value
	if typeof(value) == TYPE_BOOL:
		return "true" if value else "false"
	if typeof(value) == TYPE_NIL:
		return "null"
	return str(value)


func _get_value_column() -> int:
	return COL_VALUE


func _get_usage_column() -> int:
	return COL_USAGE if _show_values else COL_VALUE


func _get_type_label(value_type: Variant.Type) -> String:
	match value_type:
		TYPE_BOOL:
			return "Bool"
		TYPE_INT:
			return "Int"
		TYPE_FLOAT:
			return "Float"
		TYPE_STRING, TYPE_STRING_NAME:
			return "String"
		TYPE_ARRAY:
			return "Array"
		TYPE_DICTIONARY:
			return "Dictionary"
		_:
			return type_string(value_type)


func _get_type_icon(value_type: Variant.Type) -> Texture2D:
	var icon_name: String = "Variant"
	match value_type:
		TYPE_BOOL:
			icon_name = "bool"
		TYPE_INT:
			icon_name = "int"
		TYPE_FLOAT:
			icon_name = "float"
		TYPE_STRING, TYPE_STRING_NAME:
			icon_name = "String"
		TYPE_ARRAY:
			icon_name = "Array"
		TYPE_DICTIONARY:
			icon_name = "Dictionary"
	var theme: Theme = EditorInterface.get_editor_theme()
	if theme and theme.has_icon(icon_name, "EditorIcons"):
		return theme.get_icon(icon_name, "EditorIcons")
	return ANginUtilities.get_editor_icon("Variant")


func _select_type_option(option_button: OptionButton, value_type: Variant.Type) -> void:
	for index: int in range(option_button.item_count):
		if option_button.get_item_metadata(index) == value_type:
			option_button.select(index)
			return


func _get_selected_type_from_option(option_button: OptionButton) -> Variant.Type:
	if option_button.selected < 0:
		return TYPE_NIL
	return option_button.get_item_metadata(option_button.selected)


func _collapse_tree() -> void:
	var root_item: TreeItem = _tree.get_root()
	if root_item:
		_collapse_recursive(root_item)


func _expand_tree() -> void:
	var root_item: TreeItem = _tree.get_root()
	if root_item:
		_expand_recursive(root_item)


func _expand_recursive(tree_item: TreeItem) -> void:
	tree_item.collapsed = false
	var child: TreeItem = tree_item.get_first_child()
	while child:
		_expand_recursive(child)
		child = child.get_next()


func _collapse_recursive(tree_item: TreeItem) -> void:
	tree_item.collapsed = tree_item.get_parent() != null
	var child: TreeItem = tree_item.get_first_child()
	while child:
		_collapse_recursive(child)
		child = child.get_next()


func _on_tree_item_selected() -> void:
	_selected_item = _tree.get_selected()
	_refresh_detail_panel()


func _on_tree_gui_input(event: InputEvent) -> void:
	if not _editable:
		return
	if not event is InputEventMouseButton:
		return
	var mouse_event: InputEventMouseButton = event
	if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_RIGHT:
		return
	var clicked_item: TreeItem = _tree.get_item_at_position(mouse_event.position)
	if clicked_item:
		clicked_item.select(COL_NAME)
		_selected_item = clicked_item
		_refresh_detail_panel()
	_popup_menu.position = ANgin.InputManager.get_context_position(_tree, mouse_event.position)
	_popup_menu.popup()


func _on_context_menu_id_pressed(id: int) -> void:
	match id:
		MENU_ADD_ROOT:
			_on_add_root_pressed()
		MENU_ADD_CHILD:
			_on_add_child_pressed()
		MENU_DELETE:
			_on_delete_pressed()
		MENU_REFRESH:
			refresh()


func _on_add_root_pressed() -> void:
	if not _editable:
		return
	_open_entry_dialog([], false)


func _on_add_child_pressed() -> void:
	if not _editable or _selected_path.is_empty():
		return
	var root_value: Dictionary[String, Variant] = ANginContextMutator.duplicate_root(
		_get_root_value()
	)
	var current_value: Variant = ANginContextMutator.get_value(root_value, _selected_path)
	if current_value is Array:
		_open_entry_dialog(_selected_path, true)
		return
	if current_value is Dictionary:
		_open_entry_dialog(_selected_path, false)
		return
	if _path_has_any_usage(_selected_path):
		_show_info("Used entries cannot be converted into containers.")
		return
	if not ANginContextMutator.set_value(root_value, _selected_path, {}):
		_show_info("Failed to convert the selected item into a Dictionary.")
		return
	_write_root_value(root_value)
	refresh()
	_open_entry_dialog(_selected_path, false)


func _on_delete_pressed() -> void:
	if not _editable or _selected_path.is_empty():
		return
	if _path_has_any_usage(_selected_path):
		_show_info("This entry is in use and cannot be deleted.")
		return
	var root_value: Dictionary[String, Variant] = ANginContextMutator.duplicate_root(
		_get_root_value()
	)
	if not ANginContextMutator.remove_path(root_value, _selected_path):
		_show_info("Failed to delete the selected entry.")
		return
	_selected_path.clear()
	_selected_item = null
	_write_root_value(root_value)
	refresh()


func _on_detail_apply_pressed() -> void:
	if not _editable or _selected_path.is_empty():
		return
	var current_type: Variant.Type = typeof(_selected_value)
	var new_type: Variant.Type = _get_selected_type_from_option(_detail_type)
	var new_name: String = _detail_key.text.strip_edges()
	var new_value: Variant = _detail_value.value if _detail_value.visible else _selected_value
	var has_usage: bool = _show_usage and _path_has_any_usage(_selected_path)
	var root_value: Dictionary[String, Variant] = ANginContextMutator.duplicate_root(
		_get_root_value()
	)
	var working_path: Array[String] = _selected_path.duplicate()

	if new_name.is_empty() and not _selected_item.get_meta(META_ITEM).get("parent_is_array", false):
		_show_info("Name must not be empty.")
		return

	if (
		has_usage
		and not _selected_item.get_meta(META_ITEM).get("parent_is_array", false)
		and new_name != working_path[working_path.size() - 1]
	):
		_show_info("Used entries cannot be renamed directly.")
		return

	if new_type != current_type and has_usage:
		_show_info("Used entries cannot change their type directly.")
		return

	if (
		not _selected_item.get_meta(META_ITEM).get("parent_is_array", false)
		and new_name != working_path[working_path.size() - 1]
	):
		var parent_path: Array[String] = ANginContextPath.parent(working_path)
		var renamed_path: Array[String] = _append_path(parent_path, new_name)
		if not ANginContextMutator.rename_key(root_value, working_path, new_name):
			_show_info("Failed to rename the selected entry.")
			return
		working_path = renamed_path
		new_value = ANginContextMutator.get_value(root_value, working_path)
		current_type = typeof(new_value)

	if new_type != current_type:
		var change_result: Dictionary = ANginContextMutator.change_type(
			root_value, working_path, new_type
		)
		if not change_result.get("success", false):
			_show_info("Failed to change the selected type.")
			return
		new_value = ANginContextMutator.get_value(root_value, working_path)
	else:
		if not ANginContextMutator.set_value(root_value, working_path, new_value):
			_show_info("Failed to update the selected value.")
			return

	_selected_path = working_path
	_write_root_value(root_value)
	refresh()


func _open_entry_dialog(parent_path: Array[String], parent_is_array: bool) -> void:
	_dialog_parent_path = parent_path.duplicate()
	_dialog_parent_is_array = parent_is_array
	_entry_name.clear()
	_entry_name.visible = not parent_is_array
	_entry_name_label.visible = not parent_is_array
	var default_type: Variant.Type = TYPE_DICTIONARY
	if parent_is_array:
		default_type = _infer_array_entry_type(
			ANginContextMutator.get_value(_get_root_value(), parent_path)
		)
	_select_type_option(_entry_type, default_type)
	_entry_value.input_type = TYPE_STRING
	_entry_value.value = ""
	_refresh_entry_value_visibility()
	_entry_dialog.popup_centered()


func _refresh_entry_value_visibility() -> void:
	var value_type: Variant.Type = _get_selected_type_from_option(_entry_type)
	var is_scalar: bool = value_type not in [TYPE_ARRAY, TYPE_DICTIONARY]
	_entry_value_label.visible = is_scalar
	_entry_value.visible = is_scalar
	if not is_scalar:
		return
	_entry_value.input_type = value_type
	_entry_value.value = ANginContextMutator.build_default_value(value_type)


func _on_entry_type_selected(index: int) -> void:
	_refresh_entry_value_visibility()


func _on_entry_dialog_confirmed() -> void:
	if not _editable:
		return
	var value_type: Variant.Type = _get_selected_type_from_option(_entry_type)
	var initial_value: Variant = ANginContextMutator.build_default_value(value_type)
	if value_type not in [TYPE_ARRAY, TYPE_DICTIONARY]:
		initial_value = _entry_value.value

	var root_value: Dictionary[String, Variant] = ANginContextMutator.duplicate_root(
		_get_root_value()
	)
	if _dialog_parent_is_array:
		if (
			ANginContextMutator.append_array_value(root_value, _dialog_parent_path, initial_value)
			< 0
		):
			_show_info("Failed to append a new array entry.")
			return
	else:
		var entry_name: String = _entry_name.text.strip_edges()
		if entry_name.is_empty():
			_show_info("Name must not be empty.")
			return
		if not ANginContextMutator.add_dictionary_entry(
			root_value, _dialog_parent_path, entry_name, initial_value
		):
			_show_info("Failed to create the new entry. The name may already exist.")
			return

	_write_root_value(root_value)
	refresh()


func _append_path(path: Array[String], segment: String) -> Array[String]:
	var result: Array[String] = path.duplicate()
	result.append(segment)
	return result


func _to_string_array(source: Variant) -> Array[String]:
	var result: Array[String] = []
	if not source is Array:
		return result
	for entry: Variant in source:
		result.append(str(entry))
	return result


func _infer_array_entry_type(array_value: Variant) -> Variant.Type:
	if not array_value is Array:
		return TYPE_STRING
	for entry: Variant in array_value:
		var entry_type: Variant.Type = typeof(entry)
		if entry_type in SUPPORTED_TYPES:
			return TYPE_STRING if entry_type == TYPE_STRING_NAME else entry_type
	return TYPE_STRING
