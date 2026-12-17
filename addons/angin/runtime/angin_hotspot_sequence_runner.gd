class_name ANginHotspotSequenceRunner
extends RefCounted
## ANgin Hotspot Sequence Runner
##
## Runs hotspot steps sequentially.
## Each step supports a wait time and effect list.

var _apply_effect_definitions_callable: Callable
var _reload_location_callable: Callable
var _handle_hotspot_route_callable: Callable

var _is_running: bool = false


func _init(
	apply_effect_definitions_callable: Callable,
	reload_location_callable: Callable,
	handle_hotspot_route_callable: Callable
) -> void:
	_apply_effect_definitions_callable = apply_effect_definitions_callable
	_reload_location_callable = reload_location_callable
	_handle_hotspot_route_callable = handle_hotspot_route_callable


func is_running() -> bool:
	return _is_running


func run(hotspot_definition: ANginHotspotDefinition) -> void:
	if not hotspot_definition or not hotspot_definition.sequence_definition:
		return

	var sequence_definition: ANginHotspotSequenceDefinition = hotspot_definition.sequence_definition
	if sequence_definition.steps.is_empty():
		return

	_is_running = true

	var hotspot_changed: bool = _apply_effect_definitions(
		hotspot_definition.effect_definitions, false
	)
	if hotspot_changed:
		_reload_location()

	for step_definition: ANginHotspotSequenceStepDefinition in sequence_definition.steps:
		if not step_definition:
			continue
		await _run_step(step_definition)

	_is_running = false
	_handle_hotspot_route(hotspot_definition)


func _run_step(step_definition: ANginHotspotSequenceStepDefinition) -> void:
	if not step_definition:
		return

	if step_definition.wait_seconds > 0.0:
		await _wait_for_seconds(step_definition.wait_seconds)

	var step_changed: bool = _apply_effect_definitions(step_definition.effect_definitions, false)
	if step_changed:
		_reload_location()


func _wait_for_seconds(wait_seconds: float) -> void:
	if wait_seconds <= 0.0:
		return
	var scene_tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not scene_tree:
		return
	var timer: SceneTreeTimer = scene_tree.create_timer(wait_seconds)
	await timer.timeout


func _apply_effect_definitions(
	effect_definitions: Array[ANginEffectDefinition], reload_location: bool
) -> bool:
	if not _apply_effect_definitions_callable.is_valid():
		return false
	var result: Variant = _apply_effect_definitions_callable.call(
		effect_definitions, reload_location
	)
	return bool(result)


func _reload_location() -> void:
	if _reload_location_callable.is_valid():
		_reload_location_callable.call()


func _handle_hotspot_route(hotspot_definition: ANginHotspotDefinition) -> void:
	if _handle_hotspot_route_callable.is_valid():
		_handle_hotspot_route_callable.call(hotspot_definition)
