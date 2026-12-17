@tool
class_name ANginAudioSelector
extends HBoxContainer
## ANgin Audio Selector
##
## Reusable component for selecting, previewing, and removing an audio stream.
## Handles play/stop internally. Emits file_selected and removed signals.

signal file_selected(stream: AudioStream)
signal removed

var label: Label
var _stream: AudioStream = null
var _select_btn: Button
var _play_btn: Button
var _remove_btn: Button
var _audio_player: AudioStreamPlayer = null


func _init() -> void:
	label = Label.new()
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_select_btn = Button.new()
	_select_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_select_btn.clip_text = true
	_select_btn.pressed.connect(_on_select_pressed)
	add_child(_select_btn)

	_play_btn = Button.new()
	_play_btn.flat = true
	_play_btn.icon = ANginUtilities.get_editor_icon("Play")
	_play_btn.tooltip_text = "Preview audio"
	_play_btn.visible = false
	_play_btn.pressed.connect(_on_play_pressed)
	add_child(_play_btn)

	_remove_btn = Button.new()
	_remove_btn.flat = true
	_remove_btn.icon = ANginUtilities.get_editor_icon("Remove")
	_remove_btn.tooltip_text = "Remove"
	_remove_btn.visible = false
	_remove_btn.pressed.connect(_on_remove_pressed)
	add_child(_remove_btn)

	_refresh_ui()


func _exit_tree() -> void:
	_stop_audio()


func init(stream: AudioStream) -> void:
	_stream = stream
	_refresh_ui()


func reset() -> void:
	_stop_audio()
	_stream = null
	_refresh_ui()


func _refresh_ui() -> void:
	if not _select_btn:
		return
	if _stream:
		_select_btn.text = ANginUtilities.get_file_name(_stream.resource_path)
		_select_btn.icon = ANginUtilities.get_editor_icon("AudioStreamMP3")
		if _play_btn:
			_play_btn.visible = true
		if _remove_btn:
			_remove_btn.visible = true
	else:
		_select_btn.text = "Select Audio..."
		_select_btn.icon = ANginUtilities.get_editor_icon("ResourcePreloader")
		if _play_btn:
			_play_btn.visible = false
		if _remove_btn:
			_remove_btn.visible = false


func _on_select_pressed() -> void:
	ANginUtilities.open_file_dialog(
		"Select Audio File",
		FileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		func(path: String):
			var res: Resource = load(path)
			if res is AudioStream:
				_stream = res as AudioStream
				_refresh_ui()
				file_selected.emit(_stream),
		ANginAudio.FILE_FILTERS
	)


func _on_play_pressed() -> void:
	if not _stream:
		return
	if _audio_player and is_instance_valid(_audio_player) and _audio_player.playing:
		_stop_audio()
	else:
		_start_audio()


func _on_remove_pressed() -> void:
	_stop_audio()
	_stream = null
	_refresh_ui()
	removed.emit()


func _start_audio() -> void:
	_stop_audio()
	_audio_player = AudioStreamPlayer.new()
	_audio_player.stream = _stream
	_audio_player.finished.connect(_on_audio_finished)
	_audio_player.finished.connect(_audio_player.queue_free)
	get_tree().root.add_child(_audio_player)
	_audio_player.play()
	if _play_btn and is_instance_valid(_play_btn):
		_play_btn.icon = ANginUtilities.get_editor_icon("Stop")
		_play_btn.tooltip_text = "Stop preview"


func _stop_audio() -> void:
	if _audio_player and is_instance_valid(_audio_player):
		_audio_player.stop()
		_audio_player.queue_free()
	_audio_player = null
	if _play_btn and is_instance_valid(_play_btn):
		_play_btn.icon = ANginUtilities.get_editor_icon("Play")
		_play_btn.tooltip_text = "Preview audio"


func _on_audio_finished() -> void:
	_audio_player = null
	if _play_btn and is_instance_valid(_play_btn):
		_play_btn.icon = ANginUtilities.get_editor_icon("Play")
		_play_btn.tooltip_text = "Preview audio"
