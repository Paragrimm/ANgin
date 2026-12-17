@tool
class_name ANginPlugin
extends EditorPlugin

signal make_visible(visible: bool)

const PLUGIN_NAME: String = "ANgin"
const GODOT_MAIN_SCREEN_NAME: StringName = &"MainScreen"
const AUTOLOAD_PATH: String = "res://addons/angin/angin.gd"

# [name, base, script_path]
const CUSTOM_TYPES: Array = [
	["ANginRuntimeUiRoot", "Control", "res://addons/angin/runtime/ui/angin_runtime_ui_root.gd"],
	[
		"ANginContextDisplay",
		"HBoxContainer",
		"res://addons/angin/runtime/ui/angin_context_display.gd"
	],
	["ANginContextLabel", "Label", "res://addons/angin/runtime/ui/angin_context_label.gd"],
	["ANginContextBar", "ProgressBar", "res://addons/angin/runtime/ui/angin_context_bar.gd"],
	[
		"ANginContextPortrait",
		"TextureRect",
		"res://addons/angin/runtime/ui/angin_context_portrait.gd"
	],
	[
		"ANginContextIndicator",
		"ColorRect",
		"res://addons/angin/runtime/ui/angin_context_indicator.gd"
	],
	[
		"ANginContextThreshold",
		"Resource",
		"res://addons/angin/runtime/ui/angin_context_threshold.gd"
	],
	[
		"ANginContextTextureThreshold",
		"Resource",
		"res://addons/angin/runtime/ui/angin_context_texture_threshold.gd"
	],
	[
		"ANginContextColorThreshold",
		"Resource",
		"res://addons/angin/runtime/ui/angin_context_color_threshold.gd"
	],
	["ANginAudioPlayer", "HBoxContainer", "res://addons/angin/runtime/angin_audio_player.gd"],
	["ANginChoicePanel", "PanelContainer", "res://addons/angin/runtime/angin_choice_panel.gd"],
	[
		"ANginRuntimeTextFeedPanel",
		"PanelContainer",
		"res://addons/angin/runtime/angin_runtime_text_feed_panel.gd"
	],
]

static var instance: ANginPlugin

## The main screen control created by this plugin instance. Owned here and freed
## in [method _exit_tree] so that tearing down one instance can never destroy the
## screen belonging to another.
var _main_screen: Control

## False while the addon is waiting for the editor restart that makes the `ANgin`
## autoload resolvable. Nothing is registered in that state, so teardown must skip it.
var _initialized: bool = false


func _has_editor_ui() -> bool:
	return DisplayServer.get_name() != "headless"


## Every script in this addon resolves `ANgin` as an autoload global at *parse* time.
## Until the autoload exists in the project settings, none of them can compile — which
## is why a project that has never had this addon enabled cannot bootstrap it in one go.
## Writing the setting directly (instead of via [method EditorPlugin.add_autoload_singleton])
## registers it without the editor immediately trying to instantiate the autoload node
## from scripts that still cannot compile, keeping the Output free of the resulting
## cascade of parse errors.
func _register_autoload() -> void:
	ProjectSettings.set_setting("autoload/" + PLUGIN_NAME, "*" + AUTOLOAD_PATH)
	ProjectSettings.save()


func _enter_tree() -> void:
	# Always claim the static reference: an earlier instance may already be freed,
	# and a dangling reference would break every `ANginPlugin.instance` caller.
	instance = self

	if not ProjectSettings.has_setting("autoload/" + PLUGIN_NAME):
		_register_autoload()
		push_warning(
			(
				"%s: the '%s' autoload has just been registered. "
				+ "The editor must restart once before the addon can load."
			)
			% [PLUGIN_NAME, PLUGIN_NAME]
		)
		if _has_editor_ui():
			EditorInterface.restart_editor(true)
		return

	_initialized = true

	# Initialize logger first so all subsequent logs are captured
	ANginLog.initialize()

	var icon: Texture2D = ANginTheme.get_logo()
	for entry in CUSTOM_TYPES:
		add_custom_type(entry[0], entry[1], load(entry[2]), icon)

	if _has_editor_ui():
		var icon_provider_script: GDScript = load(
			"res://addons/angin/editor/angin_editor_icon_provider.gd"
		)
		if icon_provider_script:
			ANginUtilities.set_editor_icon_provider(icon_provider_script.new(self))

	var angin: Node = get_tree().root.get_node_or_null("ANgin")
	if angin and _has_editor_ui():
		angin.setup_editor(self)

	if _has_editor_ui():
		_main_screen = ANginUtilities.scene(ANginMainScreen)
		get_editor_interface().get_editor_main_screen().add_child(_main_screen)

	if _has_editor_ui():
		_make_visible(false)


func _exit_tree() -> void:
	if instance == self:
		instance = null

	if not _initialized:
		return

	if is_instance_valid(_main_screen):
		# Look the autoload up at runtime instead of via the `ANgin` global identifier.
		# This script must parse *before* the plugin can be enabled, and the autoload is
		# only registered in _enter_tree() — so in a project that has never had the plugin
		# enabled, a direct `ANgin.` reference is an unresolved identifier at parse time
		# and the whole plugin fails to load.
		var angin: Node = get_tree().root.get_node_or_null("ANgin")
		if angin and angin.main_screen == _main_screen:
			angin.main_screen = null
		# Detach synchronously so the screen's whole subtree runs _exit_tree now,
		# while the ANgin autoload is still alive. A bare queue_free() would defer
		# that past the autoload's own teardown, and every teardown handler reaching
		# for ANgin would fail.
		_main_screen.get_parent().remove_child(_main_screen)
		_main_screen.queue_free()
	_main_screen = null

	for entry in CUSTOM_TYPES:
		remove_custom_type(entry[0])

	ANginUtilities.set_editor_icon_provider(null)
	ANginLog.shutdown()


## Godot calls this only when the user actually unticks the addon — unlike
## [method _exit_tree], which also runs on every editor shutdown. Dropping the autoload
## there used to strip it from project.godot on quit, so the setting never survived a
## session and the addon re-broke on every start.
func _disable_plugin() -> void:
	remove_autoload_singleton(PLUGIN_NAME)


func _has_main_screen() -> bool:
	return _has_editor_ui()


func _make_visible(visible: bool) -> void:
	make_visible.emit(visible)


func _get_plugin_name() -> String:
	return PLUGIN_NAME


func _get_plugin_icon() -> Texture2D:
	return ANginTheme.get_logo()
