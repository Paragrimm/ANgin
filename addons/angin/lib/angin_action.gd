@tool
class_name ANginAction
extends RefCounted
## ANgin Action
##
## Library class for actions

const IDENTIFIER: StringName = "ANginAction"
const ANIMATION_LIBRARY_PATH_MAP: Dictionary[StringName, String] = {
	"Transition": "res://addons/angin/animation_libraries/angin_transition_library.res",
	"Overlay": "res://addons/angin/animation_libraries/angin_overlay_library.res",
}
const ANIMATION_PREFIX: String = "ANgin"
const NODE_TITLE: String = "Action"
const SEPARATOR: String = "_"

static var animation_library_map: Dictionary[StringName, AnimationLibrary]:
	get():
		return _get_angin_animation_library_map()

static func _get_angin_animation_library_map() -> Dictionary[StringName, AnimationLibrary]:
	var animation_library_map: Dictionary[StringName, AnimationLibrary] = {}
	for key: StringName in ANIMATION_LIBRARY_PATH_MAP:
		var path: String = ANIMATION_LIBRARY_PATH_MAP[key]
		var resource: Resource = load(path)
		if not resource is AnimationLibrary: continue
		if resource.resource_name.is_empty():
			resource.resource_name = key
		animation_library_map[key] = resource as AnimationLibrary
	return animation_library_map

static func get_animation_name(name: StringName, library_name: StringName = &"") -> StringName:
	if library_name.is_empty():
		return name
	else:
		return "%s/%s" % [animation_library_map[library_name].resource_name, name]

static func add_angin_animation_libraries(animation_player: AnimationPlayer) -> void:
	for key: StringName in animation_library_map:
		var animation_library: AnimationLibrary = animation_library_map[key]
		animation_player.add_animation_library(animation_library.resource_name, animation_library)
