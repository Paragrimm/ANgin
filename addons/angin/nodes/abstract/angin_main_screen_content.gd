@tool
@abstract
class_name ANginMainScreenContent
extends Control
## ANgin Main Screen
##
## Abstract base class for all main screen controls of ANgin

@abstract func activate() -> void
@abstract func deactivate() -> void


func get_breadcrumb_segments() -> Array[Dictionary]:
	return [{"label": "ANgin", "callable": Callable()}]