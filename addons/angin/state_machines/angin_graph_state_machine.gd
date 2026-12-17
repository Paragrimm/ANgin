@tool
class_name ANginGraphStateMachine
extends RefCounted
## ANgin Graph State Machine
##
## The state machine that traverses through the graph.
## Intended to simplify executing runtime functionality based on graph data.

signal location(definition)
signal action(definition: ANginActionDefinition)
signal scene(definition: ANginSceneDefinition)
signal audio(definition)
signal text(definition)
signal end(definition: ANginEndDefinition)

## Primary method name called on location scripts when a location is reached.
const LOCATION_SCRIPT_METHOD: StringName = &"on_location_reached"
## Fallback method name (underscore-prefixed variant) for backwards compatibility.
## If a script implements neither, a warning is logged and execution continues.
const LOCATION_SCRIPT_FALLBACK_METHOD: StringName = &"_on_location_reached"
const AUDIO_SCRIPT_METHOD: StringName = &"on_audio_reached"
const AUDIO_SCRIPT_FALLBACK_METHOD: StringName = &"_on_audio_reached"
const TEXT_SCRIPT_METHOD: StringName = &"on_text_reached"
const TEXT_SCRIPT_FALLBACK_METHOD: StringName = &"_on_text_reached"

var graph_definition: ANginGraphDefinition

var _current_node_definition: ANginGraphNodeDefinition
var _current_slot_index: int = -1
var _skip_next_if_virtual: bool = false

## When true, on_reached_script callbacks are suppressed. Set by ANginHistoryReplay
## so that scripts do not double-apply side effects while replaying saved history.
var replay_mode: bool = false


func _init(graph_definition: ANginGraphDefinition) -> void:
	ANginLog.debug(["Graph State Machine: Init"])
	self.graph_definition = graph_definition


func start() -> void:
	ANginLog.debug(["Graph State Machine: Start"])
	_current_node_definition = graph_definition.get_start()
	ANginLog.info([_current_node_definition])
	if not _current_node_definition:
		ANginLog.debug(["There is no Start defined!"])
		return
	next()


func get_current_node_name() -> String:
	if not _current_node_definition:
		return ""
	return str(_current_node_definition.resource_name)


## Returns the current graph node definition, or null when the state machine
## has stopped (e.g. dead-end location).
func get_current_node_definition() -> ANginGraphNodeDefinition:
	return _current_node_definition


## Returns the current slot index used for sub-definition lookup.
func get_current_slot_index() -> int:
	return _current_slot_index


## Returns read-only inspection data for a concrete node/slot without mutating
## the current state-machine cursor and without following graph connections.
func inspect_node(node_name: StringName, slot_index: int = 0) -> ANginNodeInspectionResult:
	var result: ANginNodeInspectionResult = ANginNodeInspectionResult.new()
	result.slot_index = maxi(slot_index, 0)
	if not graph_definition:
		return result

	var node_definition: ANginGraphNodeDefinition = graph_definition.get_node_definition(node_name)
	result.node_definition = node_definition
	if not node_definition:
		return result

	var effective_slot_index: int = maxi(slot_index, 0)
	var text_raw: Variant = node_definition.get_text_passage(effective_slot_index)
	var audio_raw: Variant = node_definition.get_audio_passage(effective_slot_index)

	if text_raw and text_raw is ANginTextPassageDefinition:
		result.text_definition = text_raw as ANginTextPassageDefinition
		result.passage_definition = result.text_definition
	elif audio_raw and audio_raw is ANginAudioPassageDefinition:
		result.audio_definition = audio_raw as ANginAudioPassageDefinition
		result.passage_definition = result.audio_definition
	else:
		var slot_definition: Resource = node_definition.get_definition_by_slot(effective_slot_index)
		if slot_definition and slot_definition is ANginPassageDefinition:
			result.passage_definition = slot_definition as ANginPassageDefinition

	if result.passage_definition:
		var context: Dictionary = ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
		result.requirements_met = result.passage_definition.check_requirements(context)

	return result


## Restores the state machine to a known node without triggering _handle().
## Used by ANginHistoryReplay after replay to position the machine correctly.
func restore_to(node_definition: ANginGraphNodeDefinition, slot_index: int = 0) -> void:
	_current_node_definition = node_definition
	_current_slot_index = slot_index


## Re-emits all signals for the current node. Call this after connecting
## runtime signal handlers (e.g. after a history replay) to refresh the UI.
func refresh() -> void:
	if _current_node_definition:
		_handle()


func next(connection: ANginGraphConnection = null) -> void:
	ANginLog.debug(["Graph State Machine: Next"])
	if not connection and _skip_next_if_virtual:
		_skip_next_if_virtual = false
		return

	var is_virtual: bool = false
	if connection:
		is_virtual = (
			connection.from_node == connection.to_node
			and connection.from_port != connection.to_port
		)
	elif _current_node_definition:
		connection = _get_first_exit_connection(_current_node_definition.resource_name)

	_current_node_definition = graph_definition.get_next_by_definition(
		_current_node_definition, connection
	)
	if connection:
		_current_slot_index = maxi(0, connection.to_port)
	elif _current_slot_index < 0:
		_current_slot_index = 0

	_skip_next_if_virtual = is_virtual

	if _current_node_definition:
		_handle()


func _get_first_exit_connection(node_name: StringName) -> ANginGraphConnection:
	for connection: ANginGraphConnection in graph_definition.connections:
		if connection.from_node == node_name:
			return connection
	return null


func _get_exit_connection_for_port(node_name: StringName, port: int) -> ANginGraphConnection:
	for connection: ANginGraphConnection in graph_definition.connections:
		if connection.from_node == node_name and connection.from_port == port:
			return connection
	return null


func _has_unmet_requirements(passage_definition: Variant) -> bool:
	if not passage_definition or not (passage_definition is ANginPassageDefinition):
		return false
	if (passage_definition as ANginPassageDefinition).requirement_definitions.is_empty():
		return false
	var context: Dictionary = ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	return not (passage_definition as ANginPassageDefinition).check_requirements(context)


func _execute_location_reached_script(location_definition: Variant) -> void:
	if replay_mode or not location_definition:
		return
	_execute_reached_script(
		location_definition,
		LOCATION_SCRIPT_METHOD,
		LOCATION_SCRIPT_FALLBACK_METHOD,
		"location_definition"
	)


func _execute_audio_reached_script(audio_definition: Variant) -> void:
	if replay_mode or not audio_definition or not audio_definition is ANginAudioPassageDefinition:
		return
	_execute_reached_script(
		audio_definition, AUDIO_SCRIPT_METHOD, AUDIO_SCRIPT_FALLBACK_METHOD, "audio_definition"
	)


func _execute_text_reached_script(text_definition: Variant) -> void:
	if replay_mode or not text_definition or not text_definition is ANginTextPassageDefinition:
		return
	_execute_reached_script(
		text_definition, TEXT_SCRIPT_METHOD, TEXT_SCRIPT_FALLBACK_METHOD, "text_definition"
	)


## Shared implementation for all on_reached_script invocations.
## Instantiates [definition].on_reached_script, builds the base payload,
## injects [payload_key]=definition, then calls primary/fallback methods.
func _execute_reached_script(
	definition: Variant,
	primary_method: StringName,
	fallback_method: StringName,
	payload_key: String
) -> void:
	if not definition.on_reached_script:
		return
	var instance: Variant = _instantiate_reached_script(definition)
	if not instance:
		return
	var payload: Dictionary[String, Variant] = _build_base_payload()
	payload[payload_key] = definition
	var called: bool = _call_location_script_method(instance, primary_method, payload)
	if not called:
		called = _call_location_script_method(instance, fallback_method, payload)
	if not called:
		ANginLog.warn(
			["Graph State Machine: Script for '%s' has no '%s(payload)' method"
				% [definition.resource_name, primary_method]]
		)
	if instance is Node:
		(instance as Node).free()


func _instantiate_reached_script(definition: Variant) -> Variant:
	var script: GDScript = definition.on_reached_script
	if not script.can_instantiate():
		ANginLog.warn(
			["Graph State Machine: on_reached_script for '%s' is not instantiable"
				% definition.resource_name]
		)
		return null
	var instance: Variant = script.new()
	if instance == null:
		ANginLog.warn(
			["Graph State Machine: Failed to instantiate on_reached_script for '%s'"
				% definition.resource_name]
		)
	return instance


func _build_base_payload() -> Dictionary[String, Variant]:
	return {
		"graph_state_machine": self,
		"graph_definition": graph_definition,
		"slot_index": _current_slot_index,
		"context": ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {},
		"internal_context": (
			ANgin.ChapterManager.get_internal_context() if ANgin.ChapterManager else {}
		),
	}


func _call_location_script_method(
	target: Variant, method_name: StringName, payload: Dictionary[String, Variant]
) -> bool:
	if target == null or not Callable(target, method_name).is_valid():
		return false
	target.call(method_name, payload)
	return true


func _handle() -> void:
	ANginLog.debug(["Graph State Machine: Handle"])
	# Snapshot the current node so that recursive next() calls triggered by
	# signal handlers (e.g. during ANginHistoryReplay) cannot corrupt this
	# frame's reads. Each call to _handle() operates on its own local copy.
	var node: ANginGraphNodeDefinition = _current_node_definition
	if not node:
		return

	var action_definition: ANginActionDefinition = node.get_action(_current_slot_index)
	if action_definition:
		action.emit(action_definition)

	ANginLog.info(["_current_slot_index: ", _current_slot_index])
	var location_definition: Variant = node.get_location(_current_slot_index)
	ANginLog.info(["location_definition: ", location_definition])
	if location_definition:
		ANginLog.info(["location_definition: ", location_definition.resource_name], 1)
		_execute_location_reached_script(location_definition)
		location.emit(location_definition)

	if _try_handle_audio(node):
		return
	if _try_handle_text(node):
		return

	var scene_definition: ANginSceneDefinition = node.get_scene(_current_slot_index)
	if scene_definition and scene_definition.scene:
		scene.emit(scene_definition)

	var end_definition: ANginEndDefinition = node.get_end(_current_slot_index)
	if end_definition and end_definition.get_target_chapter_index() >= 0:
		end.emit(end_definition)


## Returns true only when requirements were unmet and execution was advanced.
## Returns false after emitting so that scene/end can still fire on the same node.
func _try_handle_audio(node: ANginGraphNodeDefinition) -> bool:
	var audio_definition: Variant = node.get_audio_passage(_current_slot_index)
	if not audio_definition or not audio_definition is ANginAudioPassageDefinition:
		return false
	if _has_unmet_requirements(audio_definition):
		next(_get_exit_connection_for_port(
			node.resource_name, ANginPassageDefinition.DIRECT_OUTPUT_PORT_INDEX
		))
		return true
	_execute_audio_reached_script(audio_definition)
	audio.emit(audio_definition)
	return false


## Returns true only when requirements were unmet and execution was advanced.
## Returns false after emitting so that scene/end can still fire on the same node.
func _try_handle_text(node: ANginGraphNodeDefinition) -> bool:
	var text_definition: Variant = node.get_text_passage(_current_slot_index)
	if not text_definition or not text_definition is ANginTextPassageDefinition:
		return false
	if _has_unmet_requirements(text_definition):
		next(_get_exit_connection_for_port(
			node.resource_name, ANginPassageDefinition.DIRECT_OUTPUT_PORT_INDEX
		))
		return true
	_execute_text_reached_script(text_definition)
	text.emit(text_definition)
	return false
