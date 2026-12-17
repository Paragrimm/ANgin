@tool
class_name ANginMainScreenStateMachine
extends Control
## ANgin Main Screen State Machine
##
## Allows transitions between different main screen scenes

@export var _main_screens: Dictionary[String, ANginMainScreenContent] = {
	ANginWelcomeScreen.IDENTIFIER: null,
	ANginProjectOverview.IDENTIFIER: null,
	ANginGraphEdit.IDENTIFIER: null,
	ANginPreview.IDENTIFIER: null,
	ANginSettingsView.IDENTIFIER: null,
}

var _current_main_screen: String = ANginProjectOverview.IDENTIFIER


func _ready() -> void:
	# Init
	_ensure_main_screens()
	ANgin.IntegrationRegistry.editor_init_all()
	reset()

	# Signals
	ANgin.SignalBus.connect_if("editor_chapter_loaded", _on_chapter_loaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _on_chapter_unloaded, CONNECT_DEFERRED)


func transition_to(name: String) -> void:
	ANginLog.debug(["ANginMainScreenStateMachine.transition_to: %s" % name])
	if not _current_main_screen.is_empty() and _main_screens.has(_current_main_screen):
		ANginLog.debug(
			["ANginMainScreenStateMachine.transition_to: Deactivating %s" % _current_main_screen], 1
		)
		_main_screens[_current_main_screen].deactivate()
		_main_screens[_current_main_screen].visible = false
	_current_main_screen = name
	if _main_screens.has(_current_main_screen) and _main_screens[_current_main_screen]:
		ANginLog.debug(
			["ANginMainScreenStateMachine.transition_to: Activating %s" % _current_main_screen], 1
		)
		_main_screens[_current_main_screen].activate()
		_main_screens[_current_main_screen].visible = true
	if ANginMainScreen.instance:
		ANginMainScreen.instance.update_header_for_screen(_current_main_screen)
	ANginLog.debug(["ANginMainScreenStateMachine.transition_to: Finished"])
	ANginLog.debug([_main_screens])
	ANginLog.debug([_current_main_screen])
	ANginLog.debug([_main_screens[ANginGraphEdit.IDENTIFIER].visible])
	ANginLog.debug([get_children()])


func reset() -> void:
	var hide_welcome: bool = ANginProjectSettings.get_setting(
		ANginProjectSettings.SETTING_EDITOR_HIDE_WELCOME_SCREEN, false
	)
	if hide_welcome:
		transition_to(ANginProjectOverview.IDENTIFIER)
	else:
		transition_to(ANginWelcomeScreen.IDENTIFIER)


func _ensure_main_screens() -> void:
	for key in _main_screens:
		_main_screens[key] = get_node_or_null(key)
		if _main_screens[key]:
			_main_screens[key].visible = false


func _on_chapter_loaded() -> void:
	ANginLog.debug(["ANginMainScreenStateMachine._on_chapter_loaded: Starting"])
	transition_to(ANginGraphEdit.IDENTIFIER)
	ANginLog.debug(["ANginMainScreenStateMachine._on_chapter_loaded: Finished"])


func _on_chapter_unloaded() -> void:
	ANginLog.debug(["ANginMainScreenStateMachine._on_chapter_unloaded: Starting"])
	transition_to(ANginProjectOverview.IDENTIFIER)
	ANginLog.debug(["ANginMainScreenStateMachine._on_chapter_unloaded: Finished"])
