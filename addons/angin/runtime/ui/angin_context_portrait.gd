@tool
class_name ANginContextPortrait
extends TextureRect
## TextureRect that swaps textures based on thresholded ANgin context values.

@export var context_path: String = "":
	set(value):
		context_path = value.strip_edges()
		if _binding:
			_binding.set_context_path_text(context_path)

@export var thresholds: Array[ANginContextTextureThreshold] = []:
	set(value):
		thresholds = value
		_refresh_binding()

@export var default_texture: Texture2D:
	set(value):
		default_texture = value
		_refresh_binding()

@export var missing_texture: Texture2D:
	set(value):
		missing_texture = value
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
	texture = _resolve_texture_for_value(new_value, default_texture)


func _on_context_missing() -> void:
	texture = missing_texture if missing_texture else default_texture


func _resolve_texture_for_value(value: Variant, fallback: Texture2D) -> Texture2D:
	if ANginContextBinding.is_numeric(value):
		var numeric_value: float = ANginContextBinding.to_float(value)
		for threshold: ANginContextTextureThreshold in _get_sorted_thresholds():
			if threshold and threshold.texture and numeric_value >= threshold.minimum_value:
				return threshold.texture
	return fallback


func _get_sorted_thresholds() -> Array[ANginContextTextureThreshold]:
	var entries: Array[ANginContextTextureThreshold] = []
	for threshold: ANginContextTextureThreshold in thresholds:
		if threshold:
			entries.append(threshold)
	entries.sort_custom(
		func(a: ANginContextTextureThreshold, b: ANginContextTextureThreshold):
			return a.minimum_value > b.minimum_value
	)
	return entries


func _refresh_binding() -> void:
	if _binding and is_inside_tree():
		_binding.refresh()
