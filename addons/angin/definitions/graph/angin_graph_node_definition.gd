@tool
class_name ANginGraphNodeDefinition
extends ANginDefinition
## ANgin Graph Node Definition
##
## Defines base data for a graph node in order to properly save and load the node again

const IDENTIFIER: String = "ANginGraphNodeDefinition"
const LOCATION_DEFINITION_SCRIPT_PATH := "res://addons/angin/definitions/angin_location_definition.gd"

@export var offset: Vector2
@export var sub_definitions: Array[Resource] = []


func get_index(definition: Resource) -> int:
	if not definition.resource_name:
		return -1
	return sub_definitions.find_custom(
		func(sub_definition: Resource):
			return sub_definition.resource_name == definition.resource_name
	)


func find_definition(callable: Callable) -> Resource:
	if not callable:
		return null
	var index: int = sub_definitions.find_custom(callable)
	if index < 0:
		return null
	return sub_definitions[index]


func find_definitions(callable: Callable) -> Array:
	if not callable:
		return []
	return sub_definitions.filter(callable)


func get_actions() -> Array[ANginActionDefinition]:
	var actions: Array[ANginActionDefinition] = []
	actions.assign(
		find_definitions(
			func(sub_definition: Resource): return sub_definition is ANginActionDefinition
		)
	)
	return actions


## This is more of a helper/utility so the code is easier to read for the player scripts
func get_action(slot_index: int = 0) -> ANginActionDefinition:
	return get_definition_by_slot(slot_index) as ANginActionDefinition


func get_locations() -> Array:
	return find_definitions(
		func(sub_definition: Resource): return _is_location_definition(sub_definition)
	)


func get_location(slot_index: int = 0):
	var definition: Resource = get_definition_by_slot(slot_index)
	if _is_location_definition(definition):
		return definition
	return null


func get_scene(slot_index: int = 0) -> ANginSceneDefinition:
	return get_definition_by_slot(slot_index) as ANginSceneDefinition


func get_audio_passage(slot_index: int = 0) -> ANginDefinition:
	var definition: Resource = get_definition_by_slot(slot_index)
	if definition and definition is ANginAudioPassageDefinition:
		return definition
	return null


func get_text_passage(slot_index: int = 0) -> ANginDefinition:
	var definition: Resource = get_definition_by_slot(slot_index)
	if definition and definition is ANginTextPassageDefinition and not definition is ANginAudioPassageDefinition:
		return definition
	return null


func get_end(slot_index: int = 0) -> ANginEndDefinition:
	return get_definition_by_slot(slot_index) as ANginEndDefinition


func get_definition_by_slot(slot_index: int) -> Resource:
	if ANginUtilities.is_out_of_bounds(sub_definitions, slot_index):
		return null
	return sub_definitions[slot_index]


func _is_location_definition(definition: Resource) -> bool:
	if not definition:
		return false
	if definition is ANginLocationDefinition:
		return true
	var script: Variant = definition.get_script()
	return script != null and script.resource_path == LOCATION_DEFINITION_SCRIPT_PATH
