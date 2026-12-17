@tool
class_name ANginEffect
extends ANginContextOperationControl
## ANgin Effect
##
## UI Control for an ANgin Effect Definition


func set_effect_definition(effect_definition: ANginEffectDefinition) -> void:
	definition = effect_definition


func get_effect_definition() -> ANginEffectDefinition:
	return definition as ANginEffectDefinition


func _get_allowed_operator_table() -> Dictionary:
	return ANginOperator.ALLOWED_EFFECT


func _get_operator_labels() -> Dictionary:
	return ANginOperator.EFFECT_LABELS


func _is_value_input_visible() -> bool:
	var effect_definition: ANginEffectDefinition = get_effect_definition()
	if not effect_definition:
		return true
	return (
		effect_definition.operator
		not in [
			ANginOperator.Effect.TOGGLE,
			ANginOperator.Effect.CLEAR,
		]
	)
