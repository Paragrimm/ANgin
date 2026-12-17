@tool
class_name ANginEditorGameDefinition
extends ANginDefinition
## ANgin Editor Game Definition
##
## Extends the game definition and provides editor specific data

const IDENTIFIER: String = "ANginEditorGameDefinition"

@export var game_definition: ANginGameDefinition

@export_group("Import")
@export_dir var images_path: String

@export_group("Export")
@export_dir var out_path: String
