@tool
class_name ANginGameTypeConfig
extends Resource
## ANgin Game Type Config
##
## Configuration for a single game type.
## Defines ID, label, icons and the associated GameTypeDefinition script.

## Unique ID (replaces enum value)
## Examples: "first_person_2d", "point_and_click_2d", "visual_novel_2d"
@export var id: StringName = &""

## Display name in the UI
@export var label: String = ""

## Icon (PNG, recommended 64x64)
@export var icon_png: Texture2D

## Icon (SVG, for scalable display)
@export var icon_svg: Texture2D

## The associated GameTypeDefinition script
## e.g. ANginFirstPersonDefinition, ANginVisualNovelDefinition
@export var definition_script: GDScript


func _init(
	p_id: StringName = &"",
	p_label: String = "",
	p_icon_png: Texture2D = null,
	p_icon_svg: Texture2D = null,
	p_definition_script: GDScript = null
) -> void:
	id = p_id
	label = p_label
	icon_png = p_icon_png
	icon_svg = p_icon_svg
	definition_script = p_definition_script


## Checks if this configuration is valid
func is_valid() -> bool:
	return not id.is_empty() and not label.is_empty()


## Creates an instance of the GameTypeDefinition
func create_definition_instance() -> ANginGameTypeDefinition:
	if not definition_script:
		return null
	return definition_script.new() as ANginGameTypeDefinition
