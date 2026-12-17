@icon("res://addons/angin/_assets/VN.svg")
class_name ANginRuntime2D
extends Control
## ANgin Runtime 2D
##
## Default 2D runtime for ANgin chapters.
## Add an ANginRuntimeUiRoot child and assign it to `ui_root` to customise
## the presentation layer while keeping graph/audio/save logic intact.

const ANIMATION_DEFAULT_LIBRARY: StringName = &"Transition"
const ANIMATION_DEFAULT_TRANSITION: StringName = &"Shader_Clock"

## The presentation layer. Assign a node that extends ANginRuntimeUiRoot.
## The provided ANginRuntimeGenericUiRoot scene works as a drop-in default.
## Required: the runtime aborts setup when this is left unassigned.
@export var ui_root: ANginRuntimeUiRoot

var AudioController: ANginRuntimeAudioController

var _graph_definition: ANginGraphDefinition
var _graph_state_machine: ANginGraphStateMachine
var _action_player: ANginActionPlayer
var _debug_overlay: ANginRuntimeDebugOverlay
var _interaction_controller: ANginInteractionController
var _current_audio_definition: ANginAudioPassageDefinition
var _current_text_definition: ANginTextPassageDefinition
var _current_location_definition: ANginLocationDefinition
var _current_scene_definition: ANginSceneDefinition
var _current_topic_owner_definition: ANginPassageDefinition = null
var _current_topic_entries: Array[ANginRuntimeTopicEntry] = []
var _link_registry: ANginRuntimeLinkRegistry = ANginRuntimeLinkRegistry.new()
var _pending_location_auto_advance: bool = false

signal graph_node_changed(node_name: String)
signal location_changed(location_definition: Variant)
signal location_reload_requested
signal scene_changed(scene_definition: ANginSceneDefinition)
signal audio_passage_requested(audio_definition: Variant)
signal text_passage_requested(text_definition: Variant)
signal text_passage_closed
signal topic_links_updated(topic_entries: Array[ANginRuntimeTopicEntry])
signal topic_link_requested(topic_entry: ANginRuntimeTopicEntry, topic_definition: Variant)
signal choices_updated(choice_entries: Array[ANginRuntimeChoiceEntry])
signal choices_cleared
signal action_started(action_definition: ANginActionDefinition)
signal transition_first_finished


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _ready() -> void:
	# A presentation layer is mandatory. Child ANginRuntimeUiRoots self-register
	# in their own _ready() (which runs first), so reaching here with no ui_root
	# means none was assigned and none exists as a child. Abort with a clear hint
	# instead of silently running a runtime that renders nothing.
	if not ui_root:
		push_error(
			"ANginRuntime2D: 'ui_root' is not set. Assign the 'ui_root' export on the "
			+ "ANginRuntime2D node in your runtime scene to an ANginRuntimeUiRoot "
			+ "(e.g. the bundled ANginRuntimeGenericUiRoot). Aborting runtime setup."
		)
		return

	ANgin.RuntimeController = self
	AudioController = ANginRuntimeAudioController.new(self)

	_action_player = ANginActionPlayer.new(ui_root.get_animation_host())
	_interaction_controller = ANginInteractionController.new(
		AudioController, _refresh_runtime, _emit_location_reload_requested
	)

	_debug_overlay = ANginRuntimeDebugOverlay.new()
	add_child(_debug_overlay)
	_debug_overlay.ensure_toggle_action()
	_debug_overlay.refresh()

	ui_root.attach_runtime(self)

	_init_chapter()
	_connect_signal_bus_signals()
	_connect_local_signals()


func _connect_signal_bus_signals() -> void:
	if not ANgin.SignalBus:
		ANginLog.warn(["ANginRuntime2D: SignalBus is not initialized"])
		return
	ANgin.SignalBus.connect_if("interact_hotspot", _on_interact)
	ANgin.SignalBus.connect_if(
		"runtime_hotspot_mouse_entered", AudioController.on_hotspot_mouse_entered
	)
	ANgin.SignalBus.connect_if(
		"runtime_hotspot_mouse_exited", AudioController.on_hotspot_mouse_exited
	)
	ANgin.SignalBus.connect_if(
		"runtime_choice_mouse_entered", AudioController.on_choice_mouse_entered
	)
	ANgin.SignalBus.connect_if(
		"runtime_choice_mouse_exited", AudioController.on_choice_mouse_exited
	)
	ANgin.SignalBus.connect_if("runtime_choice_pressed", AudioController.on_choice_pressed)
	ANgin.SignalBus.connect_if("integration_initialized", _on_integration_initialized)
	ANgin.SignalBus.connect_if("runtime_context_changed", _on_runtime_context_changed)


func _connect_local_signals() -> void:
	if not ANgin.InputManager.gui_interact.is_connected(AudioController.on_gui_interact):
		ANgin.InputManager.gui_interact.connect(AudioController.on_gui_interact)
	_action_player.action_finished_before_ignore.connect(_on_action_finished_before_ignore)
	_action_player.action_finished_after_ignore.connect(_on_action_finished_after_ignore)
	AudioController.passage_finished.connect(_on_audio_passage_finished)


func _exit_tree() -> void:
	if ui_root:
		ui_root.detach_runtime()
	if ANgin.RuntimeController == self:
		ANgin.RuntimeController = null


func _unhandled_input(event: InputEvent) -> void:
	if _debug_overlay.handle_input(event):
		return
	ANgin.InputManager.unhandled_input(event)


func get_action_player() -> ANginActionPlayer:
	return _action_player


func _init_chapter() -> void:
	_link_registry.clear()
	if not ANgin.ChapterManager or not ANgin.ChapterManager.current:
		ANginLog.warn(["ANginRuntime2D: No chapter loaded"])
		return

	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CHAPTER, ANgin.ChapterManager.get_chapter_name()
	)
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_LOCATION, "")
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_NODE, "")
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_SCENE, "")

	_graph_definition = ANgin.ChapterManager.current.read(
		ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition.IDENTIFIER
	)
	ANginLog.info([_graph_definition])
	if not _graph_definition:
		ANginLog.warn(["ANginRuntime2D: No GraphDefinition in current chapter"])
		return

	_init_state_machine()


func _init_state_machine() -> void:
	_graph_state_machine = ANginGraphStateMachine.new(_graph_definition)
	_connect_state_machine_signals()
	if _interaction_controller:
		_interaction_controller.set_graph_state_machine(_graph_state_machine)
	ANgin.Runtime = _graph_state_machine
	ANginLog.info(["_init_state_machine"])
	AudioController.start_default_bgm()
	_graph_state_machine.start()


func _connect_state_machine_signals() -> void:
	_graph_state_machine.action.connect(_on_action)
	_graph_state_machine.audio.connect(_on_audio)
	_graph_state_machine.text.connect(_on_text)
	_graph_state_machine.location.connect(_on_location)
	_graph_state_machine.scene.connect(_on_scene)
	_graph_state_machine.end.connect(_on_end)


func _disconnect_state_machine_signals() -> void:
	if _graph_state_machine.action.is_connected(_on_action):
		_graph_state_machine.action.disconnect(_on_action)
	if _graph_state_machine.audio.is_connected(_on_audio):
		_graph_state_machine.audio.disconnect(_on_audio)
	if _graph_state_machine.text.is_connected(_on_text):
		_graph_state_machine.text.disconnect(_on_text)
	if _graph_state_machine.location.is_connected(_on_location):
		_graph_state_machine.location.disconnect(_on_location)
	if _graph_state_machine.scene.is_connected(_on_scene):
		_graph_state_machine.scene.disconnect(_on_scene)
	if _graph_state_machine.end.is_connected(_on_end):
		_graph_state_machine.end.disconnect(_on_end)


## Saves the current game state (history + context snapshot) to disk.
## Call this from your game UI (e.g. a Save button or pause menu).
func save_game() -> Error:
	if not ANgin.History:
		return ERR_UNCONFIGURED
	ANgin.History.set_chapter_index(
		ANgin.ChapterManager.current_index if ANgin.ChapterManager else 0
	)
	return ANgin.History.save()


## Loads a previously saved game. Returns true on success.
## Restores context from the save snapshot and replays connections to restore
## graph position. Call this from your game UI (e.g. a Continue button).
func load_game() -> bool:
	if not ANgin.History or not ANgin.History.has_save():
		return false
	var err: Error = ANgin.History.load()
	if err != OK:
		return false
	if not _load_chapter_and_graph_from_save(ANgin.History.get_chapter_index()):
		return false
	_restore_saved_context()
	_replay_save_into_state_machine()
	ANginLog.info(
		[
			(
				"ANginRuntime2D: Game loaded from history (%d connections)"
				% ANgin.History.get_connection_count()
			)
		]
	)
	return true


func _load_chapter_and_graph_from_save(saved_chapter_index: int) -> bool:
	if ANgin.ChapterManager:
		ANgin.ChapterManager.load_chapter_by_index(saved_chapter_index)
	if not ANgin.ChapterManager or not ANgin.ChapterManager.current:
		return false
	_graph_definition = ANgin.ChapterManager.current.read(
		ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition.IDENTIFIER
	)
	return _graph_definition != null


func _restore_saved_context() -> void:
	if not ANgin.ChapterManager:
		return
	(
		ANgin
		. ChapterManager
		. initialize_runtime_context(
			{
				"context": ANgin.History.load_stored_context(),
				"internal_context": ANgin.History.load_stored_internal_context(),
			}
		)
	)


func _replay_save_into_state_machine() -> void:
	_graph_state_machine = ANginGraphStateMachine.new(_graph_definition)
	if _interaction_controller:
		_interaction_controller.set_graph_state_machine(_graph_state_machine)
	ANgin.Runtime = _graph_state_machine
	AudioController.start_default_bgm()
	var replay: ANginHistoryReplay = ANginHistoryReplay.new()
	replay.replay_into(_graph_state_machine, _graph_definition, ANgin.History.get_connections())
	_connect_state_machine_signals()
	_graph_state_machine.refresh()


func continue_current_passage() -> void:
	_on_text_passage_continued()


func select_choice(choice_index: int) -> void:
	_on_audio_choice_selected(choice_index)


func select_topic(link_target: String) -> void:
	# Look up via registry so links from the text feed remain resolvable even
	# after the active passage has changed.
	var topic_entry: ANginRuntimeTopicEntry = _link_registry.get_entry(link_target)
	if not topic_entry or topic_entry.disabled:
		return

	# Persist visited state before rebuilding so the active panel immediately
	# shows the updated color.
	_mark_topic_visited(topic_entry)
	var owner: ANginPassageDefinition = _get_topic_owner_definition()
	if owner:
		_set_current_topic_entries(_build_topic_entries(owner))

	# Topic links are inspect-only by design: emit and let UI/integration decide.
	# No state-machine traversal and no history mutation happens here.
	topic_link_requested.emit(topic_entry, topic_entry.definition)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_topic_link_requested.emit(topic_entry, topic_entry.definition)


func skip_audio_passage() -> void:
	if not _current_audio_definition:
		return
	AudioController.stop_passage()
	_on_audio_passage_finished()


func replay_audio_passage() -> void:
	if not _current_audio_definition:
		return
	AudioController.replay_passage()


func get_audio_passage_playback_position() -> float:
	return AudioController.get_passage_playback_position() if AudioController else 0.0


func get_audio_passage_duration() -> float:
	return AudioController.get_passage_duration() if AudioController else 0.0


func get_current_location_definition() -> Variant:
	return _current_location_definition


func get_current_node_name() -> String:
	return _get_current_graph_node_name()


func get_current_scene_definition() -> ANginSceneDefinition:
	return _current_scene_definition


func get_current_text_definition() -> Variant:
	return _current_text_definition


func get_current_topic_entries() -> Array[ANginRuntimeTopicEntry]:
	return _current_topic_entries.duplicate()


func get_current_audio_definition() -> Variant:
	return _current_audio_definition


func get_current_choice_entries() -> Array[ANginRuntimeChoiceEntry]:
	var owner_definition: ANginPassageDefinition = _get_choice_owner_definition()
	if not owner_definition:
		return []

	var context: Dictionary = ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	var entries: Array[ANginRuntimeChoiceEntry] = []

	for choice_index: int in range(owner_definition.choice_definitions.size()):
		var choice_definition: ANginChoiceDefinition = owner_definition.get_choice(choice_index)
		if not choice_definition:
			continue

		var requirements_met: bool = choice_definition.check_requirements(context)
		if not requirements_met and not choice_definition.show_when_requirements_not_met:
			continue

		var choice_text: String = choice_definition.choice_text.strip_edges()
		if choice_text.is_empty():
			choice_text = "Choice %d" % [choice_index + 1]

		entries.append(
			ANginRuntimeChoiceEntry.new(
				choice_index,
				choice_text,
				not requirements_met and choice_definition.disable_when_requirements_not_met
			)
		)

	return entries


func _emit_location_reload_requested() -> void:
	location_reload_requested.emit()
	_refresh_runtime()


func _get_current_graph_node_name() -> String:
	if not _graph_state_machine:
		return ""
	return _graph_state_machine.get_current_node_name()


func _set_runtime_state(key: String, value: Variant) -> void:
	if not ANgin.ChapterManager:
		return
	ANgin.ChapterManager.set_runtime_state(key, value)
	_refresh_runtime()


func _refresh_runtime() -> void:
	if _debug_overlay:
		_debug_overlay.refresh()


func _on_interact(hotspot_definition: ANginHotspotDefinition) -> void:
	if _interaction_controller:
		await _interaction_controller.interact(hotspot_definition)


func _on_action(action_definition: ANginActionDefinition) -> void:
	action_started.emit(action_definition)
	_action_player.play(
		action_definition.animation_name,
		action_definition.library_name,
		-1,
		1.0,
		false,
		false,
		true
	)


func _on_location(location_definition: Variant) -> void:
	_reset_passage_ui()
	_current_location_definition = location_definition
	_current_scene_definition = null
	_pending_location_auto_advance = (
		location_definition.auto_advance if location_definition else false
	)
	ANginLog.info(["_on_location"])
	AudioController.on_location_changed(location_definition)
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_LOCATION, location_definition.resource_name
	)
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_NODE, _get_current_graph_node_name()
	)
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_SCENE, "")
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CHAPTER, ANgin.ChapterManager.get_chapter_name()
	)
	_emit_runtime_graph_node_changed()
	location_changed.emit(location_definition)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_location_changed.emit(location_definition)
	ANginLog.info(["about to play animation"])
	var transition_action: ANginActionDefinition = (
		_interaction_controller.consume_transition_action() if _interaction_controller else null
	)
	_play_location_transition(transition_action)


func _play_location_transition(transition_action: ANginActionDefinition) -> void:
	if transition_action and transition_action.is_defined():
		_action_player.play(
			transition_action.animation_name,
			transition_action.library_name,
			-1,
			1.0,
			false,
			true,
			true
		)
		return

	var library: StringName = ANIMATION_DEFAULT_LIBRARY
	var animation: StringName = ANIMATION_DEFAULT_TRANSITION
	if ANgin.GameDefinition:
		if not ANgin.GameDefinition.stage_default_transition_library.is_empty():
			library = ANgin.GameDefinition.stage_default_transition_library
		if not ANgin.GameDefinition.stage_default_transition_animation.is_empty():
			animation = ANgin.GameDefinition.stage_default_transition_animation

	_action_player.play(animation, library, -1, 1.0, false, true, true)


func _on_scene(scene_definition: ANginSceneDefinition) -> void:
	_reset_passage_ui()
	_current_location_definition = null
	_current_scene_definition = scene_definition
	AudioController.on_scene_changed()
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_NODE, _get_current_graph_node_name()
	)
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_LOCATION, "")
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_SCENE, scene_definition.resource_name
	)
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CHAPTER, ANgin.ChapterManager.get_chapter_name()
	)
	_emit_runtime_graph_node_changed()
	scene_changed.emit(scene_definition)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_scene_changed.emit(scene_definition)


func _on_end(end_definition: ANginEndDefinition) -> void:
	_reset_passage_ui()
	var target_chapter_index: int = end_definition.get_target_chapter_index()
	ANgin.ChapterManager.load_chapter_by_index(target_chapter_index)
	# Reset history for the new chapter so saves reflect the current chapter.
	if ANgin.History:
		ANgin.History.reset_chapter(target_chapter_index)
		ANgin.History.save()
	_disconnect_state_machine_signals()
	_init_chapter()


func _on_audio(audio_definition: Variant) -> void:
	if not audio_definition or not audio_definition is ANginAudioPassageDefinition:
		return
	_reset_passage_ui()
	_current_audio_definition = audio_definition
	_current_scene_definition = null
	_apply_runtime_effects(audio_definition.enter_effect_definitions)
	AudioController.play_passage(audio_definition.audio_stream)
	if audio_definition.bgm_stream:
		AudioController.on_passage_bgm_changed(audio_definition.bgm_stream)
	_set_current_topic_entries(_build_topic_entries(audio_definition))
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_NODE, _get_current_graph_node_name()
	)
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_LOCATION, "")
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_SCENE, "")
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CHAPTER, ANgin.ChapterManager.get_chapter_name()
	)
	_emit_runtime_graph_node_changed()
	audio_passage_requested.emit(audio_definition)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_audio_passage_requested.emit(audio_definition)


func _on_text(text_definition: Variant) -> void:
	if not text_definition or not text_definition is ANginTextPassageDefinition:
		return
	_reset_passage_ui()
	_current_text_definition = text_definition
	_current_scene_definition = null
	_apply_runtime_effects(text_definition.enter_effect_definitions)
	if text_definition.bgm_stream:
		AudioController.on_passage_bgm_changed(text_definition.bgm_stream)
	_set_current_topic_entries(_build_topic_entries(text_definition))
	text_passage_requested.emit(text_definition)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_text_passage_requested.emit(text_definition)
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_NODE, _get_current_graph_node_name()
	)
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_LOCATION, "")
	_set_runtime_state(ANginChapterManager.RUNTIME_STATE_KEY_CURRENT_SCENE, "")
	_set_runtime_state(
		ANginChapterManager.RUNTIME_STATE_KEY_CHAPTER, ANgin.ChapterManager.get_chapter_name()
	)
	_emit_runtime_graph_node_changed()


func _on_audio_passage_finished() -> void:
	if not _current_audio_definition:
		return
	_apply_runtime_effects(_current_audio_definition.finished_effect_definitions)
	_show_choices_or_advance(_current_audio_definition.choice_definitions)


func _on_text_passage_continued() -> void:
	if not _current_text_definition:
		return
	_set_current_topic_entries([])
	_hide_text_passage()
	_apply_runtime_effects(_current_text_definition.finished_effect_definitions)
	_show_choices_or_advance(_current_text_definition.choice_definitions)


func _on_action_finished_before_ignore(_animation_name: StringName) -> void:
	transition_first_finished.emit()
	var loc: Node = ui_root.get_current_location_node() if ui_root else null
	ANgin.IntegrationRegistry.runtime_init_all(loc)
	if _pending_location_auto_advance:
		_pending_location_auto_advance = false
		call_deferred("_advance_after_location_transition")


func _on_action_finished_after_ignore(_animation_name: StringName) -> void:
	if _interaction_controller:
		_interaction_controller.clear_transition_action()
	_graph_state_machine.next()


func _advance_after_location_transition() -> void:
	if not _graph_state_machine:
		return
	_graph_state_machine.next()


func _on_integration_initialized(data: Variant, _signal_name: StringName) -> void:
	ANginLog.info([data])
	_emit_location_reload_requested()


func _on_runtime_context_changed(
	_path: Array[String], _old_value: Variant, _new_value: Variant
) -> void:
	if _current_topic_owner_definition:
		_set_current_topic_entries(_build_topic_entries(_current_topic_owner_definition))
	_refresh_runtime()


func _set_current_topic_entries(topic_entries: Array[ANginRuntimeTopicEntry]) -> void:
	_current_topic_entries = topic_entries
	_current_topic_owner_definition = _get_topic_owner_definition()
	topic_links_updated.emit(_current_topic_entries)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_topic_links_updated.emit(_current_topic_entries)


func _build_topic_entries(
	passage_definition: ANginPassageDefinition
) -> Array[ANginRuntimeTopicEntry]:
	var result: Array[ANginRuntimeTopicEntry] = []
	if not passage_definition:
		return result

	var context: Dictionary = ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}

	for topic_index: int in range(passage_definition.topic_link_definitions.size()):
		var topic_definition: ANginTopicLinkDefinition = passage_definition.get_topic_link(
			topic_index
		)
		var entry: ANginRuntimeTopicEntry = ANginRuntimeTopicEntry.new(
			topic_index, topic_definition
		)
		if not topic_definition:
			entry.disabled = true
			entry.disabled_reason = "Invalid topic definition"
			result.append(entry)
			continue

		_resolve_topic_entry(entry, topic_definition, context)
		_restore_visited_state(entry)
		result.append(entry)

	_link_registry.register_all(result)
	return result


func _resolve_topic_entry(
	entry: ANginRuntimeTopicEntry, topic_definition: ANginTopicLinkDefinition, context: Dictionary
) -> void:
	if not entry.is_external and _graph_state_machine:
		# Single inspect_node call provides both target refs and requirements_met.
		var inspected: ANginNodeInspectionResult = _graph_state_machine.inspect_node(
			entry.node_name, 0
		)
		entry.target_node_definition = inspected.node_definition
		entry.target_passage_definition = inspected.passage_definition
		entry.target_text_definition = inspected.text_definition
		entry.target_audio_definition = inspected.audio_definition
		if not entry.target_node_definition:
			_disable_entry_unresolved(entry, topic_definition)
			return
		if entry.target_passage_definition and not inspected.requirements_met:
			entry.disabled = true
			entry.disabled_reason = "Requirements not met"
		return

	var resolution: ANginTopicResolutionResult = ANginTopicLinkUtilities.resolve_topic_target(
		_graph_definition, entry.chapter_name, entry.node_name, entry.is_external
	)
	entry.target_node_definition = resolution.node_definition
	entry.target_text_definition = ANginTopicLinkUtilities.get_text_passage_definition(
		resolution.node_definition
	)
	entry.target_audio_definition = ANginTopicLinkUtilities.get_audio_passage_definition(
		resolution.node_definition
	)
	entry.target_passage_definition = ANginTopicLinkUtilities.get_primary_passage_definition(
		resolution.node_definition
	)
	if not entry.target_node_definition:
		_disable_entry_unresolved(entry, topic_definition)
		return
	if entry.target_passage_definition:
		var requirements_met: bool = entry.target_passage_definition.check_requirements(context)
		if not requirements_met:
			entry.disabled = true
			entry.disabled_reason = "Requirements not met"


func _disable_entry_unresolved(
	entry: ANginRuntimeTopicEntry, topic_definition: ANginTopicLinkDefinition
) -> void:
	entry.disabled = true
	entry.disabled_reason = (
		topic_definition.unresolved_reason
		if not topic_definition.unresolved_reason.is_empty()
		else "Target node not found"
	)


## Reads the visited state for [entry] from the internal context and sets
## entry.visited accordingly. Called after every entry build so the state
## persists across passage transitions and save/load.
func _restore_visited_state(entry: ANginRuntimeTopicEntry) -> void:
	if not ANgin.ChapterManager or entry.node_name == &"":
		return
	var key: String = ANginTopicLinkUtilities.visited_key_for(
		entry.chapter_name, entry.node_name, entry.is_external
	)
	entry.visited = (
		ANgin.ChapterManager.get_internal_context_value(
			[ANginTopicLinkUtilities.VISITED_CONTEXT_KEY, key]
		)
		== true
	)


## Persists visited state for [entry] into the internal context.
func _mark_topic_visited(entry: ANginRuntimeTopicEntry) -> void:
	if not ANgin.ChapterManager or entry.node_name == &"":
		return
	var key: String = ANginTopicLinkUtilities.visited_key_for(
		entry.chapter_name, entry.node_name, entry.is_external
	)
	ANgin.ChapterManager.set_internal_context_value(
		[ANginTopicLinkUtilities.VISITED_CONTEXT_KEY, key], true
	)


func _on_audio_choice_selected(choice_index: int) -> void:
	if not _graph_state_machine:
		return
	var owner_definition: ANginPassageDefinition = _get_choice_owner_definition()
	if not owner_definition:
		return
	var choice_definition: ANginChoiceDefinition = owner_definition.get_choice(choice_index)
	if not choice_definition:
		return

	var requirements_met: bool = choice_definition.check_requirements(
		ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	)
	var effect_definitions: Array[ANginEffectDefinition] = (
		choice_definition.success_effect_definitions
		if requirements_met
		else choice_definition.fail_effect_definitions
	)
	var connection: ANginGraphConnection = _get_choice_connection(
		choice_index, requirements_met, owner_definition.has_direct_output_port
	)
	if not connection:
		connection = _get_passage_direct_output_connection()
	if not connection:
		_warn_missing_choice_connection(requirements_met, choice_index)
		return

	_apply_runtime_effects(effect_definitions)
	# Record this player decision before advancing.
	if ANgin.History:
		ANgin.History.record(connection)
		ANgin.History.save()
	_reset_passage_ui()
	_graph_state_machine.next(connection)


func _warn_missing_choice_connection(requirements_met: bool, choice_index: int) -> void:
	var outcome: String = "success" if requirements_met else "fail"
	(
		ANginLog
		. warn(
			[
				(
					"ANginRuntime2D: No %s or fallback connection configured for passage choice %d on node '%s'"
					% [outcome, choice_index, _get_current_graph_node_name()]
				)
			]
		)
	)


func _reset_passage_ui() -> void:
	_current_audio_definition = null
	_current_text_definition = null
	_current_topic_owner_definition = null
	_set_current_topic_entries([])
	_hide_choice_view()
	_hide_text_passage()


func _hide_choice_view() -> void:
	choices_cleared.emit()
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choices_cleared.emit()


func _hide_text_passage() -> void:
	text_passage_closed.emit()
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_text_passage_closed.emit()


func _get_choice_owner_definition():
	if _current_audio_definition:
		return _current_audio_definition
	return _current_text_definition


func _get_topic_owner_definition() -> ANginPassageDefinition:
	if _current_text_definition:
		return _current_text_definition
	if _current_audio_definition:
		return _current_audio_definition
	return null


func _show_choices_or_advance(choice_definitions: Array) -> void:
	if choice_definitions.is_empty():
		var direct_connection: ANginGraphConnection = _get_passage_direct_output_connection()
		_reset_passage_ui()
		if _graph_state_machine:
			_graph_state_machine.next(direct_connection)
		return
	if _try_auto_advance_blocked_choice(choice_definitions):
		return
	_hide_choice_view()
	var choice_entries: Array[ANginRuntimeChoiceEntry] = get_current_choice_entries()
	choices_updated.emit(choice_entries)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choices_updated.emit(choice_entries)


func _apply_runtime_effects(effect_definitions: Array[ANginEffectDefinition]) -> void:
	if not _interaction_controller:
		return
	_interaction_controller.apply_effect_definitions(effect_definitions, false)


func _get_choice_connection(
	choice_index: int, requirements_met: bool, has_direct_output_port: bool
) -> ANginGraphConnection:
	if not _graph_definition:
		return null
	var port_index: int = (
		ANginAudioPassageDefinition.get_choice_success_port(choice_index, has_direct_output_port)
		if _current_audio_definition and requirements_met
		else ANginAudioPassageDefinition.get_choice_fail_port(choice_index, has_direct_output_port)
	)
	if _current_text_definition:
		port_index = (
			ANginTextPassageDefinition.get_choice_success_port(choice_index, has_direct_output_port)
			if requirements_met
			else ANginTextPassageDefinition.get_choice_fail_port(
				choice_index, has_direct_output_port
			)
		)
	return _graph_definition.get_first_exit_connection(_get_current_graph_node_name(), port_index)


func _get_passage_direct_output_connection() -> ANginGraphConnection:
	if not _graph_definition:
		return null
	return _graph_definition.get_first_exit_connection(
		_get_current_graph_node_name(), ANginAudioPassageDefinition.DIRECT_OUTPUT_PORT_INDEX
	)


func _try_auto_advance_blocked_choice(choice_definitions: Array) -> bool:
	var owner_definition: ANginPassageDefinition = _get_choice_owner_definition()
	if not owner_definition or not _graph_state_machine:
		return false

	var context: Dictionary = ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	var classified: Dictionary = _classify_choice_selectability(
		choice_definitions, owner_definition, context
	)
	if classified["selectable"] > 0:
		return false

	var blocked_indices: Array[int] = classified["blocked"]
	if (
		blocked_indices.size() == 1
		and _try_advance_single_blocked_fail(blocked_indices[0], owner_definition)
	):
		return true

	var fallback_connection: ANginGraphConnection = _get_passage_direct_output_connection()
	if fallback_connection:
		_reset_passage_ui()
		_graph_state_machine.next(fallback_connection)
		return true

	(
		ANginLog
		. warn(
			[
				(
					"ANginRuntime2D: No selectable passage choices and no fail/fallback route configured on node '%s'"
					% _get_current_graph_node_name()
				)
			]
		)
	)
	return false


func _classify_choice_selectability(
	choice_definitions: Array, owner_definition: ANginPassageDefinition, context: Dictionary
) -> Dictionary:
	var selectable: int = 0
	var blocked: Array[int] = []
	for choice_index: int in range(choice_definitions.size()):
		var choice_definition: ANginChoiceDefinition = owner_definition.get_choice(choice_index)
		if not choice_definition:
			continue
		if choice_definition.check_requirements(context):
			selectable += 1
			continue
		var remains_selectable: bool = (
			choice_definition.show_when_requirements_not_met
			and not choice_definition.disable_when_requirements_not_met
		)
		if remains_selectable:
			selectable += 1
		else:
			blocked.append(choice_index)
	return {"selectable": selectable, "blocked": blocked}


func _try_advance_single_blocked_fail(
	blocked_index: int, owner_definition: ANginPassageDefinition
) -> bool:
	var fail_connection: ANginGraphConnection = _get_choice_connection(
		blocked_index, false, owner_definition.has_direct_output_port
	)
	if not fail_connection:
		return false
	var choice_definition: ANginChoiceDefinition = owner_definition.get_choice(blocked_index)
	if choice_definition:
		_apply_runtime_effects(choice_definition.fail_effect_definitions)
	_reset_passage_ui()
	_graph_state_machine.next(fail_connection)
	return true


func _emit_runtime_graph_node_changed() -> void:
	var node_name: String = _get_current_graph_node_name()
	graph_node_changed.emit(node_name)
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_graph_node_changed.emit(node_name)
