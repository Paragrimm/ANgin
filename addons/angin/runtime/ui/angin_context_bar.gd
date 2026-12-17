@tool
class_name ANginContextBar
extends ProgressBar
## ProgressBar that mirrors a numeric ANgin context value.

@export var context_path: String = "":
	set(value):
		context_path = value.strip_edges()
		if _binding:
			_binding.set_context_path_text(context_path)

@export var use_baseline_as_maximum: bool = true:
	set(value):
		use_baseline_as_maximum = value
		_refresh_binding()

@export var fallback_maximum: float = 100.0:
	set(value):
		fallback_maximum = value
		_refresh_binding()

@export var missing_value: float = 0.0:
	set(value):
		missing_value = value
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
	_apply_maximum_from_context()
	value = ANginContextBinding.to_float(new_value, missing_value)


func _on_context_missing() -> void:
	_apply_maximum_from_context()
	value = missing_value


func _apply_maximum_from_context() -> void:
	if not use_baseline_as_maximum:
		return

	var baseline_value: Variant = _binding.get_baseline_value(
		_binding.get_current_value(fallback_maximum)
	)
	var next_maximum: float = fallback_maximum
	if ANginContextBinding.is_numeric(baseline_value):
		next_maximum = ANginContextBinding.to_float(baseline_value, fallback_maximum)

	if next_maximum <= min_value:
		next_maximum = min_value + 1.0

	max_value = next_maximum


func _refresh_binding() -> void:
	if _binding and is_inside_tree():
		_binding.refresh()
