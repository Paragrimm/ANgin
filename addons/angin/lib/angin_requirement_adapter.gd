@tool
class_name ANginRequirementAdapter
extends Resource
## ANgin Requirement Adapter
##
## Adds possible requirements to a resource

@export var requirement_definitions: Array[ANginRequirementDefinition] = []
@export var resource: Resource

func check_requirements(context: Dictionary[String, Variant]):
	for requirement_definition: ANginRequirementDefinition in requirement_definitions:
		if not requirement_definition.check(context): return false
	return true