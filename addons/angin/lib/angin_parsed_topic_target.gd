@tool
class_name ANginParsedTopicTarget
extends RefCounted
## Typed result of ANginTopicLinkUtilities.parse_target().
## Replaces the ad-hoc Dictionary that was returned before.

var is_valid: bool = false
var error: String = ""
var chapter_name: String = ""
var node_name: StringName = &""
var is_external: bool = false
