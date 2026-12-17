@tool
class_name ANginChoiceDefinition
extends ANginDefinition
## ANgin Choice Definition
##
## Defines one interactive choice inside a passage.

const IDENTIFIER: String = "ANginChoiceDefinition"

@export var choice_text: String = ""
@export var requirement_definitions: Array[ANginRequirementDefinition] = []
@export var show_when_requirements_not_met: bool = true
@export var disable_when_requirements_not_met: bool = false
@export var success_effect_definitions: Array[ANginEffectDefinition] = []
@export var fail_effect_definitions: Array[ANginEffectDefinition] = []
@export var custom_definitions: Dictionary[StringName, Resource] = {}


func check_requirements(context: Dictionary = {}) -> bool:
	return ANginUtilities.check_requirements(requirement_definitions, context)
