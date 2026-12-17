class_name ANginAudioProgressBar
extends ProgressBar


func _ready() -> void:
	custom_minimum_size = Vector2(0, ANginTheme.SIZE_BUTTON_HEIGHT)


func _process(delta: float) -> void:
	update_progressbar()


func update_progressbar() -> void:
	if not ANgin.RuntimeController:
		return
	var duration := ANgin.RuntimeController.get_audio_passage_duration()
	if duration > 0.0:
		max_value = duration
		value = ANgin.RuntimeController.get_audio_passage_playback_position()
