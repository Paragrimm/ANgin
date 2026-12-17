@tool
extends Node
## ANgin
##
## Main Autoload for the ANgin addon

static var LOGO: Texture2D = ANginTheme.get_logo()

static var SignalBus: ANginSignalBus = ANginSignalBus.new()
static var ChapterManager: ANginChapterManager = ANginChapterManager.new()
static var InputManager: ANginInputManager = ANginInputManager.new()
static var ThemeLib: ANginTheme = ANginTheme.new()
static var IntegrationRegistry: ANginIntegrationRegistry = ANginIntegrationRegistry.new()
static var HotspotAutomation = null
static var DockManager = null
static var Runtime: ANginGraphStateMachine = null
static var RuntimeController: ANginRuntime2D = null
static var GameDefinition: ANginGameDefinition = null
static var History: ANginHistory = ANginHistory.new()

static var main_screen = null


func _enter_tree() -> void:
	ANginProjectSettings.register_all()

	# Logger
	ANginLog.initialize()

	# Ensure default definitions exist
	ANginProjectSettings.ensure_default_definitions()

	if Engine.is_editor_hint() and HotspotAutomation == null:
		HotspotAutomation = (
			load("res://addons/angin/managers/angin_hotspot_automation_manager.gd").new()
		)

	# Load GameDefinition
	_load_game_definition()


func _exit_tree() -> void:
	# Flush any pending saves before unloading
	ANginUtilities.flush_saves()

	# Integrations
	if Engine.is_editor_hint() and IntegrationRegistry:
		IntegrationRegistry.editor_cleanup_all()

	# The main screen is owned and freed by ANginPlugin, never from here.
	# add_autoload_singleton() re-registers this autoload while the plugin loads,
	# so an outgoing instance can still be torn down *after* the plugin built the
	# new main screen - freeing it here would destroy the live screen and leave
	# the ANgin editor tab blank.

	# Docks - cleanup only when plugin is truly unloaded
	if DockManager:
		DockManager.cleanup()

	Runtime = null
	RuntimeController = null
	HotspotAutomation = null


## Called deferred by ANginUtilities.save() to batch disk writes within a frame.
func _flush_save_queue() -> void:
	ANginUtilities.flush_saves()


## Returns the GameTypes configuration
static func get_game_types_config() -> ANginGameTypesConfig:
	return ANginProjectSettings.get_game_types_config()


## Returns the label for a GameType
static func get_game_type_label(id: StringName) -> String:
	var config := get_game_types_config()
	if config:
		return config.get_label(id)
	return ""


func setup_editor(plugin) -> void:
	if not Engine.is_editor_hint():
		return
	if DisplayServer.get_name() == "headless":
		return

	ANginLog.info(["ANgin Setup Editor"])

	DockManager = load("res://addons/angin/managers/angin_dock_manager.gd").new(plugin)

	var tree = load("res://addons/angin/nodes/tree/angin_tree.gd").new()
	DockManager.register(tree.dock.state)

	var preview_inspector = (
		load("res://addons/angin/nodes/preview/angin_preview_inspector.gd").new()
	)
	DockManager.register(preview_inspector.inspector.state)

	var passage_inspector = (
		load("res://addons/angin/nodes/workspace/angin_passage_inspector.gd").new()
	)
	DockManager.register(passage_inspector.inspector.state)

	var graph_inspector = load("res://addons/angin/nodes/graph/angin_graph_inspector.gd").new()
	DockManager.register(graph_inspector.inspector.state)

	var graph_workspace_dock = (
		load("res://addons/angin/nodes/graph/angin_graph_workspace_dock.gd").new()
	)
	DockManager.register(graph_workspace_dock.state)

	DockManager.initialize_docks()


func reload_game_definition() -> void:
	_load_game_definition()


func _load_game_definition() -> void:
	if ChapterManager:
		ChapterManager.reset_runtime_context()
	var path: String = ANginProjectSettings.get_setting(
		ANginProjectSettings.SETTING_GAME_DEFINITION_PATH, ""
	)
	if path.is_empty() or not ResourceLoader.exists(path):
		GameDefinition = null
		if SignalBus:
			SignalBus.editor_game_definition_initialized.emit()
		return
	ANginGameDefinition.push_editor_save_suppression()
	var loaded_game_definition := load(path) as ANginGameDefinition
	if loaded_game_definition.resource_name.is_empty():
		loaded_game_definition.resource_name = ANginUtilities.get_file_name(path)
		ANginUtilities.save(loaded_game_definition)
	ANginGameDefinition.pop_editor_save_suppression()
	GameDefinition = loaded_game_definition
	if GameDefinition:
		if not Engine.is_editor_hint() and ChapterManager:
			ChapterManager.initialize_runtime_context()
		if SignalBus:
			SignalBus.editor_game_definition_initialized.emit()
		ANginLog.info(["ANgin: GameDefinition loaded from %s" % path])
	if not Engine.is_editor_hint() and ChapterManager and GameDefinition:
		ChapterManager.load_chapter_by_index(GameDefinition.get_valid_start_chapter_index())
