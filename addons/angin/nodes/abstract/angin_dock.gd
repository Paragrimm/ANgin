@tool
class_name ANginDock
extends EditorDock
## ANgin Dock
##
## Base class that serves as a container node for all docks of ANgin.
## Uses EditorDock's native open/close/make_visible methods for visibility.

var state: ANginDockState = ANginDockState.new()


func _init() -> void:
	state.control = self

	# EditorDock configuration
	closable = true
	global = false
	# Transient docks are not auto-opened/closed when loading editor layout
	# They are only opened/closed programmatically based on context
	transient = true

	# Control sizing
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


## Configure the dock slot - call this before registering with DockManager
func set_dock_slot(slot: EditorPlugin.DockSlot) -> void:
	state.slot = slot
	# EditorDock uses its own DockSlot enum, map from EditorPlugin.DockSlot
	default_slot = slot as EditorDock.DockSlot


func show_dock() -> void:
	make_visible()
	state.is_visible = true


func hide_dock() -> void:
	close()
	state.is_visible = false


# Legacy methods for compatibility (deprecated)


## @deprecated Use show_dock instead
func add() -> void:
	show_dock()


## @deprecated Use hide_dock instead
func remove(_erase: bool = false) -> void:
	hide_dock()
