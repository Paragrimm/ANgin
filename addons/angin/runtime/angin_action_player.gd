class_name ANginActionPlayer
extends RefCounted
## ANgin Action Player
##
## Container node for ANgin actions. It's intended that only AnimationPlayers are children of this container node.

const OVERLAY_IDENTIFIER: String = "OVERLAY_PLACEHOLDER"
const TEMP_ANIMATION_LIBRARY_NAME: String = "angin_temp_overlay_animations"

signal action_finished_before_ignore
signal action_finished_after_ignore
signal overlay_action_finished(overlay_name: StringName, animation_name: StringName)

var _reference_node: Node
var _delete_players: Array[Node] = []
var _ignore: Array[StringName] = []
var _active_overlay_actions: Dictionary[StringName, Dictionary] = {}

# Overrides


func _init(node: Node) -> void:
	_reference_node = node


# Public


func play(
	name: StringName,
	animation_library_name: StringName,
	custom_blend: float,
	custom_speed: float,
	from_end: bool,
	ignore: bool,
	auto_remove_ignore: bool
) -> void:
	ANginLog.info(["play"], 1)
	var animation_player: ANginAnimationPlayer = _create_or_get_player(name, animation_library_name)
	ANginLog.info([animation_player], 1)
	var full_animation_name: StringName = ANginAction.get_animation_name(
		name, animation_library_name
	)
	if ignore:
		add_ignore(name, animation_library_name)
		if auto_remove_ignore:
			animation_player.animation_finished.connect(
				_on_auto_remove_ignore.bind(full_animation_name, name, animation_library_name),
				CONNECT_ONE_SHOT
			)
	animation_player.play(full_animation_name, custom_blend, custom_speed, from_end)
	_cleanup()


func play_as_overlay(
	overlay: Control,
	overlay_definition: ANginOverlayDefinition,
	custom_blend: float = -1,
	custom_speed: float = 1.0,
	from_end: bool = false
) -> void:
	if not overlay_definition or not overlay_definition.action_definition:
		return
	play_action_on_overlay(
		overlay, overlay_definition.action_definition, custom_blend, custom_speed, from_end
	)


func play_action_on_overlay(
	overlay: Control,
	action_definition: ANginActionDefinition,
	custom_blend: float = -1,
	custom_speed: float = 1.0,
	from_end: bool = false
) -> bool:
	if not overlay or not action_definition or not action_definition.is_defined():
		return false
	var animation_player: ANginAnimationPlayer = _create_or_get_player(
		action_definition.animation_name, action_definition.library_name, false
	)
	var animation_name: String = ANginAction.get_animation_name(
		action_definition.animation_name, action_definition.library_name
	)

	var animation: Animation = _get_overlay_animation(overlay, animation_player, animation_name)
	if not animation:
		_cleanup()
		return false

	var animation_library: AnimationLibrary = _get_temp_animation_library(animation_player)
	_add_overlay_animation_to_temp(action_definition.animation_name, animation_library, animation)

	animation_player.play(
		"%s/%s" % [TEMP_ANIMATION_LIBRARY_NAME, action_definition.animation_name],
		custom_blend,
		custom_speed,
		from_end
	)
	var overlay_name: StringName = StringName(overlay.name)
	_active_overlay_actions[overlay_name] = {
		"animation_player": animation_player,
		"animation_library": animation_library,
		"short_name": action_definition.animation_name,
	}
	animation_player.animation_finished.connect(
		func(animation_name: StringName):
			_on_overlay_action_finished(overlay_name, animation_library, animation_name),
		CONNECT_ONE_SHOT
	)
	_cleanup()
	return true


func skip_overlay_action(overlay_name: StringName) -> bool:
	if not _active_overlay_actions.has(overlay_name):
		return false
	var state: Dictionary = _active_overlay_actions[overlay_name]
	var animation_player: ANginAnimationPlayer = state.get("animation_player")
	var animation_library: AnimationLibrary = state.get("animation_library")
	var short_name: StringName = state.get("short_name", &"")

	if animation_player and is_instance_valid(animation_player):
		if animation_player.is_playing():
			var current_animation: StringName = animation_player.current_animation
			if not current_animation.is_empty():
				var animation: Animation = animation_player.get_animation(current_animation)
				if animation:
					animation_player.seek(animation.length, true)
			# Keep the end state so skip behaves like "jump to animation end".
			animation_player.stop(true)

	if (
		animation_library
		and not short_name.is_empty()
		and animation_library.has_animation(short_name)
	):
		animation_library.remove_animation(short_name)

	_active_overlay_actions.erase(overlay_name)
	overlay_action_finished.emit(overlay_name, &"")
	return true


func add_ignore(animation_name: StringName, library_name: StringName = &"") -> void:
	ANginLog.info(["Add_Ignore: %s" % animation_name])
	var full_animation_name: StringName = ANginAction.get_animation_name(
		animation_name, library_name
	)
	if not _ignore.has(full_animation_name):
		_ignore.append(full_animation_name)


func remove_ignore(animation_name: StringName, library_name: StringName = &"") -> void:
	var full_animation_name: StringName = ANginAction.get_animation_name(
		animation_name, library_name
	)
	if _ignore.has(full_animation_name):
		_ignore.erase(full_animation_name)


# Private


func _on_auto_remove_ignore(
	animation_name: StringName,
	full_animation_name: StringName,
	name: StringName,
	animation_library_name: StringName
) -> void:
	if animation_name == full_animation_name:
		remove_ignore(name, animation_library_name)


func _create_or_get_player(
	name: StringName = &"", animation_library_name: StringName = &"", connect_finished: bool = true
) -> ANginAnimationPlayer:
	var animation_player: ANginAnimationPlayer
	for node: Node in _reference_node.get_children():
		if not node is ANginAnimationPlayer:
			continue
		if (node as ANginAnimationPlayer).is_playing():
			continue
		if not animation_player:
			animation_player = node as ANginAnimationPlayer
		else:
			_delete_players.append(node)
	if not animation_player:
		animation_player = ANginAnimationPlayer.new()
		animation_player.name = "%s_%s" % [name, Time.get_ticks_msec()]
		_reference_node.add_child(animation_player)
		# Use the absolute path so _update_caches can always resolve sibling tracks.
		animation_player.root_node = _reference_node.get_path()
	_ensure_animation_library(animation_player, animation_library_name)
	if (
		connect_finished
		and not animation_player.animation_finished.is_connected(_on_animation_finished)
	):
		animation_player.animation_finished.connect(_on_animation_finished, CONNECT_ONE_SHOT)
	return animation_player


func _ensure_animation_library(
	animation_player: ANginAnimationPlayer, animation_library_name: StringName = &""
) -> void:
	if (
		animation_library_name.is_empty()
		or animation_player.has_animation_library(animation_library_name)
	):
		return
	animation_player.add_animation_library(
		animation_library_name, ANginAction.animation_library_map[animation_library_name]
	)


func _get_overlay_animation(
	overlay: Control, animation_player: ANginAnimationPlayer, animation_name: String
) -> Animation:
	var source_animation: Animation = animation_player.get_animation(animation_name)
	if not source_animation:
		return null
	var animation: Animation = source_animation.duplicate()
	var animation_changed: bool = false
	for i: int in animation.get_track_count():
		var track_path: NodePath = animation.track_get_path(i)
		if not str(track_path).contains(OVERLAY_IDENTIFIER):
			continue
		track_path = str(track_path).replace(OVERLAY_IDENTIFIER, overlay.name)
		animation.track_set_path(i, track_path)
		animation_changed = true
	return animation if animation_changed else null


func _get_temp_animation_library(animation_player: ANginAnimationPlayer) -> AnimationLibrary:
	var animation_library: AnimationLibrary
	if animation_player.has_animation_library(TEMP_ANIMATION_LIBRARY_NAME):
		animation_library = animation_player.get_animation_library(TEMP_ANIMATION_LIBRARY_NAME)
	else:
		animation_library = AnimationLibrary.new()
		animation_player.add_animation_library(TEMP_ANIMATION_LIBRARY_NAME, animation_library)
	return animation_library


func _add_overlay_animation_to_temp(
	short_name: StringName, animation_library: AnimationLibrary, animation: Animation
) -> void:
	if animation_library.has_animation(short_name):
		animation_library.remove_animation(short_name)
	animation_library.add_animation(short_name, animation)


func _cleanup() -> void:
	for player: Node in _delete_players:
		player.name = "FREED"
		player.queue_free()
	_delete_players.clear()


func _on_animation_finished(animation_name: StringName) -> void:
	ANginLog.info(["_on_animation_finished: ", animation_name])
	action_finished_before_ignore.emit(animation_name)
	if _ignore.has(animation_name):
		ANginLog.info(["Animation ignored: ", animation_name])
		return
	ANginLog.info(["Emitting action_finished_after_ignore"])
	action_finished_after_ignore.emit(animation_name)


func _on_overlay_action_finished(
	overlay_name: StringName, animation_library: AnimationLibrary, animation_name: StringName
) -> void:
	var short_name: StringName = animation_name
	var animation_name_text: String = str(animation_name)
	if animation_name_text.contains("/"):
		short_name = StringName(animation_name_text.split("/")[-1])
	if animation_library and animation_library.has_animation(short_name):
		animation_library.remove_animation(short_name)
	if _active_overlay_actions.has(overlay_name):
		_active_overlay_actions.erase(overlay_name)
	overlay_action_finished.emit(overlay_name, animation_name)
