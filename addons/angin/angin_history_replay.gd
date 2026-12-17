class_name ANginHistoryReplay
extends RefCounted
## ANgin History Replay
##
## Headless graph traversal that replays a recorded connection history through a
## freshly initialised ANginGraphStateMachine. Used by ANginRuntime2D to restore
## graph position after loading a save file.
##
## Context is restored from the save snapshot BEFORE this replay runs.
## The replay therefore runs with replay_mode=true (scripts suppressed) and
## does NOT apply effect definitions — it only walks the graph to land the
## state machine at the correct node.

var _state_machine: ANginGraphStateMachine
var _graph_definition: ANginGraphDefinition
var _connections: Array  # Array[Dictionary] from ANginHistory.get_connections()
var _index: int = 0

## Tracks the last node we visited, so we can restore after a dead-end advance.
var _final_node: ANginGraphNodeDefinition = null
var _final_slot: int = 0


## Drives [param state_machine] through every connection in [param connections].
## The state machine must already be initialised with [param graph_definition]
## but must NOT have had start() called yet.
##
## After this call returns:
## - The state machine is positioned at the node where the player last stopped.
## - ANginGraphStateMachine.replay_mode is restored to false.
func replay_into(
	state_machine: ANginGraphStateMachine,
	graph_definition: ANginGraphDefinition,
	connections: Array
) -> void:
	_state_machine = state_machine
	_graph_definition = graph_definition
	_connections = connections
	_index = 0
	_final_node = null
	_final_slot = 0

	state_machine.replay_mode = true

	state_machine.location.connect(_on_location)
	state_machine.audio.connect(_on_audio)
	state_machine.text.connect(_on_text)
	state_machine.scene.connect(_on_scene)
	# action: ignored (no animations during replay)
	# end: ignored (chapter transitions not replayed here)

	state_machine.start()

	_disconnect_signals(state_machine)
	state_machine.replay_mode = false

	# If the state machine stopped at a dead-end (current node = null) but we
	# tracked the last visited node, restore it so refresh() works correctly.
	if state_machine.get_current_node_name().is_empty() and _final_node:
		state_machine.restore_to(_final_node, _final_slot)

	var remaining: int = _connections.size() - _index
	if remaining > 0:
		ANginLog.warn(
			["ANginHistoryReplay: %d connection(s) were not consumed — save may be inconsistent." % remaining]
		)


# --- Signal handlers (headless, no UI) ---


func _on_location(_location_definition: Variant) -> void:
	_record_final()
	# Simulate animation-completion advance (mirrors _on_action_finished_after_ignore).
	_state_machine.next()
	# If the location was a dead-end (hotspot interaction recorded in history), feed it.
	_feed_history_if_stopped()


func _on_audio(audio_definition: Variant) -> void:
	_record_final()
	if not audio_definition or not (audio_definition is ANginPassageDefinition):
		return
	if (audio_definition as ANginPassageDefinition).choice_definitions.is_empty():
		# No choices — auto-advance via the direct output port.
		_state_machine.next(_direct_output_connection())
	elif _has_more():
		# Player made a choice — consume the recorded connection.
		_state_machine.next(_consume())


func _on_text(text_definition: Variant) -> void:
	_record_final()
	if not text_definition or not (text_definition is ANginPassageDefinition):
		return
	if (text_definition as ANginPassageDefinition).choice_definitions.is_empty():
		_state_machine.next(_direct_output_connection())
	elif _has_more():
		_state_machine.next(_consume())


func _on_scene(_scene_definition: ANginSceneDefinition) -> void:
	_record_final()
	# Scene nodes pause graph execution until a hotspot interaction.
	# If we have a recorded connection (hotspot), advance past the scene.
	if _has_more():
		_state_machine.next(_consume())


# --- Helpers ---


func _record_final() -> void:
	_final_node = _state_machine.get_current_node_definition()
	_final_slot = _state_machine.get_current_slot_index()


func _feed_history_if_stopped() -> void:
	if _state_machine.get_current_node_name().is_empty() and _has_more():
		_state_machine.next(_consume())


func _has_more() -> bool:
	return _index < _connections.size()


func _consume() -> ANginGraphConnection:
	if not _has_more():
		return null
	var dict: Dictionary = _connections[_index]
	_index += 1
	return ANginGraphConnection.from(dict)


func _direct_output_connection() -> ANginGraphConnection:
	return _graph_definition.get_first_exit_connection(
		_state_machine.get_current_node_name(),
		ANginPassageDefinition.DIRECT_OUTPUT_PORT_INDEX
	)


func _disconnect_signals(state_machine: ANginGraphStateMachine) -> void:
	if state_machine.location.is_connected(_on_location):
		state_machine.location.disconnect(_on_location)
	if state_machine.audio.is_connected(_on_audio):
		state_machine.audio.disconnect(_on_audio)
	if state_machine.text.is_connected(_on_text):
		state_machine.text.disconnect(_on_text)
	if state_machine.scene.is_connected(_on_scene):
		state_machine.scene.disconnect(_on_scene)
