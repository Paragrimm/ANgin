@tool
class_name ANginHeader
extends PanelContainer
## ANgin Header
##
## Persistente Toolbar, die dauerhaft über allen Screens angezeigt wird.
## Enthält Breadcrumb-Navigation und einen Einstellungen-Zahnrad-Button.

@export var container: HBoxContainer
@export var breadcrumb: ANginBreadcrumb
@export var button_settings: Button


func _ready() -> void:
	if button_settings:
		button_settings.icon = ANginUtilities.get_editor_icon("GDScript")
		button_settings.flat = true
		button_settings.tooltip_text = "Settings"
		button_settings.pressed.connect(_on_settings_pressed)


func _on_settings_pressed() -> void:
	if ANgin.main_screen and ANgin.main_screen.container:
		ANgin.main_screen.container.transition_to(ANginSettingsView.IDENTIFIER)
