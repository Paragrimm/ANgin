class_name ANginAudioPlayer
extends HBoxContainer

@export var progressbar: ANginAudioProgressBar
@export var button_skip: Button
@export var button_replay: Button


func _ready() -> void:
	# Init
	add_theme_constant_override("separation", ANginTheme.SPACING_DEFAULT)
	button_skip.custom_minimum_size = Vector2(70, ANginTheme.SIZE_BUTTON_HEIGHT)
	button_skip.icon = ANginUtilities.get_editor_icon("NextFrame")
	button_replay.icon = ANginUtilities.get_editor_icon("Reload")

	# Signals
	button_skip.pressed.connect(_on_skip)
	button_replay.pressed.connect(_on_replay)


func _on_skip() -> void:
	if ANgin.RuntimeController:
		ANgin.RuntimeController.skip_audio_passage()
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choice_pressed.emit()


func _on_replay() -> void:
	if ANgin.RuntimeController:
		ANgin.RuntimeController.replay_audio_passage()
