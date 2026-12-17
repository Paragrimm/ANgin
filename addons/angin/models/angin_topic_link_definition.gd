@tool
class_name ANginTopicLinkDefinition
extends Resource
## ANgin Topic Link Definition
##
## Persisted representation of one `[link="..."]Label[/link]` entry found in a
## passage text.
##
## Only the source-of-truth fields are stored here.
## Derived target components (chapter_name, node_name, is_external) are always
## parsed on demand from `link_target` via ANginTopicLinkUtilities.parse_target().

const IDENTIFIER: String = "ANginTopicLinkDefinition"

@export var order_index: int = -1
@export var link_target: String = ""
@export var display_text: String = ""
@export var valid_target: bool = false
@export var unresolved_reason: String = ""
