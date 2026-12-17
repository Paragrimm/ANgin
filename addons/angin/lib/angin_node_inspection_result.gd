@tool
class_name ANginNodeInspectionResult
extends RefCounted
## Typed result of ANginGraphStateMachine.inspect_node().
## Replaces the ad-hoc Dictionary that was returned before.

var node_definition: ANginGraphNodeDefinition = null
var slot_index: int = 0
var text_definition: ANginTextPassageDefinition = null
var audio_definition: ANginAudioPassageDefinition = null
var passage_definition: ANginPassageDefinition = null
var requirements_met: bool = true
