@tool
class_name ANginInspector
extends ANginDock
## ANgin Inspector
##
## Base class that serves as a container node for all inspectors of ANgin

const DOCK_SLOT: EditorPlugin.DockSlot = EditorPlugin.DOCK_SLOT_RIGHT_UL


func _init() -> void:
	super()
	set_dock_slot(DOCK_SLOT)
