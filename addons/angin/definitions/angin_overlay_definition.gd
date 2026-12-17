class_name ANginOverlayDefinition
extends ANginDefinition
## ANgin Overlay Definition
##
## Serves as base class for all overlay definitions independent of 2D, 3D or other specifics

@export var node_script: GDScript
@export var action_definition: ANginActionDefinition
@export var custom_script: GDScript
@export var requirement_definitions: Array[ANginRequirementDefinition] = []


func check_requirements() -> bool:
	for requirement_definition in requirement_definitions:
		if not requirement_definition.check(ANgin.ChapterManager.get_context()):
			return false
	return true
