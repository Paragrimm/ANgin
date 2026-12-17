@tool
class_name ANginHotspotSequenceDefinition
extends ANginDefinition
## ANgin Hotspot Sequence Definition
##
## Defines a sequential interaction pipeline for a hotspot.

const IDENTIFIER: String = "ANginHotspotSequenceDefinition"

@export var steps: Array[ANginHotspotSequenceStepDefinition] = []
