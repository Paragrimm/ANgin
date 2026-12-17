@tool
class_name ANginGameTypesConfig
extends Resource
## ANgin Game Types Config
##
## Container for all game type configurations.
## Loaded via ProjectSettings and contains all available
## game types for ANgin.

# region Constants

## Known GameType IDs (constants for internal use)
const GAME_TYPE_FIRST_PERSON_2D: StringName = &"first_person_2d"
const GAME_TYPE_FIRST_PERSON_3D: StringName = &"first_person_3d"
const GAME_TYPE_POINT_AND_CLICK_2D: StringName = &"point_and_click_2d"
const GAME_TYPE_POINT_AND_CLICK_3D: StringName = &"point_and_click_3d"
const GAME_TYPE_ACTION_ADVENTURE_2D: StringName = &"action_adventure_2d"
const GAME_TYPE_ACTION_ADVENTURE_3D: StringName = &"action_adventure_3d"
const GAME_TYPE_VISUAL_NOVEL_2D: StringName = &"visual_novel_2d"

# endregion

# region Properties

## List of all registered game types
@export var types: Array[ANginGameTypeConfig] = []

# endregion

# region Public Methods

## Gets a configuration by ID
func get_type(id: StringName) -> ANginGameTypeConfig:
	for type_config in types:
		if type_config and type_config.id == id:
			return type_config
	return null


## Checks if an ID exists
func has_type(id: StringName) -> bool:
	return get_type(id) != null


## Returns all available IDs
func get_all_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for type_config in types:
		if type_config:
			ids.append(type_config.id)
	return ids


## Returns the label for an ID
func get_label(id: StringName) -> String:
	var type_config := get_type(id)
	if type_config:
		return type_config.label
	return ""


## Returns the PNG icon for an ID
func get_icon_png(id: StringName) -> Texture2D:
	var type_config := get_type(id)
	if type_config:
		return type_config.icon_png
	return null


## Returns the SVG icon for an ID
func get_icon_svg(id: StringName) -> Texture2D:
	var type_config := get_type(id)
	if type_config:
		return type_config.icon_svg
	return null


## Returns all labels as Dictionary (for compatibility)
func get_all_labels() -> Dictionary[StringName, String]:
	var labels: Dictionary[StringName, String] = {}
	for type_config in types:
		if type_config:
			labels[type_config.id] = type_config.label
	return labels

# endregion

# region Static Factory Methods

## Creates the default configuration based on the original GameTypes
static func create_default() -> ANginGameTypesConfig:
	var config := ANginGameTypesConfig.new()

	# First Person 2D
	var fp2d := ANginGameTypeConfig.new()
	fp2d.id = GAME_TYPE_FIRST_PERSON_2D
	fp2d.label = "First Person 2D"
	fp2d.icon_png = load("res://addons/angin/_assets/FirstPerson2D_64x64.png")
	fp2d.icon_svg = load("res://addons/angin/_assets/FP_2D.svg")
	fp2d.definition_script = load("res://addons/angin/definitions/game/angin_first_person_definition.gd")
	config.types.append(fp2d)

	# First Person 3D
	var fp3d := ANginGameTypeConfig.new()
	fp3d.id = GAME_TYPE_FIRST_PERSON_3D
	fp3d.label = "First Person 3D"
	fp3d.icon_png = load("res://addons/angin/_assets/FirstPerson3D_64x64.png")
	fp3d.icon_svg = load("res://addons/angin/_assets/FP_3D.svg")
	config.types.append(fp3d)

	# Point & Click 2D
	var pnc2d := ANginGameTypeConfig.new()
	pnc2d.id = GAME_TYPE_POINT_AND_CLICK_2D
	pnc2d.label = "Point & Click 2D"
	pnc2d.icon_png = load("res://addons/angin/_assets/PnC2D_64x64.png")
	pnc2d.icon_svg = load("res://addons/angin/_assets/PnC_2D.svg")
	config.types.append(pnc2d)

	# Point & Click 3D
	var pnc3d := ANginGameTypeConfig.new()
	pnc3d.id = GAME_TYPE_POINT_AND_CLICK_3D
	pnc3d.label = "Point & Click 3D"
	pnc3d.icon_png = load("res://addons/angin/_assets/PnC3D_64x64.png")
	pnc3d.icon_svg = load("res://addons/angin/_assets/PnC_3D.svg")
	config.types.append(pnc3d)

	# Action Adventure 2D
	var aa2d := ANginGameTypeConfig.new()
	aa2d.id = GAME_TYPE_ACTION_ADVENTURE_2D
	aa2d.label = "Action Adventure 2D"
	config.types.append(aa2d)

	# Action Adventure 3D
	var aa3d := ANginGameTypeConfig.new()
	aa3d.id = GAME_TYPE_ACTION_ADVENTURE_3D
	aa3d.label = "Action Adventure 3D"
	config.types.append(aa3d)

	# Visual Novel 2D
	var vn2d := ANginGameTypeConfig.new()
	vn2d.id = GAME_TYPE_VISUAL_NOVEL_2D
	vn2d.label = "Visual Novel 2D"
	vn2d.icon_png = load("res://addons/angin/_assets/VisualNovel_64x64.png")
	vn2d.icon_svg = load("res://addons/angin/_assets/VN.svg")
	vn2d.definition_script = load("res://addons/angin/definitions/game/angin_visual_novel_definition.gd")
	config.types.append(vn2d)

	return config

# endregion
