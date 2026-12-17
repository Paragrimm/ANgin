@abstract class_name ANginRuntimePassageView
extends Control
## ANgin Runtime Passage View
##
## Abstract runtime UI contract for presenting passages.
## Custom scenes can inherit from this class and emit `continued`
## through `submit_continue()` when the player wants to continue.

signal continued


func submit_continue() -> void:
	continued.emit()


@abstract func show_passage(definition: ANginPassageDefinition) -> void
@abstract func hide_passage() -> void
