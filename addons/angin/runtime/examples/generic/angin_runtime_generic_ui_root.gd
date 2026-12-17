class_name ANginRuntimeGenericUiRoot
extends ANginRuntimeUiRoot
## Generic 2D Visual-Novel UI Root
##
## The default presentation layer used by `angin_runtime_2d.tscn`. It is meant
## to work out of the box so that, after defining a graph, a user only has to
## set the ANginRuntime2D scene as the main scene and press play.
##
## It renders:
##   - the current location image as a full-screen background,
##   - passage text in a bottom text feed (classic Visual Novel),
##   - the standard ANginChoicePanel below it for continue/choice buttons,
##   - audio passages via the ANginChoicePanel (which spawns an ANginAudioPlayer).
##
## Copy this scene and tweak it, or inherit from ANginRuntimeUiRoot to build a
## completely custom presentation layer.

## Full-screen background that shows the current location image.
@export var _background: TextureRect
## Bottom feed that prints passage text and logs player choices.
@export var _text_feed_panel: ANginRuntimeTextFeedPanel
## Self-wiring panel that shows continue/choice buttons and audio playback.
@export var _choice_panel: ANginChoicePanel


func _ready() -> void:
	# Run the base self-registration so a missing `ui_root` export still works.
	super._ready()
	if _choice_panel and not _choice_panel.choice_requested.is_connected(_on_choice_requested):
		_choice_panel.choice_requested.connect(_on_choice_requested)


func _on_runtime_attached() -> void:
	if _text_feed_panel and not _text_feed_panel.topic_selected.is_connected(request_select_topic):
		_text_feed_panel.topic_selected.connect(request_select_topic)


func _on_runtime_detached(_previous_runtime: ANginRuntime2D) -> void:
	if _text_feed_panel and _text_feed_panel.topic_selected.is_connected(request_select_topic):
		_text_feed_panel.topic_selected.disconnect(request_select_topic)


func _on_runtime_passage_requested(definition: ANginPassageDefinition) -> void:
	# Fired for both text and audio passages; both carry text to print.
	if not _text_feed_panel:
		return
	if runtime:
		_text_feed_panel.set_topic_entries(runtime.get_current_topic_entries())
	_text_feed_panel.append_passage(definition)


func _on_runtime_topic_links_updated(topic_entries: Array[ANginRuntimeTopicEntry]) -> void:
	if _text_feed_panel:
		_text_feed_panel.set_topic_entries(topic_entries)


func _on_runtime_topic_link_requested(
	topic_entry: ANginRuntimeTopicEntry, _topic_definition: Variant
) -> void:
	if not topic_entry:
		return
	if topic_entry.target_audio_definition and runtime:
		runtime.AudioController.play_passage(topic_entry.target_audio_definition.audio_stream)
	if _text_feed_panel and topic_entry.target_passage_definition:
		_text_feed_panel.append_passage(topic_entry.target_passage_definition)


func _on_runtime_location_changed(location_definition: ANginLocationDefinition) -> void:
	_sync_location_image(location_definition)


func _on_runtime_scene_changed(_scene_definition: ANginSceneDefinition) -> void:
	# Generic root only manages the location background; clear it for scenes.
	_sync_location_image(null)


func _sync_location_image(location_definition: ANginLocationDefinition) -> void:
	if not _background:
		return
	var texture_value: Texture2D = null
	if location_definition and location_definition.image is Texture2D:
		texture_value = location_definition.image as Texture2D
	_background.texture = texture_value


func _on_choice_requested(choice_entry: ANginRuntimeChoiceEntry) -> void:
	if _text_feed_panel:
		_text_feed_panel.append_player_choice(choice_entry.text)
