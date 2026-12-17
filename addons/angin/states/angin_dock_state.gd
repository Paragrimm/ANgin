@tool
class_name ANginDockState
extends RefCounted
## ANgin Dock State
##
## Describes the current state of a Dock.
## Docks are created once and their visibility is managed via is_visible.

var name: String
var control: Control
var slot: int = -1
var is_visible: bool = false


func _init(
	p_name: String = "", p_control: Control = null, p_slot: int = -1, p_is_visible: bool = false
) -> void:
	name = p_name
	control = p_control
	slot = p_slot
	is_visible = p_is_visible


func is_valid() -> bool:
	return is_instance_valid(control)


func log() -> void:
	ANginLog.info([name], 2)
	ANginLog.info([control], 2)
	ANginLog.info([slot], 2)
	ANginLog.info([is_visible], 2)
