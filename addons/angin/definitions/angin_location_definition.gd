@tool
class_name ANginLocationDefinition
extends ANginDefinition
## ANgin Location Definition
##
## Defines the location in a game
## Can be a direction of a position in a first person adventure or a whole screen in a point & click adventure

const IDENTIFIER: String = "ANginLocationDefinition"
const HOTSPOT_DEFINITION_SCRIPT_PATH := "res://addons/angin/definitions/angin_hotspot_definition.gd"
const OVERLAY_DEFINITION_SCRIPT_PATH := "res://addons/angin/definitions/angin_overlay_definition_2d.gd"

@export var image: Texture
@export var bgm_stream: AudioStream
@export var on_reached_script: GDScript
@export var auto_advance: bool
@export var hotspot_definitions: Array[Resource] = []
@export var overlay_definitions: Array[Resource] = []
@export var custom_definitions: Dictionary[StringName, Resource] = {}

# Hotspots


func get_hotspot(index: int = 0):
	if (
		hotspot_definitions.is_empty()
		or index < 0
		or ANginUtilities.is_out_of_bounds(hotspot_definitions, index)
	):
		return null
	return hotspot_definitions[index]


func add_hotspot(name: StringName):
	var index: int = hotspot_definitions.find_custom(
		func(hotspot_definition: Resource): return hotspot_definition.resource_name == name
	)
	if index > -1:
		return hotspot_definitions[index]
	var hotspot_script: GDScript = load(HOTSPOT_DEFINITION_SCRIPT_PATH)
	if not hotspot_script:
		return null
	var hotspot_definition = hotspot_script.new()
	hotspot_definition.resource_name = name
	hotspot_definitions.append(hotspot_definition)
	return hotspot_definition


func remove_hotspot(index: int) -> void:
	if index <= -1:
		return
	hotspot_definitions.remove_at(index)


# Overlays


func add_overlay(name: StringName, texture: Texture):
	var index: int = overlay_definitions.find_custom(
		func(overlay_definition: Resource): return overlay_definition.resource_name == name
	)
	if index > -1:
		return overlay_definitions[index]
	var overlay_script: GDScript = load(OVERLAY_DEFINITION_SCRIPT_PATH)
	if not overlay_script:
		return null
	var overlay_definition = overlay_script.new()
	overlay_definition.resource_name = name
	overlay_definition.image = texture
	overlay_definitions.append(overlay_definition)
	return overlay_definition


func remove_overlay(index: int) -> void:
	if index <= -1 or ANginUtilities.is_out_of_bounds(overlay_definitions, index):
		return
	overlay_definitions.remove_at(index)


func set_cursor(index: int, icon: Texture2D):
	var hotspot: ANginHotspotDefinition = get_hotspot(index)
	if not hotspot:
		return
	hotspot.cursor = icon
	ANginUtilities.save(self)
