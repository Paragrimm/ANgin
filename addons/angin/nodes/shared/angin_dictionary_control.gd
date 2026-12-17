@tool
class_name ANginDictionaryControl
extends HBoxContainer
## ANgin Dictionary Control
##
## Dynamic control that manages controls based on a dictionary

signal selected(path: Array[String], value: Variant)

var dictionary: Variant:
	set(value):
		dictionary = value
		init()


func init() -> void:
	ANginUtilities.free_children_of(self)
	_parse_dictionary_layer(dictionary, true)


func get_key_path() -> Array[String]:
	var path: Array[String] = []
	for child: Node in get_children():
		if not child is OptionButton:
			continue
		var option_button: OptionButton = child as OptionButton
		if option_button.selected < 0:
			break
		path.append(option_button.get_item_text(option_button.selected))
	return path


func set_key_path(path: Array[String]) -> void:
	var inner_dictionary: Variant = dictionary
	for index: int in range(0, path.size()):
		var child: Node = get_child(index)
		if not child is OptionButton:
			continue
		var option_button: OptionButton = child as OptionButton
		var option_index: int = ANginUtilities.find_option_index(option_button, path[index])
		if option_index == -1:
			return
		option_button.select(option_index)
		_on_key_selected(inner_dictionary, index, option_index)
		var selected_value: Variant = ANginUtilities.get_value_at_path(
			dictionary, path.slice(0, index + 1)
		)
		if not (selected_value is Dictionary or selected_value is Array):
			return
		inner_dictionary = selected_value


func get_value_by_path() -> Variant:
	var path: Array[String] = get_key_path()
	if path.is_empty():
		return null
	return ANginUtilities.get_value_at_path(dictionary, path)


# Private


func _parse_dictionary_layer(inner_dictionary: Variant = null, auto_select: bool = false) -> void:
	if inner_dictionary == null:
		inner_dictionary = dictionary
	if not (inner_dictionary is Dictionary or inner_dictionary is Array):
		return
	if inner_dictionary is Dictionary and inner_dictionary.is_empty():
		return
	if inner_dictionary is Array and inner_dictionary.is_empty():
		return
	var option_button: OptionButton = OptionButton.new()
	add_child(option_button)
	var entries: Array[String] = _get_option_segments(inner_dictionary)
	for key: String in entries:
		option_button.add_item(key)
	option_button.item_selected.connect(
		func(index: int): _on_key_selected(inner_dictionary, option_button.get_index(), index)
	)
	if auto_select:
		option_button.select(0)
		_on_key_selected(inner_dictionary, option_button.get_index(), 0)


func _remove_following_children(max_child_index: int, index: int) -> void:
	for child_index: int in range(max_child_index, 0, -1):
		if child_index <= index:
			return
		var child_node: Node = get_child(child_index)
		remove_child(child_node)
		ANginUtilities.safe_free_node(child_node)


# Listeners


func _on_key_selected(inner_dictionary: Variant, option_button_index: int, index: int) -> void:
	var option_button: OptionButton = get_child(option_button_index)
	if not option_button:
		return
	var max_child_index: int = get_child_count() - 1
	if option_button_index < max_child_index:
		_remove_following_children(max_child_index, option_button_index)
	var key: String = option_button.get_item_text(index)
	var selected_value: Variant = _read_segment_value(inner_dictionary, key)
	selected.emit(get_key_path(), selected_value)
	if selected_value is Dictionary:
		_parse_dictionary_layer(selected_value, true)
	elif selected_value is Array:
		_parse_dictionary_layer(selected_value, false)


func _get_option_segments(container: Variant) -> Array[String]:
	var result: Array[String] = []
	if container is Dictionary:
		for key: Variant in container.keys():
			result.append(str(key))
		result.sort_custom(func(a: String, b: String) -> bool: return a.to_lower() < b.to_lower())
	elif container is Array:
		for index: int in range(container.size()):
			result.append(ANginContextPath.encode_array_index(index))
	return result


func _read_segment_value(container: Variant, segment: String) -> Variant:
	if container is Dictionary:
		return container.get(segment)
	if container is Array:
		var index: int = ANginContextPath.decode_array_index(segment)
		if index < 0 or index >= container.size():
			return null
		return container[index]
	return null
