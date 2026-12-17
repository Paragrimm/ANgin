class_name ANginRuntimeTopicEntry
extends RefCounted
## Lightweight runtime payload for one parsed topic link in a text passage.
##
## Holds a reference to the persisted ANginTopicLinkDefinition as the
## source of truth for label and target string. Derived target components
## (chapter_name, node_name, is_external) are cached from parse_target() on
## construction so repeated access stays cheap.
##
## Runtime-resolved references and disabled state are set by ANginRuntime2D
## after entry construction.

var topic_index: int = -1
## Source definition from the passage. Provides display_text and link_target.
var definition: ANginTopicLinkDefinition = null
var disabled: bool = false
var disabled_reason: String = ""
## True when the player has previously selected this topic link.
## Set by ANginRuntime2D when select_topic is called; persisted in internal context.
var visited: bool = false
var target_node_definition: ANginGraphNodeDefinition = null
var target_passage_definition: ANginPassageDefinition = null
## Set when the linked node contains a text passage (for displaying transcript or body text).
var target_text_definition: ANginTextPassageDefinition = null
## Set when the linked node contains an audio passage (for playback on topic selection).
var target_audio_definition: ANginAudioPassageDefinition = null

var _parsed_target: ANginParsedTopicTarget = null


func _init(next_topic_index: int = -1, next_definition: ANginTopicLinkDefinition = null) -> void:
	topic_index = next_topic_index
	definition = next_definition
	if next_definition:
		_parsed_target = ANginTopicLinkUtilities.parse_target(next_definition.link_target)


## Display label from the BBCode tag.
var display_text: String:
	get:
		return definition.display_text if definition else ""


## Raw link target string, e.g. "NodeName" or "Chapter/NodeName".
var link_target: String:
	get:
		return definition.link_target if definition else ""


## Chapter portion of the link target. Empty for local nodes.
var chapter_name: String:
	get:
		return _parsed_target.chapter_name if _parsed_target else ""


## Graph node name portion of the link target.
var node_name: StringName:
	get:
		return _parsed_target.node_name if _parsed_target else &""


## True when the target lives in a different chapter.
var is_external: bool:
	get:
		return _parsed_target.is_external if _parsed_target else false
