@tool
class_name ANginRuntimeUiRoot
extends Control
## Base class for custom runtime UI roots.
##
## Attach one instance to an `ANginRuntime2D` via the `ui_root` export and
## override the hook methods you care about. The base class handles all
## runtime signal wiring.

var runtime: ANginRuntime2D


func _ready() -> void:
	register_with_runtime()


## Self-registers this node as the `ui_root` of a parent [ANginRuntime2D] when
## that export was left unset in the scene. Godot calls a child's _ready()
## before its parent's, so the runtime sees the assignment in time. This lets
## users drop any ANginRuntimeUiRoot under the runtime node without wiring the
## NodePath export by hand. Override (and optionally skip the super call) to
## customise or opt out of self-registration.
func register_with_runtime() -> void:
	if Engine.is_editor_hint():
		return
	var parent: Node = get_parent()
	if parent is ANginRuntime2D and not (parent as ANginRuntime2D).ui_root:
		(parent as ANginRuntime2D).ui_root = self


func attach_runtime(next_runtime: ANginRuntime2D) -> void:
	if runtime == next_runtime:
		return
	detach_runtime()
	runtime = next_runtime
	if not runtime:
		return

	runtime.graph_node_changed.connect(_handle_graph_node_changed)
	runtime.location_changed.connect(_handle_location_changed)
	runtime.location_reload_requested.connect(_handle_location_reload_requested)
	runtime.scene_changed.connect(_handle_scene_changed)
	runtime.audio_passage_requested.connect(_handle_audio_passage_requested)
	runtime.text_passage_requested.connect(_handle_text_passage_requested)
	runtime.text_passage_closed.connect(_handle_text_passage_closed)
	runtime.topic_links_updated.connect(_handle_topic_links_updated)
	runtime.topic_link_requested.connect(_handle_topic_link_requested)
	runtime.choices_updated.connect(_handle_choices_updated)
	runtime.choices_cleared.connect(_handle_choices_cleared)
	runtime.action_started.connect(_handle_action_started)
	runtime.transition_first_finished.connect(_handle_transition_first_finished)

	_on_runtime_attached()
	_sync_runtime_state()


func detach_runtime() -> void:
	if not runtime:
		return

	var previous_runtime: ANginRuntime2D = runtime
	_disconnect_runtime_signals()
	runtime = null
	_on_runtime_detached(previous_runtime)


func _disconnect_runtime_signals() -> void:
	_disconnect_sig(runtime.graph_node_changed, _handle_graph_node_changed)
	_disconnect_sig(runtime.location_changed, _handle_location_changed)
	_disconnect_sig(runtime.location_reload_requested, _handle_location_reload_requested)
	_disconnect_sig(runtime.scene_changed, _handle_scene_changed)
	_disconnect_sig(runtime.audio_passage_requested, _handle_audio_passage_requested)
	_disconnect_sig(runtime.text_passage_requested, _handle_text_passage_requested)
	_disconnect_sig(runtime.text_passage_closed, _handle_text_passage_closed)
	_disconnect_sig(runtime.topic_links_updated, _handle_topic_links_updated)
	_disconnect_sig(runtime.topic_link_requested, _handle_topic_link_requested)
	_disconnect_sig(runtime.choices_updated, _handle_choices_updated)
	_disconnect_sig(runtime.choices_cleared, _handle_choices_cleared)
	_disconnect_sig(runtime.action_started, _handle_action_started)
	_disconnect_sig(runtime.transition_first_finished, _handle_transition_first_finished)


func _disconnect_sig(sig: Signal, callable: Callable) -> void:
	if sig.is_connected(callable):
		sig.disconnect(callable)


func request_continue_current_passage() -> void:
	if runtime:
		runtime.continue_current_passage()


func request_select_choice(choice_index: int) -> void:
	if runtime:
		runtime.select_choice(choice_index)


func request_select_topic(link_target: String) -> void:
	if runtime:
		runtime.select_topic(link_target)


## Returns the node used as root for ANginActionPlayer.
## Override to point ActionPlayer at the correct sub-tree (e.g. your Stage node).
func get_animation_host() -> Node:
	return self


## Returns the current ANginLocation node, used by the integration registry.
## Override in your implementation if you use ANginLocation.
func get_current_location_node() -> Node:
	return null


func _exit_tree() -> void:
	detach_runtime()


func _sync_runtime_state() -> void:
	if not runtime:
		return

	var node_name: String = runtime.get_current_node_name()
	if not node_name.is_empty():
		_on_runtime_graph_node_changed(node_name)

	var location_definition: ANginLocationDefinition = runtime.get_current_location_definition()
	if location_definition:
		_on_runtime_location_changed(location_definition)

	var scene_definition: ANginSceneDefinition = runtime.get_current_scene_definition()
	if scene_definition:
		_on_runtime_scene_changed(scene_definition)

	var audio_definition: ANginAudioPassageDefinition = runtime.get_current_audio_definition()
	if audio_definition:
		_on_runtime_passage_requested(audio_definition as ANginAudioPassageDefinition)

	var text_definition: ANginTextPassageDefinition = runtime.get_current_text_definition()
	if text_definition:
		_on_runtime_passage_requested(text_definition as ANginTextPassageDefinition)

	_on_runtime_topic_links_updated(runtime.get_current_topic_entries())

	var choice_entries: Array[ANginRuntimeChoiceEntry] = runtime.get_current_choice_entries()
	if not choice_entries.is_empty():
		_on_runtime_choices_updated(choice_entries)
	elif not text_definition:
		_on_runtime_choices_cleared()


func _handle_graph_node_changed(node_name: String) -> void:
	_on_runtime_graph_node_changed(node_name)


func _handle_location_changed(location_definition: ANginLocationDefinition) -> void:
	_on_runtime_location_changed(location_definition)


func _handle_location_reload_requested() -> void:
	_on_runtime_location_reload_requested()


func _handle_scene_changed(scene_definition: ANginSceneDefinition) -> void:
	_on_runtime_scene_changed(scene_definition)


func _handle_audio_passage_requested(audio_definition: ANginAudioPassageDefinition) -> void:
	_on_runtime_passage_requested(audio_definition as ANginAudioPassageDefinition)


func _handle_text_passage_requested(text_definition: ANginTextPassageDefinition) -> void:
	_on_runtime_passage_requested(text_definition as ANginTextPassageDefinition)


func _handle_text_passage_closed() -> void:
	_on_runtime_text_passage_closed()


func _handle_topic_links_updated(topic_entries: Array[ANginRuntimeTopicEntry]) -> void:
	_on_runtime_topic_links_updated(topic_entries)


func _handle_topic_link_requested(topic_entry: ANginRuntimeTopicEntry, topic_definition: Variant) -> void:
	_on_runtime_topic_link_requested(topic_entry, topic_definition)


func _handle_choices_updated(choice_entries: Array[ANginRuntimeChoiceEntry]) -> void:
	_on_runtime_choices_updated(choice_entries)


func _handle_choices_cleared() -> void:
	_on_runtime_choices_cleared()


func _handle_action_started(action_definition: ANginActionDefinition) -> void:
	_on_runtime_action_started(action_definition)


func _handle_transition_first_finished() -> void:
	_on_runtime_transition_first_finished()


func _on_runtime_attached() -> void:
	pass


func _on_runtime_detached(_previous_runtime: ANginRuntime2D) -> void:
	pass


func _on_runtime_graph_node_changed(_node_name: String) -> void:
	pass


func _on_runtime_location_changed(_location_definition: ANginLocationDefinition) -> void:
	pass


func _on_runtime_location_reload_requested() -> void:
	pass


func _on_runtime_scene_changed(_scene_definition: ANginSceneDefinition) -> void:
	pass


func _on_runtime_passage_requested(_definition: ANginPassageDefinition) -> void:
	pass


func _on_runtime_text_passage_closed() -> void:
	pass


func _on_runtime_topic_links_updated(_topic_entries: Array[ANginRuntimeTopicEntry]) -> void:
	pass


func _on_runtime_topic_link_requested(
	_topic_entry: ANginRuntimeTopicEntry,
	_topic_definition: Variant
) -> void:
	pass


func _on_runtime_choices_updated(_choice_entries: Array[ANginRuntimeChoiceEntry]) -> void:
	pass


func _on_runtime_choices_cleared() -> void:
	pass


func _on_runtime_action_started(_action_definition: ANginActionDefinition) -> void:
	pass


func _on_runtime_transition_first_finished() -> void:
	pass
