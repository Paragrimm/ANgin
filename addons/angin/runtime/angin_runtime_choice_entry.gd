class_name ANginRuntimeChoiceEntry
extends RefCounted
## Lightweight runtime choice payload for custom UIs.

var choice_index: int = -1
var text: String = ""
var disabled: bool = false


func _init(
	next_choice_index: int = -1, next_text: String = "", next_disabled: bool = false
) -> void:
	choice_index = next_choice_index
	text = next_text
	disabled = next_disabled
