@tool
class_name ANginHotspotSequenceStepDefinition
extends ANginDefinition
## ANgin Hotspot Sequence Step Definition
##
## Defines one sequential step for a hotspot interaction.

const IDENTIFIER: String = "ANginHotspotSequenceStepDefinition"

@export var effect_definitions: Array[ANginEffectDefinition] = []
@export var wait_seconds: float = 0.0
@export var action_definition: ANginActionDefinition
@export var custom_wait_seconds: bool = false
