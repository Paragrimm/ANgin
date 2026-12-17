@abstract class_name ANginRuntimePassageChoiceView
extends Control
## ANgin Runtime Passage Choice View
##
## Abstract runtime UI contract for presenting passage choices.
## Custom scenes can inherit from this class and emit `choice_selected`
## through `submit_choice()` when the player makes a selection.

signal choice_selected(choice_index: int)


func submit_choice(choice_index: int) -> void:
	choice_selected.emit(choice_index)


@abstract func show_choices(choice_definitions: Array) -> void
@abstract func hide_choices() -> void
