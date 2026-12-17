@tool
class_name ANginMainScreen
extends Control
## ANgin Start Screen
##
## Container control that is shown in the center of the screen

const IDENTIFIER: String = "ANginMainScreen"

static var instance: ANginMainScreen

@export_group("Main")
@export var container: ANginMainScreenStateMachine
@export var header: ANginHeader
@export_group("Footer")
@export var footer: ANginFooter


func _ready() -> void:
	# Godot 4.6's editor infrastructure creates a second instance of this
	# scene if this scene is open inside Godot. Discard any duplicate so only
	# the first instance (set in _enter_tree) ever becomes the active screen.
	if get_parent().name != ANginPlugin.GODOT_MAIN_SCREEN_NAME:
		return

	# Init
	ANgin.main_screen = self
	_init_view()

	# Signals
	ANgin.SignalBus.connect_if("editor_chapter_loaded", _on_chapter_loaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _on_chapter_unloaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if(
		"editor_game_definition_initialized", _on_game_definition_initialized, CONNECT_DEFERRED
	)
	ANginPlugin.instance.make_visible.connect(_on_make_visible)


func _enter_tree() -> void:
	# Only the copy mounted under Godot's main screen is the real one - a copy
	# created by opening this scene in the editor must not claim the reference.
	if get_parent().name != ANginPlugin.GODOT_MAIN_SCREEN_NAME:
		return
	# Claim unconditionally: a previous instance may already be freed, and a
	# dangling reference reads as truthy and then crashes on property access.
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null
		container.reset()


func _init_view() -> void:
	# Hide all docks initially - views will show the ones they need
	if ANgin.DockManager:
		ANgin.DockManager.hide_all_docks()
	visible = true
	container.visible = true
	var gd_name: String = ANgin.GameDefinition.resource_name if ANgin.GameDefinition else "–"
	footer.add(ANginFooter.KEY_GAME_DEFINITION, "GD: %s" % gd_name)
	var version: String = _read_plugin_version()
	footer.add_link(
		ANginFooter.KEY_VERSION,
		"v%s" % (version if not version.is_empty() else "dev"),
		"https://angin.tools",
		true
	)
	update_header_for_screen(container._current_main_screen if container else "")


func update_header_for_screen(screen_name: String) -> void:
	if not header or not header.breadcrumb:
		return
	header.visible = true
	if not container or not container._main_screens.has(screen_name):
		return
	var screen: ANginMainScreenContent = container._main_screens.get(screen_name)
	if not screen:
		return
	var segments: Array[Dictionary] = screen.get_breadcrumb_segments()
	header.breadcrumb.set_segments(segments)


func _read_plugin_version() -> String:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load("res://addons/angin/plugin.cfg") != OK:
		return ""
	return cfg.get_value("plugin", "version", "")


func _on_chapter_loaded() -> void:
	footer.update(
		ANginFooter.KEY_CHAPTER, "Chapter: %s" % ANgin.ChapterManager.current.resource_name
	)


func _on_chapter_unloaded() -> void:
	footer.remove(ANginFooter.KEY_CHAPTER)


func _on_game_definition_initialized() -> void:
	var gd_name: String = ANgin.GameDefinition.resource_name if ANgin.GameDefinition else "–"
	footer.update(ANginFooter.KEY_GAME_DEFINITION, "GD: %s" % gd_name)


func _on_make_visible(visible: bool) -> void:
	self.visible = visible
	if not visible:
		container.reset()
		# Hide all docks when the main screen is hidden
		ANgin.DockManager.hide_all_docks()
