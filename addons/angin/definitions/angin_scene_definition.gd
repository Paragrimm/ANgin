@tool
class_name ANginSceneDefinition
extends ANginDefinition
## ANgin Scene Definition
##
## Defines a scene

const IDENTIFIER: String = "ANginSceneDefinition"

@export var scene: PackedScene:
	set(value):
		ANginLog.info(["scene setter"], 1)
		scene = value
		ANginUtilities.save(self)
