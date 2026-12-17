class_name ANginInteractionController
extends RefCounted
## ANgin Interaction Controller
##
## Handles hotspot interactions, effect application, routing, and queued transitions.

const HOTSPOT_CUSTOM_KEY_AUTO_PREFIX: String = "angin_auto_"

var _audio_controller: ANginRuntimeAudioController
var _graph_state_machine: ANginGraphStateMachine
var _refresh_runtime_callable: Callable
var _reload_location_callable: Callable
var _sequence_runner: ANginHotspotSequenceRunner
var _queued_transition_action: ANginActionDefinition


func _init(
	audio_controller: ANginRuntimeAudioController,
	refresh_runtime_callable: Callable,
	reload_location_callable: Callable
) -> void:
	_audio_controller = audio_controller
	_refresh_runtime_callable = refresh_runtime_callable
	_reload_location_callable = reload_location_callable
	_sequence_runner = ANginHotspotSequenceRunner.new(
		_apply_effect_definitions, _reload_location, _handle_hotspot_route
	)


func set_graph_state_machine(graph_state_machine: ANginGraphStateMachine) -> void:
	_graph_state_machine = graph_state_machine


func interact(hotspot_definition: ANginHotspotDefinition) -> void:
	if not hotspot_definition:
		return

	if _sequence_runner and _sequence_runner.is_running():
		return

	if _audio_controller:
		_audio_controller.on_hotspot_interact(hotspot_definition)
	_queued_transition_action = hotspot_definition.transition_action_definition

	var has_sequence: bool = (
		hotspot_definition.sequence_definition
		and not hotspot_definition.sequence_definition.steps.is_empty()
	)
	if has_sequence:
		if _sequence_runner:
			await _sequence_runner.run(hotspot_definition)
		return

	_apply_effects(hotspot_definition)
	_handle_hotspot_route(hotspot_definition)


func consume_transition_action() -> ANginActionDefinition:
	var transition_action: ANginActionDefinition = _queued_transition_action
	_queued_transition_action = null
	return transition_action


func clear_transition_action() -> void:
	_queued_transition_action = null


func apply_effect_definitions(
	effect_definitions: Array[ANginEffectDefinition], reload_location: bool = false
) -> bool:
	return _apply_effect_definitions(effect_definitions, reload_location)


func _apply_effects(hotspot_definition: ANginHotspotDefinition) -> void:
	if not hotspot_definition:
		return
	_apply_effect_definitions(hotspot_definition.effect_definitions, true)


func _apply_effect_definitions(
	effect_definitions: Array[ANginEffectDefinition], reload_location: bool = false
) -> bool:
	if effect_definitions.is_empty():
		return false

	var context: Dictionary = ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	for effect_definition: ANginEffectDefinition in effect_definitions:
		effect_definition.apply(context)

	ANginLog.info([context])
	_refresh_runtime()
	if reload_location:
		_reload_location()
	return true


func _reload_location() -> void:
	if _reload_location_callable.is_valid():
		_reload_location_callable.call()


func _handle_hotspot_route(hotspot_definition: ANginHotspotDefinition) -> void:
	var hotspot_name: String = (
		hotspot_definition.resource_name
		if not hotspot_definition.resource_name.is_empty()
		else "<UNNAMED>"
	)

	if _has_integration_custom_definitions(hotspot_definition):
		ANginLog.debug(
			["ANginInteractionController: Hotspot [%s] routed to integration" % hotspot_name]
		)
		ANgin.IntegrationRegistry.runtime_do_all(hotspot_definition)
		return

	if hotspot_definition.target_connection:
		if not _graph_state_machine:
			(
				ANginLog
				. warn(
					[
						(
							"ANginInteractionController: Hotspot [%s] has a target connection but no active graph state machine"
							% hotspot_name
						)
					]
				)
			)
			return
		var target: ANginGraphConnection = hotspot_definition.target_connection
		var connection_log_message: String = (
			"ANginInteractionController: Hotspot [%s] routed to connection %s:%s -> %s:%s"
			% [hotspot_name, target.from_node, target.from_port, target.to_node, target.to_port]
		)
		ANginLog.debug([connection_log_message])
		# Record this player-driven navigation before advancing.
		if ANgin.History:
			ANgin.History.record(hotspot_definition.target_connection)
			# ANgin.History.save()
		_graph_state_machine.next(hotspot_definition.target_connection)
		return

	var no_route_log_message: String = (
		"ANginInteractionController: Hotspot [%s] has no integration and no connection"
		% hotspot_name
	)
	ANginLog.debug([no_route_log_message])


func _refresh_runtime() -> void:
	if _refresh_runtime_callable.is_valid():
		_refresh_runtime_callable.call()


func _has_integration_custom_definitions(hotspot_definition: ANginHotspotDefinition) -> bool:
	if not hotspot_definition or hotspot_definition.custom_definitions.is_empty():
		return false

	for definition_key in hotspot_definition.custom_definitions.keys():
		var key_text: String = str(definition_key)
		if key_text.begins_with(HOTSPOT_CUSTOM_KEY_AUTO_PREFIX):
			continue
		return true

	return false
