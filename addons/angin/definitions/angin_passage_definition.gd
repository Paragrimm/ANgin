@tool
class_name ANginPassageDefinition
extends ANginDefinition
## ANgin Passage Definition
##
## Shared base resource for graph passages with choices, scripts, and effects.

const INPUT_SLOT_INDEX: int = 0
const DETAILS_ROW_INDEX: int = 2
const CHOICE_ROW_OFFSET: int = 3
const ROWS_PER_CHOICE: int = 3
const CHOICE_HEADER_ROW_OFFSET: int = 0
const CHOICE_SUCCESS_ROW_OFFSET: int = 1
const CHOICE_FAIL_ROW_OFFSET: int = 2
const DIRECT_OUTPUT_PORT_INDEX: int = 0
const DIRECT_OUTPUT_PORT_COUNT: int = 1
const PORTS_PER_CHOICE: int = 2
const CHOICE_SUCCESS_PORT_OFFSET: int = 0
const CHOICE_FAIL_PORT_OFFSET: int = 1

const CONTENT_PREVIEW_WORD_LIMIT: int = 5

@export_multiline var text: String = ""
@export var has_direct_output_port: bool = true
@export var bgm_stream: AudioStream
@export var requirement_definitions: Array[ANginRequirementDefinition] = []
@export var on_reached_script: GDScript
@export var enter_effect_definitions: Array[ANginEffectDefinition] = []
@export var finished_effect_definitions: Array[ANginEffectDefinition] = []
@export var choice_definitions: Array[ANginChoiceDefinition] = []
@export var topic_link_definitions: Array[ANginTopicLinkDefinition] = []
@export var custom_definitions: Dictionary[StringName, Resource] = {}


func check_requirements(context: Dictionary = {}) -> bool:
	return ANginUtilities.check_requirements(requirement_definitions, context)


func add_choice(default_text: String = "") -> ANginChoiceDefinition:
	var choice_definition: ANginChoiceDefinition = ANginChoiceDefinition.new()
	var fallback_text: String = "Choice %d" % [choice_definitions.size() + 1]
	choice_definition.choice_text = default_text if not default_text.is_empty() else fallback_text
	choice_definition.resource_name = choice_definition.choice_text
	choice_definitions.append(choice_definition)
	return choice_definition


func get_choice(index: int) -> ANginChoiceDefinition:
	if index < 0 or ANginUtilities.is_out_of_bounds(choice_definitions, index):
		return null
	var choice_definition: ANginChoiceDefinition = choice_definitions[index]
	if not choice_definition or not choice_definition is ANginChoiceDefinition:
		return null
	return choice_definition as ANginChoiceDefinition


func remove_choice(index: int) -> void:
	if index < 0 or ANginUtilities.is_out_of_bounds(choice_definitions, index):
		return
	choice_definitions.remove_at(index)


func get_topic_link(index: int) -> ANginTopicLinkDefinition:
	if index < 0 or ANginUtilities.is_out_of_bounds(topic_link_definitions, index):
		return null
	var topic_link_definition: ANginTopicLinkDefinition = topic_link_definitions[index]
	if not topic_link_definition or not topic_link_definition is ANginTopicLinkDefinition:
		return null
	return topic_link_definition as ANginTopicLinkDefinition


func get_dead_topic_link_count() -> int:
	var count: int = 0
	for topic_link: ANginTopicLinkDefinition in topic_link_definitions:
		if not topic_link:
			continue
		if not topic_link.valid_target:
			count += 1
	return count


func has_content() -> bool:
	return false


func get_content_summary() -> String:
	return ""


func get_content_tooltip() -> String:
	return ""


func _get_normalized_text() -> String:
	return text.replace("\n", " ").replace("\t", " ").strip_edges()


func has_details() -> bool:
	return (
		on_reached_script != null
		or not enter_effect_definitions.is_empty()
		or not finished_effect_definitions.is_empty()
	)


static func get_choice_header_row_index(choice_index: int) -> int:
	return CHOICE_ROW_OFFSET + (choice_index * ROWS_PER_CHOICE) + CHOICE_HEADER_ROW_OFFSET


static func get_choice_port_base(has_direct_output_port: bool = true) -> int:
	return DIRECT_OUTPUT_PORT_COUNT if has_direct_output_port else 0


static func get_choice_success_port(choice_index: int, has_direct_output_port: bool = true) -> int:
	return (
		get_choice_port_base(has_direct_output_port)
		+ (choice_index * PORTS_PER_CHOICE)
		+ CHOICE_SUCCESS_PORT_OFFSET
	)


static func get_choice_fail_port(choice_index: int, has_direct_output_port: bool = true) -> int:
	return (
		get_choice_port_base(has_direct_output_port)
		+ (choice_index * PORTS_PER_CHOICE)
		+ CHOICE_FAIL_PORT_OFFSET
	)


static func get_choice_index_from_success_port(
	port_index: int, has_direct_output_port: bool = true
) -> int:
	if port_index < 0:
		return -1
	var local_port_index: int = port_index - get_choice_port_base(has_direct_output_port)
	if local_port_index < 0:
		return -1
	if local_port_index % PORTS_PER_CHOICE != CHOICE_SUCCESS_PORT_OFFSET:
		return -1
	return int(local_port_index / PORTS_PER_CHOICE)


static func get_choice_index_from_fail_port(
	port_index: int, has_direct_output_port: bool = true
) -> int:
	if port_index < 0:
		return -1
	var local_port_index: int = port_index - get_choice_port_base(has_direct_output_port)
	if local_port_index < 0:
		return -1
	if local_port_index % PORTS_PER_CHOICE != CHOICE_FAIL_PORT_OFFSET:
		return -1
	return int(local_port_index / PORTS_PER_CHOICE)
