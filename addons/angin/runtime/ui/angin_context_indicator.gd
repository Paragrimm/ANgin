@tool
class_name ANginContextIndicator
extends ColorRect
## ColorRect that visualizes a thresholded ANgin context value as a color state.

@export var context_path: String = "":
	set(value):
		context_path = value.strip_edges()
		if _binding:
			_binding.set_context_path_text(context_path)

@export var thresholds: Array[ANginContextColorThreshold] = []:
	set(value):
		thresholds = value
		_refresh_binding()

@export var default_color: Color = Color.WHITE:
	set(value):
		default_color = value
		_refresh_binding()

@export var missing_color: Color = Color(0.18, 0.18, 0.18, 1.0):
	set(value):
		missing_color = value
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
	color = _resolve_color_for_value(new_value, default_color)


func _on_context_missing() -> void:
	color = missing_color


func _resolve_color_for_value(value: Variant, fallback: Color) -> Color:
	if ANginContextBinding.is_numeric(value):
		var numeric_value: float = ANginContextBinding.to_float(value)
		for threshold: ANginContextColorThreshold in _get_sorted_thresholds():
			if threshold and numeric_value >= threshold.minimum_value:
				return threshold.color
	return fallback


func _get_sorted_thresholds() -> Array[ANginContextColorThreshold]:
	var entries: Array[ANginContextColorThreshold] = []
	for threshold: ANginContextColorThreshold in thresholds:
		if threshold:
			entries.append(threshold)
	entries.sort_custom(
		func(a: ANginContextColorThreshold, b: ANginContextColorThreshold):
			return a.minimum_value > b.minimum_value
	)
	return entries


func _refresh_binding() -> void:
	if _binding and is_inside_tree():
		_binding.refresh()
