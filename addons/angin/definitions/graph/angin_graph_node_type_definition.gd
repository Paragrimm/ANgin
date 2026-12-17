@tool
class_name ANginGraphNodeTypeDefinition
extends Resource
## Definition for a single GraphNode type
##
## Defines the mapping between an ID, display name, GraphNode script,
## and optional GameTypeDefinition.

## Unique ID (replaces enum value)
## Examples: "start", "action", "first_person_2d", "visual_novel_2d"
@export var id: StringName = &""

## Display name in the UI (e.g., in the graph context menu)
@export var display_name: String = ""

## The GDScript for the GraphNode
## Must inherit from ANginGraphNode
@export var node_script: GDScript

## Optional GameTypeDefinition (only relevant for location types)
## e.g., ANginFirstPersonDefinition, ANginVisualNovelDefinition
@export var game_type_definition: ANginGameTypeDefinition

## Default title for new nodes of this type
## Use "#" as placeholder for a sequential number
@export var default_title: String = ""

@export var color: Color


func _init(
	p_id: StringName = &"",
	p_display_name: String = "",
	p_node_script: GDScript = null,
	p_game_type_definition: ANginGameTypeDefinition = null,
	p_default_title: String = "",
	p_color: Color = Color.BLACK
) -> void:
	id = p_id
	display_name = p_display_name
	node_script = p_node_script
	game_type_definition = p_game_type_definition
	default_title = p_default_title
	color = p_color


## Generates the title for a new node with sequential number
func get_title(count: int) -> String:
	if default_title.is_empty():
		return display_name
	return default_title.replace("#", str(count))


## Checks if this definition is valid
func is_valid() -> bool:
	return not id.is_empty() and node_script != null
