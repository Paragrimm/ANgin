@tool
class_name ANginFooter
extends PanelContainer

const KEY_CHAPTER: StringName = &"Chapter"
const KEY_GAME_DEFINITION: StringName = &"GameDefinition"
const KEY_VERSION: StringName = &"Version"

@export var container: Control
@export var container_right: Control

var _data: Dictionary[StringName, Control] = {}


func _ready() -> void:
	# Clear any pre-existing labels in the container
	for child in container.get_children():
		child.queue_free()
	for child in container_right.get_children():
		child.queue_free()


func add(name: StringName, content: String, is_right: bool = false) -> void:
	if has(name):
		return
	var label: Label = Label.new()
	label.text = content
	_data[name] = label
	if is_right:
		container_right.add_child(label)
	else:
		container.add_child(label)


func add_link(name: StringName, content: String, url: String, is_right: bool = false) -> void:
	if has(name):
		return
	var btn: LinkButton = LinkButton.new()
	btn.text = content
	btn.uri = url
	_data[name] = btn
	if is_right:
		container_right.add_child(btn)
	else:
		container.add_child(btn)


func remove(name: StringName, is_right: bool = false) -> void:
	if not has(name):
		return
	var label: Label = _data[name]
	if is_right:
		container_right.remove_child(label)
	else:
		container.remove_child(label)
	label.queue_free()
	_data.erase(name)


func update(name: StringName, content: String, is_right: bool = false) -> void:
	if not has(name):
		if is_right:
			add(name, content, true)
		else:
			add(name, content)
		return
	var label: Label = _data[name]
	label.text = content


func has(name: StringName) -> bool:
	return _data.has(name)
