@tool
class_name ANginContextLabel
extends Label
## Label that displays the current value of an ANgin context path.

@export var context_path: String = "":
	set(value):
		context_path = value.strip_edges()
		if _binding:
			_binding.set_context_path_text(context_path)

@export var format_text: String = "{value}":
	set(value):
		format_text = value
		_refresh_binding()

@export var missing_text: String = "-":
	set(value):
		missing_text = value
		_refresh_binding()

var _binding: ANginContextBinding


func _init() -> void:
	_binding = ANginContextBinding.new(self, _on_context_value_changed, _on_context_missing)


func _enter_tree() -> void:
	_binding.enter_tree()


func _ready() -> void:
	_binding.set_context_path_text(context_path)
	_binding.refresh()


func _exit_tree() -> void:
	_binding.exit_tree()


func _on_context_value_changed(_old_value: Variant, new_value: Variant, _is_initial: bool) -> void:
	var next_text: String = format_text
	next_text = next_text.replace("{value}", ANginContextBinding.format_value(new_value))
	next_text = next_text.replace("{path}", ANginContextPath.format(_binding.get_context_path()))
	text = next_text


func _on_context_missing() -> void:
	text = missing_text


func _refresh_binding() -> void:
	if _binding and is_inside_tree():
		_binding.refresh()
