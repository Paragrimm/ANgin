@tool
class_name ANginSignalBus
extends RefCounted
## ANgin Signal Bus
##
## Provides signals to enable communication across the whole addon

# Editor Signals - Chapter Management
signal editor_chapter_loaded
signal editor_chapter_unloaded
signal editor_chapters_changed
signal editor_start_chapter_changed

# Editor Signals - Game Definition (global)
signal editor_game_definition_initialized
signal editor_game_definition_context_changed
signal editor_game_definition_internal_context_changed

signal editor_dock_added(dock_state)
signal editor_dock_removed(dock_state)

signal editor_location_texture

signal editor_overlay_order_changed
signal editor_overlay_removed
signal editor_overlay_added

signal editor_graph_activated
signal editor_graph_node_selected(graph_node: ANginGraphNode)

signal editor_graph_inspector_node_type_added
signal editor_graph_inspector_node_type_removed
signal editor_graph_node_reload_titles
signal editor_graph_node_changed
signal editor_graph_node_added
## Emitted by ANginTopicLinkUtilities when topic links change and a passage
## graph node needs to rebuild its UI. Listened to by ANginPassageGraphNode.
signal editor_passage_node_ui_invalidated(node_definition: ANginGraphNodeDefinition)

signal editor_tree_initialized
signal editor_tree_category_added(tree_item: TreeItem, category: String)
signal editor_tree_category_selected(tree_item: TreeItem, category: String)
signal editor_tree_category_item_selected(tree_item: TreeItem)
signal editor_tree_item_removed
signal editor_tree_location_added(tree_item: TreeItem)

signal editor_hotspot_inspector_initialized
signal editor_hotspot_inspector_item_edited(hotspot_definition: ANginHotspotDefinition)

# Runtime Signals
signal interact_hotspot
signal runtime_hotspot_mouse_entered(hotspot_definition: ANginHotspotDefinition)
signal runtime_hotspot_mouse_exited(hotspot_definition: ANginHotspotDefinition)
signal runtime_context_changed(path: Array[String], old_value: Variant, new_value: Variant)
signal runtime_graph_node_changed(node_name: String)
signal runtime_location_changed(location_definition: Variant)
signal runtime_scene_changed(scene_definition: ANginSceneDefinition)
signal runtime_audio_passage_requested(audio_definition: Variant)
signal runtime_text_passage_requested(text_definition: Variant)
signal runtime_text_passage_closed
signal runtime_topic_links_updated(topic_entries: Array[ANginRuntimeTopicEntry])
signal runtime_topic_link_requested(topic_entry: ANginRuntimeTopicEntry, topic_definition: Variant)
signal runtime_choices_updated(choice_entries: Array[ANginRuntimeChoiceEntry])
signal runtime_choices_cleared
signal runtime_choice_mouse_entered
signal runtime_choice_mouse_exited
signal runtime_choice_pressed
signal integration_initialized(data: Variant, signal_name: StringName)


func connect_if(signal_name: String, callable: Callable, flags: int = 0) -> void:
	if callable.is_null() or not callable.is_valid():
		return
	if not is_connected(signal_name, callable):
		connect(signal_name, callable, flags)


func disconnect_if(signal_name: String, callable: Callable) -> void:
	if callable.is_null() or not callable.is_valid():
		return
	if is_connected(signal_name, callable):
		disconnect(signal_name, callable)
