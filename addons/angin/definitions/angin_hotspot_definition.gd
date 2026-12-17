@tool
class_name ANginHotspotDefinition
extends ANginDefinition
## ANgin Hotspot Definition
##
## Defines data that's needed to properly setup a hotspot

const IDENTIFIER: String = "ANginHotspotDefinition"

@export var polygon: PackedVector2Array
@export var requirement_definitions: Array[ANginRequirementDefinition] = []
@export var effect_definitions: Array[ANginEffectDefinition] = []
@export var sequence_definition: ANginHotspotSequenceDefinition
@export var transition: ANginTransition.Type = ANginTransition.Type.CROSS_FADE
@export var transition_duration: float = 0.8
@export var transition_action_definition: ANginActionDefinition
@export var cursor: Texture
@export var sfx_mouse_entered: AudioStream
@export var sfx_mouse_exited: AudioStream
@export var sfx_interact: AudioStream
@export var target_connection: ANginGraphConnection
@export var custom_definitions: Dictionary[StringName, Resource] = {}
