@tool
class_name ANginTreeButton
extends RefCounted
## ANgin Tree Button
##
## Defines a tree button

var title: String
var callable_pressed: Callable
var icon: Texture2D
var column: int = 0
var id: int = 0

func _init(title: String, callable_pressed: Callable, icon: Texture2D, column: int = 0, id: int = 0) -> void:
    self.title = title
    self.callable_pressed = callable_pressed
    self.icon = icon
    self.column = column
    self.id = id