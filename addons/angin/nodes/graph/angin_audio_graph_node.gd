@tool
class_name ANginAudioGraphNode
extends ANginPassageGraphNode
## ANgin Audio Graph Node
##
## Graph node used to author audio passages and their success/fail choice routes.


static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("AudioStreamMP3")
	set(value):
		return

var _audio_selector: ANginAudioSelector


func _build_content_row() -> void:
	_audio_selector = ANginAudioSelector.new()
	_audio_selector.file_selected.connect(
		func(stream: AudioStream):
			(_passage_definition as ANginAudioPassageDefinition).audio_stream = stream
			_save_passage_data()
	)
	_audio_selector.removed.connect(
		func():
			(_passage_definition as ANginAudioPassageDefinition).audio_stream = null
			_save_passage_data()
	)
	add_child(_audio_selector)


func _refresh_content_button() -> void:
	if not _audio_selector:
		return
	var audio_stream: AudioStream = (_passage_definition as ANginAudioPassageDefinition).audio_stream if _passage_definition else null
	if audio_stream:
		_audio_selector.init(audio_stream)
	else:
		_audio_selector.reset()


func _get_passage_definition_script() -> GDScript:
	return ANginAudioPassageDefinition


func _get_content_editor_script() -> GDScript:
	return ANginAudioContentEditor


func _get_content_dialog_title() -> String:
	return "Audio Content"


func _get_details_dialog_title() -> String:
	return "Audio Details"


func _get_choice_dialog_title() -> String:
	return "Audio Choice Details"


func _get_content_icon_name(has_content: bool) -> String:
	return "AudioStreamMP3" if has_content else "ResourceLoad"


func _after_passage_definition_loaded() -> void:
	_migrate_legacy_output_ports()


func _configure_new_passage_definition() -> void:
	if _passage_definition:
		_passage_definition.has_direct_output_port = true


func _migrate_legacy_output_ports() -> void:
	if not _passage_definition or _passage_definition.has_direct_output_port or not definition:
		return
	if ANginGraphEdit.instance:
		for connection: ANginGraphConnection in ANginGraphEdit.instance.definition.connections:
			if connection.from_node != definition.resource_name:
				continue
			connection.from_port += ANginAudioPassageDefinition.DIRECT_OUTPUT_PORT_COUNT
	_passage_definition.has_direct_output_port = true
	_save_passage_data()
