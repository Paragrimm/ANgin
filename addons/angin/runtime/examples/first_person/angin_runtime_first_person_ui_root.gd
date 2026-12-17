class_name ANginRuntimeFirstPersonUiRoot
extends ANginRuntimeUiRoot
## Demo First Person UI Root
##
## Minimal presentation layer for Myst-style first-person adventures.
## Provides shader-based location transitions and hotspot support.
## Use this as a starting point for your own first-person game UI.

#region Internal types

const BACKGROUND_CURRENT_NAME: StringName = &"Background_Current"
const BACKGROUND_PREVIOUS_NAME: StringName = &"Background_Previous"

#endregion

#region Internal state

var _current_location: ANginLocation
var _previous_location: ANginLocation

#endregion

#region Setup


func _init() -> void:
	# Name must match the node name in first_person_runtime.tscn so that the
	# parent's ui_root = NodePath("FirstPersonUiRoot") export resolves correctly
	# during scene loading, before scene properties are applied to children.
	name = "FirstPersonUiRoot"
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	# Base self-registration covers a missing `ui_root` export (runs before the
	# parent runtime's _ready()).
	super._ready()

	# Background_Previous and Background_Current are direct children so the
	# AnimationPlayer (also a child) can resolve their track paths via root_node.
	_previous_location = ANginLocation.new()
	_previous_location.name = BACKGROUND_PREVIOUS_NAME
	_previous_location.visible = false
	add_child(_previous_location)

	_current_location = ANginLocation.new()
	_current_location.name = BACKGROUND_CURRENT_NAME
	add_child(_current_location)


#endregion

#region Public API — ANginRuntimeUiRoot overrides


## Returns the active ANginLocation for hotspot and overlay management.
func get_current_location_node() -> Node:
	return _current_location


#endregion

#region Signal handlers — location and scene


func _on_runtime_location_changed(location_definition: ANginLocationDefinition) -> void:
	var previous_definition: Variant = _current_location.definition

	# Hotspots of the outgoing location must be removed immediately so they
	# cannot be clicked while the new background is fading in.
	_current_location.clear_hotspots()

	_current_location.definition = location_definition
	_current_location.visible = true

	var action_player: ANginActionPlayer = runtime.get_action_player() if runtime else null
	_current_location.add_overlays(action_player)

	if previous_definition:
		_previous_location.definition = previous_definition
		_previous_location.visible = true
	else:
		_previous_location.visible = false

	_previous_location.finalize_shader()
	_current_location.reset_shader()


func _on_runtime_location_reload_requested() -> void:
	var action_player: ANginActionPlayer = runtime.get_action_player() if runtime else null
	_current_location.add_hotspots()
	_current_location.add_overlays(action_player)


func _on_runtime_transition_first_finished() -> void:
	_previous_location.visible = false


func _on_runtime_scene_changed(scene_definition: ANginSceneDefinition) -> void:
	_current_location.visible = false
	_previous_location.visible = false
	var scene: Node = scene_definition.scene.instantiate()
	scene.name = scene_definition.resource_name
	add_child(scene)


#endregion

#region Signal handlers — actions


func _on_runtime_action_started(_action_definition: ANginActionDefinition) -> void:
	_current_location.clear_hotspots()

#endregion
