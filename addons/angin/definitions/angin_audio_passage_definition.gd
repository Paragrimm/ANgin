@tool
class_name ANginAudioPassageDefinition
extends ANginPassageDefinition
## ANgin Audio Passage Definition
##
## Defines a single audio passage together with all available choices.
## Inherits `text` from ANginPassageDefinition as the optional transcript shown in the UI.

@export var audio_stream: AudioStream


func has_content() -> bool:
	return audio_stream != null


func get_content_summary() -> String:
	if not audio_stream:
		return ""
	if not audio_stream.resource_path.is_empty():
		return audio_stream.resource_path.get_file()
	if not audio_stream.resource_name.is_empty():
		return audio_stream.resource_name
	return "Audio"


func get_content_tooltip() -> String:
	if not audio_stream:
		return ""
	if not audio_stream.resource_path.is_empty():
		return audio_stream.resource_path
	if not audio_stream.resource_name.is_empty():
		return audio_stream.resource_name
	return "Audio file"
