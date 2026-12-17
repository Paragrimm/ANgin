@tool
class_name ANginActionDefinition
extends ANginDefinition
## ANgin Action Definition.
##
## Defines an action

const IDENTIFIER: String = "ANginActionDefinition"

@export var library_name: StringName = "":
    set(value):
        library_name = value
        if library_name.is_empty():
            animation_name = ""
        ANginUtilities.save(self)
@export var animation_name: StringName = "":
    set(value):
        animation_name = value
        ANginUtilities.save(self)

func is_defined() -> bool:
    return not library_name.is_empty() and not animation_name.is_empty()