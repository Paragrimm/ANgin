@tool
class_name ANginPropertyRow
extends HBoxContainer
## A labeled row: label on the left, control(s) on the right.
##
## Usage:
##   var row := ANginPropertyRow.new("BGM:")
##   row.add_child(my_audio_selector)
##   parent.add_child(row)

const DEFAULT_LABEL_MIN_WIDTH: int = 120

var label: Label


func _init(label_text: String = "", label_min_width: int = DEFAULT_LABEL_MIN_WIDTH) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(label_min_width, 0)
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
