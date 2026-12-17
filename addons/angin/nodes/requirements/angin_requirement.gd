@tool
class_name ANginRequirement
extends ANginContextOperationControl
## ANgin Requirement
##
## UI Control for an ANgin Requirement Definition


func set_requirement_definition(requirement_definition: ANginRequirementDefinition) -> void:
	definition = requirement_definition


func get_requirement_definition() -> ANginRequirementDefinition:
	return definition as ANginRequirementDefinition


func _get_allowed_operator_table() -> Dictionary:
	return ANginOperator.ALLOWED_COMPARE


func _get_operator_labels() -> Dictionary:
	return ANginOperator.COMPARE_LABELS
