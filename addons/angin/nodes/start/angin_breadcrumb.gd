@tool
class_name ANginBreadcrumb
extends HBoxContainer
## ANgin Breadcrumb
##
## Zeigt die aktuelle Navigation-Hierarchie: Projekt → Kapitel → Workspace

var _segments: Array[Dictionary] = []


func set_segments(segments: Array[Dictionary]) -> void:
	_segments = segments
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()

	for i: int in range(_segments.size()):
		var segment: Dictionary = _segments[i]
		var label_text: String = segment.get("label", "")
		var callable: Callable = segment.get("callable", Callable())
		var is_active: bool = i == _segments.size() - 1

		if i > 0:
			var separator := Label.new()
			separator.text = " > "
			separator.add_theme_color_override("font_color", ANginTheme.COLOR_TEXT_LIGHT)
			add_child(separator)

		if is_active or not callable.is_valid():
			var label := Label.new()
			label.text = label_text
			label.add_theme_font_override("font", load(ANginTheme.FONT_HEADING))
			label.add_theme_font_size_override("font_size", ANginTheme.FONT_SIZE_H1)
			label.add_theme_color_override("font_color", ANginTheme.COLOR_PRIMARY_LIGHT)
			add_child(label)
		else:
			var button := Button.new()
			button.text = label_text
			button.flat = true
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_color_override("font_color", ANginTheme.COLOR_TEXT_LIGHT)
			button.pressed.connect(callable)
			add_child(button)
