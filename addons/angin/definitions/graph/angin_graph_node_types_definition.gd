@tool
class_name ANginGraphNodeTypesDefinition
extends Resource
## Container for all GraphNode type definitions
##
## Loaded via ProjectSettings and contains all available
## GraphNode types for the graph editor.

# region Constants

## Preload the ANginGraphNodeTypeDefinition class to avoid circular dependency issues
const NodeTypeDefinition = preload(
	"res://addons/angin/definitions/graph/angin_graph_node_type_definition.gd"
)

## Known Node Type IDs for internal use
const NODE_TYPE_START: StringName = &"start"
const NODE_TYPE_END: StringName = &"end"
const NODE_TYPE_ACTION: StringName = &"action"
const NODE_TYPE_SCENE: StringName = &"scene"
const NODE_TYPE_AUDIO_PASSAGE: StringName = &"audio_passage"
const NODE_TYPE_TEXT_PASSAGE: StringName = &"text_passage"
const NODE_TYPE_FIRST_PERSON_2D: StringName = &"first_person_2d"
const NODE_TYPE_VISUAL_NOVEL_2D: StringName = &"visual_novel_2d"

# endregion

# region Properties

## List of all registered GraphNode types
@export var types: Array[ANginGraphNodeTypeDefinition] = []

# endregion

# region Public Methods


## Gets a definition by ID
func get_type(id: StringName) -> ANginGraphNodeTypeDefinition:
	for type_def: ANginGraphNodeTypeDefinition in types:
		if type_def.id == id:
			return type_def
	return null


## Checks if an ID exists
func has_type(id: StringName) -> bool:
	return get_type(id) != null


## Returns all available IDs
func get_all_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for type_def: ANginGraphNodeTypeDefinition in types:
		ids.append(type_def.id)
	return ids


## Returns all types that have a GameTypeDefinition (location types)
func get_location_types() -> Array[ANginGraphNodeTypeDefinition]:
	var result: Array[ANginGraphNodeTypeDefinition] = []
	for type_def: ANginGraphNodeTypeDefinition in types:
		if type_def.game_type_definition != null:
			result.append(type_def)
	return result


## Returns all types that have no GameTypeDefinition (utility types)
func get_utility_types() -> Array[ANginGraphNodeTypeDefinition]:
	var result: Array[ANginGraphNodeTypeDefinition] = []
	for type_def: ANginGraphNodeTypeDefinition in types:
		if type_def.game_type_definition == null:
			result.append(type_def)
	return result


## Returns the index of a type by ID, or -1 if not found
func get_type_index(id: StringName) -> int:
	for i: int in range(types.size()):
		if types[i].id == id:
			return i
	return -1


# endregion

# region Static Methods


## Creates the default definition based on the original NodeTypes
static func create_default() -> ANginGraphNodeTypesDefinition:
	var definition := ANginGraphNodeTypesDefinition.new()

	# Start Node
	var start: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	start.id = NODE_TYPE_START
	start.display_name = "Start"
	start.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_start_graph_node.gd"
	)
	start.default_title = "START"
	definition.types.append(start)

	# Action Node
	var action: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	action.id = NODE_TYPE_ACTION
	action.display_name = "Action"
	action.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_action_graph_node.gd"
	)
	definition.types.append(action)

	# Scene Node
	var scene: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	scene.id = NODE_TYPE_SCENE
	scene.display_name = "Scene"
	scene.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_scene_graph_node.gd"
	)
	definition.types.append(scene)

	# Audio Node
	var audio_passage: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	audio_passage.id = NODE_TYPE_AUDIO_PASSAGE
	audio_passage.display_name = "Audio"
	audio_passage.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_audio_graph_node.gd"
	)
	audio_passage.default_title = "Audio #"
	audio_passage.color = Color(0.9529412, 0.60784316, 0.35686275, 1)
	definition.types.append(audio_passage)

	# Text Node
	var text_passage: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	text_passage.id = NODE_TYPE_TEXT_PASSAGE
	text_passage.display_name = "Text"
	text_passage.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_text_graph_node.gd"
	)
	text_passage.default_title = "Text #"
	text_passage.color = Color(0.47058824, 0.72156864, 0.9019608, 1)
	definition.types.append(text_passage)

	# First Person 2D
	var fp2d: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	fp2d.id = NODE_TYPE_FIRST_PERSON_2D
	fp2d.display_name = "Position with directions"
	fp2d.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_location_graph_node.gd"
	)
	fp2d.game_type_definition = ANginUtilities.definition_get_or_create(
		ANginFirstPersonDefinition.IDENTIFIER, ANginFirstPersonDefinition
	)
	definition.types.append(fp2d)

	# Visual Novel 2D
	var vn2d: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	vn2d.id = NODE_TYPE_VISUAL_NOVEL_2D
	vn2d.display_name = "Location"
	vn2d.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_location_graph_node.gd"
	)
	vn2d.game_type_definition = ANginUtilities.definition_get_or_create(
		ANginVisualNovelDefinition.IDENTIFIER, ANginVisualNovelDefinition
	)
	definition.types.append(vn2d)

	# End
	var end: ANginGraphNodeTypeDefinition = NodeTypeDefinition.new()
	end.id = NODE_TYPE_END
	end.display_name = "End"
	end.node_script = _load_editor_node_script(
		"res://addons/angin/nodes/graph/angin_end_graph_node.gd"
	)
	end.default_title = "END"
	definition.types.append(end)

	return definition


static func _load_editor_node_script(path: String) -> GDScript:
	if not Engine.is_editor_hint():
		return null
	if not ResourceLoader.exists(path):
		return null
	var script := load(path)
	return script if script is GDScript else null

# endregion
