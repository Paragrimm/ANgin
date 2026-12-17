@tool
class_name ANginDockManager
extends RefCounted
## ANgin Dock Manager
##
## Manages all active docks of ANgin.
## Uses EditorDock's native open/close/make_visible methods for visibility control.

static var docks: Dictionary[String, ANginDockState] = {}
static var _plugin: EditorPlugin
static var _initialized: bool = false


func _init(plugin: EditorPlugin) -> void:
	_plugin = plugin
	# Reset state when creating a new DockManager (e.g., on plugin reload)
	_reset_state()


## Resets the static state - called when DockManager is recreated
static func _reset_state() -> void:
	# Clean up any existing docks first
	if _initialized and _plugin:
		for dock_name: String in docks:
			var dock_state: ANginDockState = docks[dock_name]
			if is_instance_valid(dock_state.control):
				dock_state.control.queue_free()
	docks.clear()
	_initialized = false


## Registers a dock state without adding it to the editor yet
static func register(dock_state: ANginDockState) -> void:
	if not dock_state:
		return
	# Avoid registering duplicates
	if docks.has(dock_state.name):
		ANginLog.info(["Dock already registered: %s" % dock_state.name], 1)
		return
	docks[dock_state.name] = dock_state
	ANginLog.info(["Registered dock: %s" % dock_state.name], 1)


## Adds all registered docks to the editor (called once during setup)
## EditorDock handles its own positioning via default_slot property
static func initialize_docks() -> void:
	if _initialized:
		ANginLog.info(["Docks already initialized, skipping"])
		return
	if not _plugin:
		ANginLog.info(["Cannot initialize docks: plugin is null"])
		return
	ANginLog.info(["Initializing all docks"])
	for dock_name: String in docks:
		var dock_state: ANginDockState = docks[dock_name]
		if not is_instance_valid(dock_state.control):
			ANginLog.info(["Skipping invalid dock: %s" % dock_name], 1)
			continue
		# Set the dock name and add it using EditorPlugin.add_dock()
		dock_state.control.name = dock_state.name
		_plugin.add_dock(dock_state.control)
		# Start closed - views will open the docks they need
		dock_state.control.close()
		dock_state.is_visible = false
		ANginLog.info(["Added dock to editor: %s" % dock_name], 1)
	_initialized = true


## Returns a dock state by name
static func get_state(name: String) -> ANginDockState:
	return docks.get(name)


## Shows a specific dock using EditorDock.make_visible()
static func show_dock(dock_state: ANginDockState) -> void:
	if not dock_state:
		ANginLog.info(["show_dock: dock_state is null"], 2)
		return
	if not is_instance_valid(dock_state.control):
		ANginLog.info(["show_dock: control is invalid for %s" % dock_state.name], 2)
		return
	if dock_state.is_visible:
		return

	ANginLog.info(["Showing dock: %s" % dock_state.name], 1)
	# Use EditorDock's native method
	dock_state.control.make_visible()
	dock_state.is_visible = true
	ANgin.SignalBus.editor_dock_added.emit(dock_state)


## Hides a specific dock using EditorDock.close()
static func hide_dock(dock_state: ANginDockState) -> void:
	if not dock_state:
		ANginLog.info(["hide_dock: dock_state is null"], 2)
		return
	if not is_instance_valid(dock_state.control):
		ANginLog.info(["hide_dock: control is invalid for %s" % dock_state.name], 2)
		return
	if not dock_state.is_visible:
		return

	ANginLog.info(["Hiding dock: %s" % dock_state.name], 1)
	# Use EditorDock's native method
	dock_state.control.close()
	dock_state.is_visible = false
	ANgin.SignalBus.editor_dock_removed.emit(dock_state)


## Shows multiple docks by their identifiers
static func show_docks(identifiers: Array[String]) -> void:
	for identifier: String in identifiers:
		var dock_state: ANginDockState = get_state(identifier)
		if dock_state:
			show_dock(dock_state)


## Hides all docks
static func hide_all_docks() -> void:
	ANginLog.info(["Hiding all docks"])
	for dock_name: String in docks:
		var dock_state: ANginDockState = docks[dock_name]
		hide_dock(dock_state)


## Sets visibility for all docks
static func set_docks_visibility(visible: bool) -> void:
	if visible:
		for dock_name: String in docks:
			show_dock(docks[dock_name])
	else:
		hide_all_docks()


## Cleans up all docks (called only when plugin is unloaded)
static func cleanup() -> void:
	ANginLog.info(["Cleaning up all docks"])
	if not _plugin:
		docks.clear()
		_initialized = false
		return
	for dock_name: String in docks:
		var dock_state: ANginDockState = docks[dock_name]
		if is_instance_valid(dock_state.control):
			_plugin.remove_dock(dock_state.control)
			dock_state.control.queue_free()
	docks.clear()
	_initialized = false
