@tool
class_name ANginEditorIconProvider
extends RefCounted

var _base_control: Control


func _init(plugin) -> void:
	if not plugin:
		return
	var editor_interface = plugin.get_editor_interface()
	if editor_interface:
		_base_control = editor_interface.get_base_control()


func get_icon(icon_name: String) -> Texture2D:
	if not _base_control:
		return null
	if not _base_control.has_theme_icon(icon_name, "EditorIcons"):
		return null
	return _base_control.get_theme_icon(icon_name, "EditorIcons")
