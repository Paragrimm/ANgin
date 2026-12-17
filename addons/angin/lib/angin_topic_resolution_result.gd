@tool
class_name ANginTopicResolutionResult
extends RefCounted
## Typed result of ANginTopicLinkUtilities.resolve_topic_target().
## Replaces the ad-hoc Dictionary that was returned before.

var graph_definition: ANginGraphDefinition = null
var node_definition: ANginGraphNodeDefinition = null
var chapter_name: String = ""
